class_name StormArc
extends Node2D
## Rayo entre dos puntos: quebrado (tormenta) o recto (luz del Alba Solar). Se apaga enseguida.

const TIME: float = 0.22

var _to: Vector2
var _light: bool = false
var _points: PackedVector2Array
var _left: float = TIME
var _redo: float = 0.0


static func spawn(context: Node, from: Vector2, to: Vector2, light: bool = false) -> void:
	var layer := Fx.over(context)
	if layer == null:
		return
	var arc := StormArc.new()
	arc.position = from
	arc._to = to - from
	arc._light = light
	layer.add_child(arc)
	Fx.debris(context, to, &"spark", 8, from.direction_to(to), 1.1)
	Fx.light(context, to, Color("#fff27a"), 0.8, 0.2)


func _process(delta: float) -> void:
	_left -= delta
	_redo -= delta
	if _left <= 0.0:
		queue_free()
		return
	if _redo <= 0.0:
		_redo = 0.06
		_points = PackedVector2Array([Vector2.ZERO])
		var steps := clampi(int(_to.length() / 14.0), 3, 9)
		for i in range(1, steps):
			_points.append((_to * i / steps + _to.normalized().orthogonal() * (0.0 if _light else randf_range(-8.0, 8.0))).round())
		_points.append(_to)
	queue_redraw()


func _draw() -> void:
	if _points.size() < 2:
		return
	var alpha := _left / TIME
	draw_polyline(_points, Color(1.0, 0.7, 0.25, alpha * 0.5) if _light else Color(0.55, 0.4, 1.0, alpha * 0.6), 5.0)
	draw_polyline(_points, Color(1.0, 0.95, 0.5, alpha), 2.0)
	draw_polyline(_points, Color(1, 1, 1, alpha), 1.0)
