class_name SlashArc
extends Node2D
## Tajo en media luna: la punta recorre el arco en un suspiro y la cola la persigue y se afina.
## Sigue al personaje que golpea. Si alcanza algo, freeze() lo detiene (hitstop).

const POINTS: int = 20

var radius: float = 50.0
var thickness: float = 15.0
## Apertura en radianes y sentido (+1 horario, -1 antihorario).
var arc: float = 2.6
var side: float = 1.0
var color: Color = Color("#7ff0e0")
var core: Color = Color.WHITE
## Un remate vertical: la media luna cae de arriba abajo delante del personaje.
var overhead: bool = false
var sweep_time: float = 0.10
var fade_time: float = 0.15
var follow: Node2D
var height: float = 14.0

var _time: float = 0.0
var _hold: float = 0.0


func freeze(seconds: float) -> void:
	_hold = maxf(_hold, seconds)


func _process(delta: float) -> void:
	if is_instance_valid(follow):
		global_position = follow.global_position - Vector2(0.0, height)
	if _hold > 0.0:
		_hold -= delta
		return
	_time += delta
	if _time >= sweep_time + fade_time:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var head := 1.0 - pow(1.0 - clampf(_time / sweep_time, 0.0, 1.0), 2.0)
	var fade := clampf((_time - sweep_time * 0.6) / (fade_time + sweep_time * 0.4), 0.0, 1.0)
	var tail := fade * fade * 0.9
	if head - tail < 0.02:
		return
	var wide := thickness * (1.0 - fade * 0.65)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45 if overhead else 1.0))
	_crescent(tail, head, radius + 2.0, wide + 4.0, Color(color.darkened(0.45), 0.55 * (1.0 - fade)))
	_crescent(tail, head, radius, wide, Color(color, 1.0 - fade * 0.4))
	_crescent(lerpf(tail, head, 0.25), head, radius - 1.0, wide * 0.42, Color(core, 1.0 - fade * 0.8))


func _crescent(from: float, to: float, outer: float, wide: float, tint: Color) -> void:
	var edge := PackedVector2Array()
	var back := PackedVector2Array()
	for i in POINTS + 1:
		var t := float(i) / POINTS
		var angle := (lerpf(from, to, t) - 0.5) * arc * side
		# Fina en la cola y en la punta, gruesa tras la cabeza.
		var w := wide * sin(PI * pow(t, 1.6)) + 0.6
		edge.append(Vector2.from_angle(angle) * outer)
		back.append(Vector2.from_angle(angle) * (outer - w))
	for i in POINTS:
		draw_colored_polygon(PackedVector2Array([edge[i], edge[i + 1], back[i + 1], back[i]]), tint)
