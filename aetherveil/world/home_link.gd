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
