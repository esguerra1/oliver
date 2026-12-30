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
## Nombre del enemigo que golpea; vacío si no es un enemigo (espinas).
var source_enemy: String = ""
var small: bool = false
## Golpe de una reacción elemental: su número se pinta distinto.
var reaction: bool = false
## Dirección del golpe si no sale de un centro.
var direction: Vector2 = Vector2.ZERO
var crit_chance: float = 0.0
var crit_bonus: float = 0.5
## Probabilidad de crítico añadida por la espalda.
var backstab: float = 0.0
## Daño extra contra objetivos por debajo del 35% de vida.
var execute: float = 0.0
var lifesteal: float = 0.0
## Probabilidad de repetir el golpe a media potencia (Runa de Eco).
var echo: float = 0.0


func push_direction(target: Vector2) -> Vector2:
	var away := origin.direction_to(target)
	return away if away != Vector2.ZERO else direction


func knockback_vector(target: Vector2) -> Vector2:
	return origin.direction_to(target) * knockback
