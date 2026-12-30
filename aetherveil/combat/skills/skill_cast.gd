class_name SkillCast
extends RefCounted
## Lo que cambia de un lanzamiento a otro.

var slot: WeaponData.Slot = WeaponData.Slot.BASIC
var weapon: WeaponData
## Paso del combo, desde 0.
var step: int = 0
## Es el último golpe de la cadena básica.
var finisher: bool = false
## Tras una esquiva perfecta: crítico asegurado.
var focused: bool = false
## Ya dio su carga extra (AreaSkill.ultimate_gain): una por lanzamiento, aunque golpee varias veces.
var rewarded: bool = false
var tint: Color = Color.WHITE


func color() -> Color:
	return tint
