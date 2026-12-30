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
		{ "text": "Tu casa, con interior propio: cofre personal de 10 huecos y chimenea.", "cost": { &"ambar_savia": 100, &"wood": 8, &"fiber": 4 } },
		{ "text": "Más grande: 20 huecos, librería, trofeos de tus jefes y maniquí de exhibición.", "cost": { &"ambar_savia": 450, &"wood": 24, &"ore": 12 } },
		{ "text": "Casa con torre de éter: 30 huecos y el salón entero.", "cost": { &"ambar_savia": 1400, &"wood": 48, &"ore": 32, &"fiber": 28 } } ] },
	&"farm": { "name": "Huerta", "at": Vector2(190, -62), "sign": Vector2(190, -40), "levels": [
		{ "text": "Cuatro bancales para Trigo de Éter, Hierba de Sal y Hongo Luminoso.", "cost": { &"ambar_savia": 120, &"wood": 8, &"fiber": 6 } },
		{ "text": "Molino de Éter: dos bancales más y una pieza extra en cada cosecha.", "cost": { &"ambar_savia": 600, &"wood": 26, &"ore": 14, &"fiber": 14 } },
		{ "text": "Luz solar: todo madura un 35% antes. Necesita Cristal Solar del Desierto de Cristal.", "cost": { &"ambar_savia": 1200, &"solar": 10, &"wood": 30 } } ] },
	&"craft": { "name": "Taller", "at": Vector2(-190, 108), "sign": Vector2(-190, 126), "levels": [
		{ "text": "Alambique para tus cosechas y mini-forja con un 10% de descuento.", "cost": { &"ambar_savia": 300, &"wood": 10, &"ore": 14 } },
		{ "text": "Crisol Solar: la mini-forja descuenta un 20% y aprendes a tallar runas de nivel II.", "cost": { &"ambar_savia": 1300, &"solar": 12, &"ore": 30 } } ] },
	&"pen": { "name": "Corral", "at": Vector2(190, 140), "sign": Vector2(190, 166), "levels": [
		{ "text": "Las mascotas que no llevas pasean aquí y te juntan regalos con el tiempo.", "cost": { &"ambar_savia": 250, &"wood": 14, &"fiber": 10 } },
		{ "text": "Nido Solar: los regalos llegan el doble de rápido y caben 10.", "cost": { &"ambar_savia": 900, &"solar": 8, &"fiber": 24 } } ] },
}
## Cultivos: semilla, segundos hasta madurar, piezas y lo que paga el mercader por cada una.
const CROPS: Dictionary[StringName, Dictionary] = {
	&"wheat": { "name": "Trigo de Éter", "seed": 8, "time": 300, "yield": 3, "sell": 5 },
	&"salt": { "name": "Hierba de Sal", "seed": 15, "time": 1800, "yield": 3, "sell": 12 },
	&"glow": { "name": "Hongo Luminoso", "seed": 30, "time": 14400, "yield": 3, "sell": 30 },
}
const BEDS: Array[Vector2] = [Vector2(130, -104), Vector2(190, -104), Vector2(130, -64), Vector2(190, -64), Vector2(130, -24), Vector2(190, -24)]
const CHEST: Array[int] = [0, 10, 20, 30]
## Alambique: lo que gasta y lo que da.
const RECIPES: Array[Dictionary] = [
	{ "id": &"potion", "kind": "consumable", "name": "Poción de Vida", "icon": &"potion", "cost": { &"salt": 2, &"fiber": 1 }, "text": "Recupera el 40% de la vida." },
	{ "id": &"ether", "kind": "consumable", "name": "Frasco de Éter", "icon": &"ether", "cost": { &"glow": 1, &"salt": 1 }, "text": "Carga 40 puntos de Ultimate." },
	{ "id": &"stew", "kind": "food", "name": "Estofado de bestia", "icon": &"food_stew", "cost": { &"wheat": 4, &"salt": 1 }, "text": "Más poder en la próxima incursión." },
	{ "id": &"berry", "kind": "food", "name": "Moras del Velo", "icon": &"food_berry", "cost": { &"wheat": 4, &"fiber": 2 }, "text": "Más velocidad en la próxima incursión." },
	{ "id": &"mush", "kind": "food", "name": "Seta de la suerte", "icon": &"food_mush", "cost": { &"glow": 2, &"wheat": 2 }, "text": "Más suerte en la próxima incursión." },
	{ "id": &"treat", "kind": "treat", "name": "Golosina de éter", "icon": &"treat", "cost": { &"wheat": 5, &"glow": 1 }, "text": "Sube de nivel a tu mascota." },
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
## Un hueco por bancal: { crop, planted } o vacío.
var beds: Array[Dictionary] = [{}, {}, {}, {}, {}, {}]
var chest: Array[ItemInstance] = []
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
	return CHEST[levels[&"cabin"]]


# --- Huerta -------------------------------------------------------------------------------------------

func plant(bed: int, crop: StringName) -> bool:
	if bed < 0 or bed >= bed_count() or not beds[bed].is_empty() or not CROPS.has(crop):
		return false
	beds[bed] = { "crop": crop, "planted": now() }
	changed.emit()
	return true


## Segundos que faltan; 0 = lista; -1 = vacío.
func left(bed: int) -> int:
	if beds[bed].is_empty():
		return -1
	if int(beds[bed].planted) > now():
		beds[bed].planted = now()
	return maxi(0, crop_time(beds[bed].crop) - (now() - int(beds[bed].planted)))


## 0 brote, 1 a medias, 2 madura.
func stage(bed: int) -> int:
	var remaining := left(bed)
	return 2 if remaining == 0 else 1 if remaining < crop_time(beds[bed].crop) / 2 else 0


## Vacía el bancal y devuelve { crop, amount }; vacío si aún no está.
func harvest(bed: int) -> Dictionary:
	if left(bed) != 0:
		return {}
	var crop: StringName = beds[bed].crop
	beds[bed] = {}
	changed.emit()
	return { "crop": crop, "amount": int(CROPS[crop].yield) + (1 if levels[&"farm"] >= 2 else 0) }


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
		plants.append([] if beds[i].is_empty() else [String(beds[i].crop), stage(i)])
	var animals: Array = []
	for id in profile.pets:
		if id != profile.pet:
			animals.append([String(id), profile.pet_level(id)])
	return read_view({ "name": profile.player_name, "levels": levels, "beds": plants, "pets": animals, "mannequin": mannequin,
			"trophies": profile.cleared.keys().map(func(id: StringName) -> String: return String(id)) })


## Valida una vista ajena; siempre devuelve todos los campos.
static func read_view(raw: Dictionary) -> Dictionary:
	var out := { "name": PlayerProfile.clean_name(str(raw.get("name", ""))), "levels": {}, "beds": [], "pets": [], "mannequin": {}, "trophies": [] }
	var stored: Dictionary = raw.get("levels") if raw.get("levels") is Dictionary else {}
	for id in PLOTS:
		out.levels[String(id)] = clampi(int(stored.get(id, stored.get(String(id), 0))), 0, PLOTS[id].levels.size())
	if raw.get("beds") is Array:
		for entry: Variant in (raw.beds as Array).slice(0, BEDS.size()):
			var good: bool = entry is Array and entry.size() == 2 and CROPS.has(StringName(str(entry[0])))
			out.beds.append([str(entry[0]), clampi(int(entry[1]), 0, 2)] if good else [])
	if raw.get("pets") is Array:
		for entry: Variant in (raw.pets as Array).slice(0, PetDB.ALL.size()):
			if entry is Array and entry.size() == 2 and PetDB.ALL.has(StringName(str(entry[0]))):
				out.pets.append([str(entry[0]), clampi(int(entry[1]), 1, PetDB.MAX_LEVEL)])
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
	return { "levels": kept, "beds": beds.map(func(bed: Dictionary) -> Dictionary: return {} if bed.is_empty() else { "crop": String(bed.crop), "planted": bed.planted }),
			"chest": chest.map(func(item: ItemInstance) -> Dictionary: return item.to_dict()), "mannequin": mannequin, "pen_since": pen_since }


func load_dict(raw: Dictionary) -> void:
	var stored: Dictionary = raw.get("levels") if raw.get("levels") is Dictionary else {}
	for id in PLOTS:
		levels[id] = clampi(int(stored.get(String(id), 0)), 0, PLOTS[id].levels.size())
	var plants: Array = raw.get("beds") if raw.get("beds") is Array else []
	for i in beds.size():
		var entry: Variant = plants[i] if i < plants.size() else {}
		beds[i] = {}
		if entry is Dictionary and CROPS.has(StringName(str(entry.get("crop", "")))):
			beds[i] = { "crop": StringName(str(entry.crop)), "planted": maxi(0, int(entry.get("planted", 0))) }
	chest.clear()
	if raw.get("chest") is Array:
		for entry: Variant in raw.chest:
			var item := ItemInstance.from_dict(entry)
			if item != null and chest.size() < CHEST[-1]:
				chest.append(item)
	mannequin = read_mannequin(raw.get("mannequin") if raw.get("mannequin") is Dictionary else {})
	pen_since = maxi(0, int(raw.get("pen_since", 0)))
