extends Node
## Autoload "EconomyManager": las tres monedas del jugador local.
##
## - ambar_savia: común. Enemigos y venta de equipo. Paga pociones, comida y mejoras.
## - lagrimas_eter: riesgo. Monolitos y jefe, multiplicada por el Eco de Éter. Paga mejoras altas y objetos raros.
## - fragmentos_cromaticos: cosmética. Contratos.

signal currency_changed(id: StringName, amount: int, delta: int)

const AMBER: StringName = &"ambar_savia"
const TEARS: StringName = &"lagrimas_eter"
const FRAGMENTS: StringName = &"fragmentos_cromaticos"
const INFO: Dictionary[StringName, Dictionary] = {
	AMBER: { "name": "Ámbar de savia", "icon": &"coin", "color": Color("#ffc84a") },
	TEARS: { "name": "Lágrimas de éter", "icon": &"tears", "color": Color("#7fb4ff") },
	FRAGMENTS: { "name": "Fragmentos cromáticos", "icon": &"fragments", "color": Color("#f4d6ff") },
}

## Lo que se recoge en incursiones (madera, mineral, fibra) y lo que da la huerta. Se gastan como las monedas.
const MATERIALS: Dictionary[StringName, Dictionary] = {
	&"wood": { "name": "Madera de Éter", "icon": &"mat_wood", "color": Color("#d0a578") },
	&"ore": { "name": "Mineral de Ceniza", "icon": &"mat_ore", "color": Color("#ff9a5e") },
	&"fiber": { "name": "Fibra de Espora", "icon": &"mat_fiber", "color": Color("#f29bc8") },
	&"wheat": { "name": "Trigo de Éter", "icon": &"crop_wheat", "color": Color("#ffd98a") },
	&"salt": { "name": "Hierba de Sal", "icon": &"crop_salt", "color": Color("#bff6ff") },
	&"glow": { "name": "Hongo Luminoso", "icon": &"crop_glow", "color": Color("#8ff5e4") },
	&"solar": { "name": "Cristal Solar", "icon": &"mat_solar", "color": Color("#ffe27a") },
	&"fish_silver": { "name": "Sardina de Sal", "icon": &"fish_silver", "color": Color("#bfe2f2") },
	&"fish_ember": { "name": "Carpa de Brasa", "icon": &"fish_ember", "color": Color("#ff9a6e") },
	&"fish_moon": { "name": "Anguila Lunar", "icon": &"fish_moon", "color": Color("#d0b8ff") },
	&"fish_gold": { "name": "Pez Dorado del Velo", "icon": &"fish_gold", "color": Color("#ffd84a") },
}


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
