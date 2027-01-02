class_name Decor
extends RefCounted
## Adornos de la isla: en qué gastar el ámbar para siempre. No dan fuerza; cuentan de dónde vienes. Los de una zona los vende Bram
## cuando ya has liberado a su guardián. Cada uno se compra una vez y se pone en un rincón; moverlo es gratis.

## Rincones libres del prado (tools/world/build_island.py).
const SPOTS: Array[Vector2] = [
	Vector2(-72, -96), Vector2(70, -96), Vector2(-292, 20), Vector2(-74, 176), Vector2(76, 176), Vector2(-268, -34), Vector2(0, -168), Vector2(286, -40),
]
## needs: el sello que hay que tener.
const ALL: Dictionary[StringName, Dictionary] = {
	&"mushroom_big": { "name": "Corro de setas", "price": 500, "needs": &"" },
	&"campfire": { "name": "Hoguera", "price": 900, "needs": &"" },
	&"tree_violet": { "name": "Árbol violeta", "price": 1400, "needs": &"" },
	&"tree_coral": { "name": "Árbol de coral", "price": 1800, "needs": &"grove" },
	&"shrine_spore": { "name": "Altar de esporas", "price": 2600, "needs": &"grove" },
	&"brazier": { "name": "Brasero de la Fragua", "price": 2400, "needs": &"cinder" },
	&"weapon_rack": { "name": "Armero", "price": 3600, "needs": &"cinder" },
	&"palm": { "name": "Palmera", "price": 3000, "needs": &"dunes" },
	&"pearl_lamp": { "name": "Farol de perla", "price": 3800, "needs": &"sunken" },
	&"coral_gold": { "name": "Coral dorado", "price": 5200, "needs": &"sunken" },
	&"spire_violet": { "name": "Aguja de amatista", "price": 5500, "needs": &"quartz" },
	&"telescope": { "name": "Telescopio de Nyxen", "price": 7500, "needs": &"quartz" },
	&"sunflowers": { "name": "Girasoles", "price": 4200, "needs": &"eclipse" },
	&"sundial": { "name": "Reloj sin hora", "price": 9500, "needs": &"eclipse" },
	&"name_post": { "name": "Poste de los nombres", "price": 7000, "needs": &"mire" },
	&"mire_bell": { "name": "Campana del pantano", "price": 12000, "needs": &"mire" },
	&"snow_pine_a": { "name": "Pino nevado", "price": 8500, "needs": &"peaks" },
	&"ice_cluster": { "name": "Hielo eterno", "price": 11000, "needs": &"peaks" },
	&"kintsugi_column": { "name": "Columna remendada", "price": 16000, "needs": &"court" },
	&"veiled_statue": { "name": "La que nunca dijo que no", "price": 24000, "needs": &"court" },
}


static func open(profile: PlayerProfile, id: StringName) -> bool:
	return ALL[id].needs == &"" or profile.cleared.has(ALL[id].needs)


## Qué falta para poder comprarlo; vacío si nada.
static func lock(profile: PlayerProfile, id: StringName) -> String:
	return "" if open(profile, id) else "Libera antes a %s" % String(Biomes.ALL[ALL[id].needs].boss_name).get_slice(",", 0)


static func picture(id: StringName) -> Texture2D:
	return load(WorldProp.FOLDER % id)


## Lo puesto en cada rincón, venga del disco o de un amigo: solo lo que existe y una vez cada cosa.
static func read(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	out.resize(SPOTS.size())
	out.fill("")
	if raw is Array:
		for i in mini((raw as Array).size(), SPOTS.size()):
			var id := str(raw[i])
			if ALL.has(StringName(id)) and id not in out:
				out[i] = id
	return out
