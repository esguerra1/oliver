class_name Outfit
extends RefCounted
## Compara equipo y elige el mejor conjunto posible con lo que hay en la bolsa.

## Lo que vale una unidad de cada estadística a la hora de elegir; lo que no está aquí cuenta poco.
const WORTH: Dictionary[StringName, float] = {
	&"power": 100.0, &"health": 85.0, &"crit": 90.0, &"crit_damage": 40.0, &"armor": 130.0, &"haste": 75.0, &"regen": 3.0, &"speed": 70.0,
	&"healing": 30.0, &"lifesteal": 260.0, &"luck": 20.0, &"ult": 30.0, &"element": 45.0, &"thorns": 15.0, &"execute": 35.0, &"dash": 35.0,
	&"rescue": 6.0, &"area": 50.0, &"tide": 15.0, &"magnet": 3.0, &"wisdom": 20.0, &"phoenix": 14.0, &"dawn": 9.0, &"echo_hit": 40.0, &"gravity": 4.0,
}
const SMALL_SLOTS: Array[StringName] = [&"chest", &"cape", &"nexus"]


static func worth(stats: Dictionary) -> float:
	var total := 0.0
	for key: StringName in stats:
		total += float(stats[key]) * WORTH.get(key, 10.0)
	return total


## Poder de una pieza suelta. En las armas pesa sobre todo su fuerza, que es la que sube el daño.
static func might(item: ItemInstance) -> float:
	return worth(item.stats()) + (item.strength() if item.data().slot == ItemData.Slot.WEAPON else 0.0)


## Diferencia de llevar `item` en lugar de `worn`, con los bonos de conjunto que se ganan o se pierden.
static func difference(profile: PlayerProfile, item: ItemInstance, slot: StringName) -> Dictionary:
	var worn: ItemInstance = profile.gear[slot]
	var out := {}
	Stats.add(out, item.stats())
	if worn != null:
		Stats.add(out, worn.stats(), -1.0)
	var others: Array[ItemInstance] = []
	for other in SMALL_SLOTS:
		if other != slot and profile.gear[other] != null:
			others.append(profile.gear[other])
	Stats.add(out, _set_bonus(others + ([item] as Array[ItemInstance])))
	if worn != null:
		Stats.add(out, _set_bonus(others + ([worn] as Array[ItemInstance])), -1.0)
	for key: StringName in out.keys():
		if absf(out[key]) < 0.0005:
			out.erase(key)
	return out


## Hueco donde iría una pieza.
static func slot_for(item: ItemInstance) -> StringName:
	for slot in PlayerProfile.GEAR:
		if PlayerProfile.fits(item, slot):
			return slot
	return &""


## Pone la mejor pieza en cada hueco, contando los bonos de conjunto; devuelve cuántas ha cambiado.
static func equip_best(profile: PlayerProfile) -> int:
	var picked := {}
	for slot: StringName in [&"weapon_1", &"weapon_2"]:
		picked[slot] = _options(profile, slot)[0]
	var best := -INF
	# Tres huecos y pocas piezas por hueco: probarlas todas es instantáneo y no se equivoca con los conjuntos.
	for chest: ItemInstance in _options(profile, &"chest"):
		for cape: ItemInstance in _options(profile, &"cape"):
			for nexus: ItemInstance in _options(profile, &"nexus"):
				var trio: Array[ItemInstance] = []
				for item: ItemInstance in [chest, cape, nexus]:
					if item != null:
						trio.append(item)
				var total := worth(_set_bonus(trio))
				for item in trio:
					total += might(item)
				if total > best + 0.001:
					best = total
					picked[&"chest"] = chest
					picked[&"cape"] = cape
					picked[&"nexus"] = nexus
	var changes := 0
	for slot: StringName in picked:
		if picked[slot] != null and picked[slot] != profile.gear[slot] and profile.equip(picked[slot], slot):
			changes += 1
	return changes


## Lo puesto primero (así un empate no cambia nada) y luego la bolsa, de mejor a peor.
static func _options(profile: PlayerProfile, slot: StringName) -> Array:
	var found: Array = profile.bag.filter(func(item: ItemInstance) -> bool: return PlayerProfile.fits(item, slot))
	if profile.gear[slot] != null:
		found.push_front(profile.gear[slot])
	if found.is_empty():
		return [null]
	if slot in SMALL_SLOTS:
		return found
	var worn: ItemInstance = profile.gear[slot]
	found.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return might(a) > might(b) or (might(a) == might(b) and a == worn))
	return found


static func _set_bonus(items: Array[ItemInstance]) -> Dictionary:
	var counts := {}
	for item in items:
		if item.data().set_id != &"":
			counts[item.data().set_id] = counts.get(item.data().set_id, 0) + 1
	var out := {}
	for id: StringName in counts:
		if counts[id] >= 2:
			Stats.add(out, ItemDB.SETS[id].stats)
	return out
