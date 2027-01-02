class_name ItemInstance
extends RefCounted
## Un objeto concreto de un jugador: base + rareza + mejora + runas.

const POWER: float = 40.0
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
	item.runes.resize(0 if ItemDB.ITEMS[p_base].small() else ItemDB.RARITY_SOCKETS[p_rarity])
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
	return ItemDB.RARITY_POWER[rarity] * (1.0 + ItemDB.UPGRADE_STEP * upgrade) * (1.0 + 0.035 * (item_level - 1))


## El «Poder» que se enseña: la fuerza de la pieza en un número redondo (una blanca de nivel 1 son 40; lo mejor del juego, unos 450).
func power() -> int:
	return roundi(strength() * POWER)


## De I a V, por su poder: la misma pieza sube de Tier al templarla o ponerla al día.
func tier() -> int:
	return Outfit.tier_of(power())


## Bonificaciones totales, runas incluidas.
func stats() -> Dictionary:
	var total := {}
	Stats.add(total, data().stats, strength())
	Stats.add(total, data().traits)
	if curse != &"":
		Stats.add(total, { curse: -0.06 })
	for rune in runes:
		if rune != &"":
			Stats.add(total, ItemDB.RUNES[rune].stats)
	return total


## Orden de calidad para comparar y ordenar.
func score() -> float:
	return strength() * 100.0


## Lo que vale al reciclarla: la pieza y parte de lo gastado en templarla.
func sell_price() -> int:
	var spent := 0
	for step in upgrade:
		spent += upgrade_cost(step)
	return int(ItemCatalog.GEAR_VALUE[rarity] * data().share() * EconomyManager.level_worth(item_level) + spent * EconomyManager.UPGRADE_BACK)


## Ámbar de la mejora siguiente, o de la que se diga.
func upgrade_cost(from: int = upgrade) -> int:
	return int(EconomyManager.UPGRADE_AMBER * data().share() * ItemDB.RARITY_POWER[rarity] * EconomyManager.UPGRADE_EASE[rarity] * EconomyManager.level_worth(item_level) * pow(EconomyManager.UPGRADE_GROWTH, from))


## Ámbar por subirla hasta ese nivel; 0 si ya está al día.
func catch_up_cost(to: int) -> int:
	var total := 0.0
	for level in range(item_level, to):
		total += EconomyManager.CATCH_UP * ItemDB.RARITY_POWER[rarity] * EconomyManager.level_worth(level)
	return int(total * data().share())


## Soltarla por error dolería: se pregunta antes.
func precious() -> bool:
	return rarity >= ItemDB.Rarity.EPIC or upgrade > 0 or runes.any(func(rune: StringName) -> bool: return rune != &"")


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
