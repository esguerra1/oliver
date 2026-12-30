class_name MailLink
extends Node
## Cartas entre amigos por conexión directa (WebRTC). El servidor PeerJS, el mismo de las salas, solo los presenta:
## cada tag tiene su buzón y, mientras los dos juegan, el canal queda abierto. Misma forma que MqttLink.

signal received(topic: String, body: PackedByteArray)
signal opened

const HEARTBEAT: float = 5.0
## Lo que puede tardar en abrirse un canal, y cuánto se deja en paz a quien no está.
const DIAL_TIME: float = 25.0
const QUIET: float = 55.0
const MAX_QUEUE: int = 12
const MAX_LINES: int = 60


## Una conexión con el buzón de otra persona.
class Line:
	var id: String
	var box: String
	var link: WebRTCPeerConnection
	var channel: WebRTCDataChannel
	var age: float = 0.0

	func is_open() -> bool:
		return channel != null and channel.get_ready_state() == WebRTCDataChannel.STATE_OPEN


var online: bool = false

var _box: String
var _token: int = randi()
var _socket: WebSocketPeer
var _beat_left: float = HEARTBEAT
var _retry_left: float = 0.0
var _pause: float = 2.0
var _waiting: float = 0.0
var _last_ms: int = 0
var _lines: Array[Line] = []
var _queue: Dictionary[String, Array] = {}
var _quiet: Dictionary[String, int] = {}


func _init(tag: String = "") -> void:
	_box = box_of(tag)


static func box_of(tag: String) -> String:
	return "velo-de-eter-buzon-" + ("buzon:" + tag.to_lower()).sha256_text().left(24)


# Aquí no hay canales a los que apuntarse: todo lo que llega al buzón es para mí.
func subscribe(_topic: String) -> void:
	pass


func unsubscribe(_topic: String) -> void:
	pass


func publish(topic: String, body: PackedByteArray, to: String) -> bool:
	if to == "":
		return false
	var box := box_of(to)
	var name_part := topic.to_utf8_buffer()
	var packet := PackedByteArray([name_part.size()]) + name_part + body
	var dialing := false
	for line in _lines:
		if line.box == box:
			if line.is_open():
				return line.channel.put_packet(packet) == OK
			dialing = true
	if not dialing and (not online or Time.get_ticks_msec() < _quiet.get(box, 0)):
		return false
	if not _queue.has(box):
		_queue[box] = []
	_queue[box].append(packet)
	if _queue[box].size() > MAX_QUEUE:
		_queue[box].pop_front()
	return dialing or _dial(box)


# --- Canales ----------------------------------------------------------------------------------------

func _dial(box: String) -> bool:
	var line := _line(box, PeerTalk.connection_id())
	if line == null:
		return false
	line.channel = line.link.create_data_channel(line.id)
	return line.channel != null and line.link.create_offer() == OK


func _line(box: String, id: String) -> Line:
	if _lines.size() >= MAX_LINES:
		return null
	var line := Line.new()
	line.id = id
	line.box = box
	line.link = WebRTCPeerConnection.new()
	if line.link.initialize(WebRoom.ICE) != OK:
		return null
	var link := line.link
	link.session_description_created.connect(func(type: String, sdp: String) -> void:
		link.set_local_description(type, sdp)
		_tell(type.to_upper(), box, PeerTalk.offer(sdp, id, {}) if type == "offer" else PeerTalk.answer(sdp, id)))
	link.ice_candidate_created.connect(func(media: String, index: int, title: String) -> void:
		if title != "":
			_tell("CANDIDATE", box, PeerTalk.candidate(media, index, title, id)))
	link.data_channel_received.connect(func(channel: WebRTCDataChannel) -> void:
		for each in _lines:
			if each.id == id:
				each.channel = channel)
	_lines.append(line)
	return line


func _find(box: String, id: String) -> Line:
	for line in _lines:
		if line.id == id and line.box == box:
			return line
	return null


func _hang_up(line: Line) -> void:
	_lines.erase(line)
	line.link.close()


func _talk(delta: float) -> void:
	for line: Line in _lines.duplicate():
		line.link.poll()
		if line.is_open():
			line.age = 0.0
			for packet: PackedByteArray in _queue.get(line.box, []):
				line.channel.put_packet(packet)
			_queue.erase(line.box)
			while line.channel.get_available_packet_count() > 0:
				var raw := line.channel.get_packet()
				if raw.size() > 1 and raw.size() <= Envelope.LIMIT + 256 and raw.size() > raw[0]:
					received.emit(raw.slice(1, 1 + raw[0]).get_string_from_utf8(), raw.slice(1 + raw[0]))
			continue
		line.age += delta
		var state := line.link.get_connection_state()
		if line.age > DIAL_TIME or state in [WebRTCPeerConnection.STATE_FAILED, WebRTCPeerConnection.STATE_CLOSED]:
			_hang_up(line)


# --- Presentación -----------------------------------------------------------------------------------

func _process(delta: float) -> void:
	# Con la app en segundo plano el juego se para; al volver, la conexión puede estar muerta sin saberlo.
	var now := Time.get_ticks_msec()
	if _last_ms > 0 and now - _last_ms > 20000 and _socket != null:
		_close()
		_retry_left = 0.0
	_last_ms = now
	_talk(delta)
	if _socket == null:
		_retry_left -= delta
		if _retry_left <= 0.0:
			_open()
		return
	_socket.poll()
	match _socket.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			while _socket != null and _socket.get_available_packet_count() > 0:
				_read(PeerTalk.read(_socket.get_packet().get_string_from_utf8()))
			_beat_left -= delta
			if _beat_left <= 0.0 and _socket != null:
				_beat_left = HEARTBEAT
				_socket.send_text('{"type":"HEARTBEAT"}')
		WebSocketPeer.STATE_CLOSED:
			_close()
			return
	if not online:
		_waiting += delta
		if _waiting > 15.0:
			_close()


func _open() -> void:
	_socket = WebSocketPeer.new()
	_socket.inbound_buffer_size = 1 << 18
	_waiting = 0.0
	if _socket.connect_to_url(WebRoom.server() + WebRoom.ROUTE % [_box, _token]) != OK:
		_close()


func _close() -> void:
	if _socket != null:
		_socket.close()
	_socket = null
	online = false
	_retry_left = _pause
	_pause = minf(_pause * 1.7, 45.0)


func _tell(type: String, box: String, payload: Dictionary) -> void:
	if _socket != null and online:
		_socket.send_text(PeerTalk.envelope(type, box, payload))


func _read(message: Dictionary) -> void:
	var from: String = message.get("src", "")
	match message.get("type", ""):
		"OPEN":
			online = true
			_pause = 2.0
			_quiet.clear()
			opened.emit()
		"ID-TAKEN", "ERROR":
			# La misma partida abierta en otra pestaña, o el servidor aún recuerda la anterior.
			_close()
		"OFFER":
			if message.sdp != "" and _find(from, message.id) == null:
				var line := _line(from, message.id)
				if line != null:
					_quiet.erase(from)
					line.link.set_remote_description("offer", message.sdp)
		"ANSWER":
			var line := _find(from, message.id)
			if line != null and message.sdp != "":
				line.link.set_remote_description("answer", message.sdp)
		"CANDIDATE":
			var line := _find(from, message.id)
			if line != null and message.candidate != "":
				line.link.add_ice_candidate(message.media, message.index, message.candidate)
		"EXPIRE":
			# No está conectado: se tira lo que esperaba (Social lo repite cuando aparezca).
			_quiet[from] = Time.get_ticks_msec() + int(QUIET * 1000.0)
			_queue.erase(from)
			for line: Line in _lines.duplicate():
				if line.box == from and not line.is_open():
					_hang_up(line)


func _exit_tree() -> void:
	for line in _lines:
		line.link.close()
	_lines.clear()
