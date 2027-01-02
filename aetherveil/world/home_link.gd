class_name HomeLink
extends Node
## De quién es la isla a la que ha viajado el grupo y cómo está. El dueño manda su vista al servidor; el servidor la
## valida y la reparte, también a quien llega tarde. Construir y cosechar es cosa del dueño y de su partida: por la red solo
## viaja lo que se ve.

signal changed

const EVERY: float = 0.6

## Peer dueño de la isla actual; 0 fuera de ella.
var owner_peer: int = 0
var view: Dictionary = {}

var _sent: String = ""
var _left: float = 0.0


## Todos, al cargar el mapa.
func enter(peer: int) -> void:
	owner_peer = peer
	view = {}
	_sent = ""
	_left = 0.0
	if is_mine():
		view = SaveManager.profile.home.view(SaveManager.profile)
	changed.emit()


func is_mine() -> bool:
	return owner_peer != 0 and owner_peer == multiplayer.get_unique_id()


## El dueño ve al momento lo que cambia; a los demás les llega con el siguiente envío.
func refresh_mine() -> void:
	if is_mine():
		view = SaveManager.profile.home.view(SaveManager.profile)
		changed.emit()


func _process(delta: float) -> void:
	if not is_mine():
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = EVERY
	var fresh := SaveManager.profile.home.view(SaveManager.profile)
	var text := JSON.stringify(fresh)
	if text == _sent:
		return
	_sent = text
	_submit.rpc_id(1, fresh)


@rpc("any_peer", "call_local", "reliable")
func _submit(raw: Dictionary) -> void:
	if multiplayer.is_server() and owner_peer != 0 and multiplayer.get_remote_sender_id() == owner_peer:
		_show.rpc(HomeState.read_view(raw))


func send_to(peer: int) -> void:
	if owner_peer != 0 and not view.is_empty():
		_show.rpc_id(peer, view)


@rpc("authority", "call_local", "reliable")
func _show(raw: Dictionary) -> void:
	if owner_peer == 0:
		return
	view = HomeState.read_view(raw)
	changed.emit()


# --- Visitas ------------------------------------------------------------------------------------------

## Regar la huerta de quien me recibe: su partida decide si cuenta.
func help() -> void:
	if owner_peer != 0 and not is_mine():
		_offer.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func _offer() -> void:
	var from := multiplayer.get_remote_sender_id()
	var friend := PlayerController.find(self, from)
	if multiplayer.is_server() and owner_peer != 0 and from != owner_peer and friend != null:
		_watered.rpc_id(owner_peer, from, friend.tag if friend.tag != "" else friend.display_name, friend.display_name)


@rpc("authority", "call_local", "reliable")
func _watered(from: int, tag: String, called: String) -> void:
	if not is_mine():
		return
	var counted := SaveManager.profile.home.friend_waters(tag)
	if counted:
		get_tree().call_group(&"service_listener", &"notice", "%s ha regado tu huerta: todo madura antes" % called, Color("#8fd8ff"))
	_answer.rpc_id(1, from, counted)


@rpc("any_peer", "call_local", "reliable")
func _answer(to: int, counted: bool) -> void:
	if multiplayer.is_server() and owner_peer != 0 and multiplayer.get_remote_sender_id() == owner_peer and PlayerController.find(self, to) != null:
		_thank.rpc_id(to, counted)


@rpc("authority", "call_local", "reliable")
func _thank(counted: bool) -> void:
	var gift := SaveManager.profile.home.thanked() if counted else 0
	if gift > 0:
		EconomyManager.add(EconomyManager.AMBER, gift)
	get_tree().call_group(&"service_listener", &"notice", "Hoy ya no le hace falta más agua" if not counted else "Le has adelantado la cosecha" + (": +%d de ámbar" % gift if gift > 0 else ""), Color("#8fd8ff"))
