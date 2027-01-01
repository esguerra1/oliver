class_name Gait
extends RefCounted
## Ritmo de los pasos: las patas van tan deprisa como el cuerpo avanza de verdad, y así no patinan. Mide lo que se mueve el dibujo
## y no la velocidad, que a los invitados de una partida no les llega.

const SMOOTH: float = 10.0
## Más rápido que esto no es andar: es un teletransporte o un empujón.
const LEAP: float = 400.0
## Quien anda sin moverse del sitio (la vista previa de un menú) lleva su ritmo normal.
const STILL: float = 6.0
const SLOWEST: float = 0.5
const FASTEST: float = 1.6

var _last: Vector2 = Vector2.INF
var _speed: float = 0.0


func track(at: Vector2, delta: float) -> void:
	if delta <= 0.0:
		return
	if _last != Vector2.INF:
		var now := at.distance_to(_last) / delta
		if now < LEAP:
			_speed = lerpf(_speed, now, 1.0 - exp(-SMOOTH * delta))
	_last = at


## Cuánto acelerar el clip de andar de alguien que a `cruise` píxeles por segundo lo lleva a su ritmo.
func pace(cruise: float) -> float:
	return clampf(_speed / cruise, SLOWEST, FASTEST) if cruise > 0.0 and _speed > STILL else 1.0
