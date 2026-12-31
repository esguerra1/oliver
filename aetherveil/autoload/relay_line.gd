class_name RelayLine
extends RefCounted
## Un hilo de paquetes entre dos jugadores a través de un relevo que solo pasa mensajes sueltos.
## Los agrupa para mandar pocos, repite los fiables hasta que confirman, y los entrega completos y en orden.

signal out(frame: PackedByteArray)

const DATA: int = 1
const BYE: int = 2
const HEAD: int = 9
const ITEM: int = 8
## Lo más grande que viaja de una pieza; el resto se parte.
const PART: int = 2400
const FRAME: int = 5000
const PAUSE: float = 0.05
const IDLE: float = 1.0
const RESEND: float = 0.9
const WINDOW: int = 48
const MAX_LOOSE: int = 60
const MAX_WHOLE: int = 1 << 20
## Sin oír nada durante este tiempo, se da por perdido.
const LOST: float = 25.0


class Piece:
	var seq: int
	var bytes: PackedByteArray
	var sent: float = -1000.0


var id: int
var is_open: bool = false
var is_dead: bool = false
var age: float = 0.0
var silence: float = 0.0
## Por qué relevo llegó lo último: se contesta por el mismo.
var via: int = -1
## Paquetes completos: [bytes, modo, canal].
var inbox: Array[Array] = []

var _since: float = 0.0
var _frame: int = 0
var _heard: int = 0
var _owes_ack: bool = false
var _next: int = 1
var _want: int = 1
var _firm: Array[Piece] = []
var _loose: Array[PackedByteArray] = []
var _early: Dictionary[int, PackedByteArray] = {}
var _half := PackedByteArray()


func _init(p_id: int) -> void:
	id = p_id


func push(bytes: PackedByteArray, mode: int, channel: int) -> void:
	if mode != MultiplayerPeer.TRANSFER_MODE_RELIABLE and bytes.size() <= PART:
		if _loose.size() >= MAX_LOOSE:
			_loose.pop_front()
		_loose.append(_item(bytes, mode, channel, 0, false))
		return
	var at := 0
	while true:
		var piece := Piece.new()
		piece.seq = _next
		_next += 1
		var more := at + PART < bytes.size()
		piece.bytes = _item(bytes.slice(at, at + PART), mode, channel, piece.seq, more)
		_firm.append(piece)
		at += PART
		if not more:
			return


## Manda lo que toque. `delta` va limitado: un parón propio no es silencio del otro.
func tick(delta: float) -> void:
	delta = minf(delta, 0.25)
	age += delta
	silence += delta
	_since += delta
	if is_open and silence > LOST:
		is_dead = true
	if is_dead or _since < PAUSE:
		return
	var due: Array[PackedByteArray] = []
	due.assign(_loose)
	_loose.clear()
	for i in mini(_firm.size(), WINDOW):
		if age - _firm[i].sent > RESEND:
			_firm[i].sent = age
			due.append(_firm[i].bytes)
	if due.is_empty() and not _owes_ack and _since < IDLE:
		return
	_since = 0.0
	_owes_ack = false
	var frame := _head(DATA)
	for item in due:
		if frame.size() + item.size() > FRAME:
			out.emit(frame)
			frame = _head(DATA)
		frame.append_array(item)
	out.emit(frame)


func bye() -> void:
	if not is_dead:
		is_dead = true
		out.emit(_head(BYE))


## Lo que llega ya descifrado. Se comprueba cada medida: puede venir cortado o repetido.
func take(frame: PackedByteArray, from: int) -> void:
	if is_dead or frame.size() < HEAD:
		return
	var number := frame.decode_u32(1)
	var fresh := number > _heard
	if fresh:
		_heard = number
		silence = 0.0
		via = from
	if frame[0] == BYE:
		is_dead = true
		return
	if frame[0] != DATA:
		return
	is_open = true
	var ack := frame.decode_u32(5)
	while not _firm.is_empty() and _firm[0].seq <= ack:
		_firm.pop_front()
	var at := HEAD
	while at + ITEM <= frame.size():
		var size := frame.decode_u16(at + 6)
		if size > PART or at + ITEM + size > frame.size():
			return
		var item := frame.slice(at, at + ITEM + size)
		at += ITEM + size
		var seq := item.decode_u32(2)
		if seq == 0:
			if fresh:
				inbox.append([item.slice(ITEM), item[0] & 3, item[1]])
			continue
		_owes_ack = true
		if seq >= _want and seq < _want + WINDOW * 2:
			_early[seq] = item
	while _early.has(_want):
		var item := _early[_want]
		_early.erase(_want)
		_want += 1
		_half.append_array(item.slice(ITEM))
		if _half.size() > MAX_WHOLE:
			is_dead = true
			return
		if item[0] & 4 == 0:
			inbox.append([_half, item[0] & 3, item[1]])
			_half = PackedByteArray()


func _head(kind: int) -> PackedByteArray:
	_frame += 1
	var head := PackedByteArray([kind])
	head.resize(HEAD)
	head.encode_u32(1, _frame)
	head.encode_u32(5, _want - 1)
	return head


static func _item(bytes: PackedByteArray, mode: int, channel: int, seq: int, more: bool) -> PackedByteArray:
	var item := PackedByteArray([(mode & 3) | (4 if more else 0), channel & 255])
	item.resize(ITEM)
	item.encode_u32(2, seq)
	item.encode_u16(6, bytes.size())
	item.append_array(bytes)
	return item
