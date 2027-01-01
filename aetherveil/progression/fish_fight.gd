class_name FishFight
extends RefCounted
## El tira y afloja con un pez: huye hacia un lado y hay que tirar al contrario. Solo reglas; FishingGame lee la mano y dibuja.

enum State { ON, WON, LOST }

var state: State = State.ON
## Hacia dónde hay que tirar: -1 izquierda, 1 derecha.
var side: float = 1.0
## Cuánto lo tienes, de 0 (se escapa) a 1 (es tuyo).
var grip: float = FishDB.GRIP
## Acaba de cambiar de lado: lo que queda de margen para reaccionar sin perder.
var grace: float = FishDB.REACT

var _rules: Dictionary
var _turn_left: float = 0.0


static func begin(rarity: int, perfect: bool) -> FishFight:
	var fight := FishFight.new()
	fight._rules = FishDB.FIGHT.get(rarity, FishDB.FIGHT[0])
	fight.grip = FishDB.GRIP + (FishDB.GRIP_PERFECT if perfect else 0.0)
	fight.side = 1.0 if randf() < 0.5 else -1.0
	fight._turn_left = fight._pace()
	return fight


func _pace() -> float:
	var turn: Vector2 = _rules.turn
	return randf_range(turn.x, turn.y)


## `pull`: hacia dónde tira la mano (-1, 0 o 1). Devuelve true si el pez acaba de cambiar de lado.
func tick(delta: float, pull: float) -> bool:
	if state != State.ON:
		return false
	grace = maxf(0.0, grace - delta)
	if pull == side:
		grip += float(_rules.gain) * delta
	elif grace <= 0.0:
		grip -= (FishDB.SLACK if pull == 0.0 else FishDB.WRONG) * delta
	if grip >= 1.0:
		state = State.WON
	elif grip <= 0.0:
		state = State.LOST
	_turn_left -= delta
	if state == State.ON and _turn_left <= 0.0:
		_turn_left = _pace()
		side = -side
		grace = FishDB.REACT
		return true
	return false
