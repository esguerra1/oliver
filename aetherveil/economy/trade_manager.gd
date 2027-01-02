class_name TradeManager
extends Node
## Comercio entre dos jugadores: petición → ofertas → doble confirmación → intercambio.
##
## El servidor lleva la mesa y solo cambia los objetos cuando AMBOS confirman la misma versión de las ofertas;
## cualquier cambio anula las confirmaciones, así nadie cuela otro objeto en el último segundo.

signal requested(from: int)
signal opened(partner: int)
signal updated(mine: Dictionary, theirs: Dictionary, my_ok: bool, their_ok: bool)
signal closed(message: String)

const MAX_ITEMS: int = 4
## Lo que alguien puede recibir en una sala, para que un amigo ayude sin regalarle el juego: ámbar a nivel 1 (crece con el suyo) y
## niveles por encima del suyo que puede tener una pieza.
const AMBER_MOST: int = 1500
const LEVELS_OVER: int = 3

# --- Cliente: lo que tengo apartado en la mesa.
var partner: int = 0
var offered: Array[ItemInstance] = []
var offered_amber: int = 0

# --- Servidor: { peer: { with, offer, ok } }
var _tables: Dictionary[int, Dictionary] = {}
var _asked: Dictionary[int, int] = {}
var _received: Dictionary[int, int] = {}


func _ready() -> void:
	multiplayer.peer_disconnected.connect(func(id: int) -> void:
		if multiplayer.is_server():
			_close(id, "El otro jugador se fue."))


# --- Cliente ----------------------------------------------------------------------------------------

func ask(peer: int) -> void:
	_ask.rpc_id(1, peer)


func accept(peer: int) -> void:
	_accept.rpc_id(1, peer)


func offer(items: Array[ItemInstance], amber: int) -> void:
	offered = items.slice(0, MAX_ITEMS)
	offered_amber = clampi(amber, 0, EconomyManager.amount(EconomyManager.AMBER))
	_offer.rpc_id(1, { "items": offered.map(func(item: ItemInstance) -> Dictionary: return item.to_dict()), "amber": offered_amber })


func confirm() -> void:
	_confirm.rpc_id(1)


func cancel() -> void:
	_cancel.rpc_id(1)


# --- Servidor ---------------------------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func _ask(peer: int) -> void:
	var from := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or from == peer or _tables.has(from) or _tables.has(peer) or PlayerController.find(self, peer) == null:
		return
	_asked[from] = peer
	_request.rpc_id(peer, from)


@rpc("any_peer", "call_local", "reliable")
func _accept(from: int) -> void:
	var me := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or _asked.get(from, 0) != me or _tables.has(from) or _tables.has(me):
		return
	_asked.erase(from)
	_tables[from] = { "with": me, "offer": { "items": [], "amber": 0 }, "ok": false }
	_tables[me] = { "with": from, "offer": { "items": [], "amber": 0 }, "ok": false }
	_open.rpc_id(from, me)
	_open.rpc_id(me, from)


@rpc("any_peer", "call_local", "reliable")
func _offer(raw: Dictionary) -> void:
	var me := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not _tables.has(me):
		return
	var other: int = _tables[me].with
	var receiver := PlayerController.find(self, other)
	var level := receiver.level if receiver != null else 1
	# Se reconstruye cada objeto: así solo pasan datos válidos. `kept` dice cuáles de los ofrecidos siguen en la mesa.
	var items: Array[Dictionary] = []
	var kept: Array[int] = []
	var entries: Array = raw.get("items") if raw.get("items") is Array else []
	for i in mini(entries.size(), MAX_ITEMS):
		var item := ItemInstance.from_dict(entries[i])
		if item != null and item.item_level <= level + LEVELS_OVER:
			items.append(item.to_dict())
			kept.append(i)
	var room := maxi(0, int(AMBER_MOST * EconomyManager.level_worth(level)) - int(_received.get(other, 0)))
	_tables[me].offer = { "items": items, "kept": kept, "amber": clampi(int(raw.get("amber", 0)), 0, room) }
	_tables[me].ok = false
	_tables[_tables[me].with].ok = false
	_broadcast(me)


@rpc("any_peer", "call_local", "reliable")
func _confirm() -> void:
	var me := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not _tables.has(me):
		return
	_tables[me].ok = true
	var other: int = _tables[me].with
	_broadcast(me)
	if _tables[other].ok:
		var mine: Dictionary = _tables[me].offer
		var theirs: Dictionary = _tables[other].offer
		_tables.erase(me)
		_tables.erase(other)
		_received[me] = int(_received.get(me, 0)) + int(theirs.amber)
		_received[other] = int(_received.get(other, 0)) + int(mine.amber)
		_swap.rpc_id(me, theirs)
		_swap.rpc_id(other, mine)


@rpc("any_peer", "call_local", "reliable")
func _cancel() -> void:
	if multiplayer.is_server():
		_close(multiplayer.get_remote_sender_id(), "Intercambio cancelado.")


func _close(peer: int, message: String) -> void:
	if not _tables.has(peer):
		return
	var other: int = _tables[peer].with
	_tables.erase(peer)
	_tables.erase(other)
	for id: int in [peer, other]:
		if id == 1 or id in multiplayer.get_peers():
			_closed.rpc_id(id, message)


func _broadcast(peer: int) -> void:
	var other: int = _tables[peer].with
	for pair: Array in [[peer, other], [other, peer]]:
		_update.rpc_id(pair[0], _tables[pair[0]].offer, _tables[pair[1]].offer, _tables[pair[0]].ok, _tables[pair[1]].ok)


# --- Respuestas del servidor ------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _request(from: int) -> void:
	requested.emit(from)


@rpc("authority", "call_local", "reliable")
func _open(with: int) -> void:
	partner = with
	offered = []
	offered_amber = 0
	opened.emit(with)


@rpc("authority", "call_local", "reliable")
func _update(mine: Dictionary, theirs: Dictionary, my_ok: bool, their_ok: bool) -> void:
	# Lo apartado es justo lo que el servidor ha aceptado poner en la mesa.
	if mine.has("kept"):
		var left: Array[ItemInstance] = []
		for i: int in mine.kept:
			if i < offered.size():
				left.append(offered[i])
		offered = left
		mine = mine.duplicate()
		mine.erase("kept")
	offered_amber = mini(offered_amber, int(mine.amber))
	updated.emit(mine, theirs, my_ok, their_ok)


@rpc("authority", "call_local", "reliable")
func _swap(received: Dictionary) -> void:
	var profile := SaveManager.profile
	for item in offered:
		profile.bag.erase(item)
	EconomyManager.spend({ EconomyManager.AMBER: offered_amber })
	for entry: Dictionary in received.items:
		var item := ItemInstance.from_dict(entry)
		if item != null:
			# Un trato cerrado se respeta aunque la bolsa quede con un objeto de más.
			profile.bag.append(item)
	EconomyManager.add(EconomyManager.AMBER, int(received.amber))
	profile.changed.emit()
	partner = 0
	offered = []
	offered_amber = 0
	SaveManager.save_game()
	Sfx.play(&"coin", 0.0)
	closed.emit("¡Trato hecho!")


@rpc("authority", "call_local", "reliable")
func _closed(message: String) -> void:
	partner = 0
	offered = []
	offered_amber = 0
	closed.emit(message)
