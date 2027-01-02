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
	&"cabin": { "name": "Cabaña", "at": Vector2(-20, -76), "sign": Vector2(-20, -60), "levels": [
		{ "text": "Tu casa: cofre de 10 huecos ampliable, cocina, cama y un ayudante.", "cost": { &"ambar_savia": 100, &"wood": 8, &"fiber": 4 } },
		{ "text": "Más grande: 20 huecos, librería, trofeos de tus jefes y maniquí de exhibición.", "cost": { &"ambar_savia": 750, &"lagrimas_eter": 10, &"wood": 24, &"ore": 12 } },
		{ "text": "Casa con torre de éter: 30 huecos y el salón entero.", "cost": { &"ambar_savia": 2600, &"lagrimas_eter": 25, &"wood": 48, &"ore": 32, &"fiber": 28 } } ] },
	&"farm": { "name": "Huerta", "at": Vector2(330, -120), "sign": Vector2(170, -112), "levels": [
		{ "text": "Cuatro bancales y un pozo. Terminar una incursión hace madurar lo más sencillo.", "cost": { &"ambar_savia": 120, &"wood": 8, &"fiber": 6 } },
		{ "text": "Molino de Éter: dos bancales más y una pieza extra en cada cosecha.", "cost": { &"ambar_savia": 900, &"lagrimas_eter": 10, &"wood": 26, &"ore": 14, &"fiber": 14 } },
		{ "text": "Luz solar: todo madura un 35% antes. Necesita Cristal Solar del Desierto de Cristal.", "cost": { &"ambar_savia": 2200, &"lagrimas_eter": 25, &"solar": 10, &"wood": 30 } } ] },
	&"craft": { "name": "Taller", "at": Vector2(-176, 232), "sign": Vector2(-176, 236), "levels": [
		{ "text": "Alambique para tus cosechas y mini-forja con un 10% de descuento.", "cost": { &"ambar_savia": 300, &"wood": 10, &"ore": 14 } },
		{ "text": "Crisol Solar: la mini-forja descuenta un 20% y aprendes a tallar runas de nivel II.", "cost": { &"ambar_savia": 2400, &"lagrimas_eter": 25, &"solar": 12, &"ore": 30 } } ] },
	&"pen": { "name": "Establo", "at": Vector2(-430, 20), "sign": Vector2(-440, 20), "levels": [
		{ "text": "Hasta cuatro mascotas viven aquí y te juntan regalos. Con su nido para los Huevos de Eco.", "cost": { &"ambar_savia": 250, &"wood": 14, &"fiber": 10 } },
		{ "text": "Establo grande: los regalos llegan el doble de rápido y caben 10.", "cost": { &"ambar_savia": 1600, &"lagrimas_eter": 15, &"solar": 8, &"fiber": 24 } } ] },
}
## Cultivos: segundos hasta madurar, piezas y el bioma del que sale la semilla (los precios, en ItemCatalog). Hasta purificarlo, solo se siembra con las semillas que se encuentren allí.
## tier: 1, de minutos, y madura al acabar una incursión; 2, de una o dos horas, para los caldos; 3, de media noche, y solo nace de una semilla mutada
## (MUTATIONS). sky: cuándo muta hacia ella lo que se cosecha.
const CROPS: Dictionary[StringName, Dictionary] = {
	&"wheat": { "name": "Trigo de Éter", "tier": 1, "time": 300, "yield": 3, "biome": &"", "use": "Se vende, y da pan." },
	&"glow": { "name": "Hongo Luminoso", "tier": 1, "time": 900, "yield": 3, "biome": &"grove", "use": "Pociones, Bombas de Esporas y caldos." },
	&"ember": { "name": "Flor de Brasa", "tier": 2, "time": 3600, "yield": 3, "biome": &"cinder", "use": "Caldo de rescoldo y Elixir de Fuego." },
	&"salt": { "name": "Coral de Sal", "tier": 2, "time": 5400, "yield": 3, "biome": &"sunken", "use": "Caldo de arrecife y Tónico de Escudo." },
	&"cactus": { "name": "Cactus Solar", "tier": 2, "time": 7200, "yield": 2, "biome": &"quartz", "use": "Caldo del mediodía y Frasco de Adrenalina." },
	&"stormbloom": { "name": "Flor de Tormenta", "tier": 3, "time": 21600, "yield": 1, "biome": &"", "sky": &"rain", "use": "Tormenta Embotellada.", "how": "Puede nacer al cosechar algo de una hora o más mientras llueve." },
	&"moonroot": { "name": "Raíz Lunar", "tier": 3, "time": 28800, "yield": 1, "biome": &"", "sky": &"night", "use": "Elixir de Raíz Lunar.", "how": "Puede nacer al cosechar algo de una hora o más de noche." },
	&"sunheart": { "name": "Corazón de Sol", "tier": 3, "time": 43200, "yield": 1, "biome": &"", "sky": &"day", "use": "Sol en Frasco.", "how": "Puede nacer al cosechar de día algo de una hora o más, abonado." },
}
## Mutar: suerte en cada cosecha de segundo escalón, y a la cuánta es segura.
const MUTATION: float = 0.12
const MUTATION_SURE: int = 10
## Riego de un amigo: parte de lo que falta que adelanta, una vez al día cada uno, y lo que se le agradece en ámbar.
const FRIEND_WATER: float = 0.15
const THANKS: int = 40
const THANKS_A_DAY: int = 5
## Regado crece un 30% más deprisa; abonado da una pieza más o, con suerte, Cosecha Dorada: el doble.
const WATERED: float = 0.30
const GOLDEN: float = 0.30
const FERTILIZERS: Array[StringName] = [&"dust", &"remains"]
const BEDS: Array[Vector2] = [Vector2(208, -184), Vector2(330, -184), Vector2(208, -56), Vector2(330, -56), Vector2(452, -184), Vector2(452, -56)]
const CHEST: Array[int] = [0, 10, 20, 30]
const CHEST_STEP: int = 5
## Runas distintas del cofre: cuántas de cada una como mucho.
const RUNE_STACK: int = 99
## Cocina de la Cabaña y alambique del Taller: lo de casa sale de la receta de cada objeto en ItemCatalog; las dos runas al
## azar no son un objeto, así que se escriben aquí.
static var RECIPES: Array[Dictionary] = _build_recipes()
const HOME_FOODS: Array[StringName] = [&"bread", &"skewer", &"stew", &"berry", &"mush", &"broth_ember", &"broth_salt", &"broth_sun"]
const RUNE_RECIPES: Array[Dictionary] = [
	{ "id": &"rune", "kind": "rune", "name": "Runa al azar", "iconKey": &"rune_echo", "craftRecipe": { &"ore": 10, &"glow": 2, &"lagrimas_eter": 4 }, "short": "Una runa básica cualquiera." },
	{ "id": &"rune2", "kind": "rune2", "name": "Runa solar", "iconKey": &"rune", "level": 2, "craftRecipe": { &"solar": 5, &"glow": 3, &"lagrimas_eter": 10 }, "short": "Una runa de nivel II cualquiera." },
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
## Establo: cuántas mascotas se ven a la vez. El comedero lleno hace que junten regalos la mitad más deprisa durante un día.
const LOOSE: int = 4
const TROUGH_COST: Dictionary[StringName, int] = { &"wheat": 5 }
const TROUGH_TIME: int = 86400
const TROUGH_BONUS: float = 0.5
## Quién puede venir. Y a qué hora se para la isla: el reloj, o siempre la misma luz.
const ACCESS: Dictionary[StringName, String] = { &"all": "Pública", &"friends": "Solo amigos", &"none": "Privada" }
const THEMES: Dictionary[StringName, Dictionary] = {
	&"clock": { "name": "Día y noche", "hour": -1.0, "price": 0 }, &"dawn": { "name": "Amanecer", "hour": 0.275, "price": 1500 },
	&"dusk": { "name": "Atardecer", "hour": 0.745, "price": 2500 }, &"night": { "name": "Noche de faroles", "hour": 0.9, "price": 4000 },
}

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
## Adornos: qué hay en cada rincón (Decor.SPOTS) y cuáles se han comprado.
var decor: Array[String] = Decor.read(null)
var owned_decor: Array[StringName] = []
## Muebles de dentro (Decor.ROOM) y la reliquia del pedestal: la zona de su jefe.
var room: Array[String] = Decor.read(null, Decor.ROOM)
var relic: StringName = &""
## Cómo se ve (HomeStyle), lo comprado para ello y dónde se ha movido cada cosa (HomeLayout): &"1", &"2", &"3", la casa de cada nivel; &"y", la isla.
var style: Dictionary = {}
var owned_style: Array[StringName] = []
var layout: Dictionary[StringName, Dictionary] = { &"1": {}, &"2": {}, &"3": {}, &"y": {} }
## Diarios (Diary): el que se escribe y los llenos.
var diary: Dictionary = Diary.blank()
var diaries: Array[int] = []
var access: StringName = &"all"
var theme: StringName = &"clock"
var themes: Array[StringName] = [&"clock"]
## Mascotas que se quieren ver en el establo, por orden.
var favorites: Array[StringName] = []
## Cuándo se llenó el comedero; 0, nunca.
var trough: int = 0
## Huevo de Eco en el nido: { id, since } o vacío.
var nest: Dictionary = {}
## Cosechas de segundo escalón sin mutar.
var unlucky: int = 0
## Último día en que la cama regaló su poción, qué amigos han regado hoy y cuántas veces me lo han agradecido: { day, by, thanks }.
var bed_day: int = 0
var guest_day: int = 0
var favors: Dictionary = { "day": 0, "by": [], "thanks": 0 }


static func _build_recipes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for type: StringName in [ItemCatalog.CONSUMABLE, ItemCatalog.FOOD, ItemCatalog.TREAT]:
		var entries := ItemCatalog.of([type])
		for id in entries:
			if type != ItemCatalog.FOOD or id in HOME_FOODS:
				out.append(entries[id].merged({ "kind": String(type) }))
	return out + RUNE_RECIPES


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
	return RECIPES.any(func(recipe: Dictionary) -> bool: return recipe.id == food and not ItemDB.FOODS[food].has("buyPrice"))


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
	return 0 if levels[&"cabin"] == 0 else CHEST[levels[&"cabin"]] + chest_more * CHEST_STEP + Decor.slots(room)


## Lo que cuesta el siguiente tramo del cofre; vacío si ya no crece más.
func chest_cost() -> Dictionary:
	return EconomyManager.CHEST_MORE[chest_more] if levels[&"cabin"] > 0 and chest_more < EconomyManager.CHEST_MORE.size() else {}


## Quien llama ya ha cobrado.
func widen_chest() -> void:
	chest_more = mini(chest_more + 1, EconomyManager.CHEST_MORE.size())
	changed.emit()


## Hueco libre para una pieza, dentro o fuera; -1 si no queda. Cada hueco admite una clase de cosa (Decor.ROOM).
func decor_slot(id: StringName, inside: bool) -> int:
	var list := room if inside else decor
	for i in Decor.OPEN[levels[&"cabin"]] if inside else Decor.MEADOW.size():
		if list[i] == "" and Decor.kind(id) == (Decor.ROOM[i] if inside else Decor.MEADOW[i]):
			return i
	return -1


## Pone un adorno propio en un rincón (o lo vacía); si estaba en otro, se muda.
func place_decor(at: int, id: String, inside: bool = false) -> void:
	var list := room if inside else decor
	var spots := Decor.ROOM if inside else Decor.MEADOW
	if at < 0 or at >= list.size() or (id != "" and (StringName(id) not in owned_decor or Decor.kind(StringName(id)) != spots[at])):
		return
	# Si ya están puestos todos los que tiene, se muda uno.
	if id != "" and list.count(id) >= owned_decor.count(StringName(id)):
		list[list.find(id)] = ""
	list[at] = id
	for room_key: StringName in [&"1", &"2", &"3"] if inside else [&"y"]:
		layout[room_key].erase("d%d" % at)
	changed.emit()


## Mueve una cosa. Quien llama ya ha comprobado que cabe (HomeLayout, HomeGround).
func move(where: StringName, key: String, at: Vector2, flags: int = 0) -> void:
	if layout[where].size() < HomeLayout.MOST or layout[where].has(key):
		layout[where][key] = [int(at.x), int(at.y), flags]
		changed.emit()


## Devuelve una cosa, o todas, a su sitio de siempre.
func put_back(where: StringName, key: String = "") -> void:
	if key == "":
		layout[where] = {}
	else:
		layout[where].erase(key)
	changed.emit()


## Compra un estilo o un tinte. Quien llama ya ha cobrado.
func learn_style(token: StringName) -> void:
	if token in HomeStyle.tokens() and token not in owned_style:
		owned_style.append(token)


## Elige arquitectura, pared o tinte de una parte; vacío, como venía.
func set_style(part: StringName, id: StringName) -> void:
	if id == &"":
		style.erase(String(part))
	else:
		style[String(part)] = String(id)
	style = HomeStyle.read(style)
	changed.emit()


# --- Huerta -------------------------------------------------------------------------------------------

## Lo que cuesta sembrar: una semilla si se tiene; si no, ámbar, siempre que su bioma esté purificado. Vacío: no se puede.
static func seed_cost(crop: StringName, profile: PlayerProfile) -> Dictionary:
	var grain := StringName("seed_%s" % crop)
	if EconomyManager.amount(grain) > 0:
		return { grain: 1 }
	var biome: StringName = CROPS[crop].biome
	if int(CROPS[crop].tier) > 2:
		return {}
	return { EconomyManager.AMBER: int(ItemCatalog.get_item(ItemCatalog.SEED, StringName("seed_%s" % crop)).buyPrice) } if biome == &"" or profile.cleared.has(biome) else {}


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


## Vacía el bancal y devuelve { crop, amount, golden } y, si ha mutado, { seed }; vacío si aún no está. Lo maduro espera sin marchitarse.
## sky: &"rain", &"night" o &"day" (véase CROPS).
func harvest(bed: int, sky: StringName = &"") -> Dictionary:
	if left(bed) != 0:
		return {}
	var crop: StringName = beds[bed].crop
	var rich: bool = beds[bed].fertilized
	var amount := int(CROPS[crop].yield) + (1 if levels[&"farm"] >= 2 and int(CROPS[crop].tier) < 3 else 0)
	var golden: bool = beds[bed].fertilized and randf() < GOLDEN
	amount = amount * 2 if golden else amount + int(beds[bed].fertilized)
	beds[bed] = {}
	changed.emit()
	var out := { "crop": crop, "amount": amount, "golden": golden }
	var seed := _mutate(crop, sky, rich)
	if seed != &"":
		out["seed"] = seed
	return out


## La semilla rara que deja una cosecha de segundo escalón, o vacío.
func _mutate(crop: StringName, sky: StringName, rich: bool) -> StringName:
	if int(CROPS[crop].tier) != 2 or (sky == &"day" and not rich):
		return &""
	for id in CROPS:
		if CROPS[id].get("sky", &"none") == sky:
			unlucky += 1
			if randf() < MUTATION or unlucky >= MUTATION_SURE:
				unlucky = 0
				return StringName("seed_%s" % id)
	return &""


## Ha terminado una incursión: lo del primer escalón madura y el huevo del nido se adelanta. Devuelve cuántos bancales ha hecho madurar.
func run_done() -> int:
	var ripened := 0
	for i in beds.size():
		if left(i) > 0 and int(CROPS[beds[i].crop].tier) == 1:
			beds[i].planted = now() - crop_time(beds[i].crop)
			ripened += 1
	if not nest.is_empty():
		nest.since -= PetDB.NEST_RUN
	changed.emit()
	return ripened


func _today() -> void:
	if int(favors.day) != Contracts.today():
		favors = { "day": Contracts.today(), "by": [], "thanks": 0 }


## Un amigo riega la huerta entera: adelanta parte de lo que le falta a cada bancal. Una vez al día por persona.
func friend_waters(who: String) -> bool:
	_today()
	var growing := range(beds.size()).filter(func(i: int) -> bool: return left(i) > 0)
	if who == "" or who in favors.by or growing.is_empty():
		return false
	favors.by.append(who)
	for i: int in growing:
		beds[i].planted -= ceili((crop_time(beds[i].crop) - _grown(i)) * FRIEND_WATER)
	changed.emit()
	return true


## Lo que me dan por regar la de otro: unas pocas veces al día.
func thanked() -> int:
	_today()
	if int(favors.thanks) >= THANKS_A_DAY:
		return 0
	favors.thanks += 1
	return THANKS


## La cama de una buena casa regala una poción al día.
func bed_potion() -> bool:
	if levels[&"cabin"] < 2 or bed_day == Contracts.today():
		return false
	bed_day = Contracts.today()
	changed.emit()
	return true


## El detalle de la visita del día (HomeGuest), una vez.
func guest_gift() -> bool:
	if guest_day == Contracts.today():
		return false
	guest_day = Contracts.today()
	changed.emit()
	return true


# --- Corral -------------------------------------------------------------------------------------------

func gifts(animals: int) -> int:
	if levels[&"pen"] == 0 or animals <= 0:
		return 0
	if pen_since > now() or pen_since <= 0:
		pen_since = now()
	var fed := clampi(mini(now(), trough + TROUGH_TIME) - maxi(pen_since, trough), 0, TROUGH_TIME) if trough > 0 else 0
	return mini(gift_cap(), int((now() - pen_since + fed * TROUGH_BONUS) * animals * (2 if levels[&"pen"] >= 2 else 1) / GIFT_TIME))


func empty_pen() -> void:
	pen_since = now()
	changed.emit()


func trough_full() -> bool:
	trough = mini(trough, now())
	return trough > 0 and now() - trough < TROUGH_TIME


## Quien llama ya ha pagado TROUGH_COST.
func fill_trough() -> void:
	trough = now()
	changed.emit()


## Las mascotas que se ven en el prado: las preferidas primero, y nunca la que va contigo.
func loose(profile: PlayerProfile) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in favorites + profile.pets.keys():
		if out.size() < LOOSE and id != profile.pet and id not in out and profile.pets.has(id):
			out.append(id)
	return out


## La pone la primera; si no cabe, otra descansa dentro.
func favor(id: StringName) -> void:
	favorites.erase(id)
	favorites.push_front(id)
	favorites.resize(mini(favorites.size(), LOOSE))
	changed.emit()


## Pone un Huevo de Eco en el nido. Quien llama ya lo ha sacado de la mochila.
func incubate(id: StringName) -> bool:
	if levels[&"pen"] == 0 or not nest.is_empty() or not PetDB.needs_nest(id):
		return false
	nest = { "id": id, "since": now() }
	changed.emit()
	return true


## Segundos que le faltan al huevo; 0, listo; -1, nido vacío.
func nest_left() -> int:
	if nest.is_empty():
		return -1
	nest.since = mini(int(nest.since), now())
	return maxi(0, PetDB.NEST_TIME - (now() - int(nest.since)))


## La cría que sale del nido, o vacío si aún no es la hora.
func open_nest() -> StringName:
	if nest_left() != 0:
		return &""
	var id: StringName = nest.id
	nest = {}
	changed.emit()
	return id


# --- Lo que ven las visitas ---------------------------------------------------------------------------

func view(profile: PlayerProfile) -> Dictionary:
	var plants: Array = []
	for i in bed_count():
		plants.append([] if beds[i].is_empty() else [String(beds[i].crop), stage(i), int(int(beds[i].watered) > 0), int(beds[i].fertilized)])
	var animals: Array = []
	for id in loose(profile):
		animals.append([String(id), profile.pet_level(id), profile.pet_form(id)])
	return read_view({ "name": profile.player_name, "levels": levels, "beds": plants, "pets": animals, "mannequin": mannequin, "worker": String(Workers.at_home(self)), "decor": decor, "room": room, "relic": String(relic if profile.cleared.has(relic) else &""), "theme": String(theme), "trough": trough_full(), "nest": String(nest.get("id", "")), "happy": Happiness.of(self, profile),
			"style": style, "layout": { "r": layout[StringName(str(maxi(1, levels[&"cabin"])))], "y": layout[&"y"] },
			"trophies": profile.cleared.keys().map(func(id: StringName) -> String: return String(id)) })


## Valida una vista ajena; siempre devuelve todos los campos.
static func read_view(raw: Dictionary) -> Dictionary:
	var out := { "name": PlayerProfile.clean_name(str(raw.get("name", ""))), "levels": {}, "beds": [], "pets": [], "mannequin": {}, "trophies": [], "worker": "", "decor": Decor.read(raw.get("decor")), "room": Decor.read(raw.get("room"), Decor.ROOM),
			"trough": raw.get("trough") is bool and raw.trough, "happy": clampi(int(raw.get("happy", 0)) if raw.get("happy") is int or raw.get("happy") is float else 0, 0, 100) }
	var moved: Dictionary = raw.get("layout") if raw.get("layout") is Dictionary else {}
	out.style = HomeStyle.read(raw.get("style"))
	out.layout = { "r": HomeLayout.read(moved.get("r")), "y": HomeLayout.read(moved.get("y")) }
	var boss := StringName(str(raw.get("relic", "")))
	out.relic = String(boss) if Biomes.ALL.has(boss) else ""
	var light := StringName(str(raw.get("theme", "")))
	out.theme = String(light) if THEMES.has(light) else "clock"
	var egg := StringName(str(raw.get("nest", "")))
	out.nest = String(egg) if PetDB.needs_nest(egg) else ""
	var stored: Dictionary = raw.get("levels") if raw.get("levels") is Dictionary else {}
	for id in PLOTS:
		out.levels[String(id)] = clampi(int(stored.get(id, stored.get(String(id), 0))), 0, PLOTS[id].levels.size())
	if raw.get("beds") is Array:
		for entry: Variant in (raw.beds as Array).slice(0, BEDS.size()):
			var good: bool = entry is Array and entry.size() >= 2 and CROPS.has(StringName(str(entry[0])))
			# Los dos últimos no los manda quien aún juega con una versión anterior.
			out.beds.append([str(entry[0]), clampi(int(entry[1]), 0, 2), int(entry.size() > 2 and bool(entry[2])), int(entry.size() > 3 and bool(entry[3]))] if good else [])
	if raw.get("pets") is Array:
		for entry: Variant in (raw.pets as Array).slice(0, LOOSE):
			if entry is Array and entry.size() >= 2 and PetDB.ALL.has(StringName(str(entry[0]))):
				out.pets.append([str(entry[0]), clampi(int(entry[1]), 1, PetDB.MAX_LEVEL), clampi(int(entry[2]), 0, PetDB.FORMS.size() - 1) if entry.size() > 2 else 0])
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
	look.merge(PlayerProfile.plain(Suit.read(worn)))
	var race := RaceDB.get_race(StringName(str(raw.get("race", "")))).id
	return { "race": String(race), "a": Appearance.pack(Appearance.unpack(raw.get("a", ""), race)), "weapon": String(weapon) if ItemDB.WEAPONS.has(weapon) else "", "look": look }


# --- Disco --------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var kept := {}
	for id in levels:
		kept[String(id)] = levels[id]
	return { "levels": kept, "beds": beds.map(func(bed: Dictionary) -> Dictionary: return {} if bed.is_empty() else { "crop": String(bed.crop), "planted": bed.planted, "watered": bed.watered, "fertilized": bed.fertilized }),
			"chest": chest.map(func(item: ItemInstance) -> Dictionary: return item.to_dict()), "mannequin": mannequin, "pen_since": pen_since,
			"runes": PlayerProfile.counts(chest_runes), "chest_more": chest_more, "worker": Workers.save(worker), "decor": decor, "owned_decor": owned_decor.map(func(id: StringName) -> String: return String(id)),
			"more": { "room": room, "relic": String(relic), "diary": diary, "diaries": diaries, "access": String(access), "theme": String(theme), "themes": themes.map(func(id: StringName) -> String: return String(id)),
					"favorites": favorites.map(func(id: StringName) -> String: return String(id)), "trough": trough, "nest": {} if nest.is_empty() else { "id": String(nest.id), "since": nest.since }, "unlucky": unlucky, "bed_day": bed_day, "guest_day": guest_day, "favors": favors,
					"style": style, "owned_style": owned_style.map(func(id: StringName) -> String: return String(id)), "layout": _plain_layout() } }


func _plain_layout() -> Dictionary:
	var out := {}
	for where in layout:
		out[String(where)] = layout[where]
	return out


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
			if item != null and chest.size() < CHEST[-1] + EconomyManager.CHEST_MORE.size() * CHEST_STEP + Decor.MOST_SLOTS:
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
	owned_decor.clear()
	if raw.get("owned_decor") is Array:
		for entry: Variant in raw.owned_decor:
			if Decor.ALL.has(StringName(str(entry))) and owned_decor.count(StringName(str(entry))) < Decor.most(StringName(str(entry))):
				owned_decor.append(StringName(str(entry)))
	decor = Decor.read(raw.get("decor"))
	Decor.keep_owned(decor, owned_decor)
	_load_more(raw.get("more") if raw.get("more") is Dictionary else {})


## Lo que llegó con la 10.3.
func _load_more(raw: Dictionary) -> void:
	room = Decor.read(raw.get("room"), Decor.ROOM)
	Decor.keep_owned(room, owned_decor)
	relic = StringName(str(raw.get("relic", "")))
	if not Biomes.ALL.has(relic):
		relic = &""
	diary = Diary.read(raw.get("diary"))
	diaries = Diary.read_list(raw.get("diaries"))
	access = StringName(str(raw.get("access", "all")))
	if not ACCESS.has(access):
		access = &"all"
	themes = [&"clock"]
	for id in THEMES:
		if raw.get("themes") is Array and String(id) in raw.themes and id not in themes:
			themes.append(id)
	theme = StringName(str(raw.get("theme", "clock")))
	if theme not in themes:
		theme = &"clock"
	favorites.clear()
	if raw.get("favorites") is Array:
		for entry: Variant in raw.favorites:
			var id := StringName(str(entry))
			if PetDB.ALL.has(id) and id not in favorites and favorites.size() < LOOSE:
				favorites.append(id)
	trough = maxi(0, int(raw.get("trough", 0)))
	var egg: Dictionary = raw.get("nest") if raw.get("nest") is Dictionary else {}
	nest = { "id": StringName(str(egg.id)), "since": int(egg.get("since", 0)) } if PetDB.needs_nest(StringName(str(egg.get("id", "")))) else {}
	owned_style.clear()
	if raw.get("owned_style") is Array:
		for entry: Variant in raw.owned_style:
			learn_style(StringName(str(entry)))
	style = HomeStyle.read(raw.get("style"))
	for key: String in style.keys():
		var choice := StringName(key) if HomeStyle.CHOICES.has(StringName(key)) else &"dye"
		if not HomeStyle.owns(self, choice, StringName(style[key])):
			style.erase(key)
	var places: Dictionary = raw.get("layout") if raw.get("layout") is Dictionary else {}
	for where in layout:
		layout[where] = HomeLayout.read(places.get(String(where)))
	unlucky = clampi(int(raw.get("unlucky", 0)), 0, MUTATION_SURE)
	bed_day = maxi(0, int(raw.get("bed_day", 0)))
	guest_day = maxi(0, int(raw.get("guest_day", 0)))
	var old: Dictionary = raw.get("favors") if raw.get("favors") is Dictionary else {}
	favors = { "day": int(old.get("day", 0)), "by": (old.by as Array).slice(0, 64).map(func(tag: Variant) -> String: return str(tag)) if old.get("by") is Array else [], "thanks": maxi(0, int(old.get("thanks", 0))) }
