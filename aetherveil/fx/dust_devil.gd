class_name DustDevil
extends Node2D
## Remolino que cruza el mapa: arrastra a jugadores y enemigos cercanos y, en el centro, los lanza por los aires.
## Cada peer mueve el suyo igual (posición y velocidad llegan una vez); cada cual responde de sus propios cuerpos.

const REACH: float = 74.0
const CORE: float = 17.0
const DAMAGE: float = 9.0

var speed: Vector2
var left: float = 6.0

var _age: float = 0.0
var _hit_left: Dictionary[int, float] = {}


func _ready() -> void:
	add_to_group(SandWhirl.GROUP)
	z_index = 3


## Lo suma GameMap.undertow() a los jugadores.
func pull(at: Vector2) -> Vector2:
	var gap := global_position - at
	if gap.length() > REACH or gap.length() < 6.0:
		return Vector2.ZERO
	return (gap.normalized() + gap.orthogonal().normalized() * 0.6) * 52.0 * (1.0 - gap.length() / REACH * 0.5)


func _physics_process(delta: float) -> void:
	_age += delta
	left -= delta
	position += (speed + Vector2(0, sin(_age * 1.7) * 26.0)) * delta
	if left <= 0.0:
		queue_free()
		return
	for id in _hit_left:
		_hit_left[id] -= delta
	for group: StringName in [&"players", &"enemies"]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as CharacterBody2D
			if body == null or not body.is_multiplayer_authority():
				continue
			var gap := global_position - body.global_position
			if body is Enemy and gap.length() < REACH and (body as Enemy).data.tier < 3:
				(body as Enemy).shove(gap.normalized() * 260.0 * delta * (body as Enemy).data.mass)
			if gap.length() > CORE or _hit_left.get(body.get_instance_id(), 0.0) > 0.0:
				continue
			_hit_left[body.get_instance_id()] = 1.0
			var hit := HitInfo.new()
			hit.damage = DAMAGE
			hit.type = HitInfo.DamageType.ELEMENTAL
			hit.element = &"earth"
			hit.origin = global_position
			hit.knockback = 260.0
			body.call(&"receive_hit", hit)


func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 6 == 0:
		Fx.debris(self, global_position + Vector2(randf_range(-10, 10), 0), &"sand", 3, Vector2.ZERO, 1.3, randf_range(2.0, 50.0))
	queue_redraw()


## Embudo de anillos rotos que giran a distinta velocidad.
func _draw() -> void:
	var fade := minf(1.0, minf(_age * 2.0, left * 2.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.22 * fade))
	draw_set_transform(Vector2.ZERO)
	for i in 15:
		var t := i / 14.0
		var middle := Vector2(sin(_age * 3.0 + t * 4.0) * 7.0 * t, -t * 76.0)
		var reach := lerpf(5.0, 25.0, t)
		var from := _age * (13.0 - 6.0 * t) + i * 1.9
		var tone: Color = [Color("#fbe6b0"), Color("#ecc57e"), Color("#cf9d57")][i % 3]
		for half in 2:
			var points := PackedVector2Array()
			for k in 8:
				var angle := from + half * PI + k * 0.32
				points.append((middle + Vector2(cos(angle) * reach, sin(angle) * reach * 0.36)).round())
			draw_polyline(points, Color(tone, (0.75 - 0.35 * t) * fade), 3.0 - t)
