class_name BossMove
extends RefCounted
## Un ataque del repertorio de un jefe: a qué distancia sirve, cuánto tarda en poder repetirse y desde qué fase lo usa.

## Lo que hace. Dentro empieza por Boss._begin() con su dibujo (a–e).
var action: Callable
var near: float = 0.0
var far: float = INF
var cooldown: float = 5.0
var phase: int = 1
## Cuánto le gusta: 2 sale el doble que 1.
var weight: float = 1.0
## Segundos que faltan para poder repetirlo.
var left: float = 0.0
## Veces que lo ha hecho: no retrasa un golpe que aún no ha enseñado.
var used: int = 0


static func make(p_action: Callable, options: Dictionary = {}) -> BossMove:
	var move := BossMove.new()
	move.action = p_action
	for key: String in options:
		move.set(key, options[key])
	return move


func fits(distance: float, now: int) -> bool:
	return now >= phase and distance >= near and distance <= far


## Elige uno: que sirva a esa distancia y esté listo; al azar según su peso, sin repetir el último si hay otro.
## lean: costumbre del jugador; > 0 pelea de lejos (gusta más lo que alcanza), < 0 pegado (gusta más lo de cerca).
static func pick(moves: Array[BossMove], distance: float, now: int, last: BossMove, lean: float = 0.0) -> BossMove:
	var fitting := moves.filter(func(move: BossMove) -> bool: return move.fits(distance, now))
	if fitting.is_empty():
		return null
	var ready := fitting.filter(func(move: BossMove) -> bool: return move.left <= 0.0 and move != last)
	if ready.is_empty():
		# Todo enfriándose: el que menos falte.
		fitting.sort_custom(func(one: BossMove, two: BossMove) -> bool: return one.left < two.left)
		return fitting[0] if fitting[0] != last or fitting.size() == 1 else fitting[1]
	var likes := func(move: BossMove) -> float:
		return move.weight * (1.0 + (lean if lean > 0.0 and move.near >= 40.0 else -lean if lean < 0.0 and move.far < 200.0 else 0.0))
	var total := 0.0
	for move: BossMove in ready:
		total += likes.call(move)
	var dice := randf() * total
	for move: BossMove in ready:
		dice -= likes.call(move)
		if dice <= 0.0:
			return move
	return ready[-1]
