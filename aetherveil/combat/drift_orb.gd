class_name DriftOrb
extends Node2D
## Orbe lento de un jefe: flota en línea recta o en espiral y hiere al tocar. Cada pantalla crea los suyos y todos se mueven
## igual, así que no se sincroniza nada; cada jugador decide en la suya si le ha dado, como con los avisos del suelo.

const GROUP: StringName = &"drift_orbs"
const HEIGHT: float = 13.0
const TOUCH: float = 7.0
const FADE: float = 0.3
## Material que suelta, si es picudo y cómo suena al salir.
const LOOKS: Dictionary[StringName, Array] = {
	&"spore": [&"spore", false, &"fx_spore"], &"ember": [&"ember", false, &"fx_fire"], &"sand": [&"sand", true, &"fx_sand"],
	&"sun": [&"gold", true, &"fx_prism_line"], &"name": [&"ether", false, &"fx_splash"], &"thread": [&"spark", true, &"fx_prism_line"],
	&"water": [&"water", false, &"fx_splash"], &"quartz": [&"quartz", true, &"fx_prism_line"],
}

var velocity: Vector2
## Radianes por segundo que va torciendo.
var turn: float = 0.0
var life: float = 4.0
var radius: float = 7.0
var look: StringName = &"spore"
var color: Color = Color("#ff6fae")
var params: TelegraphParams

var _age: float = 0.0
var _trail: float = 0.0


## `orb`: { at, velocity, turn, life, radius, look, color } y `blow` los de TelegraphParams.
static func spawn(context: Node, orb: Dictionary, blow: Dictionary) -> DriftOrb:
	var layer := Fx.over(context)
	if layer == null or not LOOKS.has(orb.look):
		return null
	var node := DriftOrb.new()
	node.position = orb.at
	node.velocity = orb.velocity
	node.turn = orb.get("turn", 0.0)
	node.life = orb.get("life", 4.0)
	node.radius = orb.get("radius", 7.0)
	node.look = orb.look
	node.color = orb.color
	node.params = TelegraphParams.from_dict(blow)
	node.add_to_group(GROUP)
	layer.add_child(node)
	return node


## El jefe cayó o se rompió su postura: se deshacen.
static func clear(context: Node) -> void:
	for orb: DriftOrb in context.get_tree().get_nodes_in_group(GROUP):
		orb.pop()


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	velocity = velocity.rotated(turn * delta)
	position += velocity * delta
	_trail -= delta
	if _trail <= 0.0:
		_trail = 0.16
		Fx.debris(self, position, LOOKS[look][0], 1, -velocity.normalized(), 0.35, HEIGHT)
	queue_redraw()
	if _age < 0.12 or _age > life - FADE:
		return
	var player := PlayerController.local(self)
	if player != null and player.life_state == PlayerController.LifeState.ALIVE and player.global_position.distance_to(position) < radius + TOUCH:
		var dodging := player.is_invulnerable()
		params.position = position - velocity.normalized() * 8.0
		player.receive_hit(params.to_hit())
		# Esquivándolo se atraviesa.
		if not dodging:
			pop()


func pop() -> void:
	Fx.debris(self, position, LOOKS[look][0], 8, Vector2.ZERO, 1.0, HEIGHT)
	Fx.light(self, position - Vector2(0, HEIGHT), color, 0.7, 0.16)
	queue_free()


func _draw() -> void:
	var shown := clampf(minf(_age * 6.0, (life - _age) / FADE), 0.0, 1.0)
	var at := Vector2(0, -HEIGHT + roundf(sin(_age * 5.0) * 1.5))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, radius + 1.0, Color(color, 0.35 * shown))
	draw_arc(Vector2.ZERO, radius + 2.0, 0, TAU, 18, Color(color, 0.8 * shown), 1.0)
	draw_set_transform(Vector2.ZERO)
	var pulse := 1.0 + 0.12 * sin(_age * 11.0)
	draw_circle(at, (radius + 3.0) * pulse, Color(color, 0.22 * shown))
	if LOOKS[look][1]:
		for layer: Array in [[radius + 1.5, Color("#17101f")], [radius, color], [radius * 0.5, Color.WHITE.lerp(color, 0.2)]]:
			_star(at, layer[0], Color(layer[1], shown))
	else:
		draw_circle(at, radius + 1.0, Color(Color("#17101f"), shown))
		draw_circle(at, radius, Color(color, shown))
		draw_circle(at + Vector2(-1, -1), radius * 0.62, Color(color.lightened(0.45), shown))
		draw_rect(Rect2((at + Vector2(-radius * 0.4, -radius * 0.5)).round(), Vector2(2, 2)), Color(1, 1, 1, shown))


func _star(at: Vector2, reach: float, tone: Color) -> void:
	var points: PackedVector2Array = []
	for i in 8:
		points.append(at + Vector2.from_angle(TAU * i / 8.0 + _age * 2.4) * reach * (1.0 if i % 2 == 0 else 0.62))
	draw_colored_polygon(points, tone)
