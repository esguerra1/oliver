class_name Cosmetics
extends RefCounted
## Catálogo de apariencia: capas, auras de Nexo, tintes y estelas. Nada de esto cambia el combate.
## Se pagan con fragmentos cromáticos y las de lujo ("amber") con mucho ámbar, para quien ya lo tiene todo; el Bazar del Velo enseña cuatro distintos
## cada día. Las ganadas ("earned") no se venden: cuentan lo que ha hecho quien las lleva (Seals, Titles).

const KINDS: Array[StringName] = [&"cape", &"aura", &"skin", &"trail"]
const KIND_NAMES: Dictionary[StringName, String] = { &"cape": "Capa", &"aura": "Aura", &"skin": "Tinte", &"trail": "Estela" }
const DAILY: int = 4

const ALL: Dictionary[StringName, Dictionary] = {
	&"cape_velvet": { "kind": &"cape", "name": "Capa de terciopelo", "rarity": 1, "price": 12, "color": Color("#b03a5b"), "trim": Color("#ffd98a") },
	&"cape_moss": { "kind": &"cape", "name": "Capa de musgo", "rarity": 1, "price": 12, "color": Color("#3f8f5a"), "trim": Color("#c8f08a") },
	&"cape_night": { "kind": &"cape", "name": "Capa estrellada", "rarity": 2, "price": 22, "color": Color("#3a3f96"), "trim": Color("#cfe6ff"), "stars": true },
	&"cape_forge": { "kind": &"cape", "name": "Capa de la Fragua", "rarity": 3, "price": 34, "color": Color("#7a2320"), "trim": Color("#ff9a3d"), "glow": true },
	&"cape_veil": { "kind": &"cape", "name": "Capa del Velo", "rarity": 4, "price": 50, "color": Color("#7b4fd6"), "trim": Color("#ffe27a"), "stars": true, "glow": true },
	&"cape_royal": { "kind": &"cape", "name": "Manto real", "rarity": 4, "price": 22000, "amber": true, "color": Color("#8a1f4a"), "trim": Color("#ffe27a"), "stars": true, "glow": true },
	&"aura_leaf": { "kind": &"aura", "name": "Hojas errantes", "rarity": 1, "price": 14, "color": Color("#8df08a"), "style": &"orbit" },
	&"aura_ember": { "kind": &"aura", "name": "Ascuas vivas", "rarity": 2, "price": 24, "color": Color("#ff9a3d"), "style": &"rise" },
	&"aura_rune": { "kind": &"aura", "name": "Círculo rúnico", "rarity": 3, "price": 36, "color": Color("#8ff5e4"), "style": &"ring" },
	&"aura_void": { "kind": &"aura", "name": "Vacío del Nexo", "rarity": 4, "price": 52, "color": Color("#d08bff"), "style": &"void" },
	&"aura_sun": { "kind": &"aura", "name": "Corona del Cénit", "rarity": 4, "price": 40000, "amber": true, "color": Color("#ffd35a"), "style": &"ring" },
	&"skin_spectral": { "kind": &"skin", "name": "Tinte espectral", "rarity": 2, "price": 26, "color": Color("#8fe8ff"), "ramp": [Color("#10233d"), Color("#3f8fb0"), Color("#e4ffff")], "mix": 0.72 },
	&"skin_obsidian": { "kind": &"skin", "name": "Tinte de obsidiana", "rarity": 2, "price": 26, "color": Color("#6f688c"), "ramp": [Color("#0d0a14"), Color("#3a3450"), Color("#c9bfe8")], "mix": 0.75 },
	&"skin_crimson": { "kind": &"skin", "name": "Tinte carmesí", "rarity": 3, "price": 38, "color": Color("#ff5a6e"), "ramp": [Color("#2a0a16"), Color("#b0283c"), Color("#ffd2b0")], "mix": 0.66 },
	&"skin_gilded": { "kind": &"skin", "name": "Tinte dorado", "rarity": 4, "price": 55, "color": Color("#ffd35a"), "ramp": [Color("#3a1c0c"), Color("#c98a2a"), Color("#fff6c0")], "mix": 0.76 },
	&"aether": { "kind": &"trail", "name": "Estela de éter", "rarity": 0, "price": 0, "color": Color("#73d9ff") },
	&"ember": { "kind": &"trail", "name": "Estela de ascuas", "rarity": 1, "price": 15, "color": Color("#ff9a3d") },
	&"spore": { "kind": &"trail", "name": "Estela de esporas", "rarity": 1, "price": 15, "color": Color("#f29bc8") },
	&"gold": { "kind": &"trail", "name": "Estela dorada", "rarity": 3, "price": 40, "color": Color("#ffe27a") },
	# Ganadas: las da un guardián (Seals.PRIZES) y no se venden.
	&"aura_petals": { "kind": &"aura", "name": "Pétalos de Thalorn", "rarity": 2, "earned": true, "price": 0, "color": Color("#ffb3d4"), "style": &"petals" },
	&"cape_anvil": { "kind": &"cape", "name": "Manto del Primer Yunque", "rarity": 3, "earned": true, "price": 0, "color": Color("#33262e"), "trim": Color("#ff8a2e"), "embers": true },
	&"nameless": { "kind": &"trail", "name": "Estela sin nombre", "rarity": 2, "earned": true, "price": 0, "color": Color("#ffd98a") },
	&"aura_tide": { "kind": &"aura", "name": "Marea de Borealis", "rarity": 3, "earned": true, "price": 0, "color": Color("#6fd8ff"), "style": &"tide" },
	&"skin_prism": { "kind": &"skin", "name": "Tinte de Nyxen", "rarity": 3, "earned": true, "price": 0, "color": Color("#d8a6ff"), "ramp": [Color("#2a1458"), Color("#a05fd8"), Color("#c8fff4")], "mix": 0.7 },
	&"aura_eclipse": { "kind": &"aura", "name": "Corona del Sol Detenido", "rarity": 4, "earned": true, "price": 0, "color": Color("#ffb43c"), "style": &"eclipse" },
	&"cape_names": { "kind": &"cape", "name": "Capa de los Nombres", "rarity": 3, "earned": true, "price": 0, "color": Color("#31424a"), "trim": Color("#e8d9b0"), "tags": true },
	&"rope": { "kind": &"trail", "name": "Estela de la cuerda roja", "rarity": 3, "earned": true, "price": 0, "color": Color("#ff4a4a") },
	&"aura_threads": { "kind": &"aura", "name": "Hilos de Maitehk", "rarity": 4, "earned": true, "price": 0, "color": Color("#ff5a48"), "style": &"threads" },
	&"wings_echo": { "kind": &"cape", "name": "Alas de los Nueve", "rarity": 4, "earned": true, "price": 0, "color": Color("#8ff5e4"), "trim": Color("#ffe27a"), "wings": true },
	# Las de los títulos más difíciles (Titles).
	&"aura_rank": { "kind": &"aura", "name": "Aureola del rango S", "rarity": 3, "earned": true, "price": 0, "color": Color("#ffe9a0"), "style": &"rank" },
	&"comet": { "kind": &"trail", "name": "Cola de cometa", "rarity": 4, "earned": true, "price": 0, "color": Color("#fff3b0") },
	&"dawn": { "kind": &"trail", "name": "Estela del alba", "rarity": 4, "price": 14000, "amber": true, "color": Color("#ff8fb8") },
}


static func cost(id: StringName) -> Dictionary:
	return { EconomyManager.AMBER if ALL[id].has("amber") else EconomyManager.FRAGMENTS: int(ALL[id].price) }


static func icon(id: StringName) -> StringName:
	return StringName("look_%s" % ALL[id].kind)


static func of_kind(kind: StringName) -> Array[StringName]:
	return ALL.keys().filter(func(id: StringName) -> bool: return ALL[id].kind == kind)


## Devuelve el id si existe y es de ese tipo; si no, vacío (o la estela de serie). Lo que llega por la red pasa por aquí.
static func valid(kind: StringName, raw: Variant) -> StringName:
	var id := StringName(str(raw))
	if ALL.has(id) and ALL[id].kind == kind:
		return id
	return &"aether" if kind == &"trail" else &""


## Los mismos para todo el mundo durante el día; nunca dos días seguidos iguales.
static func daily(day: int) -> Array[StringName]:
	return _pick(ALL.keys().filter(func(id: StringName) -> bool: return ALL[id].price > 0), day * 7919 + 13, DAILY)


static func daily_eggs(day: int) -> Array[StringName]:
	return _pick(PetDB.EGGS, day * 104729 + 5, 2)


static func _pick(pool: Array, key: int, amount: int) -> Array[StringName]:
	var dice := RandomNumberGenerator.new()
	dice.seed = key
	var bag := pool.duplicate()
	var picked: Array[StringName] = []
	while picked.size() < amount and not bag.is_empty():
		picked.append(bag.pop_at(dice.randi() % bag.size()))
	return picked
