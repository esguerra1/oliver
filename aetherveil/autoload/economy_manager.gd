extends Node
## Autoload "EconomyManager": las tres monedas del jugador local y los precios que las reparten. Cada una tiene su papel:
##
## - ambar_savia: común. Enemigos y reciclaje. Paga mejoras +1 a +5, pociones, comida, semillas, ayudantes y otra tirada de Reliquias.
## - lagrimas_eter: riesgo. Monolitos y jefes, multiplicada por el Eco de Éter. Paga la forja especial, la fusión de runas
##   y los niveles altos de la isla.
## - fragmentos_cromaticos: cosmética y final. Contratos y calendario. Paga el Bazar y los huevos raros.

signal currency_changed(id: StringName, amount: int, delta: int)

const AMBER: StringName = &"ambar_savia"
const TEARS: StringName = &"lagrimas_eter"
const FRAGMENTS: StringName = &"fragmentos_cromaticos"
const INFO: Dictionary[StringName, Dictionary] = {
	AMBER: { "name": "Ámbar de savia", "iconKey": &"coin", "color": Color("#ffc84a") },
	TEARS: { "name": "Lágrimas de éter", "iconKey": &"tears", "color": Color("#7fb4ff") },
	FRAGMENTS: { "name": "Fragmentos cromáticos", "iconKey": &"fragments", "color": Color("#f4d6ff") },
}

## Mejorar una pieza: ámbar de la primera mejora (por la fuerza de su rareza) y cuánto crece cada una.
const UPGRADE_AMBER: float = 26.0
const UPGRADE_GROWTH: float = 1.9
## Rebaja por rareza: lo blanco y lo azul se templa barato, y al reciclar vuelve la mitad de lo gastado. Así merece la pena
## mejorar lo que se tiene mientras llega algo mejor. UPGRADE_BACK, siempre menos de lo que se paga con la rebaja del taller de la isla.
const UPGRADE_EASE: Array[float] = [0.6, 0.75, 1.0, 1.0, 1.0]
const UPGRADE_BACK: float = 0.5
## Sacar una runa de una pieza, por su nivel.
const RUNE_REMOVAL: Dictionary[int, int] = { 1: 100, 2: 240, 3: 500 }
## Ampliar la mochila: cada tramo de PlayerProfile.BAG_SIZES.
const BAG_MORE: Array[Dictionary] = [{ AMBER: 900 }, { AMBER: 3000 }]
## Lágrimas por fundir tres runas, según el nivel que sale.
const FUSION_TEARS: Dictionary[int, int] = { 2: 3, 3: 8 }
## Forja especial: por rareza, ámbar, lágrimas y piezas del material de su bioma.
const SPECIAL_FORGE: Dictionary[int, Dictionary] = {
	2: { "amber": 250, "tears": 40, "materials": 10 },
	4: { "amber": 700, "tears": 150, "materials": 24 },
}
## Reciclar: por rareza, probabilidad de sacar materiales y cuántos como mucho. El Cristal Solar, desde Épico.
const SALVAGE_CHANCE: Array[float] = [0.35, 0.60, 0.80, 0.90, 1.0]
const SALVAGE_MOST: Array[int] = [1, 2, 2, 3, 3]
const SALVAGE_TEARS: Array[int] = [0, 0, 0, 2, 5]
## Huevos de mascota: los raros se pagan con fragmentos.
const EGG_AMBER: int = 240
const EGG_FRAGMENTS: int = 60
## Ampliar el cofre personal: cinco huecos más cada vez.
const CHEST_MORE: Array[Dictionary] = [
	{ AMBER: 200, &"wood": 12 }, { AMBER: 450, &"wood": 20, &"ore": 10 }, { AMBER: 900, &"wood": 30, &"solar": 6 },
]
## Calendario: siete días de regalos.
const DAILY: Array[Dictionary] = [
	{ AMBER: 80 }, { &"seed_wheat": 5, &"seed_glow": 2 }, { "potion": 3 }, { AMBER: 160 }, { &"seed_ember": 2, &"seed_salt": 2 }, { "potion": 2, "ether": 2, "bomb": 2 }, { "egg": 1 },
]
## Lo que da el séptimo día a quien ya tiene todas las mascotas.
const DAILY_FRAGMENTS: int = 40

## Lo que se recoge en incursiones, la huerta y la pesca (vista de ItemCatalog). Se gasta como las monedas.
var MATERIALS: Dictionary[StringName, Dictionary] = ItemCatalog.of(ItemCatalog.STORED)


## Nombre, icono y color de una moneda o un material.
func info(id: StringName) -> Dictionary:
	return INFO[id] if INFO.has(id) else MATERIALS[id]


func amount(id: StringName) -> int:
	return SaveManager.profile.materials.get(id, 0) if MATERIALS.has(id) else SaveManager.profile.currencies[id]


func add(id: StringName, value: int) -> void:
	if value <= 0:
		return
	SaveManager.profile.currencies[id] += value
	SaveManager.mark_dirty()
	currency_changed.emit(id, amount(id), value)


func can_afford(cost: Dictionary) -> bool:
	for id: StringName in cost:
		if amount(id) < int(cost[id]):
			return false
	return true


## Cobra todo o nada. Ejemplo: EconomyManager.spend({ EconomyManager.AMBER: 60 })
func spend(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	for id: StringName in cost:
		if int(cost[id]) > 0 and MATERIALS.has(id):
			SaveManager.profile.materials[id] -= int(cost[id])
			SaveManager.profile.changed.emit()
		elif int(cost[id]) > 0:
			SaveManager.profile.currencies[id] -= int(cost[id])
			currency_changed.emit(id, amount(id), -int(cost[id]))
	CloudSave.soon()
	return true
