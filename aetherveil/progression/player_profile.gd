class_name PlayerProfile
extends RefCounted
## Todo lo que un jugador conserva entre partidas. No conoce la red ni la interfaz: avisa con señales.

signal changed
signal xp_changed(current: int, needed: int)
signal leveled_up(level: int)
## Ha pasado a otro momento del despertar.
signal woke(stage: Awakening.Stage)
signal title_won(id: StringName)
signal contract_done(contract: Dictionary)
signal album_step(enemy: StringName, prize: Dictionary)
## Encargo de la historia cumplido, a falta de cobrarlo.
signal story_ready(step: Dictionary)

const MAX_LEVEL: int = 30
## Huecos de la mochila: los de siempre y los de cada ampliación (EconomyManager.BAG_MORE).
const BAG_SIZES: Array[int] = [40, 60, 80]
const NAME_LENGTH: int = 14
const QUICK: Array[StringName] = [&"potion", &"ether", &"bomb", &"tonic"]
## Dormir en casa: experiencia de más en la incursión siguiente.
const RESTED_XP: float = 0.10
## Huecos de equipo. Los cinco primeros son los de siempre; una partida de antes abre los demás vacíos.
const GEAR: Array[StringName] = [&"weapon_1", &"weapon_2", &"chest", &"cape", &"nexus", &"helm", &"shoulders", &"gloves", &"boots", &"amulet", &"ring_1", &"ring_2"]
const VETERAN_LEVEL: int = 3
const VETERAN: Dictionary[StringName, StringName] = {
	&"helm": &"helm_bark", &"shoulders": &"shoulders_bark", &"gloves": &"gloves_ash", &"boots": &"boots_ash", &"amulet": &"amulet_seed", &"ring_1": &"ring_grove", &"ring_2": &"ring_cinder",
}
const SLOT_NAMES: Dictionary[StringName, String] = {
	&"weapon_1": "Arma principal", &"weapon_2": "Arma secundaria", &"chest": "Pecho", &"cape": "Capa", &"nexus": "Reliquia", &"helm": "Casco",
	&"shoulders": "Hombreras", &"gloves": "Guantes", &"boots": "Botas", &"amulet": "Amuleto", &"ring_1": "Anillo 1", &"ring_2": "Anillo 2",
}
const SLOT_OF: Dictionary[StringName, ItemData.Slot] = {
	&"weapon_1": ItemData.Slot.WEAPON, &"weapon_2": ItemData.Slot.WEAPON, &"chest": ItemData.Slot.CHEST,
	&"cape": ItemData.Slot.CAPE, &"nexus": ItemData.Slot.NEXUS, &"helm": ItemData.Slot.HELM, &"shoulders": ItemData.Slot.SHOULDERS,
	&"gloves": ItemData.Slot.GLOVES, &"boots": ItemData.Slot.BOOTS, &"amulet": ItemData.Slot.AMULET, &"ring_1": ItemData.Slot.RING, &"ring_2": ItemData.Slot.RING,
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
## Ampliaciones de la mochila ya compradas.
var bag_more: int = 0
## Rachas de mala suerte con el botín (DropTables.DROUGHTS).
var droughts: Dictionary = { &"epic": 0, &"gold": 0, &"echo": 0 }
var gear: Dictionary[StringName, ItemInstance] = {}
var runes: Dictionary[StringName, int] = {}
## Lo recogido en las incursiones y en la huerta (EconomyManager.MATERIALS).
var materials: Dictionary[StringName, int] = {}
var home: HomeState = HomeState.new()
## Grietas Fracturadas: dificultad -> mejor tiempo en segundos, y cuántas se han cerrado.
var rift_best: Dictionary[int, float] = {}
var rifts_won: int = 0
## Historia: capítulo en curso y su avance (véase Story).
var chapter: int = 0
## Recuerdos escuchados (Memories), conversaciones vistas (Scenes) y frases que los vecinos ya le han dicho (HubTalk).
var memories: Dictionary[StringName, int] = {}
var scenes: Dictionary[StringName, int] = {}
var said: Dictionary[StringName, int] = {}
var chapter_count: int = 0
## Ámbar que quedó donde cayó (Remnant): { biome, amount, x, y } o vacío.
var remnant: Dictionary = {}
## Atajos de consumibles del combate, en orden (véase QUICK).
var quick: Array[StringName] = QUICK.duplicate()
var consumables: Dictionary[StringName, int] = { &"potion": 3, &"ether": 1 }
var currencies: Dictionary[StringName, int] = { &"ambar_savia": 60, &"lagrimas_eter": 0, &"fragmentos_cromaticos": 0 }
## clave de contrato -> progreso; -1 cuando ya se cobró.
var contracts: Dictionary = {}
var food: StringName = &""
## La comida dura una incursión: se marca al entrar y se acaba al volver al hub. La marca no se guarda, así un corte no la gasta.
var food_used: bool = false
## Bien Descansado: dura una incursión, igual que la comida.
var rested: bool = false
var rest_used: bool = false
## Calendario de regalos (DailyRewards): casillas cobradas de esta vuelta y fecha del último cobro.
var daily: Dictionary = { "day": 0, "last": 0 }
## Aspecto elegido para cada raza (véase Appearance). El de la actual lo da appearance().
var appearances: Dictionary[StringName, Dictionary] = {}
## Apariencia puesta: tipo -> id de Cosmetics.
var look: Dictionary[StringName, StringName] = { &"cape": &"", &"aura": &"", &"skin": &"", &"trail": &"aether" }
var cosmetics: Array[StringName] = [&"aether"]
## Transfiguración: hueco -> pieza cuyo aspecto se ve en su lugar, o Suit.HIDDEN.
var guise: Dictionary[StringName, StringName] = {}
## Título puesto bajo el nombre (Titles).
var title: StringName = &""
## Hazañas contadas (Titles.COUNTED) y títulos ya ganados.
var feats: Dictionary[StringName, int] = {}
var titles: Dictionary[StringName, int] = {}
var pet: StringName = &""
## Mascotas nacidas -> golosinas comidas.
var pets: Dictionary[StringName, int] = {}
## Afinidad de cada mascota y el último día que se la acarició.
var bonds: Dictionary[StringName, int] = {}
var caressed: Dictionary[StringName, int] = {}
## Huevos sin abrir, por la mascota que llevan dentro.
var eggs: Dictionary[StringName, int] = {}
var treats: int = 0
## Tag, amigos, solicitudes y susurros (véase SocialBook).
var social: Dictionary = SocialBook.blank()
var runs_won: int = 0
## Por qué momento del despertar va (Awakening): decide qué tiene abierto.
var wake: Awakening.Stage = Awakening.Stage.ALL
## Tarjetas de Guides ya leídas.
var seen_guides: Dictionary[StringName, bool] = {}
## Incursión -> mayor dificultad ganada (1 Normal, 2 Corrupto, 3 Cataclismo).
var cleared: Dictionary[StringName, int] = {}
var best_time: float = 0.0
## Álbum: veces que ha vencido a cada enemigo y la mejor rareza (+1) que ha tenido de cada pieza.
var defeated: Dictionary[StringName, int] = {}
var found: Dictionary[StringName, int] = {}
## Jefe de la semana (WeeklyBoss).
var weekly: Dictionary = WeeklyBoss.blank()
## Bendiciones de la incursión en curso; no se guardan.
var boons: Array[StringName] = []
## Cartas de Reliquia de la incursión -> nivel; tampoco se guardan.
var relics: Dictionary[StringName, int] = {}
## Mejoras de un consumible, por su id, mientras duran; tampoco se guardan.
var brews: Array[StringName] = []
## Lo que cambia una Grieta en el propio jugador; tampoco se guarda.
var trial: Dictionary = {}


func _init() -> void:
	home.changed.connect(func() -> void: changed.emit())
	gear = {
		&"weapon_1": ItemInstance.create(ItemDB.LINEAGE), &"weapon_2": ItemInstance.create(&"axe"),
	}
	for slot in GEAR:
		if not gear.has(slot):
			gear[slot] = null
	_note_worn()


static func clean_name(raw: String) -> String:
	var clean := ""
	for character in raw.strip_edges():
		if character.unicode_at(0) >= 32 and character not in "[]<>\\":
			clean += character
	return clean.left(NAME_LENGTH).strip_edges()


# --- Nivel ------------------------------------------------------------------------------------------

## La experiencia pedida crece más deprisa que la ganada: los primeros niveles caen rápido.
static func xp_needed(for_level: int) -> int:
	return int(40.0 * pow(for_level, 1.75)) + 30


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


## Experiencia ganada en una incursión: suma el Nexo del Erudito y el descanso.
func add_run_xp(amount: int) -> void:
	add_xp(roundi(amount * run_xp_bonus()))


func run_xp_bonus() -> float:
	return 1.0 + float(Stats.sanitized(total_stats()).get(&"wisdom", 0.0)) + (RESTED_XP if rested else 0.0)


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
	return bag.size() >= bag_size()


func bag_size() -> int:
	return BAG_SIZES[bag_more]


## Lo que cuesta la siguiente ampliación; vacío si ya es la más grande.
func bag_cost() -> Dictionary:
	return EconomyManager.BAG_MORE[bag_more] if bag_more < EconomyManager.BAG_MORE.size() else {}


## Quien llama ya ha cobrado.
func widen_bag() -> void:
	bag_more = mini(bag_more + 1, BAG_SIZES.size() - 1)
	changed.emit()


func owns(item: ItemInstance) -> bool:
	return item in bag or item in gear.values()


func add_item(item: ItemInstance) -> bool:
	if bag_full():
		return false
	bag.append(item)
	Album.note_item(self, item)
	changed.emit()
	return true


## Ordena la bolsa: por rareza (y luego nivel) o por nivel (y luego rareza).
func sort_bag(by_level: bool) -> void:
	bag.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		var left := [a.item_level, a.rarity] if by_level else [a.rarity, a.item_level]
		var right := [b.item_level, b.rarity] if by_level else [b.rarity, b.item_level]
		if left != right:
			return left[0] > right[0] or (left[0] == right[0] and left[1] > right[1])
		return a.data().slot < b.data().slot or (a.data().slot == b.data().slot and a.upgrade > b.upgrade))
	changed.emit()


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
	if slot == &"":
		slot = Outfit.slot_for(self, item)
	if slot == &"" or not fits(item, slot):
		return false
	bag.erase(item)
	if gear[slot] != null:
		bag.append(gear[slot])
	gear[slot] = item
	if set_counts().values().any(func(count: int) -> bool: return count >= 4):
		feats[&"suit"] = 1
		_check_titles()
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


func add_consumable(id: StringName, amount: int = 1) -> void:
	consumables[id] = ItemCatalog.stack(ItemCatalog.CONSUMABLE, consumables.get(id, 0), amount, id)
	changed.emit()


## Pone un consumible en un atajo; si ya estaba en otro, se cambian el sitio.
func set_quick(slot: int, id: StringName) -> void:
	if slot < 0 or slot >= quick.size() or not ItemDB.CONSUMABLES.has(id):
		return
	if id in quick:
		quick[quick.find(id)] = quick[slot]
	quick[slot] = id
	changed.emit()


func add_rune(id: StringName) -> void:
	runes[id] = ItemCatalog.stack(ItemCatalog.RUNE, runes.get(id, 0), 1)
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


func unsocket_rune(item: ItemInstance, index: int) -> bool:
	if index < 0 or index >= item.runes.size() or item.runes[index] == &"":
		return false
	runes[item.runes[index]] = runes.get(item.runes[index], 0) + 1
	item.runes[index] = &""
	changed.emit()
	return true


## La raza se elige una vez, antes de empezar: después es la tuya para siempre.
func race_is_set() -> bool:
	return wake > Awakening.Stage.NEW


## La primera arma es siempre la de linaje. La segunda es la que recomienda la raza mientras no haya otra ganada.
func adopt_race(id: StringName) -> void:
	race = id
	var second := gear[&"weapon_2"]
	if level == 1 and bag.is_empty() and second.score() <= 100.0:
		gear[&"weapon_2"] = ItemInstance.create(RaceDB.get_race(id).second_weapon)
	_note_worn()
	changed.emit()


## Poder de Equipo: la media de lo puesto, contando los huecos vacíos. Las piezas grandes pesan el doble.
func gear_power() -> int:
	var total := 0.0
	var weight := 0.0
	for slot in GEAR:
		var share := 1.0 if SLOT_OF[slot] < ItemData.Slot.HELM else ItemData.SMALL_SHARE
		weight += share
		if gear[slot] != null:
			total += gear[slot].power() * share
	return roundi(total / weight)


# --- Suma final -------------------------------------------------------------------------------------

func total_stats() -> Dictionary:
	var total := { &"power": 0.03 * (level - 1), &"health": 0.04 * (level - 1), &"crit": 0.05 }
	for slot in GEAR:
		if gear[slot] != null:
			Stats.add(total, gear[slot].stats())
	Stats.add(total, ItemDB.set_bonus(set_counts()))
	Stats.add(total, Talents.stats(talents))
	if food != &"":
		Stats.add(total, ItemDB.FOODS[food].stats)
	Stats.add(total, PetDB.stats(pet, pet_level(pet), hearts(pet)))
	for id in brews:
		Stats.add(total, ItemDB.CONSUMABLES[id].stats)
	for id in boons:
		Stats.add(total, Boons.ALL[id].stats)
	Stats.add(total, Relics.stats(relics))
	Stats.add(total, trial)
	return total


## Lo que ven los demás jugadores y usa el servidor.
func loadout() -> Dictionary:
	var stats := total_stats()
	var rune_effects := { "echo": stats.get(&"echo_hit", 0.0), "gravity": stats.get(&"gravity", 0.0) }
	return {
		"name": player_name, "tag": str(social.tag), "level": level, "stats": Stats.sanitized(stats), "runes": rune_effects,
		"weapons": [String(gear[&"weapon_1"].data().weapon_id), String(gear[&"weapon_2"].data().weapon_id)],
		"temper": [gear[&"weapon_1"].upgrade, gear[&"weapon_2"].upgrade],
		"appearance": appearance(), "relics": counts(relics), "look": plain(outfit()), "title": String(title), "pet": String(pet), "pet_level": pet_level(pet), "pet_bond": hearts(pet), "seals": Seals.count(self),
		"nexus": gear[&"nexus"].rarity if gear[&"nexus"] != null else -1,
	}


# --- Transfiguración --------------------------------------------------------------------------------

## Qué se ve en un hueco: otra pieza que ya se haya tenido, Suit.HIDDEN, o vacío para ver la que se lleva. Solo cambia el aspecto.
func disguise(slot: StringName, id: StringName) -> bool:
	if id != &"" and id != Suit.HIDDEN and (not found.has(id) or not Suit.suits(slot, id)):
		return false
	if id == Suit.HIDDEN and not Suit.SEEN.has(slot):
		return false
	guise[slot] = id
	if id == &"":
		guise.erase(slot)
	changed.emit()
	return true


## Cosméticos y piezas que se ven, listo para CharacterVisual.dress y para viajar por la red.
func outfit() -> Dictionary[StringName, StringName]:
	var out := look.duplicate()
	for slot in Suit.SEEN:
		var shown: StringName = guise.get(slot, &"")
		if shown == &"" and gear[slot] != null:
			shown = gear[slot].base_id
		if shown != &"" and shown != Suit.HIDDEN:
			out[Suit.SEEN[slot]] = shown
	return out


# --- Apariencia y mascotas ---------------------------------------------------------------------------

## Aspecto de la raza actual.
func appearance() -> Dictionary:
	return Appearance.read(appearances.get(race), race)


func restyle(look: Dictionary) -> void:
	appearances[race] = Appearance.read(look, race)
	changed.emit()


func own_cosmetic(id: StringName) -> void:
	if id not in cosmetics:
		cosmetics.append(id)
	wear(id)


## Pone un cosmético propio; si ya lo llevaba, se lo quita (la estela solo se cambia).
func wear(id: StringName) -> void:
	if id not in cosmetics or not Cosmetics.ALL.has(id):
		return
	var kind: StringName = Cosmetics.ALL[id].kind
	if look.get(kind, &"") == id:
		look[kind] = &"aether" if kind == &"trail" else &""
	else:
		look[kind] = id
	changed.emit()


func pet_level(id: StringName) -> int:
	return PetDB.level_for(pets.get(id, 0))


func hearts(id: StringName) -> int:
	return PetDB.hearts(bonds.get(id, 0))


## Una caricia al día por mascota suma afinidad; devuelve si hoy contaba.
func caress(id: StringName) -> bool:
	if not pets.has(id) or caressed.get(id, 0) == Contracts.today():
		return false
	caressed[id] = Contracts.today()
	_grow_fond(id, PetDB.CARESS_POINTS)
	changed.emit()
	return true


func _grow_fond(id: StringName, points: int) -> void:
	bonds[id] = mini(PetDB.HEART_POINTS * PetDB.HEARTS, bonds.get(id, 0) + points)


func add_egg(id: StringName) -> void:
	eggs[id] = eggs.get(id, 0) + 1
	changed.emit()


func pet_form(id: StringName) -> int:
	return PetDB.form(pet_level(id), hearts(id))


## Da de comer cosecha: lo raro alimenta más. Devuelve si lo ha comido.
func feed_crop(id: StringName, crop: StringName) -> bool:
	var tier: int = HomeState.CROPS.get(crop, {}).get("tier", 0)
	if tier == 0 or not pets.has(id) or PetDB.grown(pet_level(id), hearts(id)):
		return false
	var cost := PetDB.CROPS_PER_MEAL[tier - 1]
	if materials.get(crop, 0) < cost:
		return false
	materials[crop] -= cost
	pets[id] += PetDB.MEAL[tier - 1]
	_grow_fond(id, PetDB.MEAL[tier - 1])
	changed.emit()
	return true


## La que va contigo ha ayudado a vencer a un jefe.
func pet_triumph() -> void:
	if pets.has(pet):
		_grow_fond(pet, PetDB.TRIUMPH_POINTS)


## Abre un huevo: nace la mascota y sale contigo. Si ya la tenías, deja golosinas.
func hatch(id: StringName) -> bool:
	if eggs.get(id, 0) <= 0 or PetDB.needs_nest(id):
		return false
	eggs[id] -= 1
	return born(id)


## Un Huevo de Eco, de la mochila al nido del establo.
func warm_egg(id: StringName) -> bool:
	if eggs.get(id, 0) <= 0 or not home.incubate(id):
		return false
	eggs[id] -= 1
	changed.emit()
	return true


## Nace; si ya la tenías, deja golosinas.
func born(id: StringName) -> bool:
	if not PetDB.ALL.has(id):
		return false
	if pets.has(id):
		treats += 4
	else:
		pets[id] = 0
		pet = id
	changed.emit()
	return true


func call_pet(id: StringName) -> void:
	if id == &"" or pets.has(id):
		pet = &"" if pet == id else id
		changed.emit()


func feed_pet(id: StringName) -> bool:
	if treats <= 0 or not pets.has(id) or (pet_level(id) >= PetDB.MAX_LEVEL and hearts(id) >= PetDB.HEARTS):
		return false
	treats -= 1
	pets[id] += 1
	_grow_fond(id, PetDB.FEED_POINTS)
	changed.emit()
	return true


# --- Contratos --------------------------------------------------------------------------------------

func track(goal: StringName, amount: int = 1) -> void:
	if goal in Titles.COUNTED:
		feats[goal] = feats.get(goal, 0) + amount
	_advance_story(goal, amount)
	Awakening.achieved(self, goal)
	_check_titles()
	for contract in Contracts.current():
		if contract.goal != goal:
			continue
		var before: int = contracts.get(contract.key, 0)
		if before < 0 or before >= contract.count:
			continue
		contracts[contract.key] = mini(contract.count, before + amount)
		if contracts[contract.key] >= contract.count:
			contract_done.emit(contract)


func _check_titles() -> void:
	for id in Titles.grant(self):
		title_won.emit(id)


## Historia: un encargo tras otro. Los que miran un logro ya hecho se cumplen solos.
func _advance_story(goal: StringName, amount: int) -> void:
	var step := Story.current(self)
	if step.is_empty() or step.goal != goal or chapter_count >= int(step.count):
		return
	# Los recuerdos se cuentan mirando los que tiene, también los de antes del encargo.
	if step.get("done", "") == "memories":
		if memories.size() == int(step.count):
			story_ready.emit(step)
		return
	chapter_count = mini(int(step.count), chapter_count + amount)
	if chapter_count >= int(step.count):
		story_ready.emit(step)
	changed.emit()


## Da por cerrado el capítulo; la recompensa la entrega Story.claim.
func next_chapter() -> void:
	chapter += 1
	chapter_count = 0
	changed.emit()


func add_material(id: StringName, amount: int) -> void:
	materials[id] = ItemCatalog.stack(ItemCatalog.MATERIAL, materials.get(id, 0), amount)
	changed.emit()


## Materiales y monedas juntos, como los trae un ayudante.
func receive(haul: Dictionary[StringName, int]) -> void:
	for id in haul:
		if EconomyManager.MATERIALS.has(id):
			add_material(id, haul[id])
		else:
			EconomyManager.add(id, haul[id])


## Guarda la marca de una Grieta; devuelve true si es récord.
func record_rift(level: int, seconds: float) -> bool:
	rifts_won += 1
	var record: bool = not rift_best.has(level) or seconds < rift_best[level]
	if record:
		rift_best[level] = seconds
	changed.emit()
	return record


# --- Disco ------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var stored_gear := {}
	for slot in GEAR:
		stored_gear[slot] = gear[slot].to_dict() if gear[slot] != null else {}
	return {
		"version": 2, "name": player_name, "race": String(race), "level": level, "xp": xp, "talents": talents,
		"bag": bag.map(func(item: ItemInstance) -> Dictionary: return item.to_dict()), "bag_more": bag_more, "droughts": droughts, "gear": stored_gear, "runes": runes,
		"consumables": consumables, "currencies": currencies, "contracts": contracts, "food": String(food),
		"look": plain(look), "guise": plain(guise), "title": String(title), "feats": feats, "titles": titles, "pet": String(pet), "pets": pets, "eggs": eggs, "treats": treats, "social": social, "cosmetics": cosmetics, "runs_won": runs_won, "appearance": appearance(), "appearances": appearances, "wake": wake, "seenGuides": seen_guides, "cleared": cleared, "best_time": best_time,
		"quick": quick.map(func(id: StringName) -> String: return String(id)), "rested": rested, "daily": daily, "bonds": bonds, "caressed": caressed,
		"materials": materials, "home": home.to_dict(), "rift_best": rift_best, "rifts_won": rifts_won, "defeated": defeated, "found": found, "weekly": weekly, "chapter": chapter, "chapter_count": chapter_count,
		"story_last": Story.last(chapter), "story_order": Story.ORDER, "remnant": remnant, "memories": memories, "scenes": scenes, "said": said,
	}


## Partidas de antes de los doce huecos: los enemigos ya cuentan con ellos, así que Kaelen deja preparadas las piezas que faltan, de su nivel.
func _outfit_veteran() -> void:
	for slot: StringName in VETERAN:
		if gear[slot] == null and level >= VETERAN_LEVEL:
			gear[slot] = ItemInstance.create(VETERAN[slot], ItemDB.Rarity.RARE, level)
			Album.note_item(self, gear[slot])


func load_dict(raw: Dictionary) -> void:
	var old := int(raw.get("version", 1)) < 2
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
	if old:
		_modernize(raw)
	bag.clear()
	bag_more = clampi(int(raw.get("bag_more", 0)), 0, BAG_SIZES.size() - 1)
	droughts.clear()
	for id: StringName in DropTables.DROUGHTS:
		droughts[id] = clampi(int(_dictionary(raw, "droughts").get(String(id), 0)), 0, DropTables.DROUGHTS[id])
	for entry: Variant in raw.get("bag", []):
		var item := ItemInstance.from_dict(entry)
		# Un trato puede dejar la bolsa pasada: lo que sobra no se pierde.
		if item != null and bag.size() < BAG_SIZES[-1]:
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
	if not stored_gear.is_empty() and not stored_gear.has("helm"):
		_outfit_veteran()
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
	if old and float(raw.get("food_left", 0.0)) <= 0.0:
		food = &""
	cosmetics.clear()
	for entry: Variant in raw.get("cosmetics", ["aether"]):
		cosmetics.append(StringName(str(entry)))
	var stored_look := _dictionary(raw, "look")
	if old:
		stored_look = { "trail": raw.get("trail", "aether") }
	look.clear()
	for kind in Cosmetics.KINDS:
		look[kind] = Cosmetics.valid(kind, stored_look.get(String(kind), ""))
	appearances.clear()
	for id in Appearance.RACE_ORDER:
		if _dictionary(raw, "appearances").has(String(id)):
			appearances[id] = Appearance.read(raw.appearances[String(id)], id)
	if raw.get("appearance") is Dictionary and str(raw.appearance.get("race", "")) == String(race):
		appearances[race] = Appearance.read(raw.appearance, race)
	pets.clear()
	eggs.clear()
	_load_counts(_dictionary(raw, "pets"), pets, PetDB.ALL.keys())
	_load_counts(_dictionary(raw, "eggs"), eggs, PetDB.ALL.keys())
	treats = maxi(0, int(raw.get("treats", 0)))
	bonds.clear()
	caressed.clear()
	_load_counts(_dictionary(raw, "bonds"), bonds, pets.keys())
	_load_counts(_dictionary(raw, "caressed"), caressed, pets.keys())
	for id in bonds:
		bonds[id] = mini(bonds[id], PetDB.HEART_POINTS * PetDB.HEARTS)
	quick = QUICK.duplicate()
	var stored_quick: Array = raw.get("quick") if raw.get("quick") is Array else []
	for i in mini(stored_quick.size(), quick.size()):
		set_quick(i, StringName(str(stored_quick[i])))
	rested = bool(raw.get("rested", false))
	daily = { "day": clampi(int(_dictionary(raw, "daily").get("day", 0)), 0, DailyRewards.DAYS - 1), "last": maxi(0, int(_dictionary(raw, "daily").get("last", 0))) }
	social = SocialBook.restore(raw.get("social"))
	if old:
		# Antes las mascotas eran un cosmético más.
		for id in cosmetics:
			if PetDB.ALL.has(id):
				pets[id] = 0
	cosmetics.assign(cosmetics.filter(func(id: StringName) -> bool: return Cosmetics.ALL.has(id)))
	if &"aether" not in cosmetics:
		cosmetics.append(&"aether")
	pet = StringName(str(raw.get("pet", "")))
	pet = pet if pets.has(pet) else &""
	runs_won = int(raw.get("runs_won", 0))
	wake = Awakening.read(raw.get("wake"))
	seen_guides.clear()
	for id in Guides.ALL:
		if _dictionary(raw, "seenGuides").get(String(id), false):
			seen_guides[id] = true
	cleared.clear()
	_load_counts(_dictionary(raw, "cleared"), cleared, Biomes.ALL.keys())
	if runs_won > 0 and cleared.is_empty():
		cleared[&"grove"] = 1 # partidas de cuando solo existía la Arboleda
	Seals.grant(self) # quien ya los había vencido recibe lo suyo
	best_time = maxf(0.0, float(raw.get("best_time", 0.0)))
	weekly = WeeklyBoss.restore(_dictionary(raw, "weekly"))
	_load_album(raw)
	materials.clear()
	_load_counts(_dictionary(raw, "materials"), materials, EconomyManager.MATERIALS.keys())
	home.load_dict(_dictionary(raw, "home"))
	rift_best.clear()
	var marks := _dictionary(raw, "rift_best")
	for i in Biomes.DIFFICULTIES.size():
		if float(marks.get(str(i), 0.0)) > 1.0:
			rift_best[i] = float(marks[str(i)])
	rifts_won = maxi(0, int(raw.get("rifts_won", 0)))
	remnant = Remnant.read(raw.get("remnant"))
	chapter = Story.resume(raw)
	chapter_count = maxi(0, int(raw.get("chapter_count", 0)))
	_load_lore(raw)
	guise.clear()
	for slot in Suit.SEEN:
		var id := StringName(str(_dictionary(raw, "guise").get(String(slot), "")))
		if id == Suit.HIDDEN or (found.has(id) and Suit.suits(slot, id)):
			guise[slot] = id
	feats.clear()
	titles.clear()
	_load_counts(_dictionary(raw, "feats"), feats, Titles.COUNTED + ([&"suit"] as Array[StringName]))
	_load_counts(_dictionary(raw, "titles"), titles, Titles.ALL.keys())
	Titles.grant(self)
	title = StringName(str(raw.get("title", "")))
	if not Titles.earned(self, title):
		title = &""
	changed.emit()


func _load_lore(raw: Dictionary) -> void:
	memories.clear()
	scenes.clear()
	said.clear()
	_load_counts(_dictionary(raw, "memories"), memories, Memories.ids())
	_load_counts(_dictionary(raw, "scenes"), scenes, Scenes.ALL.keys())
	_load_counts(_dictionary(raw, "said"), said, HubTalk.LINES.map(func(line: Dictionary) -> StringName: return line.id))
	# Quien ya jugaba ve el prólogo, pero no todas las escenas de golpe: le esperan en la Crónica.
	if not raw.has("scenes"):
		for id in Scenes.ALL:
			if not Scenes.ALL[id].get("first", false) and Scenes.earned(self, id):
				scenes[id] = 1


func _note_worn() -> void:
	for item: ItemInstance in gear.values():
		if item != null:
			Album.note_item(self, item)


func _load_album(raw: Dictionary) -> void:
	defeated.clear()
	_load_counts(_dictionary(raw, "defeated"), defeated, EnemyData.DB.keys())
	found.clear()
	_load_counts(_dictionary(raw, "found"), found, ItemDB.ITEMS.keys())
	for id in found:
		found[id] = mini(found[id], ItemDB.RARITY_NAMES.size())
	# Partidas de antes del álbum: lo que ya se tiene y los jefes ya vencidos cuentan.
	for item in bag:
		Album.note_item(self, item)
	_note_worn()
	for place in cleared:
		var boss: StringName = Biomes.ALL[place].boss
		defeated[boss] = maxi(1, defeated.get(boss, 0))


## Partidas de la versión 1: la mejora iba de +0 a +10 y ahora de +0 a +5 con el doble de efecto.
static func _modernize(raw: Dictionary) -> void:
	var items: Array = _dictionary(raw, "gear").values()
	if raw.get("bag") is Array:
		items.append_array(raw.bag)
	for entry: Variant in items:
		if entry is Dictionary and entry.has("u"):
			entry.u = ceili(int(entry.u) / 2.0)


static func counts(source: Dictionary) -> Dictionary:
	var out := {}
	for key: StringName in source:
		out[String(key)] = int(source[key])
	return out


static func plain(source: Dictionary) -> Dictionary:
	var plain := {}
	for key: StringName in source:
		plain[String(key)] = String(source[key])
	return plain


static func _dictionary(raw: Dictionary, key: String) -> Dictionary:
	return raw[key] if raw.get(key) is Dictionary else {}


static func _load_counts(source: Dictionary, target: Dictionary, allowed: Array) -> void:
	for id: StringName in allowed:
		if source.has(String(id)):
			target[id] = maxi(0, int(source[String(id)]))
