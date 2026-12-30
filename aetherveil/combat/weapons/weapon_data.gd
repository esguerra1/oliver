class_name WeaponData
extends Resource
## Un arma: ataque básico y habilidad 1. Con el Foco de una esquiva perfecta, la 1 sale en su versión mayor.
## La activa y la Ultimate son de la raza (RaceData); la habilidad 2 también, salvo que el arma traiga la suya.

enum Slot { BASIC, SKILL_1, SKILL_2, ULTIMATE, RACE }

@export var id: StringName
@export var display_name: String
@export var color: Color = Color.WHITE
## Hoja del arma en la mano, con la cuadrícula de CharacterVisual. Sirve para todas las razas.
@export_file("*.png") var sheet_path: String
## Se carga al usarla y se libera sola: tenerlas todas a la vez ocupa 100 MB de vídeo.
var sheet: Texture2D:
	get:
		return load(sheet_path)
@export var basic_attack: SkillData
@export var skill_1: SkillData
## Versión con Foco de la habilidad 1.
@export var focus_skill: SkillData
## Vacía = la de la raza.
@export var skill_2: SkillData
