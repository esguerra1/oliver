class_name TelegraphParams
extends Resource
## Describe un ataque telegrafiado. Se edita en el inspector y viaja por RPC con to_dict() / from_dict().

enum Shape { CIRCLE, LINE, CONE }

@export var shape: Shape = Shape.CIRCLE
@export_range(0.0, 10.0, 0.05, "suffix:s") var windup: float = 1.0
## CIRCLE: radio. CONE: alcance.
@export var radius: float = 48.0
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

@export_group("Visual")
@export var color: Color = Color(1.0, 0.16, 0.2)

## Datos de cada lanzamiento, no se editan en el inspector.
var position: Vector2 = Vector2.ZERO
var rotation: float = 0.0
var source_peer: int = 0

const _NET_FIELDS: Array[StringName] = [
	&"shape", &"windup", &"radius", &"length", &"width", &"angle_degrees", &"target_mask", &"damage",
	&"damage_type", &"element", &"knockback", &"stun", &"interrupts", &"color", &"position", &"rotation", &"source_peer",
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
	return hit
