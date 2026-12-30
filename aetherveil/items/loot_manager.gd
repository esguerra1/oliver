class_name LootManager
extends RefCounted
## Botín independiente: cada cliente tira sus propios dados, así nadie compite por un objeto.

const WEIGHTS: Array[float] = [62.0, 27.0, 8.5, 2.0, 0.5]


## tier: 0 enemigo normal, 1 élite u oleada, 2 monolito, 3 jefe. echo: nivel del Eco de Éter (0 a 4).
static func roll_rarity(tier: int, echo: int, luck: float) -> ItemDB.Rarity:
	var bonus := 1.0 + luck + 0.18 * echo + 0.55 * tier
	var weights: Array[float] = []
	var total := 0.0
	for i in WEIGHTS.size():
		var weight := WEIGHTS[i] * pow(bonus, i)
		if tier >= 3 and i < ItemDB.Rarity.RARE:
			weight = 0.0
		weights.append(weight)
		total += weight
	var roll := randf() * total
	for i in weights.size():
		roll -= weights[i]
		if roll <= 0.0:
			return i as ItemDB.Rarity
	return ItemDB.Rarity.COMMON


## Con un conjunto favorito (el de la incursión), casi la mitad de las piezas son de él.
static func roll_item(tier: int, level: int, echo: int, luck: float, favoured: StringName = &"") -> ItemInstance:
	var rarity := roll_rarity(tier, echo, luck)
	var pool: Array = ItemDB.ITEMS.keys()
	if rarity >= ItemDB.Rarity.RARE:
		pool = pool.filter(func(id: StringName) -> bool: return not String(id).ends_with("_plain"))
	if favoured != &"" and randf() < 0.45:
		pool = ItemDB.ITEMS.keys().filter(func(id: StringName) -> bool: return ItemDB.ITEMS[id].set_id == favoured)
		rarity = maxi(rarity, ItemDB.Rarity.RARE) as ItemDB.Rarity
	return ItemInstance.create(pool.pick_random(), rarity, maxi(1, level + randi_range(-1, 1)))


## Lo que suelta un enemigo para ESTE cliente. Lista de { kind, amount } o { kind = "item", item }.
static func roll_drops(tier: int, amber: int, level: int, echo: int, luck: float, scale: float = 1.0, favoured: StringName = &"") -> Array[Dictionary]:
	var drops: Array[Dictionary] = []
	var gold := int(amber * randf_range(0.8, 1.25) * (1.0 + 0.10 * echo) * scale)
	for i in clampi(gold / 4, 1, 6 + tier * 3):
		drops.append({ "kind": &"amber", "amount": maxi(1, gold / clampi(gold / 4, 1, 6 + tier * 3)) })
	if randf() < 0.10 + 0.05 * tier:
		drops.append({ "kind": &"potion" if randf() < 0.75 else &"ether", "amount": 1 })
	var chance: float = [0.15, 0.42, 1.0, 1.0][tier] * (1.0 + luck) * scale
	# Lo que pasa del 100% es una pieza más: en Cataclismo un jefe suelta el doble largo.
	for i in roundi([1, 1, 2, 3][tier] * maxf(1.0, scale if tier >= 2 else 1.0)):
		if randf() < chance:
			drops.append({ "kind": &"item", "item": roll_item(tier, level, echo, luck + (scale - 1.0) * 0.35, favoured) })
	if randf() < [0.015, 0.08, 0.6, 1.0][tier] * (1.0 + luck) * scale:
		drops.append({ "kind": &"rune", "rune": ItemDB.base_runes().pick_random() })
	if randf() < [0.012, 0.10, 0.5, 1.0][tier] * scale:
		drops.append({ "kind": &"treat", "amount": 1 })
	return drops
