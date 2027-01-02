class_name ElementalZone
extends Node2D
## Terreno elemental: agua (Gálido), fuego (Cinderforged), esporas (Micélido) o carga eléctrica (Guanteletes).
## Existe en todos los peers; efectos y reacciones los decide el servidor.
##   agua + fuego = Nube de Vapor (ciega 3 s)      esporas + fuego = Explosión en Cadena (daño en área)

const GROUP: StringName = &"elemental_zones"
const TICK: float = 0.5
const REACTIONS: Dictionary[StringName, Array] = { &"steam": [&"water", &"fire"], &"chain": [&"spore", &"fire"] }

var element: StringName
var radius: float = 50.0
var left: float = 5.0
var source_peer: int = 0
## Charco pequeño de un remate: no provoca reacciones.
var quiet: bool = false

var _time: float = 0.0
var _tick: float = 0.0


static func create(context: Node, p_element: StringName, at: Vector2, p_radius: float, seconds: float, peer: int, p_quiet: bool = false) -> ElementalZone:
	var zone := ElementalZone.new()
	zone.element = p_element
	zone.position = at
	zone.radius = p_radius
	zone.left = seconds * WeatherManager.duration_multiplier(p_element)
	zone.source_peer = peer
	zone.quiet = p_quiet
	zone.modulate.a = Fx.presence(context, peer)
	var layer := Fx.under(context)
	layer.add_child(zone)
	layer.move_child(zone, 0)
	return zone


func _ready() -> void:
	add_to_group(GROUP)
	var style: StringName = { &"water": &"frost", &"fire": &"fire", &"spore": &"spore", &"electric": &"volt" }.get(element, &"")
	if not quiet:
		Fx.as_caster(source_peer, func() -> void: Fx.impact(self, style, global_position, radius))
	if multiplayer.is_server() and not quiet:
		_check_reactions.call_deferred()


func _check_reactions() -> void:
	for node in get_tree().get_nodes_in_group(GROUP):
		var other := node as ElementalZone
		if other == self or other.quiet or other.left <= 0.0 or left <= 0.0 or other.global_position.distance_to(global_position) > radius + other.radius:
			continue
		for reaction: StringName in REACTIONS:
			var pair: Array = REACTIONS[reaction]
			if element in pair and other.element in pair and element != other.element:
				var relay := AttackRelay.of(self)
				if relay != null:
					relay.react(reaction, (global_position + other.global_position) * 0.5, source_peer)
				return


## La consume una reacción.
func consume() -> void:
	left = minf(left, 0.25)


func _physics_process(delta: float) -> void:
	_time += delta
	left -= delta
	if left <= 0.0:
		queue_free()
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = TICK
		Fx.debris(self, global_position + Vector2.from_angle(randf() * TAU) * randf() * radius, { &"water": &"frost", &"fire": &"ember", &"spore": &"spore", &"electric": &"spark" }[element], 3, Vector2.ZERO, 0.6, 2.0)
		if multiplayer.is_server():
			_apply()
	queue_redraw()


func _apply() -> void:
	if element == &"spore":
		for node in get_tree().get_nodes_in_group(&"players"):
			var player := node as PlayerController
			if player.global_position.distance_to(global_position) <= radius and player.health < player.max_health():
				player.heal(4.0)
		return
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Node2D
		if enemy.global_position.distance_to(global_position) > radius:
			continue
		if element == &"water" and enemy.has_method(&"slow"):
			enemy.call(&"slow", 0.55, 0.8)
		elif element in [&"fire", &"electric"]:
			var hit := HitInfo.new()
			hit.damage = 5.0
			hit.stun = 0.15 if element == &"electric" else 0.0
			hit.type = HitInfo.DamageType.ELEMENTAL
			hit.element = element
			hit.origin = global_position
			hit.source_peer = source_peer
			enemy.call(&"receive_hit", hit)


func _draw() -> void:
	var color: Color = Fx.ELEMENT_COLORS[element]
	var open := minf(1.0, _time * 5.0) * minf(1.0, left * 3.0)
	draw_circle(Vector2.ZERO, radius * open, Color(color, 0.14))
	# Tramado que ondula: parece líquido, brasa o polvo según el color.
	for y in range(-int(radius), int(radius), 6):
		for x in range(-int(radius), int(radius), 6):
			var at := Vector2(x + (3 if (y / 6) % 2 == 0 else 0), y)
			if at.length() < radius * open and sin(at.x * 0.13 + _time * 2.0) + sin(at.y * 0.17 - _time * 1.5) > 0.55:
				draw_rect(Rect2(at, Vector2(2, 2)), Color(color, 0.55))
	for i in 40:
		if i % 4 != 0:
			var edge := Vector2.from_angle(TAU * i / 40.0 + _time * 0.3) * radius * open
			draw_rect(Rect2(edge.floor(), Vector2(2, 2)), Color(color.lightened(0.3), 0.85))
