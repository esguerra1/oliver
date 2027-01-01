class_name ThrustFx
extends SlashArc
## Estocada: una aguja de luz sale disparada, se queda en el hueso y se parte en hilos. `radius` es hasta dónde llega.


func _init() -> void:
	sweep_time = 0.05
	fade_time = 0.12


func _draw() -> void:
	var step := stepped((_time - sweep_time) / fade_time)
	var tip := radius * minf(1.0, 0.45 + 0.55 * _time / sweep_time)
	var tail := lerpf(8.0, radius * 0.75, step)
	var wide := 6.0 * (1.0 - step * 0.8)
	if step < 0.5:
		_needle(tail - 2.0, tip + 2.0, wide + 2.0, 0.0, color.darkened(0.45))
		_needle(tail, tip, wide, 0.0, color)
		_needle(lerpf(tail, tip, 0.3), tip - 1.0, wide * 0.45, 0.0, color.lightened(0.75))
	else:
		_needle(tail, tip, wide, 0.0, color)
	# Dos hilos a los lados marcan la velocidad.
	for side: float in [-1.0, 1.0]:
		_needle(lerpf(tail, tip, 0.1), lerpf(tail, tip, 0.65 + step * 0.3), 1.2, side * (6.0 + step * 3.0), color.lightened(0.3))


func _needle(from: float, to: float, wide: float, aside: float, tint: Color) -> void:
	if to - from < 2.0:
		return
	var belly := lerpf(from, to, 0.7)
	draw_colored_polygon(PackedVector2Array([Vector2(from, aside), Vector2(belly, aside - wide), Vector2(to, aside), Vector2(belly, aside + wide)]), tint)
