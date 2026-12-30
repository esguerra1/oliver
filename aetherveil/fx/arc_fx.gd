class_name ArcFx
extends Node2D
## Descarga eléctrica entre dos puntos: una línea quebrada que cambia de forma varias veces por segundo y se apaga.

const STEP: float = 9.0

var from: Vector2
var to: Vector2
var color: Color = Color("#bff6ff")
var duration: float = 0.22
var width: float = 2.0
## Desvío máximo de cada quiebro, en píxeles.
var jitter: float = 7.0

var _time: float = 0.0
var _shake: float = 0.0
var _points: PackedVector2Array


static func strike(context: Node, p_from: Vector2, p_to: Vector2, p_color: Color, seconds: float = 0.22, p_width: float = 2.0) -> void:
	var layer := Fx.over(context)
	if layer == null:
		return
	var arc := ArcFx.new()
	arc.from = p_from
	arc.to = p_to
	arc.color = p_color
	arc.duration = seconds
	arc.width = p_width
	layer.add_child(arc)


func _process(delta: float) -> void:
	_time += delta
	_shake -= delta
	if _time >= duration:
		queue_free()
		return
	if _shake <= 0.0:
		_shake = 0.05
		_bend()
	queue_redraw()


func _bend() -> void:
	_points.clear()
	var steps := clampi(int(from.distance_to(to) / STEP), 2, 24)
	var side := from.direction_to(to).orthogonal()
	for i in steps + 1:
		var u := float(i) / steps
		_points.append(from.lerp(to, u) + side * randf_range(-jitter, jitter) * sin(u * PI))


func _draw() -> void:
	if _points.size() < 2:
		return
	var alpha := 1.0 - _time / duration
	draw_polyline(_points, Color(color, alpha * 0.35), width * 3.0)
	draw_polyline(_points, Color(color.lightened(0.6), alpha), width)
