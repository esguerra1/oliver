class_name ItemDB
extends RefCounted
## Catálogo de armas, equipo, runas, sets y consumibles. Por la red y al disco viajan ids, nunca Resources.

enum Rarity { COMMON, RARE, EPIC, CORRUPT, MYTHIC }

const RARITY_NAMES: Array[String] = ["Común", "Raro", "Épico", "Corrupto", "Mítico"]
const RARITY_COLORS: Array[Color] = [Color("#d8d6e6"), Color("#6fdc7a"), Color("#5fa8ff"), Color("#b968ec"), Color("#ffc84a")]
const RARITY_POWER: Array[float] = [1.0, 1.45, 2.0, 2.7, 3.1]
const RARITY_SOCKETS: Array[int] = [0, 1, 1, 2, 2]
const RARITY_VALUE: Array[int] = [12, 35, 90, 160, 320]
const MAX_UPGRADE: int = 5
const UPGRADE_STEP: float = 0.16
const RUNE_POWER: Array[float] = [1.0, 1.7, 2.6]
const LINEAGE: StringName = &"lineage"

## Se carga al primer uso: con preload habría un ciclo (arma → habilidad → jugador → catálogo → arma).
static var WEAPONS: Dictionary[StringName, WeaponData] = {}:
	get:
		if WEAPONS.is_empty():
			for id: StringName in [&"aether_scythe", &"seismic_axe", &"prismatic_staff", &"germinal_crook", &"forge_maul", &"twin_fangs", &"boreal_trident", &"plasma_gauntlets"]:
				WEAPONS[id] = load("res://combat/weapons/%s.tres" % id)
		return WEAPONS
const SETS: Dictionary[StringName, Dictionary] = {
	&"bark": { "name": "Corteza Viva", "stats": { &"health": 0.15, &"regen": 1.5 } },
	&"ash": { "name": "Ceniza Voraz", "stats": { &"power": 0.10, &"crit": 0.10 } },
	&"salt": { "name": "Sal Abisal", "stats": { &"haste": 0.20, &"tide": 0.25 } },
	&"sand": { "name": "Sol Errante", "stats": { &"crit_damage": 0.20, &"speed": 0.06 } },
	&"quartz": { "name": "Prisma Eterno", "stats": { &"element": 0.12, &"ult": 0.15 } },
	&"dawn": { "name": "Alba Solar", "stats": { &"crit": 0.15, &"dawn": 1.0 } },
	&"veil": { "name": "Caminante del Velo", "stats": { &"speed": 0.15, &"dash": 0.20 } },
}
## Consumibles. price: ámbar en la taberna (0: no se vende, solo se elabora en casa); heal: parte de la vida; ult: carga
## de Ultimate; shield: escudo, parte de la vida; time: lo que dura; stats: mejora temporal; throw: se lanza apuntando.
const CONSUMABLES: Dictionary[StringName, Dictionary] = {
	&"potion": { "name": "Poción de Vida", "icon": &"potion", "price": 25, "heal": 0.40, "text": "Recupera el 40% de la vida." },
	&"ether": { "name": "Frasco de Éter", "icon": &"ether", "price": 45, "ult": 40.0, "text": "Carga 40 puntos de Ultimate." },
	&"bomb": { "name": "Bomba de Esporas", "icon": &"bomb", "price": 40, "throw": { "range": 150.0, "radius": 56.0, "blind": 3.0, "damage": 24.0, "flight": 0.5 }, "text": "Se lanza: ciega 3 s a los enemigos del círculo." },
	&"tonic": { "name": "Tónico de Escudo", "icon": &"tonic", "price": 45, "shield": 0.25, "time": 6.0, "text": "Escudo de piedra del 25% de la vida durante 6 s." },
	&"adrenaline": { "name": "Frasco de Adrenalina", "icon": &"adrenaline", "price": 0, "ult": 100.0, "text": "Llena la Ultimate. Se elabora con Cactus Solar." },
	&"fire": { "name": "Elixir de Fuego", "icon": &"elixir_fire", "price": 0, "time": 20.0, "stats": { &"power": 0.15, &"element": 0.15 }, "text": "+15% de daño y daño elemental durante 20 s." },
}
const FOODS: Dictionary[StringName, Dictionary] = {
	&"stew": { "name": "Estofado de bestia", "icon": &"food_stew", "price": 60, "stats": { &"power": 0.15 } },
	&"pie": { "name": "Empanada de raíz", "icon": &"food_pie", "price": 60, "stats": { &"health": 0.20 } },
	&"berry": { "name": "Moras del Velo", "icon": &"food_berry", "price": 60, "stats": { &"speed": 0.08, &"haste": 0.05 } },
	&"mush": { "name": "Seta de la suerte", "icon": &"food_mush", "price": 90, "stats": { &"luck": 0.35 } },
	# Con lo de la huerta.
	&"bread": { "name": "Pan de éter", "icon": &"food_bread", "cost": { &"wheat": 5 }, "stats": { &"health": 0.12, &"regen": 1.0 } },
	&"skewer": { "name": "Brocheta de brasa", "icon": &"crop_ember", "cost": { &"ember": 3, &"wheat": 2 }, "stats": { &"crit": 0.08, &"crit_damage": 0.12 } },
	# Con pescado: salen más completos que los de la carta.
	&"soup": { "name": "Sopa de sal", "icon": &"food_soup", "cost": { &"fish_silver": 4 }, "stats": { &"health": 0.15, &"speed": 0.04 } },
	&"grill": { "name": "Carpa a la brasa", "icon": &"fish_ember", "cost": { &"fish_ember": 3 }, "stats": { &"power": 0.13, &"crit": 0.04 } },
	&"eel": { "name": "Anguila en éter", "icon": &"food_eel", "cost": { &"fish_moon": 3 }, "stats": { &"ult": 0.30, &"haste": 0.10 } },
	&"feast": { "name": "Banquete dorado", "icon": &"food_feast", "cost": { &"fish_gold": 1, &"fish_moon": 1, &"fish_silver": 2 }, "stats": { &"power": 0.12, &"health": 0.12, &"luck": 0.25 } },
}
static var ITEMS: Dictionary[StringName, ItemData] = _build_items()
static var RUNES: Dictionary[StringName, RuneData] = _build_runes()


static func _build_items() -> Dictionary[StringName, ItemData]:
	var S := ItemData.Slot
	var list: Array[ItemData] = [
		ItemData.make(LINEAGE, "Arma de linaje", S.WEAPON, &"germinal_crook", { &"power": 0.08, &"crit": 0.02 }),
		ItemData.make(&"scythe", "Guadaña de Éter", S.WEAPON, &"scythe", { &"power": 0.06, &"crit": 0.02 }),
		ItemData.make(&"axe", "Hacha Sísmica", S.WEAPON, &"axe", { &"power": 0.08 }),
		ItemData.make(&"staff", "Báculo Prismático", S.WEAPON, &"staff", { &"power": 0.05, &"element": 0.05 }),
		ItemData.make(&"gauntlets", "Guanteletes de Plasma", S.WEAPON, &"plasma_gauntlets", { &"power": 0.05, &"haste": 0.03 }),
		ItemData.make(&"chest_plain", "Coraza de viajero", S.CHEST, &"chest_plain", { &"health": 0.05 }),
		ItemData.make(&"chest_bark", "Coraza de Corteza", S.CHEST, &"chest_bark", { &"health": 0.08, &"armor": 0.02 }, &"bark"),
		ItemData.make(&"chest_ash", "Coraza de Ceniza", S.CHEST, &"chest_ash", { &"health": 0.04, &"power": 0.04 }, &"ash"),
		ItemData.make(&"chest_salt", "Coraza de Sal", S.CHEST, &"chest_salt", { &"health": 0.05, &"haste": 0.03 }, &"salt"),
		ItemData.make(&"chest_sand", "Coraza del Errante", S.CHEST, &"chest_sand", { &"health": 0.05, &"crit": 0.02 }, &"sand"),
		ItemData.make(&"chest_quartz", "Coraza de Prisma", S.CHEST, &"chest_quartz", { &"health": 0.05, &"element": 0.03 }, &"quartz"),
		ItemData.make(&"cape_plain", "Capa raída", S.CAPE, &"cape_plain", { &"speed": 0.02 }),
		ItemData.make(&"cape_bark", "Manto de raíces", S.CAPE, &"cape_bark", { &"armor": 0.03, &"regen": 0.3 }, &"bark"),
		ItemData.make(&"cape_ash", "Manto de ascuas", S.CAPE, &"cape_ash", { &"crit": 0.03, &"crit_damage": 0.08 }, &"ash"),
		ItemData.make(&"cape_salt", "Manto abisal", S.CAPE, &"cape_salt", { &"speed": 0.02, &"dash": 0.05 }, &"salt"),
		ItemData.make(&"cape_sand", "Velo del Errante", S.CAPE, &"cape_sand", { &"speed": 0.03, &"crit_damage": 0.05 }, &"sand"),
		ItemData.make(&"cape_quartz", "Manto de Facetas", S.CAPE, &"cape_quartz", { &"dash": 0.04, &"crit": 0.02 }, &"quartz"),
		ItemData.make(&"nexus_plain", "Nexo apagado", S.NEXUS, &"nexus_plain", { &"ult": 0.05 }),
		ItemData.make(&"nexus_bark", "Nexo de Corteza", S.NEXUS, &"nexus_bark", { &"health": 0.04, &"thorns": 0.06 }, &"bark"),
		ItemData.make(&"nexus_ash", "Nexo Voraz", S.NEXUS, &"nexus_ash", { &"lifesteal": 0.01, &"power": 0.03 }, &"ash"),
		ItemData.make(&"nexus_salt", "Nexo Abisal", S.NEXUS, &"nexus_salt", { &"healing": 0.06, &"ult": 0.06 }, &"salt"),
		ItemData.make(&"nexus_sand", "Nexo del Sol", S.NEXUS, &"nexus_sand", { &"crit_damage": 0.08, &"ult": 0.04 }, &"sand"),
		ItemData.make(&"nexus_quartz", "Nexo del Cénit", S.NEXUS, &"nexus_quartz", { &"element": 0.05, &"ult": 0.05 }, &"quartz"),
		ItemData.make(&"nexus_prism", "Nexo del Velo", S.NEXUS, &"nexus_prism", { &"element": 0.08, &"area": 0.03, &"luck": 0.05 }),
		ItemData.make(&"chest_dawn", "Coraza del Alba", S.CHEST, &"chest_dawn", { &"health": 0.05, &"crit": 0.02 }, &"dawn").special(&"quartz"),
		ItemData.make(&"cape_dawn", "Manto del Alba", S.CAPE, &"cape_dawn", { &"speed": 0.02, &"crit_damage": 0.06 }, &"dawn").special(&"quartz"),
		ItemData.make(&"chest_veil", "Jubón del Caminante", S.CHEST, &"chest_veil", { &"health": 0.05, &"dash": 0.03 }, &"veil").special(&"forge"),
		ItemData.make(&"cape_veil", "Plumaje del Caminante", S.CAPE, &"cape_veil", { &"speed": 0.03, &"haste": 0.02 }, &"veil").special(&"forge"),
		ItemData.make(&"nexus_magnet", "Nexo del Imán", S.NEXUS, &"nexus_magnet", { &"luck": 0.04, &"speed": 0.01 }).special(&"rare", { &"magnet": 1.0 }),
		ItemData.make(&"nexus_phoenix", "Nexo del Fénix", S.NEXUS, &"nexus_phoenix", { &"health": 0.03, &"healing": 0.03 }).special(&"rare", { &"phoenix": 1.0 }),
		ItemData.make(&"nexus_sage", "Nexo del Erudito", S.NEXUS, &"nexus_sage", { &"ult": 0.04, &"haste": 0.02 }).special(&"rare", { &"wisdom": 0.20 }),
	]
	var table: Dictionary[StringName, ItemData] = {}
	for item in list:
		table[item.id] = item
	table[LINEAGE].weapon_id = &"germinal_crook"
	table[&"scythe"].weapon_id = &"aether_scythe"
	table[&"axe"].weapon_id = &"seismic_axe"
	table[&"staff"].weapon_id = &"prismatic_staff"
	table[&"gauntlets"].weapon_id = &"plasma_gauntlets"
	return table


## El arma de linaje toma la forma de la raza del jugador de este cliente: cambia de raza y se transforma,
## con la misma rareza, mejoras y runas.
static func shape_lineage(weapon_id: StringName) -> void:
	var item := ITEMS[LINEAGE]
	item.weapon_id = weapon_id
	item.icon = weapon_id
	item.display_name = WEAPONS[weapon_id].display_name


static func _build_runes() -> Dictionary[StringName, RuneData]:
	var list: Array[RuneData] = [
		RuneData.make(&"echo", "Runa de Eco", &"rune_echo", Color("#8ff5e4"), { &"echo_hit": 0.18 }, "18% de repetir el golpe con la mitad del daño."),
		RuneData.make(&"blood", "Runa de Sangre", &"rune_blood", Color("#ff6b6b"), { &"lifesteal": 0.03 }, "Roba el 3% del daño como vida."),
		RuneData.make(&"gravity", "Runa de Gravedad", &"rune_gravity", Color("#b968ec"), { &"gravity": 1.0 }, "Tus habilidades atraen a los enemigos."),
		RuneData.make(&"rescue", "Runa de Rescate", &"rune_rescue", Color("#6fdc7a"), { &"rescue": 0.5, &"armor": 0.03 }, "Reanimas un 50% más rápido y resistes algo más."),
		RuneData.make(&"haste", "Runa de Celeridad", &"rune_haste", Color("#ff8fb8"), { &"haste": 0.05, &"speed": 0.03 }, "Habilidades y pasos más rápidos."),
		RuneData.make(&"tide", "Runa de la Marea", &"rune_tide", Color("#7fe6f5"), { &"health": 0.05, &"dash": 0.10, &"healing": 0.08 }, "Más vida, curación y esquiva. Solo se pesca en el Santuario Hundido."),
		RuneData.make(&"ember", "Runa de Brasa", &"rune_ember", Color("#ff9a3d"), { &"crit": 0.04, &"crit_damage": 0.10 }, "Críticos más frecuentes y dolorosos."),
	]
	var table: Dictionary[StringName, RuneData] = {}
	for rune in list:
		table[rune.id] = rune
	for rune in list:
		for rank in [2, 3]:
			var stats := {}
			for key: StringName in rune.stats:
				stats[key] = rune.stats[key] * RUNE_POWER[rank - 1]
			var text := "Efecto x%.1f de la runa básica: %s" % [RUNE_POWER[rank - 1], Stats.describe_all(stats, ", ")]
			var id := StringName("%s%d" % [rune.id, rank])
			table[id] = RuneData.make(id, "%s %s" % [rune.display_name, "II" if rank == 2 else "III"], rune.icon, rune.color, stats, text)
	return table


## Fundir tres iguales da la del nivel siguiente; vacío si ya es la máxima.
static func next_rune(id: StringName) -> StringName:
	var rank := rune_rank(id)
	return &"" if rank >= 3 else StringName("%s%d" % [String(id).trim_suffix(str(rank)), rank + 1])


static func rune_rank(id: StringName) -> int:
	return int(String(id).right(1)) if String(id).right(1).is_valid_int() else 1


## Las que se encuentran: solo de nivel I, y no las que solo se pescan.
static func base_runes() -> Array:
	return RUNES.keys().filter(func(id: StringName) -> bool: return rune_rank(id) == 1 and id not in FishDB.RUNES)


static var _icons: Dictionary[String, Texture2D] = {}


## Se guardan aquí: dibujar una textura que nadie retiene la pinta en blanco.
static func icon(icon_id: StringName, small: bool = false) -> Texture2D:
	var path := "res://assets/icons/%s%s.png" % ["small/" if small else "", icon_id]
	if not _icons.has(path):
		_icons[path] = load(path)
	return _icons[path]
