class_name RaceData
extends Resource
## Estadísticas base y rasgos de una raza. Añadir una raza es crear otro .tres y registrarlo en RaceDB.

@export var id: StringName
@export var display_name: String
@export_multiline var passive_description: String

@export var role: String
@export var finisher_description: String
## Color de sus habilidades.
@export var color: Color = Color.WHITE
## Arma de linaje (id de ItemDB.WEAPONS): solo la empuña esta raza.
@export var weapon: StringName
## Segunda arma de un personaje nuevo (id de ItemDB.ITEMS).
@export var second_weapon: StringName

@export_group("Estadísticas")
@export var max_health: float = 100.0
@export_range(0.5, 2.0, 0.01) var speed_multiplier: float = 1.0
@export_range(0.0, 2.0, 0.01) var physical_damage_taken: float = 1.0
@export_range(0.0, 2.0, 0.01) var elemental_damage_taken: float = 1.0
## Velocidad en charcos y agua poco profunda.
@export_range(0.5, 1.5, 0.05) var water_speed: float = 0.9
## Probabilidad de crítico extra al golpear por la espalda (ver Damage).
@export_range(0.0, 1.0, 0.01) var backstab_crit_bonus: float = 0.0

@export_group("Rasgos")
## Habilidad activa de raza (tecla C).
@export var active_skill: SkillData
@export var skill_2: SkillData
@export var ultimate: SkillData
## Tercer golpe del combo: terreno que deja y si es siempre crítico.
@export var finisher_zone: StringName
@export var finisher_crit: bool = false

@export_group("Visual")
## Hoja del cuerpo, con la cuadrícula de CharacterVisual.
@export_file("*.png") var sheet_path: String
## Se carga al usarla y se libera sola: tenerlas todas a la vez ocupa 100 MB de vídeo.
var sheet: Texture2D:
	get:
		return load(sheet_path)


func damage_multiplier(type: HitInfo.DamageType) -> float:
	return physical_damage_taken if type == HitInfo.DamageType.PHYSICAL else elemental_damage_taken
