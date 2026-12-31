class_name PetDB
extends RefCounted
## Mascotas: nombre, hoja, pasiva y crecimiento. El nivel (1 a 5) sale de las golosinas comidas.

const MAX_LEVEL: int = 5
## Golosinas acumuladas para alcanzar cada nivel.
const NEEDED: Array[int] = [0, 2, 6, 12, 20]
## Afinidad: puntos por corazón, y cuánto mejora la pasiva cada uno.
const HEART_POINTS: int = 4
const HEARTS: int = 5
const HEART_BONUS: float = 0.04
const CARESS_POINTS: int = 1
const FEED_POINTS: int = 2
## Las que salen de huevos, en el orden del bazar.
const EGGS: Array[StringName] = [&"pet_spore", &"pet_ember", &"pet_shade", &"pet_drop"]
## Estas dos se pagan con Fragmentos Cromáticos.
const RARE_EGGS: Array[StringName] = [&"pet_shade", &"pet_drop"]
const BUBBLE_EVERY: float = 20.0

const ALL: Dictionary[StringName, Dictionary] = {
	&"pet_spore": { "name": "Honguito Recolector", "egg": &"egg_spore", "cell": 48, "feet": 36, "color": Color("#ff9fb6"), "float": 0.0 },
	&"pet_ember": { "name": "Brasita", "egg": &"egg_ember", "cell": 48, "feet": 38, "color": Color("#ff9a3d"), "float": 3.0 },
	&"pet_shade": { "name": "Sombra Alada", "egg": &"egg_shade", "cell": 48, "feet": 38, "color": Color("#ff5a6e"), "float": 12.0 },
	&"pet_drop": { "name": "Gotita Rúnica", "egg": &"egg_drop", "cell": 48, "feet": 36, "color": Color("#7fe6f5"), "float": 3.0 },
	&"pet_moth": { "name": "Polilla de éter", "egg": &"", "cell": 48, "feet": 38, "color": Color("#8ff5e4"), "float": 12.0 },
	&"pet_beast": { "name": "Cachorro sapro", "egg": &"", "cell": 56, "feet": 42, "color": Color("#c98a5a"), "float": 0.0 },
}


static func level_for(treats: int) -> int:
	var level := 1
	for i in NEEDED.size():
		if treats >= NEEDED[i]:
			level = i + 1
	return level


static func egg_cost(id: StringName) -> Dictionary:
	return { EconomyManager.FRAGMENTS: EconomyManager.EGG_FRAGMENTS } if id in RARE_EGGS else { EconomyManager.AMBER: EconomyManager.EGG_AMBER }


static func hearts(points: int) -> int:
	return clampi(points / HEART_POINTS, 0, HEARTS)


static func reach(level: int, bond: int = 0) -> float:
	return (150.0 + 25.0 * level) * (1.0 + HEART_BONUS * bond)


static func crit(level: int, bond: int = 0) -> float:
	return (0.05 + 0.005 * (level - 1)) * (1.0 + HEART_BONUS * bond)


## Parte de la vida máxima que cura cada burbuja.
static func bubble(level: int, bond: int = 0) -> float:
	return (0.05 + 0.005 * (level - 1)) * (1.0 + HEART_BONUS * bond)


static func describe(id: StringName, level: int, bond: int = 0) -> String:
	match id:
		&"pet_spore": return "Recoge sola el ámbar, las lágrimas y los frascos a %d pasos." % int(reach(level, bond) / 10.0)
		&"pet_ember": return "+%.1f%% de crítico y un rastro cálido." % (crit(level, bond) * 100.0)
		&"pet_shade": return "Avisa en rojo cuando el jefe prepara un ataque fuerte" + "."
		&"pet_drop": return "Cada %d s te cura el %.1f%% de la vida." % [int(BUBBLE_EVERY), bubble(level, bond) * 100.0]
	return "Compañía fiel, sin pasiva."
