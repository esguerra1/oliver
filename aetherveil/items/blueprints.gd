class_name Blueprints
extends RefCounted
## Forja especial de Kaelen: piezas de conjunto y Nexus únicos, Épicos o Míticos. Se pagan sobre todo con Lágrimas.

const RARITIES: Array[ItemDB.Rarity] = [ItemDB.Rarity.EPIC, ItemDB.Rarity.MYTHIC]


## Lo que se puede encargar: todo conjunto cuyo bioma se haya purificado, el Caminante del Velo y los Nexus especiales.
## Lo que solo cae en un bioma (Alba Solar) no se forja.
static func available(profile: PlayerProfile) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in ItemDB.ITEMS:
		var data := ItemDB.ITEMS[id]
		var known: bool = data.source in [&"forge", &"rare"] or (data.source == &"" and profile.cleared.has(Biomes.with_set(data.set_id)))
		if data.slot != ItemData.Slot.WEAPON and known:
			out.append(id)
	return out


static func cost(id: StringName, rarity: int) -> Dictionary:
	var price := EconomyManager.SPECIAL_FORGE[rarity]
	var total := { EconomyManager.TEARS: price.tears, EconomyManager.AMBER: price.amber }
	var biome := Biomes.with_set(ItemDB.ITEMS[id].set_id)
	if biome != &"":
		total[Biomes.ALL[biome].gather] = price.materials
	else:
		total[&"wood"] = price.materials / 2
		total[&"ore"] = price.materials / 2
	return total
