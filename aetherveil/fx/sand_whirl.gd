class_name SandWhirl
extends Node2D
## Remolino de arena que tira de los jugadores hacia el centro. GameMap.undertow() suma su fuerza a la de las arenas movedizas.

const GROUP: StringName = &"sand_whirls"
const FORCE: float = 74.0

var reach: float = 200.0
var left: float = 2.5
var _age: float = 0.0


static func spawn(context: Node, at: Vector2, p_reach: float, seconds: float) -> void:
	var node := SandWhirl.new()
	node.position = at
	node.reach = p_reach
	node.left = seconds
	Fx.under(context).add_child(node)


func _ready() -> void:
	add_to_group(GROUP)


func pull(at: Vector2) -> Vector2:
	var gap := global_position - at
	if gap.length() > reach or gap.length() < 10.0:
		return Vector2.ZERO
	# Hacia dentro y un poco de lado: gira como un desagüe.
	return (gap.normalized() + gap.orthogonal().normalized() * 0.35) * FORCE


func _process(delta: float) -> void:
	_age += delta
	left -= delta
	if left <= 0.0:
		queue_free()
	if Engine.get_process_frames() % 5 == 0:
		var from := Vector2.from_angle(randf() * TAU) * reach * randf_range(0.5, 1.0)
		Fx.debris(self, global_position + from, &"sand", 3, -from.normalized(), 1.6, 3.0)
	queue_redraw()


func _draw() -> void:
	var fade := minf(1.0, minf(_age * 3.0, left * 3.0))
	for arm in 5:
		var points := PackedVector2Array()
		for i in 22:
			var t := i / 21.0
			points.append((Vector2.from_angle(TAU * arm / 5.0 + t * 3.4 + _age * 3.0) * lerpf(reach, 12.0, t) * Vector2(1, 0.72)).round())
		draw_polyline(points, Color(Color("#ffe1a0"), 0.5 * fade), 2.0)
