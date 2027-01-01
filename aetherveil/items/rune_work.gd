class_name RuneWork
extends RefCounted
## Quitar y cambiar runas engarzadas. Engarzar en un hueco libre no cuesta; sacar una, sí, y nunca se pierden ni la runa ni la pieza.


## Lo que cuesta sacar la runa de ese hueco, por su nivel; vacío si no hay ninguna.
static func fee(item: ItemInstance, index: int) -> Dictionary:
	if index < 0 or index >= item.runes.size() or item.runes[index] == &"":
		return {}
	return { EconomyManager.AMBER: EconomyManager.RUNE_REMOVAL[ItemDB.rune_rank(item.runes[index])] }


## Cobra y devuelve la runa a la bolsa.
static func take_out(profile: PlayerProfile, item: ItemInstance, index: int) -> bool:
	var cost := fee(item, index)
	return not cost.is_empty() and profile.owns(item) and EconomyManager.spend(cost) and profile.unsocket_rune(item, index)


## Engarza; si el hueco estaba ocupado, antes paga por sacar la que había.
static func fit(profile: PlayerProfile, item: ItemInstance, index: int, id: StringName) -> bool:
	if index < 0 or index >= item.runes.size() or profile.runes.get(id, 0) <= 0 or not profile.owns(item):
		return false
	return EconomyManager.spend(fee(item, index)) and profile.socket_rune(item, index, id)
