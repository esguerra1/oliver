class_name ItemInstance
extends RefCounted
## Un objeto concreto de un jugador: base + rareza + mejora + runas.

const NEGATIVES: Array[StringName] = [&"healing", &"speed", &"armor", &"health"]

var base_id: StringName
var rarity: ItemDB.Rarity = ItemDB.Rarity.COMMON
var upgrade: int = 0
var item_level: int = 1
## Una entrada por hueco; vacía si no hay runa.
var runes: Array[StringName] = []
## Penalización de los objetos corruptos.
var curse: StringName = &""


static func create(p_base: StringName, p_rarity: ItemDB.Rarity = ItemDB.Rarity.COMMON, p_level: int = 1) -> ItemInstance:
	var item := ItemInstance.new()
	item.base_id = p_base
	item.rarity = p_rarity
	item.item_level = maxi(1, p_level)
	item.runes.resize(ItemDB.RARITY_SOCKETS[p_rarity])
	item.runes.fill(&"")
	if p_rarity == ItemDB.Rarity.CORRUPT:
		item.curse = NEGATIVES.pick_random()
	return item


func data() -> ItemData:
	return ItemDB.ITEMS[base_id]


func title() -> String:
	return data().display_name + (" +%d" % upgrade if upgrade > 0 else "")


func color() -> Color:
	return ItemDB.RARITY_COLORS[rarity]


func strength() -> float:
	return ItemDB.RARITY_POWER[rarity] * (1.0 + 0.08 * upgrade) * (1.0 + 0.035 * (item_level - 1))


## Bonificaciones totales, runas incluidas.
func stats() -> Dictionary:
	var total := {}
	Stats.add(total, data().stats, strength())
	if curse != &"":
		Stats.add(total, { curse: -0.06 })
	for rune in runes:
		if rune != &"":
			Stats.add(total, ItemDB.RUNES[rune].stats)
	return total


## Orden de calidad para comparar y ordenar.
func score() -> float:
	return strength() * 100.0


func sell_price() -> int:
	return int(ItemDB.RARITY_VALUE[rarity] * (1.0 + 0.10 * item_level) * (1.0 + 0.15 * upgrade))


func upgrade_cost() -> int:
	return int(20.0 * ItemDB.RARITY_POWER[rarity] * pow(1.38, upgrade))


## Desde +5 la forja pide también lágrimas.
func upgrade_tears() -> int:
	return maxi(0, upgrade - 4) * 2


func to_dict() -> Dictionary:
	return { "id": String(base_id), "r": rarity, "u": upgrade, "l": item_level, "c": String(curse),
			"s": runes.map(func(rune: StringName) -> String: return String(rune)) }


## Devuelve null si los datos no son válidos (partida vieja o cliente modificado).
static func from_dict(raw: Variant) -> ItemInstance:
	if not raw is Dictionary or not ItemDB.ITEMS.has(StringName(str(raw.get("id", "")))):
		return null
	var item := ItemInstance.create(StringName(str(raw.id)), clampi(int(raw.get("r", 0)), 0, ItemDB.Rarity.MYTHIC) as ItemDB.Rarity, clampi(int(raw.get("l", 1)), 1, 60))
	item.upgrade = clampi(int(raw.get("u", 0)), 0, ItemDB.MAX_UPGRADE)
	var cursed := StringName(str(raw.get("c", "")))
	item.curse = cursed if cursed in NEGATIVES else &""
	var stored: Array = raw.get("s", [])
	for i in mini(stored.size(), item.runes.size()):
		var rune := StringName(str(stored[i]))
		item.runes[i] = rune if ItemDB.RUNES.has(rune) else &""
	return item
