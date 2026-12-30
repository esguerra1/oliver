extends Node
## Autoload "NetworkManager": abre y cierra la conexión ENet y avisa con señales. No conoce el gameplay.

signal session_started
signal session_ended(reason: String)

const DEFAULT_PORT: int = 24565
const MAX_PLAYERS: int = 4


func _ready() -> void:
	multiplayer.connected_to_server.connect(func() -> void: session_started.emit())
	multiplayer.connection_failed.connect(leave.bind("No se pudo conectar."))
	multiplayer.server_disconnected.connect(leave.bind("El anfitrión cerró la partida."))


func host(port: int = DEFAULT_PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(port, MAX_PLAYERS - 1) # el anfitrión también juega
	if error != OK:
		return error
	multiplayer.multiplayer_peer = peer
	session_started.emit()
	return OK


func join(address: String, port: int = DEFAULT_PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, port)
	if error == OK:
		multiplayer.multiplayer_peer = peer
	return error


func leave(reason: String = "") -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	session_ended.emit(reason)
