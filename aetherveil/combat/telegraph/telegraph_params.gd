class_name TelegraphParams
extends Resource
## Describe un ataque telegrafiado. Se edita en el inspector y viaja por RPC con to_dict() / from_dict().

enum Shape { CIRCLE, LINE, CONE }

@export var shape: Shape = Shape.CIRCLE
@export_range(0.0, 10.0, 0.05, "suffix:s") var windup: float = 1.0
## CIRCLE: radio. CONE: alcance.
@export var radius: float = 48.0
## CIRCLE: radio del hueco central, que no hiere. Con él, la zona es un anillo.
@export var inner: float = 0.0
## LINE: largo y ancho.
@export var length: float = 160.0
@export var width: float = 24.0
## CONE: apertura total.
@export_range(5.0, 360.0, 1.0, "suffix:°") var angle_degrees: float = 70.0

@export_group("Golpe")
@export_flags_2d_physics var target_mask: int = PhysicsLayers.PLAYERS
@export var damage: float = 20.0
@export var damage_type: HitInfo.DamageType = HitInfo.DamageType.PHYSICAL
@export var element: StringName = &""
@export var knockback: float = 0.0
@export_range(0.0, 5.0, 0.05, "suffix:s") var stun: float = 0.0
@export var interrupts: bool = false
## Proyectil pequeño: el Gálido puede esquivarlo corriendo.
@export var small: bool = false

@export_group("Visual")
@export var color: Color = Color(1.0, 0.16, 0.2)
## Estilo del impacto (ver Fx.impact). Vacío = sin efecto propio.
@export var fx: StringName = &""
## false: no se pinta la zona en el suelo (ataques básicos, que ya se leen por el tajo).
@export var show_area: bool = true

## Datos de cada lanzamiento, no se editan en el inspector.
var position: Vector2 = Vector2.ZERO
var rotation: float = 0.0
var source_peer: int = 0
## Enemigo que ataca (nombre del nodo) y etiqueta para poder cortarle el ataque.
var source_enemy: String = ""
var tag: int = 0
# Bonificaciones del jugador que golpea.
var crit_chance: float = 0.0
var crit_bonus: float = 0.5
var backstab: float = 0.0
var execute: float = 0.0
var lifesteal: float = 0.0
var echo: float = 0.0

const _NET_FIELDS: Array[StringName] = [
	&"shape", &"windup", &"radius", &"inner", &"length", &"width", &"angle_degrees", &"target_mask", &"damage",
	&"damage_type", &"element", &"knockback", &"stun", &"interrupts", &"color", &"position", &"rotation", &"source_peer",
	&"small", &"fx", &"show_area", &"source_enemy", &"tag", &"crit_chance", &"crit_bonus", &"backstab", &"execute", &"lifesteal", &"echo",
]


func to_dict() -> Dictionary:
	var data := {}
	for field in _NET_FIELDS:
		data[field] = get(field)
	return data


static func from_dict(data: Dictionary) -> TelegraphParams:
	var params := TelegraphParams.new()
	for field in _NET_FIELDS:
		if data.has(field):
			params.set(field, data[field])
	return params


func to_hit() -> HitInfo:
	var hit := HitInfo.new()
	hit.damage = damage
	hit.type = damage_type
	hit.element = element
	hit.origin = position
	hit.knockback = knockback
	hit.stun = stun
	hit.interrupts = interrupts
	hit.source_peer = source_peer
	hit.source_enemy = source_enemy
	hit.small = small
	hit.reaction = fx in [&"steam", &"chain", &"rupture"]
	hit.crit_chance = crit_chance
	hit.crit_bonus = crit_bonus
	hit.backstab = backstab
	hit.execute = execute
	hit.lifesteal = lifesteal
	hit.echo = echo
	hit.direction = Vector2.from_angle(rotation) if shape != Shape.CIRCLE else Vector2.ZERO
	return hit
