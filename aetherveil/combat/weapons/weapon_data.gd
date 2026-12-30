class_name WeaponData
extends Resource
## Un arma: ataque básico, dos habilidades y su Ultimate. La barra de Ultimate es del jugador, no del arma.

## RACE es la activa de raza: no pertenece al arma, pero se lanza y se enfría igual.
enum Slot { BASIC, SKILL_1, SKILL_2, ULTIMATE, RACE }

@export var id: StringName
@export var display_name: String
@export var color: Color = Color.WHITE
## Hoja del arma en la mano, con la cuadrícula de CharacterVisual. Sirve para todas las razas.
@export var sheet: Texture2D
@export var basic_attack: SkillData
@export var skill_1: SkillData
@export var skill_2: SkillData
@export var ultimate: SkillData
## Elemento para las reacciones entre Ultimates (Fase 4): "fire" + "water" = Explosión de Vapor.
@export var ultimate_element: StringName


func get_skill(slot: Slot) -> SkillData:
	match slot:
		Slot.BASIC: return basic_attack
		Slot.SKILL_1: return skill_1
		Slot.SKILL_2: return skill_2
		Slot.ULTIMATE: return ultimate
	return null
