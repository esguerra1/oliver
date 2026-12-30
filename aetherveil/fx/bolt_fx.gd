class_name BoltFx
extends Node2D
## Proyectil visual: vuela del lanzador al punto de impacto en el tiempo exacto del aviso, con estela y altura.

var from: Vector2
var to: Vector2
var duration: float = 0.2
var color: Color = Color.WHITE
var size: float = 3.0
## Altura del arco (esporas lanzadas en parábola); 0 = recto.
var arch: float = 0.0
var material_id: StringName = &"ether"

var _time: float = 0.0
var _trail: PackedVector2Array = []


func _process(delta: float) -> void:
	_time += delta
	var t := clampf(_time / maxf(duration, 0.01), 0.0, 1.0)
	var at := from.lerp(to, t) - Vector2(0.0, 16.0 * (1.0 - t) + sin(t * PI) * arch)
	_trail.append(at)
	if _trail.size() > 9:
		_trail.remove_at(0)
	var field := DebrisField.of(self)
	if field != null and randf() < 0.5:
		field.burst(at, material_id, 1, Vector2.ZERO, 0.25, 0.0)
	if t >= 1.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	for i in _trail.size():
		var step := float(i + 1) / _trail.size()
		var s := maxf(1.0, size * step * 2.0)
		draw_rect(Rect2((_trail[i] - Vector2.ONE * s * 0.5).floor(), Vector2(s, s)), Color(color, step * 0.6))
	if not _trail.is_empty():
		var head := _trail[-1].floor()
		draw_circle(head, size + 1.0, color)
		draw_circle(head, size * 0.6, Color.WHITE)
	if arch > 0.0:
		var t := clampf(_time / duration, 0.0, 1.0)
		draw_circle(from.lerp(to, t), 3.0, Color(0, 0, 0, 0.25))
