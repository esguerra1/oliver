class_name SkillCast
extends RefCounted
## Lo que cambia de un lanzamiento a otro.

var slot: WeaponData.Slot = WeaponData.Slot.BASIC
var weapon: WeaponData
## Paso del combo (0, 1, 2).
var step: int = 0
## Tras una esquiva perfecta: crítico asegurado.
var focused: bool = false
var tint: Color = Color.WHITE


func color() -> Color:
	return tint
