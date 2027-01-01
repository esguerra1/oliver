class_name Speakers
extends RefCounted
## Quién habla en la historia: su raza, de qué oficio toma el aspecto (Npc.STYLES) y el color de su nombre.

const ALL: Dictionary[String, Dictionary] = {
	"Lyra": { "race": &"galid", "service": &"contracts", "color": Color("#8fd6ff") },
	"Kaelen": { "race": &"cinderforged", "service": &"forge", "color": Color("#ffae6e") },
	"Mira": { "race": &"mycelid", "service": &"tavern", "color": Color("#8df0a0") },
	"Vespera": { "race": &"noctalid", "service": &"bazaar", "color": Color("#d9b8ff") },
	"Tork": { "race": &"cinderforged", "service": &"training", "color": Color("#ff9a8a") },
	"Bram": { "race": &"galid", "service": &"travel", "color": Color("#a9c4e8") },
}


static func color(who: String) -> Color:
	return ALL[who].color if ALL.has(who) else UiKit.GOLD


static func body(who: String) -> CharacterVisual:
	var info: Dictionary = ALL[who]
	return CharacterVisual.portrait(info.race, &"", Npc.STYLES.get(info.service, {}))
