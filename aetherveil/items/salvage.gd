class_name Salvage
extends RefCounted
## Reciclar con Kaelen: ámbar siempre y, según la rareza, parte de los materiales. Las runas engarzadas se devuelven.

const BASIC: Array[StringName] = [&"wood", &"ore"]


## Recicla piezas de la bolsa y devuelve lo ganado: { moneda o material: cantidad }.
static func recycle(profile: PlayerProfile, items: Array) -> Dictionary[StringName, int]:
	var haul: Dictionary[StringName, int] = {}
	for item: ItemInstance in items.duplicate():
		if item not in profile.bag:
			continue
		for rune in item.runes:
			if rune != &"":
				profile.add_rune(rune)
		_gain(haul, EconomyManager.AMBER, item.sell_price())
		_gain(haul, EconomyManager.TEARS, EconomyManager.SALVAGE_TEARS[item.rarity])
		if randf() < EconomyManager.SALVAGE_CHANCE[item.rarity]:
			_gain(haul, _material(item.rarity), randi_range(1, EconomyManager.SALVAGE_MOST[item.rarity]))
		profile.remove_item(item)
	for id in haul:
		if EconomyManager.MATERIALS.has(id):
			profile.add_material(id, haul[id])
		else:
			EconomyManager.add(id, haul[id])
	return haul


## Lo que sobra sin discusión: blanco, sin mejorar y sin runas.
static func commons(profile: PlayerProfile) -> Array:
	return profile.bag.filter(func(item: ItemInstance) -> bool: return item.rarity == ItemDB.Rarity.COMMON and item.upgrade == 0)


static func describe(haul: Dictionary) -> String:
	var parts: PackedStringArray = []
	for id: StringName in haul:
		parts.append("+%d %s" % [haul[id], EconomyManager.info(id).name])
	return ", ".join(parts)


static func _material(rarity: int) -> StringName:
	return &"solar" if rarity >= ItemDB.Rarity.EPIC and randf() < 0.35 else BASIC.pick_random()


static func _gain(haul: Dictionary[StringName, int], id: StringName, amount: int) -> void:
	if amount > 0:
		haul[id] = haul.get(id, 0) + amount
