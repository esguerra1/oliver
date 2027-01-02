class_name ItemDB
extends RefCounted
## Armas, equipo, runas y conjuntos listos para usar, hechos a partir de ItemCatalog. Por la red y al disco viajan ids, nunca Resources.

enum Rarity { COMMON, RARE, EPIC, CORRUPT, MYTHIC }

const RARITY_NAMES: Array[String] = ["Común", "Raro", "Épico", "Corrupto", "Mítico"]
const RARITY_COLORS: Array[Color] = [Color("#e8e6f2"), Color("#5fa8ff"), Color("#bd6cf5"), Color("#ff5470"), Color("#ffc84a")]
const RARITY_POWER: Array[float] = [1.0, 1.45, 2.0, 2.7, 3.1]
const RARITY_SOCKETS: Array[int] = [0, 1, 1, 2, 2]
const MAX_UPGRADE: int = 5
const UPGRADE_STEP: float = 0.16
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
	&"eclipse": { "name": "Hora Parada", "stats": { &"haste": 0.12, &"element": 0.12 } },
	&"mire": { "name": "Los que no se Olvidan", "stats": { &"lifesteal": 0.02, &"healing": 0.20 } },
	&"peaks": { "name": "Nadie Cae Solo", "stats": { &"armor": 0.08, &"rescue": 0.40, &"power": 0.05 } },
	&"court": { "name": "El Hilo del Sí", "stats": { &"crit": 0.10, &"crit_damage": 0.20, &"dash": 0.10 } },
}
## Vistas del catálogo maestro (ItemCatalog): ahí se definen y se cambian.
static var CONSUMABLES: Dictionary[StringName, Dictionary] = ItemCatalog.of([ItemCatalog.CONSUMABLE])
static var FOODS: Dictionary[StringName, Dictionary] = ItemCatalog.of([ItemCatalog.FOOD])
static var ITEMS: Dictionary[StringName, ItemData] = _build_items()
static var RUNES: Dictionary[StringName, RuneData] = _build_runes()


static func _build_items() -> Dictionary[StringName, ItemData]:
	var table: Dictionary[StringName, ItemData] = {}
	var entries := ItemCatalog.of([ItemCatalog.WEAPON, ItemCatalog.ARMOR])
	for id in entries:
		var entry := entries[id]
		var item := ItemData.make(id, entry.name, entry.get("slot", ItemData.Slot.WEAPON), entry.iconKey, entry.stats, entry.get("set", &""))
		item.weapon_id = entry.get("weapon", &"")
		table[id] = item.special(entry.get("source", &""), entry.get("traits", {}))
	return table


## El arma de linaje toma la forma de la raza del jugador de este cliente: cambia de raza y se transforma,
## con la misma rareza, mejoras y runas.
static func shape_lineage(weapon_id: StringName) -> void:
	var item := ITEMS[LINEAGE]
	item.weapon_id = weapon_id
	item.icon = weapon_id
	item.display_name = WEAPONS[weapon_id].display_name


static func _build_runes() -> Dictionary[StringName, RuneData]:
	var table: Dictionary[StringName, RuneData] = {}
	var entries := ItemCatalog.of([ItemCatalog.RUNE])
	for id in entries:
		table[id] = RuneData.make(id, entries[id].name, entries[id].iconKey, entries[id].color, entries[id].stats, entries[id].text)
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
