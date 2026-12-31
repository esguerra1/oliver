class_name MqttLink
extends Node
## Cliente mínimo de MQTT 3.1.1 sobre WebSocket: suscribirse y publicar (QoS 0). Reconecta solo.
## Un relevo público solo pasa mensajes; aquí no se confía en nada de lo que llega.

signal received(topic: String, body: PackedByteArray)
signal opened

const RELAYS: Array[String] = ["wss://broker.emqx.io:8084/mqtt", "wss://broker.hivemq.com:8884/mqtt"]
const KEEP_ALIVE: int = 60
const MAX_PACKET: int = 8192

var url: String
var topics: Dictionary[String, bool] = {}
var online: bool = false

var _socket: WebSocketPeer
var _buffer: PackedByteArray = []
var _ping_left: float = 0.0
var _retry_left: float = 0.0
var _pause: float = 2.0
var _asked: bool = false
var _packet_id: int = 1
var _waiting: float = 0.0


func _init(p_url: String = "") -> void:
	url = p_url


## Con ?relevo=ws://localhost… se usa otro (el de las pruebas).
static func relays() -> Array[String]:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--relay="):
			return [arg.trim_prefix("--relay=")]
	if OS.has_feature("web"):
		var custom: Variant = JavaScriptBridge.eval("new URLSearchParams(location.search).get('relevo')", true)
		if custom is String and custom.begins_with("ws://localhost"):
			return [custom]
	return RELAYS


func subscribe(topic: String) -> void:
	if topics.has(topic):
		return
	topics[topic] = true
	if online:
		_send_subscribe([topic])


func unsubscribe(topic: String) -> void:
	if topics.erase(topic) and online:
		_packet(0xA2, _id() + _text(topic))


## Devuelve false si ahora mismo no hay relevo.
func publish(topic: String, body: PackedByteArray, _to: String = "") -> bool:
	if not online:
		return false
	_packet(0x30, _text(topic) + body)
	return true


func _process(delta: float) -> void:
	if _socket == null:
		_retry_left -= delta
		if _retry_left <= 0.0:
			_open()
		return
	_socket.poll()
	match _socket.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if not _asked:
				_asked = true
				_packet(0x10, _text("MQTT") + PackedByteArray([4, 2, 0, KEEP_ALIVE]) + _text("velo%08x%08x" % [randi(), randi()]))
			while _socket != null and _socket.get_available_packet_count() > 0:
				_buffer.append_array(_socket.get_packet())
				_read()
			if online:
				_ping_left -= delta
				if _ping_left <= 0.0:
					_ping_left = KEEP_ALIVE * 0.5
					_packet(0xC0, PackedByteArray())
		WebSocketPeer.STATE_CLOSED:
			_close()
			return
	if not online:
		_waiting += delta
		if _waiting > 15.0:
			_close()


func _open() -> void:
	_socket = WebSocketPeer.new()
	_socket.supported_protocols = PackedStringArray(["mqtt"])
	_asked = false
	_waiting = 0.0
	_buffer.clear()
	if _socket.connect_to_url(url) != OK:
		_close()


func _close() -> void:
	if _socket != null and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_socket.close()
	_socket = null
	online = false
	_retry_left = _pause
	_pause = minf(_pause * 1.7, 60.0)


func _read() -> void:
	while _buffer.size() >= 2:
		var length := 0
		var at := 1
		var shift := 0
		while true:
			if at >= _buffer.size():
				return
			var part := _buffer[at]
			length |= (part & 127) << shift
			at += 1
			shift += 7
			if part < 128:
				break
			if shift > 21:
				_close()
				return
		if length > MAX_PACKET:
			_close()
			return
		if _buffer.size() < at + length:
			return
		var kind := _buffer[0] >> 4
		var body := _buffer.slice(at, at + length)
		_buffer = _buffer.slice(at + length)
		match kind:
			2: # CONNACK
				if body.size() < 2 or body[1] != 0:
					_close()
					return
				online = true
				_pause = 2.0
				_ping_left = KEEP_ALIVE * 0.5
				if not topics.is_empty():
					_send_subscribe(topics.keys())
				opened.emit()
			3: # PUBLISH, siempre QoS 0
				if body.size() < 2:
					continue
				var size := (body[0] << 8) | body[1]
				if body.size() >= 2 + size:
					received.emit(body.slice(2, 2 + size).get_string_from_utf8(), body.slice(2 + size))


func _send_subscribe(list: Array) -> void:
	for from in range(0, list.size(), 8):
		var body := _id()
		for topic: String in list.slice(from, from + 8):
			body.append_array(_text(topic))
			body.append(0)
		_packet(0x82, body)


func _packet(head: int, body: PackedByteArray) -> void:
	var out := PackedByteArray([head])
	var left := body.size()
	while true:
		var part := left & 127
		left >>= 7
		out.append(part | (128 if left > 0 else 0))
		if left == 0:
			break
	out.append_array(body)
	_socket.send(out)


func _id() -> PackedByteArray:
	_packet_id = _packet_id % 65000 + 1
	return PackedByteArray([_packet_id >> 8, _packet_id & 255])


static func _text(text: String) -> PackedByteArray:
	var raw := text.to_utf8_buffer()
	return PackedByteArray([raw.size() >> 8, raw.size() & 255]) + raw
