class_name Titles
extends RefCounted
## Títulos: lo que se lee bajo el nombre y cuenta qué ha hecho quien lo lleva. No dan nada en combate; los más difíciles traen además
## una apariencia que no se vende. Cada uno mira un contador (`what`) y cuántas veces lo pide (`need`).

## Lo que se va sumando solo en PlayerProfile.feats, por el nombre con el que se anota (PlayerProfile.track).
const COUNTED: Array[StringName] = [&"perfect", &"broken", &"rank_s", &"flawless", &"ritual", &"harvest", &"fish", &"echo_egg", &"diary"]

const ALL: Dictionary[StringName, Dictionary] = {
	&"walker": { "name": "Caminante", "what": &"seals", "need": 1, "text": "Libera a un guardián", "color": Color("#bfe6ff") },
	&"bearer": { "name": "Portanombres", "what": &"seals", "need": 3, "text": "Libera a tres guardianes", "color": Color("#8ff5e4") },
	&"voice": { "name": "Voz de los ecos", "what": &"seals", "need": 5, "text": "Libera a cinco guardianes", "color": Color("#8ff5e4") },
	&"terror": { "name": "Terror del Telar", "what": &"seals", "need": 7, "text": "Libera a siete guardianes", "color": Color("#ff9ad0") },
	&"refused": { "name": "Quien dijo que no", "what": &"all_seals", "need": 1, "text": "Libera a todos los guardianes", "color": Color("#ffe27a") },
	&"breaker": { "name": "Rompeposturas", "what": &"broken", "need": 25, "text": "Rompe 25 veces la postura de un jefe", "color": Color("#ffb35c") },
	&"ghost": { "name": "Intocable", "what": &"perfect", "need": 150, "text": "Haz 150 esquivas perfectas", "color": Color("#8ff5e4") },
	&"survivor": { "name": "Sobreviviente del Velo", "what": &"flawless", "need": 10, "text": "Gana 10 incursiones sin caer ni una vez", "color": Color("#8df0a0") },
	&"star": { "name": "Estrella del Velo", "what": &"rank_s", "need": 5, "gift": &"aura_rank", "text": "Consigue 5 rangos S", "color": Color("#ffe27a") },
	&"comet": { "name": "Cometa", "what": &"rank_s", "need": 20, "gift": &"comet", "text": "Consigue 20 rangos S", "color": Color("#fff3b0") },
	&"cataclysm": { "name": "Hijo del Cataclismo", "what": &"cataclysm", "need": 3, "text": "Vence a tres guardianes en Cataclismo", "color": Color("#ff5a6e") },
	&"rift": { "name": "Cierragrietas", "what": &"rifts", "need": 10, "text": "Cierra 10 Grietas Fracturadas", "color": Color("#ff9ad0") },
	&"complete": { "name": "De una sola pieza", "what": &"suit", "need": 1, "text": "Lleva cuatro piezas de un mismo conjunto", "color": Color("#ffd98a") },
	&"gardener": { "name": "Manos de tierra", "what": &"harvest", "need": 100, "text": "Recoge 100 cosechas en la isla", "color": Color("#8fd15a") },
	&"fisher": { "name": "Paciencia de sal", "what": &"fish", "need": 50, "text": "Pesca 50 peces", "color": Color("#6fd8ff") },
	&"veteran": { "name": "Leyenda de la plaza", "what": &"level", "need": 30, "text": "Llega al nivel máximo", "color": Color("#ffc84a") },
}


## Cuánto lleva de lo que pide.
static func progress(profile: PlayerProfile, id: StringName) -> int:
	var now := 0
	match ALL[id].what:
		&"seals": now = Seals.count(profile)
		&"all_seals": now = int(Seals.next(profile) == &"")
		&"cataclysm": now = profile.cleared.values().filter(func(hard: int) -> bool: return hard >= Biomes.DIFFICULTIES.size()).size()
		&"rifts": now = profile.rifts_won
		&"level": now = profile.level
		var what: now = profile.feats.get(what, 0)
	return mini(now, ALL[id].need)


static func earned(profile: PlayerProfile, id: StringName) -> bool:
	return ALL.has(id) and progress(profile, id) >= int(ALL[id].need)


## Lo que se ha ganado y aún no se había contado; entrega su regalo. Se mira al volver a la plaza y al cargar.
static func grant(profile: PlayerProfile) -> Array[StringName]:
	var fresh: Array[StringName] = []
	for id in ALL:
		if profile.titles.has(id) or not earned(profile, id):
			continue
		profile.titles[id] = 1
		fresh.append(id)
		var gift: StringName = ALL[id].get("gift", &"")
		if gift != &"" and gift not in profile.cosmetics:
			profile.cosmetics.append(gift)
	return fresh


## Para lo que llega por la red: un título que exista, o vacío.
static func label(raw: Variant) -> String:
	var id := StringName(str(raw))
	return ALL[id].name if ALL.has(id) else ""


static func color(raw: Variant) -> Color:
	var id := StringName(str(raw))
	return ALL[id].color if ALL.has(id) else Color.WHITE


## Con qué título se gana esa apariencia; vacío si con ninguno.
static func source(cosmetic: StringName) -> String:
	for id in ALL:
		if ALL[id].get("gift", &"") == cosmetic:
			return "Se gana con el título «%s»" % ALL[id].name
	return ""
