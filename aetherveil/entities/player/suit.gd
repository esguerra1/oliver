class_name Suit
extends RefCounted
## La armadura que se ve puesta. Tres hojas de dibujo, una por estilo, guardan números en vez de colores (tools/characters/build_armor.py);
## aquí se hace la tira de tonos de cada una: los del conjunto de cada pieza, y nada donde no se lleva. CharacterVisual las pone encima del cuerpo.

## Hueco del equipo -> con qué nombre viaja junto a los cosméticos.
const SEEN: Dictionary[StringName, StringName] = {
	&"helm": &"helm", &"shoulders": &"shoulders", &"chest": &"chest", &"gloves": &"gloves", &"boots": &"boots", &"cape": &"mantle",
}
## En el orden en que las numera build_armor.py, y cuántos números ocupa cada una.
const PARTS: Array[StringName] = [&"helm", &"shoulders", &"chest", &"gloves", &"boots"]
const STEP: int = 21
const HIDDEN: StringName = &"hidden"
## Piezas que se pueden ocultar con un toque en la ficha.
const TOGGLES: Array[StringName] = [&"helm", &"cape"]
const EDGE := Color("#17101f")
const MAX_CACHED: int = 24

static var _inks: Dictionary[String, Texture2D] = {}


## ¿Esa pieza puede verse en ese hueco?
static func suits(slot: StringName, id: StringName) -> bool:
	return ItemDB.ITEMS.has(id) and PlayerProfile.SLOT_OF[slot] == ItemDB.ITEMS[id].slot and ArmorFrames.LOOKS.has(family(id))


## De qué conjunto toma los colores: lo que va tras el guion del id (helm_ash -> ash).
static func family(id: StringName) -> StringName:
	return StringName(String(id).get_slice("_", 1))


## Solo las piezas válidas de un aspecto; lo que llega por la red o del disco pasa por aquí.
static func read(raw: Dictionary) -> Dictionary[StringName, StringName]:
	var out: Dictionary[StringName, StringName] = {}
	for slot in SEEN:
		var id := StringName(str(raw.get(SEEN[slot], raw.get(String(SEEN[slot]), ""))))
		if id != &"" and suits(slot, id):
			out[SEEN[slot]] = id
	return out


## Estilo -> tira de tonos, con lo que se lleva puesto.
static func inks(worn: Dictionary) -> Dictionary[StringName, Texture2D]:
	var out: Dictionary[StringName, Texture2D] = {}
	for part in PARTS:
		if worn.has(part):
			var style := StringName(ArmorFrames.LOOKS[family(worn[part])][0])
			if not out.has(style):
				out[style] = _ink(style, worn)
	return out


static func _ink(style: StringName, worn: Dictionary) -> Texture2D:
	var key := String(style)
	for part in PARTS:
		key += "|" + String(worn.get(part, ""))
	if not _inks.has(key):
		if _inks.size() >= MAX_CACHED:
			_inks.erase(_inks.keys()[0])
		var strip := Image.create_empty(PARTS.size() * STEP + 1, 1, false, Image.FORMAT_RGBA8)
		for p in PARTS.size():
			var look: Array = ArmorFrames.LOOKS[family(worn[PARTS[p]])] if worn.has(PARTS[p]) else []
			if look.is_empty() or StringName(look[0]) != style:
				continue
			for m in 4:
				var ramp := Appearance.ramp(Color(look[m + 1]))
				for t in ramp.size():
					strip.set_pixel(1 + p * STEP + m * ramp.size() + t, 0, ramp[t])
			strip.set_pixel((p + 1) * STEP, 0, EDGE)
		_inks[key] = ImageTexture.create_from_image(strip)
	return _inks[key]


static func sheet(style: StringName) -> Texture2D:
	return load("res://assets/characters/armor/%s.png" % style)


## La capa del equipo, con la misma forma que una de Cosmetics. Las de conjunto llevan algo propio.
static func mantle(worn: Dictionary) -> Dictionary:
	if not worn.has(&"mantle"):
		return {}
	var set_id := family(worn[&"mantle"])
	var look: Array = ArmorFrames.LOOKS[set_id]
	var info := { "color": Color(look[1]), "trim": Color(look[3]) }
	match set_id:
		&"ash", &"eclipse": info.embers = true
		&"veil", &"quartz": info.stars = true
		&"court", &"dawn": info.glow = true
		&"mire": info.tags = true
	return info
