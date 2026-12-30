class_name PlayerProfile
extends RefCounted
## Todo lo que un jugador conserva entre partidas. No conoce la red ni la interfaz: avisa con señales.

signal changed
signal xp_changed(current: int, needed: int)
signal leveled_up(level: int)
signal contract_done(contract: Dictionary)

const MAX_LEVEL: int = 30
const BAG_SIZE: int = 30
const NAME_LENGTH: int = 14
## Huecos de equipo: dos armas, coraza, capa y nexo.
const GEAR: Array[StringName] = [&"weapon_1", &"weapon_2", &"chest", &"cape", &"nexus"]
const SLOT_OF: Dictionary[StringName, ItemData.Slot] = {
	&"weapon_1": ItemData.Slot.WEAPON, &"weapon_2": ItemData.Slot.WEAPON, &"chest": ItemData.Slot.CHEST,
	&"cape": ItemData.Slot.CAPE, &"nexus": ItemData.Slot.NEXUS,
}

var player_name: String = ""
var race: StringName = RaceDB.DEFAULT:
	set(value):
		race = value
		ItemDB.shape_lineage(RaceDB.get_race(value).weapon)
var level: int = 1
var xp: int = 0
var talents: Dictionary = {}
var bag: Array[ItemInstance] = []
var gear: Dictionary[StringName, ItemInstance] = {}
var runes: Dictionary[StringName, int] = {}
var consumables: Dictionary[StringName, int] = { &"potion": 3, &"ether": 1 }
var currencies: Dictionary[StringName, int] = { &"ambar_savia": 60, &"lagrimas_eter": 0, &"fragmentos_cromaticos": 0 }
## clave de contrato -> progreso; -1 cuando ya se cobró.
var contracts: Dictionary = {}
var food: StringName = &""
var food_left: float = 0.0
var trail: StringName = &"aether"
var pet: StringName = &""
var cosmetics: Array[StringName] = [&"aether"]
var runs_won: int = 0
## Incursión -> mayor dificultad ganada (1 Normal, 2 Corrupto, 3 Cataclismo).
var cleared: Dictionary[StringName, int] = {}
var best_time: float = 0.0
## Bendiciones de la incursión en curso; no se guardan.
var boons: Array[StringName] = []


func _init() -> void:
	gear = {
		&"weapon_1": ItemInstance.create(ItemDB.LINEAGE), &"weapon_2": ItemInstance.create(&"axe"),
		&"chest": null, &"cape": null, &"nexus": null,
	}


static func clean_name(raw: String) -> String:
	var clean := ""
	for character in raw.strip_edges():
		if character.unicode_at(0) >= 32 and character not in "[]<>\\":
			clean += character
	return clean.left(NAME_LENGTH).strip_edges()


# --- Nivel ------------------------------------------------------------------------------------------

## La experiencia pedida crece más deprisa que la ganada: los primeros niveles caen rápido.
static func xp_needed(for_level: int) -> int:
	return int(45.0 * pow(for_level, 1.55)) + 25


func add_xp(amount: int) -> void:
	if level >= MAX_LEVEL:
		return
	xp += amount
	while level < MAX_LEVEL and xp >= xp_needed(level):
		xp -= xp_needed(level)
		level += 1
		leveled_up.emit(level)
		changed.emit()
	if level >= MAX_LEVEL:
		xp = 0
	xp_changed.emit(xp, xp_needed(level))


func talent_points() -> int:
	var used := 0
	for id: StringName in talents:
		used += int(talents[id])
	return maxi(0, level - 1 - used)


func learn(branch: StringName, row: int) -> bool:
	if not Talents.can_learn(talents, branch, row, talent_points()):
		return false
	var id: StringName = Talents.BRANCHES[branch].nodes[row].id
	talents[id] = int(talents.get(id, 0)) + 1
	changed.emit()
	return true


func reset_talents() -> void:
	talents.clear()
	changed.emit()


# --- Equipo -----------------------------------------------------------------------------------------

func bag_full() -> bool:
	return bag.size() >= BAG_SIZE


func add_item(item: ItemInstance) -> bool:
	if bag_full():
		return false
	bag.append(item)
	changed.emit()
	return true


func remove_item(item: ItemInstance) -> void:
	bag.erase(item)
	changed.emit()


## El primer hueco es para el arma de linaje; el segundo, para cualquier otra.
static func fits(item: ItemInstance, slot: StringName) -> bool:
	if item.data().slot != ItemData.Slot.WEAPON:
		return SLOT_OF[slot] == item.data().slot
	return slot == (&"weapon_1" if item.base_id == ItemDB.LINEAGE else &"weapon_2")


## Equipa un objeto de la bolsa; lo que llevaba vuelve a ella. Sin hueco indicado, elige el que corresponde.
func equip(item: ItemInstance, slot: StringName = &"") -> bool:
	if item not in bag:
		return false
	for candidate in GEAR:
		if slot == &"" and fits(item, candidate):
			slot = candidate
	if slot == &"" or not fits(item, slot):
		return false
	bag.erase(item)
	if gear[slot] != null:
		bag.append(gear[slot])
	gear[slot] = item
	changed.emit()
	return true


## Las armas no se quitan: siempre hay dos.
func unequip(slot: StringName) -> bool:
	if gear[slot] == null or SLOT_OF[slot] == ItemData.Slot.WEAPON or bag_full():
		return false
	bag.append(gear[slot])
	gear[slot] = null
	changed.emit()
	return true


func set_counts() -> Dictionary[StringName, int]:
	var counts: Dictionary[StringName, int] = {}
	for slot in GEAR:
		if gear[slot] != null and gear[slot].data().set_id != &"":
			var id := gear[slot].data().set_id
			counts[id] = counts.get(id, 0) + 1
	return counts


func add_rune(id: StringName) -> void:
	runes[id] = runes.get(id, 0) + 1
	changed.emit()


func socket_rune(item: ItemInstance, index: int, id: StringName) -> bool:
	if runes.get(id, 0) <= 0 or index < 0 or index >= item.runes.size():
		return false
	if item.runes[index] != &"":
		runes[item.runes[index]] = runes.get(item.runes[index], 0) + 1
	item.runes[index] = id
	runes[id] -= 1
	changed.emit()
	return true


## La primera arma es siempre la de linaje. La segunda es la que recomienda la raza mientras no haya otra ganada.
func adopt_race(id: StringName) -> void:
	race = id
	var second := gear[&"weapon_2"]
	if level == 1 and bag.is_empty() and second.score() <= 100.0:
		gear[&"weapon_2"] = ItemInstance.create(RaceDB.get_race(id).second_weapon)
	changed.emit()


# --- Suma final -------------------------------------------------------------------------------------

func total_stats() -> Dictionary:
	var total := { &"power": 0.03 * (level - 1), &"health": 0.04 * (level - 1), &"crit": 0.05 }
	for slot in GEAR:
		if gear[slot] != null:
			Stats.add(total, gear[slot].stats())
	var counts := set_counts()
	for id: StringName in counts:
		if counts[id] >= 2:
			Stats.add(total, ItemDB.SETS[id].stats)
	Stats.add(total, Talents.stats(talents))
	if food != &"" and food_left > 0.0:
		Stats.add(total, ItemDB.FOODS[food].stats)
	for id in boons:
		Stats.add(total, Boons.ALL[id].stats)
	return total


## Lo que ven los demás jugadores y usa el servidor.
func loadout() -> Dictionary:
	var stats := total_stats()
	var rune_effects := { "echo": stats.get(&"echo_hit", 0.0), "gravity": stats.get(&"gravity", 0.0) }
	return {
		"name": player_name, "level": level, "stats": Stats.sanitized(stats), "runes": rune_effects,
		"weapons": [String(gear[&"weapon_1"].data().weapon_id), String(gear[&"weapon_2"].data().weapon_id)],
		"trail": String(trail), "pet": String(pet),
		"nexus": gear[&"nexus"].rarity if gear[&"nexus"] != null else -1,
	}


# --- Contratos --------------------------------------------------------------------------------------

func track(goal: StringName, amount: int = 1) -> void:
	for contract in Contracts.current():
		if contract.goal != goal:
			continue
		var before: int = contracts.get(contract.key, 0)
		if before < 0 or before >= contract.count:
			continue
		contracts[contract.key] = mini(contract.count, before + amount)
		if contracts[contract.key] >= contract.count:
			contract_done.emit(contract)


# --- Disco ------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var stored_gear := {}
	for slot in GEAR:
		stored_gear[slot] = gear[slot].to_dict() if gear[slot] != null else {}
	return {
		"version": 1, "name": player_name, "race": String(race), "level": level, "xp": xp, "talents": talents,
		"bag": bag.map(func(item: ItemInstance) -> Dictionary: return item.to_dict()), "gear": stored_gear, "runes": runes,
		"consumables": consumables, "currencies": currencies, "contracts": contracts, "food": String(food), "food_left": food_left,
		"trail": String(trail), "pet": String(pet), "cosmetics": cosmetics, "runs_won": runs_won, "cleared": cleared, "best_time": best_time,
	}


func load_dict(raw: Dictionary) -> void:
	player_name = clean_name(str(raw.get("name", "")))
	race = RaceDB.get_race(StringName(str(raw.get("race", "")))).id
	level = clampi(int(raw.get("level", 1)), 1, MAX_LEVEL)
	xp = maxi(0, int(raw.get("xp", 0)))
	talents.clear()
	var stored_talents := _dictionary(raw, "talents")
	for branch: StringName in Talents.BRANCHES:
		for node: Dictionary in Talents.BRANCHES[branch].nodes:
			if stored_talents.has(String(node.id)):
				talents[node.id] = clampi(int(stored_talents[String(node.id)]), 0, Talents.RANKS)
	bag.clear()
	for entry: Variant in raw.get("bag", []):
		var item := ItemInstance.from_dict(entry)
		if item != null and not bag_full():
			bag.append(item)
	var stored_gear := _dictionary(raw, "gear")
	for slot in GEAR:
		var item := ItemInstance.from_dict(stored_gear.get(String(slot)))
		# Partidas de antes de las armas de linaje: la principal se transforma y conserva su calidad.
		if item != null and slot == &"weapon_1":
			item.base_id = ItemDB.LINEAGE
		if item != null and fits(item, slot):
			gear[slot] = item
		elif SLOT_OF[slot] != ItemData.Slot.WEAPON:
			gear[slot] = null
	_load_counts(_dictionary(raw, "runes"), runes, ItemDB.RUNES.keys())
	_load_counts(_dictionary(raw, "consumables"), consumables, ItemDB.CONSUMABLES.keys())
	_load_counts(_dictionary(raw, "currencies"), currencies, currencies.keys())
	contracts = _dictionary(raw, "contracts")
	var live := Contracts.current().map(func(contract: Dictionary) -> String: return contract.key)
	for key: String in contracts.keys():
		# Las compras del escaparate de hoy (s<día>_…) también viven aquí.
		if key not in live and not key.begins_with("s%d_" % Contracts.today()):
			contracts.erase(key)
		else:
			contracts[key] = int(contracts[key])
	food = StringName(str(raw.get("food", "")))
	food = food if ItemDB.FOODS.has(food) else &""
	food_left = clampf(float(raw.get("food_left", 0.0)), 0.0, ItemDB.FOOD_SECONDS)
	cosmetics.clear()
	for entry: Variant in raw.get("cosmetics", ["aether"]):
		cosmetics.append(StringName(str(entry)))
	trail = StringName(str(raw.get("trail", "aether")))
	trail = trail if ItemDB.TRAILS.has(trail) else &"aether"
	pet = StringName(str(raw.get("pet", "")))
	pet = pet if ItemDB.PETS.has(pet) else &""
	runs_won = int(raw.get("runs_won", 0))
	cleared.clear()
	_load_counts(_dictionary(raw, "cleared"), cleared, Biomes.ALL.keys())
	if runs_won > 0 and cleared.is_empty():
		cleared[&"grove"] = 1 # partidas de cuando solo existía la Arboleda
	best_time = maxf(0.0, float(raw.get("best_time", 0.0)))
	changed.emit()


static func _dictionary(raw: Dictionary, key: String) -> Dictionary:
	return raw[key] if raw.get(key) is Dictionary else {}


static func _load_counts(source: Dictionary, target: Dictionary, allowed: Array) -> void:
	for id: StringName in allowed:
		if source.has(String(id)):
			target[id] = maxi(0, int(source[String(id)]))
