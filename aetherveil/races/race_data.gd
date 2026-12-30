class_name RaceData
extends Resource
## Estadísticas base y rasgos de una raza. Añadir una raza es crear otro .tres y registrarlo en RaceDB.

@export var id: StringName
@export var display_name: String
@export_multiline var passive_description: String

@export_group("Estadísticas")
@export var max_health: float = 100.0
@export_range(0.5, 2.0, 0.01) var speed_multiplier: float = 1.0
@export_range(0.0, 2.0, 0.01) var physical_damage_taken: float = 1.0
@export_range(0.0, 2.0, 0.01) var elemental_damage_taken: float = 1.0
## Probabilidad de crítico extra al golpear por la espalda (la usa la Fase 2).
@export_range(0.0, 1.0, 0.01) var backstab_crit_bonus: float = 0.0

@export_group("Rasgos")
## Escena con la lógica de la pasiva; se cuelga de Player/RacePassive. Vacía hasta la Fase 2.
@export var passive_scene: PackedScene
## Habilidad activa de raza (tecla C). Vacía hasta la Fase 2.
@export var active_skill: SkillData

@export_group("Visual")
## Hoja del cuerpo, con la cuadrícula de CharacterVisual.
@export var sheet: Texture2D


func damage_multiplier(type: HitInfo.DamageType) -> float:
	return physical_damage_taken if type == HitInfo.DamageType.PHYSICAL else elemental_damage_taken
