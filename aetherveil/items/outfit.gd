class_name Outfit
extends RefCounted
## Compara equipo y elige el mejor conjunto posible con lo que hay en la bolsa.

## Lo que vale una unidad de cada estadística a la hora de elegir; lo que no está aquí cuenta poco.
const WORTH: Dictionary[StringName, float] = {
	&"power": 100.0, &"health": 85.0, &"crit": 90.0, &"crit_damage": 40.0, &"armor": 130.0, &"haste": 75.0, &"regen": 3.0, &"speed": 70.0,
	&"healing": 30.0, &"lifesteal": 260.0, &"luck": 20.0, &"ult": 30.0, &"element": 45.0, &"thorns": 15.0, &"execute": 35.0, &"dash": 35.0,
	&"rescue": 6.0, &"area": 50.0, &"tide": 15.0, &"magnet": 3.0, &"wisdom": 20.0, &"phoenix": 14.0, &"dawn": 9.0, &"flare": 9.0, &"ward": 9.0, &"rally": 7.0, &"thirst": 8.0, &"echo_hit": 40.0, &"gravity": 4.0,
}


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
	var counts: Dictionary = profile.set_counts()
	Stats.add(out, ItemDB.set_bonus(counts), -1.0)
	if worn != null and worn.data().set_id != &"":
		counts[worn.data().set_id] -= 1
	if item.data().set_id != &"":
		counts[item.data().set_id] = counts.get(item.data().set_id, 0) + 1
	Stats.add(out, ItemDB.set_bonus(counts))
	for key: StringName in out.keys():
		if absf(out[key]) < 0.0005:
			out.erase(key)
	return out


## Desde qué Poder empieza cada Tier, del I al V.
const TIERS: Array[int] = [0, 60, 120, 220, 320]
const TIER_NAMES: Array[String] = ["I", "II", "III", "IV", "V"]


static func tier_of(power: int) -> int:
	return TIERS.rfind_custom(func(from: int) -> bool: return power >= from) + 1


## Hueco donde iría una pieza. Entre los dos anillos, el vacío o el que menos da.
static func slot_for(profile: PlayerProfile, item: ItemInstance) -> StringName:
	var best: StringName = &""
	for slot in PlayerProfile.GEAR:
		if PlayerProfile.fits(item, slot) and (best == &"" or profile.gear[best] != null and (profile.gear[slot] == null or might(profile.gear[slot]) < might(profile.gear[best]))):
			best = slot
	return best


## Pone la mejor pieza en cada hueco, contando los bonos de conjunto; devuelve cuántas ha cambiado.
## Son doce huecos: probarlo todo no cabe. Se parte de lo puesto, de lo mejor suelto y de vestir cada conjunto (y cada pareja de
## ellos), y desde ahí se cambia pieza a pieza mientras mejore.
static func equip_best(profile: PlayerProfile) -> int:
	var options := {}
	var worth_of := {}
	var owned := {}
	for slot in PlayerProfile.GEAR:
		options[slot] = _options(profile, slot)
		for item: ItemInstance in options[slot]:
			worth_of[item] = might(item)
			if not owned.has(item) and item.data().set_id != &"":
				owned[item] = item.data().set_id
	var sets: Array = ItemDB.SETS.keys().filter(func(id: StringName) -> bool: return owned.values().count(id) >= 2)
	var starts: Array[Dictionary] = [profile.gear.duplicate()]
	for a in sets.size() + 1:
		for b in range(a, sets.size() + 1):
			var wanted: Array = sets.slice(a, a + 1) + sets.slice(b, b + 1)
			var start := {}
			for slot in PlayerProfile.GEAR:
				start[slot] = _pick(options[slot], start, func(item: ItemInstance) -> float: return worth_of[item] + (1000.0 if item.data().set_id in wanted else 0.0))
			starts.append(start)
	var best := {}
	var top := -INF
	for start in starts:
		var total := _climb(start, options, worth_of)
		# Un empate no cambia nada: lo puesto va primero.
		if total > top + 0.001:
			top = total
			best = start
	# Un anillo que ya se lleva no cambia de dedo.
	if best[&"ring_1"] != null and best[&"ring_1"] == profile.gear[&"ring_2"] or best[&"ring_2"] != null and best[&"ring_2"] == profile.gear[&"ring_1"]:
		var other: ItemInstance = best[&"ring_1"]
		best[&"ring_1"] = best[&"ring_2"]
		best[&"ring_2"] = other
	var changes := 0
	for slot in PlayerProfile.GEAR:
		if best[slot] != null and best[slot] != profile.gear[slot] and best[slot] in profile.bag and profile.equip(best[slot], slot):
			changes += 1
	return changes


## Cambia una pieza cada vez mientras mejore el total; deja el resultado en `worn`.
static func _climb(worn: Dictionary, options: Dictionary, worth_of: Dictionary) -> float:
	var total := _total(worn, worth_of)
	for turn in 3:
		var before := total
		for slot: StringName in options:
			for item: ItemInstance in options[slot]:
				var old: ItemInstance = worn[slot]
				if item == old or item in worn.values():
					continue
				worn[slot] = item
				var now := _total(worn, worth_of)
				if now > total + 0.001:
					total = now
				else:
					worn[slot] = old
		if total <= before:
			break
	return total


static func _total(worn: Dictionary, worth_of: Dictionary) -> float:
	var total := 0.0
	var counts := {}
	for item: ItemInstance in worn.values():
		if item != null:
			total += worth_of[item]
			var set_id := item.data().set_id
			if set_id != &"":
				counts[set_id] = counts.get(set_id, 0) + 1
	return total + worth(ItemDB.set_bonus(counts))


static func _pick(items: Array, taken: Dictionary, value: Callable) -> ItemInstance:
	var best: ItemInstance = null
	for item: ItemInstance in items:
		if item not in taken.values() and (best == null or value.call(item) > value.call(best)):
			best = item
	return best


## Lo puesto y lo de la bolsa que cabe en ese hueco (los anillos, en los dos).
static func _options(profile: PlayerProfile, slot: StringName) -> Array:
	return (profile.gear.values() + profile.bag).filter(func(item: ItemInstance) -> bool: return item != null and PlayerProfile.fits(item, slot))
