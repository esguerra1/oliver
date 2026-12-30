class_name SkillData
extends Resource
## Base de toda habilidad (patrón Strategy). Cada habilidad concreta hereda y sobrescribe execute().

@export var id: StringName
@export var display_name: String
@export var icon: StringName
@export_multiline var description: String
@export_range(0.05, 60.0, 0.05, "suffix:s") var cooldown: float = 1.0
## Tiempo que el jugador no puede lanzar otra habilidad.
@export_range(0.0, 3.0, 0.01, "suffix:s") var lock_time: float = 0.15
## Alcance máximo del punto apuntado. 0 = sobre el propio jugador.
@export var cast_range: float = 0.0


## El dueño puede afinar el punto elegido antes de enviarlo a los demás.
func pick_target(_caster: PlayerController, target: Vector2) -> Vector2:
	return target


## Golpes de una cadena básica. El último es el remate: pega más, frena más y gasta más.
func steps() -> int:
	return 3


## Se ejecuta en TODOS los peers con los mismos datos. Aquí van los visuales y las zonas de golpe;
## el daño lo aplica solo la autoridad de cada objetivo (ver TelegraphedAttack).
func execute(_caster: PlayerController, _origin: Vector2, _target: Vector2, _cast: SkillCast) -> void:
	push_warning("SkillData.execute() sin implementar: %s" % id)
