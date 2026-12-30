class_name AttackRelay
extends Node2D
## Altavoz del servidor: reparte a todos los peers los ataques de enemigos, las reacciones elementales y los efectos sueltos.

const GROUP: StringName = &"attack_relay"
## Dos Ultimates en este radio y en este tiempo se funden en una Ruptura Combinada.
const RUPTURE_RADIUS: float = 170.0
const RUPTURE_WINDOW: float = 2.0
const REACTION_NAMES: Dictionary[StringName, String] = {
	&"steam": "NUBE DE VAPOR", &"chain": "EXPLOSIÓN EN CADENA", &"rupture": "¡RUPTURA COMBINADA!",
}

signal reacted(kind: StringName)

var _next_tag: int = 1
var _last_ultimate: Dictionary = {}


static func of(context: Node) -> AttackRelay:
	return context.get_tree().get_first_node_in_group(GROUP) as AttackRelay


func _ready() -> void:
	add_to_group(GROUP)


## Solo servidor. Devuelve una etiqueta con la que cortar el ataque antes del impacto.
func fire(params: TelegraphParams) -> int:
	params.tag = _next_tag
	_next_tag += 1
	_spawn_telegraph.rpc(params.to_dict())
	return params.tag


func cancel(tag: int) -> void:
	if tag > 0:
		_cancel.rpc(tag)


## Solo servidor: anuncia un proyectil que cae en `to` al acabar el aviso.
func bolt(from: Vector2, to: Vector2, duration: float, color: Color, arch: float, material_id: StringName) -> void:
	_bolt.rpc(from, to, duration, color, arch, material_id)


func react(kind: StringName, at: Vector2, peer: int) -> void:
	_react.rpc(kind, at, peer, WeatherManager.reaction_multiplier(kind))


## Solo servidor: el jugador avisa de cada Ultimate.
func register_ultimate(peer: int, at: Vector2) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if not _last_ultimate.is_empty() and _last_ultimate.peer != peer and now - float(_last_ultimate.time) < RUPTURE_WINDOW \
			and at.distance_to(_last_ultimate.at) < RUPTURE_RADIUS:
		var middle: Vector2 = (at + _last_ultimate.at) * 0.5
		_last_ultimate = {}
		get_tree().create_timer(0.75).timeout.connect(func() -> void: react(&"rupture", middle, peer))
		return
	_last_ultimate = { "peer": peer, "at": at, "time": now }


@rpc("authority", "call_local", "reliable")
func _spawn_telegraph(data: Dictionary) -> void:
	var params := TelegraphParams.from_dict(data)
	TelegraphedAttack.spawn(self, params)
	var boss := get_tree().get_first_node_in_group(&"boss")
	if boss != null and params.source_enemy == String(boss.name):
		get_tree().call_group(&"pets", &"warn", params.windup)


@rpc("authority", "call_local", "reliable")
func _cancel(tag: int) -> void:
	for node in Fx.under(self).get_children():
		if node is TelegraphedAttack and (node as TelegraphedAttack).params.tag == tag:
			(node as TelegraphedAttack).cancel()


@rpc("authority", "call_local", "unreliable")
func _bolt(from: Vector2, to: Vector2, duration: float, color: Color, arch: float, material_id: StringName) -> void:
	Fx.bolt(self, from, to, duration, color, 3.0, arch, material_id)


@rpc("authority", "call_local", "reliable")
func _react(kind: StringName, at: Vector2, peer: int, power: float) -> void:
	var params := TelegraphParams.new()
	params.shape = TelegraphParams.Shape.CIRCLE
	params.target_mask = PhysicsLayers.ENEMIES
	params.damage_type = HitInfo.DamageType.ELEMENTAL
	params.position = at
	params.windup = 0.12
	params.source_peer = peer
	params.fx = kind
	params.show_area = false
	match kind:
		&"steam":
			params.radius = 90.0
			params.damage = 18.0 * power
			params.element = &"water"
		&"chain":
			params.radius = 120.0
			params.damage = 85.0 * power
			params.element = &"fire"
			params.stun = 0.5
		&"rupture":
			params.radius = 170.0
			params.damage = 200.0 * power
			params.element = &"prismatic"
			params.stun = 1.5
			params.interrupts = true
	for node in get_tree().get_nodes_in_group(ElementalZone.GROUP):
		var zone := node as ElementalZone
		if kind != &"rupture" and zone.global_position.distance_to(at) < 160.0 and zone.element in ElementalZone.REACTIONS[kind]:
			zone.consume()
	var attack := TelegraphedAttack.spawn(self, params)
	if kind == &"steam" and multiplayer.is_server():
		attack.impacted.connect(func(targets: Array[Node2D]) -> void:
			for target in targets:
				if target.has_method(&"blind"):
					target.call(&"blind", 3.0))
	FloatingText.spawn(self, at - Vector2(0, 46), REACTION_NAMES[kind], FloatingText.Style.REACTION, Color("#7ff0ff") if kind != &"chain" else Color("#d884ff"))
	reacted.emit(kind)
