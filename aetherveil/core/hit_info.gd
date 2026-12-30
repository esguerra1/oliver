class_name HitInfo
extends RefCounted
## Un golpe. Se crea en cada peer y lo aplica solo quien tiene la autoridad del objetivo.

enum DamageType { PHYSICAL, ELEMENTAL }

var damage: float = 0.0
var type: DamageType = DamageType.PHYSICAL
## Elemento para reacciones y clima: &"fire", &"ice", &"electric", &"prismatic"... Vacío si no tiene.
var element: StringName = &""
var origin: Vector2 = Vector2.ZERO
var knockback: float = 0.0
## Segundos de aturdimiento (micro-stun del Hacha Sísmica).
var stun: float = 0.0
## true si puede cortar el ataque de un jefe (Salto de Cráter).
var interrupts: bool = false
## Peer del jugador que golpea; 0 si golpea el entorno o un enemigo.
var source_peer: int = 0


func knockback_vector(target: Vector2) -> Vector2:
	return origin.direction_to(target) * knockback
