extends Node
## Autoload "NetworkManager": abre y cierra la conexión ENet y avisa con señales. No conoce el gameplay.

signal session_started
signal session_ended(reason: String)

const DEFAULT_PORT: int = 24565
const MAX_PLAYERS: int = 4

## Sala abierta (solo en navegador); vacía si se juega por IP o en solitario.
var room: WebRoom


func _ready() -> void:
	multiplayer.connected_to_server.connect(func() -> void: session_started.emit())
	multiplayer.connection_failed.connect(leave.bind("No se pudo conectar."))
	multiplayer.server_disconnected.connect(leave.bind("El anfitrión cerró la partida."))


func host(port: int = DEFAULT_PORT) -> Error:
	if uses_rooms():
		return _open_room()
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(port, MAX_PLAYERS - 1) # el anfitrión también juega
	if error != OK:
		return error
	multiplayer.multiplayer_peer = peer
	session_started.emit()
	return OK


## Un navegador no puede abrir puertos ni conectar por IP: allí se usan salas con código (WebRTC).
func uses_rooms() -> bool:
	return OS.has_feature("web")


func room_code() -> String:
	return room.code if is_instance_valid(room) and room.is_ready else ""


func _open_room() -> Error:
	var peer := WebRTCMultiplayerPeer.new()
	var error := peer.create_server()
	if error != OK:
		return error
	multiplayer.multiplayer_peer = peer
	room = WebRoom.host(peer)
	add_child(room)
	session_started.emit()
	return OK


func _join_room(code: String) -> Error:
	if code.length() != WebRoom.CODE_LENGTH:
		return ERR_INVALID_PARAMETER
	if is_instance_valid(room):
		room.queue_free()
	room = WebRoom.guest(code)
	room.failed.connect(func(reason: String) -> void: leave(reason))
	add_child(room)
	multiplayer.multiplayer_peer = room.peer
	return OK


func join(address: String, port: int = DEFAULT_PORT) -> Error:
	if uses_rooms():
		return _join_room(address.to_upper())
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, port)
	if error == OK:
		multiplayer.multiplayer_peer = peer
	return error


func leave(reason: String = "") -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if is_instance_valid(room):
		room.queue_free()
		room = null
	session_ended.emit(reason)
