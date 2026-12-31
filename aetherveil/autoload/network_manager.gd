extends Node
## Autoload "NetworkManager": abre y cierra la conexión, vigila que siga viva y reconecta. No conoce el gameplay.

signal session_started
signal session_ended(reason: String)
## Cómo va la entrada en una sala, para contarlo en el menú.
signal progress(text: String)

const DEFAULT_PORT: int = 24565
const MAX_PLAYERS: int = 4
const REJOIN_TRIES: int = 8
const REJOIN_PAUSE: float = 2.0
const BEAT: float = 1.0
## Sin noticias durante este tiempo, ese jugador está ausente (app en segundo plano o sin cobertura).
const AWAY_AFTER: float = 3.5

## Sala abierta (solo en navegador); vacía si se juega por IP o en solitario.
var room: WebRoom
## Reintentando entrar tras un corte.
var rejoining: bool = false

## Por qué acabó la última sesión, si no fue a propósito (véase RoomTrouble), y la sala a la que se quería entrar.
var trouble: StringName = &""
var _address: String = ""
var _farewell: bool = false
var _closing: bool = false
var _attempt: int = 0
var _beat_left: float = 0.0
var _heard: Dictionary[int, float] = {}
var _rtt: Dictionary[int, float] = {}


func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed.bind("No se pudo conectar."))
	multiplayer.server_disconnected.connect(_on_server_lost)
	multiplayer.peer_connected.connect(func(id: int) -> void: _heard[id] = _now())
	multiplayer.peer_disconnected.connect(func(id: int) -> void:
		_heard.erase(id)
		_rtt.erase(id))


func _process(delta: float) -> void:
	_beat_left -= delta
	if _beat_left > 0.0:
		return
	# Tras un parón propio los demás no tienen la culpa: se les da un margen para volver a saludar.
	if _beat_left < -1.0:
		for id in _heard:
			_heard[id] = _now()
	_beat_left = BEAT
	if not multiplayer.get_peers().is_empty():
		_beat.rpc(Time.get_ticks_msec())
	WebShell.keep_room()


@rpc("any_peer", "call_remote", "unreliable")
func _beat(sent: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	_heard[id] = _now()
	_beat_back.rpc_id(id, sent)


@rpc("any_peer", "call_remote", "unreliable")
func _beat_back(sent: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	_heard[id] = _now()
	var trip := float(Time.get_ticks_msec() - sent)
	_rtt[id] = lerpf(_rtt.get(id, trip), trip, 0.3)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## ¿Lleva un rato sin dar señales?
func is_away(id: int) -> bool:
	return _heard.has(id) and _now() - _heard[id] > AWAY_AFTER


## La peor conexión de la sala, en ms; -1 si se juega a solas o aún no se sabe.
func worst_ping() -> int:
	var worst := -1
	for id in multiplayer.get_peers():
		if not is_away(id):
			worst = maxi(worst, ping(id))
	return worst


## Ida y vuelta en ms hasta ese jugador; -1 si aún no se sabe.
func ping(id: int) -> int:
	return roundi(_rtt[id]) if _rtt.has(id) else -1


# --- Abrir y entrar ---------------------------------------------------------------------------------

func host(port: int = DEFAULT_PORT, code: String = "") -> Error:
	_stop_rejoining()
	if uses_rooms():
		return _open_room(code)
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(port, MAX_PLAYERS - 1) # el anfitrión también juega
	if error != OK:
		return error
	multiplayer.multiplayer_peer = peer
	session_started.emit()
	return OK


## A solas y sin sala: nadie puede entrar.
func alone() -> void:
	_stop_rejoining()
	_close_room()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	session_started.emit()


## Un navegador no puede abrir puertos ni conectar por IP: allí se usan salas con código (WebRTC).
## La última sala (o dirección) en la que se quiso entrar.
func wanted_room() -> String:
	return _address


func uses_rooms() -> bool:
	return OS.has_feature("web")


func room_code() -> String:
	return room.code if is_instance_valid(room) else ""


func _open_room(code: String) -> Error:
	var peer := RoomPeer.server()
	if peer == null:
		return ERR_CANT_CREATE
	_close_room()
	multiplayer.multiplayer_peer = peer
	room = WebRoom.host(peer, code)
	add_child(room)
	session_started.emit()
	return OK


func _join_room(code: String) -> Error:
	if not WebRoom.is_code(code):
		return ERR_INVALID_PARAMETER
	_close_room()
	room = WebRoom.guest(code)
	room.failed.connect(_on_failed)
	room.waiting.connect(func(text: String) -> void:
		if not rejoining:
			progress.emit(text))
	add_child(room)
	multiplayer.multiplayer_peer = room.peer
	return OK


func join(address: String) -> Error:
	_stop_rejoining()
	return _connect(address)


func _connect(address: String) -> Error:
	_address = WebRoom.tidy(address) if uses_rooms() else address
	_farewell = false
	if uses_rooms():
		return _join_room(_address)
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(_address, DEFAULT_PORT)
	if error == OK:
		multiplayer.multiplayer_peer = peer
	return error


func _on_connected() -> void:
	rejoining = false
	_attempt += 1
	session_started.emit()


# --- Cortes -----------------------------------------------------------------------------------------

func _on_failed(reason: String) -> void:
	if not rejoining:
		trouble = room.problem if is_instance_valid(room) and room.problem != &"" else &"link"
		_drop(reason)


func _on_server_lost() -> void:
	if _farewell or _address == "":
		trouble = &"closed"
		_drop("El anfitrión cerró la partida.")
	else:
		_rejoin()


## Se cayó sin despedirse (cobertura, el anfitrión recargó…): se insiste un rato en la misma sala.
func _rejoin() -> void:
	rejoining = true
	_attempt += 1
	var mine := _attempt
	_drop("Se cortó la conexión. Volviendo a la partida…")
	for i in REJOIN_TRIES:
		await get_tree().create_timer(REJOIN_PAUSE).timeout
		if mine != _attempt:
			return
		if _connect(_address) != OK:
			continue
		var left := 18.0
		while left > 0.0 and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING and not (is_instance_valid(room) and room.has_failed):
			await get_tree().create_timer(0.25).timeout
			left -= 0.25
			if mine != _attempt:
				return
		if mine != _attempt:
			return
	rejoining = false
	_attempt += 1
	trouble = &"lost"
	_drop("No se pudo volver a la partida. Tu progreso está guardado.")


func _stop_rejoining() -> void:
	rejoining = false
	_attempt += 1


## Salida voluntaria. El anfitrión se despide para que nadie intente reconectar.
func leave(reason: String = "") -> void:
	if _closing:
		return
	_stop_rejoining()
	if multiplayer.is_server() and not multiplayer.get_peers().is_empty():
		_closing = true
		_goodbye.rpc()
		await get_tree().create_timer(0.3).timeout
		_closing = false
	_drop(reason)


@rpc("authority", "call_remote", "reliable")
func _goodbye() -> void:
	_farewell = true


func _close_room() -> void:
	if is_instance_valid(room):
		room.queue_free()
	room = null


func _drop(reason: String) -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_heard.clear()
	_rtt.clear()
	_close_room()
	session_ended.emit(reason)
	trouble = &""
