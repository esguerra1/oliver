class_name Speakers
extends RefCounted
## Quién habla en la historia: su dibujo (PeopleFrames) y el color de su nombre.

const ALL: Dictionary[String, Dictionary] = {
	"Lyra": { "body": &"lyra", "color": Color("#8fd6ff") },
	"Kaelen": { "body": &"kaelen", "color": Color("#ffae6e") },
	"Mira": { "body": &"mira", "color": Color("#8df0a0") },
	"Vespera": { "body": &"vespera", "color": Color("#d9b8ff") },
	"Tork": { "body": &"tork", "color": Color("#ff9a8a") },
	"Bram": { "body": &"bram", "color": Color("#a9c4e8") },
}


static func color(who: String) -> Color:
	return ALL[who].color if ALL.has(who) else UiKit.GOLD


static func body(who: String) -> CharacterVisual:
	return CharacterVisual.person(ALL[who].body)
