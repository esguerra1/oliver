class_name HomeState
extends RefCounted
## La Isla del Nexo de un jugador: qué ha construido, qué crece en la huerta y qué guarda. Se guarda con la partida.
## Los tiempos son horas reales (Time.get_unix_time_from_system); si alguien retrasa o adelanta el reloj, lo plantado
## «en el futuro» empieza a contar desde ahora.

signal changed
## Se ha levantado o mejorado algo: HomeGround lo celebra.
signal built(id: StringName, level: int)

## Parcelas: dónde está cada una (el suelo lo pinta tools/world/build_island.py) y lo que cuesta cada nivel.
const PLOTS: Dictionary[StringName, Dictionary] = {
	&"cabin": { "name": "Cabaña", "at": Vector2(-190, -92), "sign": Vector2(-190, -56), "levels": [
		{ "text": "Tu casa: cofre de 10 huecos ampliable, cocina, cama y un ayudante.", "cost": { &"ambar_savia": 100, &"wood": 8, &"fiber": 4 } },
		{ "text": "Más grande: 20 huecos, librería, trofeos de tus jefes y maniquí de exhibición.", "cost": { &"ambar_savia": 380, &"lagrimas_eter": 10, &"wood": 24, &"ore": 12 } },
		{ "text": "Casa con torre de éter: 30 huecos y el salón entero.", "cost": { &"ambar_savia": 1200, &"lagrimas_eter": 25, &"wood": 48, &"ore": 32, &"fiber": 28 } } ] },
	&"farm": { "name": "Huerta", "at": Vector2(190, -62), "sign": Vector2(190, -40), "levels": [
		{ "text": "Cuatro bancales para plantar, regar y abonar lo que traigas de las mazmorras.", "cost": { &"ambar_savia": 120, &"wood": 8, &"fiber": 6 } },
		{ "text": "Molino de Éter: dos bancales más y una pieza extra en cada cosecha.", "cost": { &"ambar_savia": 510, &"lagrimas_eter": 10, &"wood": 26, &"ore": 14, &"fiber": 14 } },
		{ "text": "Luz solar: todo madura un 35% antes. Necesita Cristal Solar del Desierto de Cristal.", "cost": { &"ambar_savia": 1000, &"lagrimas_eter": 25, &"solar": 10, &"wood": 30 } } ] },
	&"craft": { "name": "Taller", "at": Vector2(-190, 108), "sign": Vector2(-190, 126), "levels": [
		{ "text": "Alambique para tus cosechas y mini-forja con un 10% de descuento.", "cost": { &"ambar_savia": 300, &"wood": 10, &"ore": 14 } },
		{ "text": "Crisol Solar: la mini-forja descuenta un 20% y aprendes a tallar runas de nivel II.", "cost": { &"ambar_savia": 1100, &"lagrimas_eter": 25, &"solar": 12, &"ore": 30 } } ] },
	&"pen": { "name": "Corral", "at": Vector2(190, 140), "sign": Vector2(190, 166), "levels": [
		{ "text": "Las mascotas que no llevas pasean aquí y te juntan regalos con el tiempo.", "cost": { &"ambar_savia": 250, &"wood": 14, &"fiber": 10 } },
		{ "text": "Nido Solar: los regalos llegan el doble de rápido y caben 10.", "cost": { &"ambar_savia": 770, &"lagrimas_eter": 15, &"solar": 8, &"fiber": 24 } } ] },
}
## Cultivos: precio de la semilla, segundos hasta madurar, piezas, lo que paga el mercader por cada una y el bioma del que
## sale la semilla. Hasta purificarlo, solo se siembra con las semillas que se encuentren allí.
const CROPS: Dictionary[StringName, Dictionary] = {
	&"wheat": { "name": "Trigo de Éter", "seed": 8, "time": 300, "yield": 3, "sell": 5, "biome": &"", "use": "Se vende, y da pan." },
	&"glow": { "name": "Hongo Luminoso", "seed": 15, "time": 1800, "yield": 3, "sell": 12, "biome": &"grove", "use": "Pociones y Bombas de Esporas." },
	&"ember": { "name": "Flor de Brasa", "seed": 22, "time": 3600, "yield": 3, "sell": 18, "biome": &"cinder", "use": "Comida de crítico y Elixir de Fuego." },
	&"salt": { "name": "Coral de Sal", "seed": 28, "time": 7200, "yield": 3, "sell": 24, "biome": &"sunken", "use": "Tónico de Escudo y golosinas." },
	&"cactus": { "name": "Cactus Solar", "seed": 45, "time": 14400, "yield": 3, "sell": 40, "biome": &"quartz", "use": "Frasco de Adrenalina." },
}
## Regado crece un 30% más deprisa; abonado da una pieza más o, con suerte, Cosecha Dorada: el doble.
const WATERED: float = 0.30
const GOLDEN: float = 0.30
const FERTILIZERS: Array[StringName] = [&"dust", &"remains"]
const BEDS: Array[Vector2] = [Vector2(130, -104), Vector2(190, -104), Vector2(130, -64), Vector2(190, -64), Vector2(130, -24), Vector2(190, -24)]
const CHEST: Array[int] = [0, 10, 20, 30]
const CHEST_STEP: int = 5
## Runas distintas del cofre: cuántas de cada una como mucho.
const RUNE_STACK: int = 99
## Cocina de la Cabaña y alambique del Taller: lo que gasta y lo que da.
const RECIPES: Array[Dictionary] = [
	{ "id": &"potion", "kind": "consumable", "name": "Poción de Vida", "icon": &"potion", "cost": { &"glow": 2, &"fiber": 1 }, "text": "Recupera el 40% de la vida." },
	{ "id": &"ether", "kind": "consumable", "name": "Frasco de Éter", "icon": &"ether", "cost": { &"glow": 3 }, "text": "Carga 40 puntos de Ultimate." },
	{ "id": &"bomb", "kind": "consumable", "name": "Bomba de Esporas", "icon": &"bomb", "cost": { &"glow": 2, &"dust": 1 }, "text": "Se lanza y ciega a los enemigos." },
	{ "id": &"tonic", "kind": "consumable", "name": "Tónico de Escudo", "icon": &"tonic", "cost": { &"salt": 1, &"ore": 2 }, "text": "Escudo de piedra durante 6 s." },
	{ "id": &"fire", "kind": "consumable", "name": "Elixir de Fuego", "icon": &"elixir_fire", "cost": { &"ember": 2, &"ore": 1 }, "text": "+15% de daño durante 20 s." },
	{ "id": &"adrenaline", "kind": "consumable", "name": "Frasco de Adrenalina", "icon": &"adrenaline", "cost": { &"cactus": 2, &"glow": 1 }, "text": "Llena la Ultimate al momento." },
	{ "id": &"bread", "kind": "food", "name": "Pan de éter", "icon": &"food_bread", "cost": { &"wheat": 5 }, "text": "Más vida en la próxima incursión." },
	{ "id": &"skewer", "kind": "food", "name": "Brocheta de brasa", "icon": &"crop_ember", "cost": { &"ember": 3, &"wheat": 2 }, "text": "Más críticos en la próxima incursión." },
	{ "id": &"stew", "kind": "food", "name": "Estofado de bestia", "icon": &"food_stew", "cost": { &"wheat": 6, &"remains": 2 }, "text": "Más poder en la próxima incursión." },
	{ "id": &"berry", "kind": "food", "name": "Moras del Velo", "icon": &"food_berry", "cost": { &"wheat": 4, &"fiber": 2 }, "text": "Más velocidad en la próxima incursión." },
	{ "id": &"mush", "kind": "food", "name": "Seta de la suerte", "icon": &"food_mush", "cost": { &"glow": 2, &"wheat": 2 }, "text": "Más suerte en la próxima incursión." },
	{ "id": &"treat", "kind": "treat", "name": "Golosina de éter", "icon": &"treat", "cost": { &"salt": 1, &"wheat": 3 }, "text": "Sube de nivel a tu mascota." },
	{ "id": &"rune", "kind": "rune", "name": "Runa al azar", "icon": &"rune_echo", "cost": { &"ore": 10, &"glow": 2, &"lagrimas_eter": 4 }, "text": "Una runa básica cualquiera." },
	{ "id": &"rune2", "kind": "rune2", "name": "Runa solar", "icon": &"rune", "level": 2, "cost": { &"solar": 5, &"glow": 3, &"lagrimas_eter": 10 }, "text": "Una runa de nivel II cualquiera." },
]
const BED_COUNT: Array[int] = [0, 4, 6, 6]
## Descuento de la mini-forja por nivel del Taller.
const FORGE_OFF: Array[float] = [0.0, 0.10, 0.20]
## Con el Invernadero Solar, los cultivos tardan esta parte.
const SOLAR_GROWTH: float = 0.65
## Corral: un regalo por mascota cada tantos segundos, y cuántos caben sin recoger.
const GIFT_TIME: int = 7200
const GIFT_CAP: int = 6
const SOLAR_GIFT_CAP: int = 10

var levels: Dictionary[StringName, int] = { &"cabin": 0, &"farm": 0, &"craft": 0, &"pen": 0 }
## Un hueco por bancal: { crop, planted, watered (cuándo; 0 = seco), fertilized } o vacío.
var beds: Array[Dictionary] = [{}, {}, {}, {}, {}, {}]
var chest: Array[ItemInstance] = []
var chest_runes: Dictionary[StringName, int] = {}
## Ampliaciones compradas del cofre.
var chest_more: int = 0
## Encargo en marcha: { who, job, started } o vacío.
var worker: Dictionary = {}
## Lo que enseña el maniquí: { race, weapon, look } o vacío.
var mannequin: Dictionary = {}
var pen_since: int = 0


static func now() -> int:
	return int(Time.get_unix_time_from_system())


# --- Construir ----------------------------------------------------------------------------------------

func next_level(id: StringName) -> Dictionary:
	var list: Array = PLOTS[id].levels
	return list[levels[id]] if levels[id] < list.size() else {}


## Quien llama ya ha cobrado.
func build(id: StringName) -> void:
	if next_level(id).is_empty():
		return
	levels[id] += 1
	if id == &"pen":
		pen_since = now()
	built.emit(id, levels[id])
	changed.emit()


## Platos que solo se cocinan en casa.
static func cooks(food: StringName) -> bool:
	return RECIPES.any(func(recipe: Dictionary) -> bool: return recipe.id == food and ItemDB.FOODS[food].has("cost"))


func bed_count() -> int:
	return BED_COUNT[levels[&"farm"]]


## Segundos que tarda aquí un cultivo.
func crop_time(crop: StringName) -> int:
	return int(int(CROPS[crop].time) * (SOLAR_GROWTH if levels[&"farm"] >= 3 else 1.0))


func forge_off() -> float:
	return FORGE_OFF[levels[&"craft"]]


func gift_cap() -> int:
	return SOLAR_GIFT_CAP if levels[&"pen"] >= 2 else GIFT_CAP


func chest_size() -> int:
	return 0 if levels[&"cabin"] == 0 else CHEST[levels[&"cabin"]] + chest_more * CHEST_STEP


## Lo que cuesta el siguiente tramo del cofre; vacío si ya no crece más.
func chest_cost() -> Dictionary:
	return EconomyManager.CHEST_MORE[chest_more] if levels[&"cabin"] > 0 and chest_more < EconomyManager.CHEST_MORE.size() else {}


## Quien llama ya ha cobrado.
func widen_chest() -> void:
	chest_more = mini(chest_more + 1, EconomyManager.CHEST_MORE.size())
	changed.emit()


# --- Huerta -------------------------------------------------------------------------------------------

## Lo que cuesta sembrar: una semilla si se tiene; si no, ámbar, siempre que su bioma esté purificado. Vacío: no se puede.
static func seed_cost(crop: StringName, profile: PlayerProfile) -> Dictionary:
	var grain := StringName("seed_%s" % crop)
	if EconomyManager.amount(grain) > 0:
		return { grain: 1 }
	var biome: StringName = CROPS[crop].biome
	return { EconomyManager.AMBER: int(CROPS[crop].seed) } if biome == &"" or profile.cleared.has(biome) else {}


## El abono que se tiene, el más abundante; vacío si ninguno.
static func compost() -> StringName:
	var best: StringName = &""
	for id in FERTILIZERS:
		if EconomyManager.amount(id) > (EconomyManager.amount(best) if best != &"" else 0):
			best = id
	return best


func plant(bed: int, crop: StringName) -> bool:
	if bed < 0 or bed >= bed_count() or not beds[bed].is_empty() or not CROPS.has(crop):
		return false
	beds[bed] = { "crop": crop, "planted": now(), "watered": 0, "fertilized": false }
	changed.emit()
	return true


## Segundos que faltan; 0 = lista; -1 = vacío.
func left(bed: int) -> int:
	if beds[bed].is_empty():
		return -1
	var bonus := WATERED if int(beds[bed].watered) > 0 else 0.0
	return maxi(0, ceili((crop_time(beds[bed].crop) - _grown(bed)) / (1.0 + bonus)))


## Segundos de crecimiento acumulados. Lo regado cuenta más, pero solo desde que se regó.
func _grown(bed: int) -> float:
	var entry := beds[bed]
	for key: String in ["planted", "watered"]:
		entry[key] = mini(int(entry[key]), now())
	return now() - int(entry.planted) + (WATERED * (now() - int(entry.watered)) if int(entry.watered) > 0 else 0.0)


## De 0 a 1; 0 si está vacío.
func progress(bed: int) -> float:
	return 0.0 if beds[bed].is_empty() else clampf(_grown(bed) / maxf(1.0, crop_time(beds[bed].crop)), 0.0, 1.0)


func can_water(bed: int) -> bool:
	return left(bed) > 0 and int(beds[bed].watered) == 0


func water(bed: int) -> bool:
	if not can_water(bed):
		return false
	beds[bed].watered = now()
	changed.emit()
	return true


## La Lluvia de Éter riega todo; devuelve cuántos bancales estaban secos.
func rain() -> int:
	return range(beds.size()).filter(water).size()


func can_fertilize(bed: int) -> bool:
	return left(bed) > 0 and not beds[bed].fertilized


## Quien llama ya ha gastado el abono.
func fertilize(bed: int) -> bool:
	if not can_fertilize(bed):
		return false
	beds[bed].fertilized = true
	changed.emit()
	return true


## 0 brote, 1 a medias, 2 madura.
func stage(bed: int) -> int:
	var remaining := left(bed)
	return 2 if remaining == 0 else 1 if remaining < crop_time(beds[bed].crop) / 2 else 0


## Vacía el bancal y devuelve { crop, amount, golden }; vacío si aún no está. Lo maduro espera sin marchitarse.
func harvest(bed: int) -> Dictionary:
	if left(bed) != 0:
		return {}
	var crop: StringName = beds[bed].crop
	var amount := int(CROPS[crop].yield) + (1 if levels[&"farm"] >= 2 else 0)
	var golden: bool = beds[bed].fertilized and randf() < GOLDEN
	amount = amount * 2 if golden else amount + int(beds[bed].fertilized)
	beds[bed] = {}
	changed.emit()
	return { "crop": crop, "amount": amount, "golden": golden }


# --- Corral -------------------------------------------------------------------------------------------

func gifts(animals: int) -> int:
	if levels[&"pen"] == 0 or animals <= 0:
		return 0
	if pen_since > now() or pen_since <= 0:
		pen_since = now()
	return mini(gift_cap(), (now() - pen_since) * animals * (2 if levels[&"pen"] >= 2 else 1) / GIFT_TIME)


func empty_pen() -> void:
	pen_since = now()
	changed.emit()


# --- Lo que ven las visitas ---------------------------------------------------------------------------

func view(profile: PlayerProfile) -> Dictionary:
	var plants: Array = []
	for i in bed_count():
		plants.append([] if beds[i].is_empty() else [String(beds[i].crop), stage(i), int(int(beds[i].watered) > 0), int(beds[i].fertilized)])
	var animals: Array = []
	for id in profile.pets:
		if id != profile.pet:
			animals.append([String(id), profile.pet_level(id)])
	return read_view({ "name": profile.player_name, "levels": levels, "beds": plants, "pets": animals, "mannequin": mannequin, "worker": String(Workers.at_home(self)),
			"trophies": profile.cleared.keys().map(func(id: StringName) -> String: return String(id)) })


## Valida una vista ajena; siempre devuelve todos los campos.
static func read_view(raw: Dictionary) -> Dictionary:
	var out := { "name": PlayerProfile.clean_name(str(raw.get("name", ""))), "levels": {}, "beds": [], "pets": [], "mannequin": {}, "trophies": [], "worker": "" }
	var stored: Dictionary = raw.get("levels") if raw.get("levels") is Dictionary else {}
	for id in PLOTS:
		out.levels[String(id)] = clampi(int(stored.get(id, stored.get(String(id), 0))), 0, PLOTS[id].levels.size())
	if raw.get("beds") is Array:
		for entry: Variant in (raw.beds as Array).slice(0, BEDS.size()):
			var good: bool = entry is Array and entry.size() >= 2 and CROPS.has(StringName(str(entry[0])))
			# Los dos últimos no los manda quien aún juega con una versión anterior.
			out.beds.append([str(entry[0]), clampi(int(entry[1]), 0, 2), int(entry.size() > 2 and bool(entry[2])), int(entry.size() > 3 and bool(entry[3]))] if good else [])
	if raw.get("pets") is Array:
		for entry: Variant in (raw.pets as Array).slice(0, PetDB.ALL.size()):
			if entry is Array and entry.size() == 2 and PetDB.ALL.has(StringName(str(entry[0]))):
				out.pets.append([str(entry[0]), clampi(int(entry[1]), 1, PetDB.MAX_LEVEL)])
	out.worker = str(raw.get("worker", "")) if Workers.WHO.has(StringName(str(raw.get("worker", "")))) else ""
	if raw.get("mannequin") is Dictionary:
		out.mannequin = read_mannequin(raw.mannequin)
	if raw.get("trophies") is Array:
		for entry: Variant in (raw.trophies as Array).slice(0, Biomes.ALL.size()):
			if Biomes.ALL.has(StringName(str(entry))) and str(entry) not in out.trophies:
				out.trophies.append(str(entry))
	return out


static func read_mannequin(raw: Dictionary) -> Dictionary:
	if raw.is_empty():
		return {}
	var weapon := StringName(str(raw.get("weapon", "")))
	var look := {}
	var worn: Dictionary = raw.get("look") if raw.get("look") is Dictionary else {}
	for kind in Cosmetics.KINDS:
		look[String(kind)] = String(Cosmetics.valid(kind, worn.get(String(kind), "")))
	var race := RaceDB.get_race(StringName(str(raw.get("race", "")))).id
	return { "race": String(race), "a": Appearance.pack(Appearance.unpack(raw.get("a", ""), race)), "weapon": String(weapon) if ItemDB.WEAPONS.has(weapon) else "", "look": look }


# --- Disco --------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var kept := {}
	for id in levels:
		kept[String(id)] = levels[id]
	return { "levels": kept, "beds": beds.map(func(bed: Dictionary) -> Dictionary: return {} if bed.is_empty() else { "crop": String(bed.crop), "planted": bed.planted, "watered": bed.watered, "fertilized": bed.fertilized }),
			"chest": chest.map(func(item: ItemInstance) -> Dictionary: return item.to_dict()), "mannequin": mannequin, "pen_since": pen_since,
			"runes": PlayerProfile.counts(chest_runes), "chest_more": chest_more, "worker": Workers.save(worker) }


func load_dict(raw: Dictionary) -> void:
	var stored: Dictionary = raw.get("levels") if raw.get("levels") is Dictionary else {}
	for id in PLOTS:
		levels[id] = clampi(int(stored.get(String(id), 0)), 0, PLOTS[id].levels.size())
	var plants: Array = raw.get("beds") if raw.get("beds") is Array else []
	for i in beds.size():
		var entry: Variant = plants[i] if i < plants.size() else {}
		beds[i] = {}
		if entry is Dictionary and CROPS.has(StringName(str(entry.get("crop", "")))):
			beds[i] = { "crop": StringName(str(entry.crop)), "planted": maxi(0, int(entry.get("planted", 0))),
					"watered": maxi(0, int(entry.get("watered", 0))), "fertilized": bool(entry.get("fertilized", false)) }
	chest.clear()
	if raw.get("chest") is Array:
		for entry: Variant in raw.chest:
			var item := ItemInstance.from_dict(entry)
			if item != null and chest.size() < CHEST[-1] + EconomyManager.CHEST_MORE.size() * CHEST_STEP:
				chest.append(item)
	mannequin = read_mannequin(raw.get("mannequin") if raw.get("mannequin") is Dictionary else {})
	pen_since = maxi(0, int(raw.get("pen_since", 0)))
	chest_more = clampi(int(raw.get("chest_more", 0)), 0, EconomyManager.CHEST_MORE.size())
	chest_runes.clear()
	var stones: Dictionary = raw.get("runes") if raw.get("runes") is Dictionary else {}
	for id: Variant in stones:
		if ItemDB.RUNES.has(StringName(str(id))) and int(stones[id]) > 0:
			chest_runes[StringName(str(id))] = mini(int(stones[id]), RUNE_STACK)
	worker = Workers.read(raw.get("worker"))
