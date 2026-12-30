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


func amount(id: StringName) -> int:
	return SaveManager.profile.currencies[id]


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
		if int(cost[id]) > 0:
			SaveManager.profile.currencies[id] -= int(cost[id])
			currency_changed.emit(id, amount(id), -int(cost[id]))
	SaveManager.mark_dirty()
	return true
