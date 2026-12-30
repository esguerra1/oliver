class_name NetMotion
extends RefCounted
## Movimiento de lo que simula otro equipo: guarda las últimas posiciones y pinta un instante por detrás, entre dos
## conocidas. Así los paquetes que llegan a destiempo no se notan. Si faltan, prolonga un poco el último rumbo.

const KEEP: int = 8
const EXTRAPOLATE: float = 0.1
## Un salto mayor es un teletransporte: no se recorre.
const JUMP: float = 90.0

var _interval: float
var _times: PackedFloat64Array = []
var _spots: PackedVector2Array = []


func _init(interval: float) -> void:
	_interval = interval


func push(at: Vector2) -> void:
	var now := Time.get_ticks_usec() / 1000000.0
	if not _spots.is_empty():
		if _spots[-1].distance_squared_to(at) > JUMP * JUMP:
			_times.clear()
			_spots.clear()
		else:
			# Los envíos son regulares aunque lleguen a ráfagas: la hora se corrige poco a poco.
			var expected := _times[-1] + _interval
			now = now if absf(now - expected) > 0.2 else lerpf(expected, now, 0.2)
			now = maxf(now, _times[-1] + 0.001)
	_times.append(now)
	_spots.append(at)
	if _spots.size() > KEEP:
		_times.remove_at(0)
		_spots.remove_at(0)


func sample() -> Vector2:
	var count := _spots.size()
	if count == 0:
		return Vector2.ZERO
	var when := Time.get_ticks_usec() / 1000000.0 - _interval * 1.6 - 0.02
	for i in range(count - 1, 0, -1):
		if when >= _times[i - 1]:
			var ratio := (when - _times[i - 1]) / (_times[i] - _times[i - 1])
			var limit := 1.0 + EXTRAPOLATE / maxf(_times[i] - _times[i - 1], 0.02)
			return _spots[i - 1].lerp(_spots[i], minf(ratio, limit))
	return _spots[0]
