class_name RoomPeer
extends MultiplayerPeerExtension
## La conexión de una sala: directa (WebRTC) con quien se pueda y por un relevo (RelayLine) con quien no.
## Para el resto del juego es una sola: nadie nota por dónde va cada uno.

var rtc := WebRTCMultiplayerPeer.new()

var _id: int = 1
var _lines: Dictionary[int, RelayLine] = {}
## Líneas ya anunciadas como jugadores conectados.
var _in: Dictionary[int, bool] = {}
var _relayed: bool = false
var _closed: bool = false
var _queue: Array[Array] = []
var _target: int = 0
var _mode: TransferMode = TRANSFER_MODE_RELIABLE
var _channel: int = 0
var _refusing: bool = false
var _last_ms: int = 0


static func server() -> RoomPeer:
	var peer := RoomPeer.new()
	return peer if peer._listen(peer.rtc.create_server()) else null


static func client(id: int) -> RoomPeer:
	var peer := RoomPeer.new()
	peer._id = id
	return peer if peer._listen(peer.rtc.create_client(id)) else null


func _listen(error: Error) -> bool:
	rtc.peer_connected.connect(_rtc_came)
	rtc.peer_disconnected.connect(_rtc_left)
	return error == OK


func _rtc_came(id: int) -> void:
	peer_connected.emit(id)


func _rtc_left(id: int) -> void:
	peer_disconnected.emit(id)


## El anfitrión deja lista la línea por si ese invitado no logra entrar directo.
func offer_line(line: RelayLine) -> void:
	_lines[line.id] = line


## El invitado deja de intentar la conexión directa.
func use_line(line: RelayLine) -> void:
	_relayed = true
	rtc.close()
	_lines[line.id] = line


func drop(id: int) -> void:
	if rtc.has_peer(id):
		rtc.remove_peer(id)
	if _lines.has(id):
		_lines[id].bye()
		_forget(id)


func _forget(id: int) -> void:
	_lines.erase(id)
	if _in.erase(id):
		peer_disconnected.emit(id)


func _seated() -> int:
	var count := _in.size()
	var direct := rtc.get_peers()
	for id: int in direct:
		count += 1 if direct[id].connected else 0
	return count


func _poll() -> void:
	if _closed:
		return
	if not _relayed:
		rtc.poll()
		while rtc.get_available_packet_count() > 0:
			var from := rtc.get_packet_peer()
			var channel := rtc.get_packet_channel()
			var mode := rtc.get_packet_mode()
			_queue.append([rtc.get_packet(), mode, channel, from])
	var now := Time.get_ticks_msec()
	var delta := (now - _last_ms) / 1000.0 if _last_ms > 0 else 0.0
	_last_ms = now
	for id: int in _lines.keys():
		var line := _lines[id]
		# El anfitrión espera a que le llamen por ahí; mientras, no gasta nada.
		if _id == 1 and not line.is_open:
			continue
		if line.is_open and not _in.has(id) and not line.is_dead:
			if _id == 1 and rtc.has_peer(id):
				rtc.remove_peer(id)
			if _id == 1 and _seated() >= NetworkManager.MAX_PLAYERS - 1:
				line.bye()
			else:
				_in[id] = true
				peer_connected.emit(id)
		for packet in line.inbox:
			_queue.append([packet[0], packet[1], packet[2], id])
		line.inbox.clear()
		line.tick(delta)
		if line.is_dead:
			_forget(id)
			if _id != 1:
				_closed = true


func _get_connection_status() -> ConnectionStatus:
	if _closed:
		return CONNECTION_DISCONNECTED
	if _relayed:
		return CONNECTION_CONNECTED if _in.has(1) else CONNECTION_CONNECTING
	return rtc.get_connection_status()


func _put_packet_script(bytes: PackedByteArray) -> Error:
	if _target > 0 and _in.has(_target):
		_lines[_target].push(bytes, _mode, _channel)
		return OK
	if _target <= 0:
		for id in _in:
			if id != -_target:
				_lines[id].push(bytes, _mode, _channel)
	if _relayed:
		return OK
	rtc.set_target_peer(_target)
	rtc.transfer_mode = _mode
	rtc.transfer_channel = _channel
	return rtc.put_packet(bytes)


func _get_available_packet_count() -> int:
	return _queue.size()


func _get_packet_script() -> PackedByteArray:
	return _queue.pop_front()[0] if not _queue.is_empty() else PackedByteArray()


func _get_packet_mode() -> TransferMode:
	return _queue[0][1] if not _queue.is_empty() else TRANSFER_MODE_RELIABLE


func _get_packet_channel() -> int:
	return _queue[0][2] if not _queue.is_empty() else 0


func _get_packet_peer() -> int:
	return _queue[0][3] if not _queue.is_empty() else 0


func _disconnect_peer(id: int, _force: bool) -> void:
	drop(id)


func _close() -> void:
	if _closed:
		return
	_closed = true
	for id in _lines:
		if _in.has(id):
			_lines[id].bye()
	_lines.clear()
	_in.clear()
	_queue.clear()
	rtc.close()


func _get_unique_id() -> int:
	return _id


func _is_server() -> bool:
	return _id == 1


func _is_server_relay_supported() -> bool:
	return true


func _get_max_packet_size() -> int:
	return RelayLine.MAX_WHOLE


func _set_target_peer(id: int) -> void:
	_target = id


func _set_transfer_mode(mode: TransferMode) -> void:
	_mode = mode


func _get_transfer_mode() -> TransferMode:
	return _mode


func _set_transfer_channel(channel: int) -> void:
	_channel = channel


func _get_transfer_channel() -> int:
	return _channel


func _set_refuse_new_connections(enable: bool) -> void:
	_refusing = enable


func _is_refusing_new_connections() -> bool:
	return _refusing
