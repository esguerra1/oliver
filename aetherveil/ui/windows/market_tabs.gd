class_name MarketTabs
extends RefCounted
## Las dos salas del puesto de Vespera. Se entra por lo útil; lo bonito está al lado.

const GEAR: int = 0
const STYLE: int = 1
const ROOMS: Array[StringName] = [&"shop", &"bazaar"]


static func create(current: int, go: Callable) -> HBoxContainer:
	return UiKit.tabs(["Frascos y equipo", "Mascotas y estilo"], current, func(i: int) -> void: go.call(ROOMS[i]))
