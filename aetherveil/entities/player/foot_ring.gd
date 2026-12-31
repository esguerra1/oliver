class_name FootRing
extends Node2D
## Aro de luz bajo los pies de tu personaje. Va en dos mitades: la de atrás, bajo el cuerpo; la de delante, por encima de
## todo lo del suelo, las esporas y los efectos. Así nunca lo pierdes de vista.

## Por encima de la capa de efectos (z 5).
const OVER: int = 6
const REACH := Vector2(12.0, 5.5)
const POINTS: int = 16

var front: bool = false
var _time: float = 0.0


static func wear(who: Node2D) -> void:
	for side: bool in [false, true]:
		var ring := FootRing.new()
		ring.front = side
		ring.z_index = OVER if side else 0
		who.add_child(ring)
		if not side:
			who.move_child(ring, 0)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var glow := 0.75 + 0.15 * sin(_time * 3.0)
	var points: PackedVector2Array = []
	var from := 0.0 if front else PI
	for i in POINTS + 1:
		points.append(Vector2.from_angle(from + PI * i / POINTS) * REACH)
	if not front:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, REACH.y / REACH.x))
		draw_circle(Vector2.ZERO, REACH.x, Color(0.02, 0.02, 0.08, 0.34))
		draw_circle(Vector2.ZERO, REACH.x, Color(0.55, 0.95, 1.0, 0.13))
		draw_set_transform(Vector2.ZERO)
	draw_polyline(points, Color(0.03, 0.04, 0.12, 0.7 * glow), 3.0)
	draw_polyline(points, Color(0.68, 0.97, 1.0, glow), 1.0)
