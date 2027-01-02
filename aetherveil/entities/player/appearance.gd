class_name Appearance
extends RefCounted
## Aspecto por capas de cada personaje: piel, rasgo de la raza (sombrero, llamas, orejas o corona), ojos y accesorio.
## El cuerpo es siempre la hoja de la raza; la cabeza se monta aquí una vez a partir de appearance.png (la pinta
## tools/characters/build_characters.py) y se reutiliza. Todo lo que llega del disco o de la red pasa por read().

const ATLAS: Image = preload("res://assets/characters/appearance.png")
const CELL: int = 48
const ANCHOR := Vector2(24, 30)
## Casillas de cada raza en el atlas: cuatro rasgos, cuatro accesorios y el busto.
const SPAN: int = 9
const BUST: int = 8
const RACE_ORDER: Array[StringName] = [&"mycelid", &"cinderforged", &"noctalid", &"galid"]
const TRAITS: Dictionary[StringName, Dictionary] = {
	&"mycelid": { "label": "Sombrero", "names": ["Clásico", "Campana", "Racimo", "Sombrilla"] },
	&"cinderforged": { "label": "Llama", "names": ["Melena", "Cresta", "Cuernos", "Corona"] },
	&"noctalid": { "label": "Orejas", "names": ["En punta", "Caídas", "De zorro", "Lunares"] },
	&"galid": { "label": "Corona", "names": ["De hielo", "Astas", "Diadema", "Halo"] },
}
const EYES: Array[String] = ["Vivos", "Rasgados", "Serenos", "Grandes"]
const ACCESSORIES: Array[String] = ["Ninguno", "Pañuelo", "Cicatriz", "Gafas", "Aretes"]
## Tono principal de cada piel. El primero es el de siempre.
const SKINS: Dictionary[StringName, Array] = {
	&"mycelid": ["#f0dfc4", "#c98f6a", "#8f5f4c", "#b9d6a0", "#d9b7e0"],
	&"cinderforged": ["#7b5c62", "#4f5568", "#a0563f", "#c2a184", "#5a4a86"],
	&"noctalid": ["#9280bd", "#5d74b8", "#c07fae", "#6fa79a", "#8a8696"],
	&"galid": ["#d3ebf7", "#a9b8f0", "#a6e6cf", "#f0cfe0", "#8fa3b8"],
}
const TRAIT_COLORS: Dictionary[StringName, String] = { &"mycelid": "#dd5250", &"cinderforged": "#ffab3d", &"noctalid": "#b968ec", &"galid": "#7ff2ea" }
const EYE_COLORS: Dictionary[StringName, String] = { &"mycelid": "#2e1824", &"cinderforged": "#ffb23d", &"noctalid": "#ffd84a", &"galid": "#1f4f9c" }
## Colores a elegir. Se acepta cualquier otro #rrggbb.
const DYES: Array[String] = ["#dd5250", "#ffab3d", "#ffe27a", "#8fd15a", "#38b89a", "#7ff2ea", "#4a8bff", "#a855f7", "#ff8ac4", "#f4f0ff", "#4b4560"]
const EYE_DYES: Array[String] = ["#2e1824", "#ff5a5a", "#ffb23d", "#ffd84a", "#7be07a", "#38bdf8", "#1f4f9c", "#c084fc", "#ff8ac4", "#ffffff"]
## Tonos con los que están pintadas las hojas (sombra, medio, base, luz, contorno): por aquí se cambian.
const SKIN_RAMPS: Dictionary[StringName, String] = {
	&"mycelid": "a8907c d2bba0 f0dfc4 fff6e4 7c5f5a", &"cinderforged": "3a2830 58404a 7b5c62 a68484 22161f",
	&"noctalid": "4d3c70 6d5a98 9280bd bcabdd 2e2348", &"galid": "7fa3cc a9cbe6 d3ebf7 f5feff 557aa8",
}
const TRAIT_RAMPS: Dictionary[StringName, String] = {
	&"mycelid": "7a1f3d b0304a dd5250 ff8f6b 4d1430", &"cinderforged": "d8431f f4752a ffab3d ffe27a 8a2018",
	&"noctalid": "5b2a86 8a3fc0 b968ec e6a8ff 38195a", &"galid": "1c8fa8 2fc6d2 7ff2ea e0fffa 125a78",
}
## Forma de cada ojo, contada desde el lado de la nariz: x, y, tono (0 iris, 1 brillo, 2 párpado).
const EYE_SHAPES: Array[Array] = [
	[[0, 0, 0], [1, 0, 1], [0, 1, 0], [1, 1, 0], [0, 2, 0], [1, 2, 0]],
	[[0, 2, 0], [0, 1, 0], [1, 1, 1], [1, 2, 0], [2, 0, 0], [2, 1, 0]],
	[[0, 1, 2], [1, 1, 2], [2, 1, 2], [0, 2, 0], [1, 2, 1]],
	[[0, 0, 0], [1, 0, 0], [2, 0, 1], [0, 1, 0], [1, 1, 0], [2, 1, 0], [0, 2, 0], [1, 2, 0], [2, 2, 0]],
]
## Columna del ojo izquierdo y del derecho respecto a la cabeza, por fila de la hoja (de frente, tres cuartos y perfil).
const EYE_AT: Array[Vector2i] = [Vector2i(-3, 2), Vector2i(1, 4), Vector2i(99, 4)]
const MAX_CACHED: int = 24

static var _sheets: Dictionary[String, Texture2D] = {}
static var _faces: Dictionary[String, Texture2D] = {}


static func default_for(race: StringName) -> Dictionary:
	return { "race": String(race), "skinPalette": 0, "traitStyle": 0, "traitColor": TRAIT_COLORS[race], "eyeStyle": 0, "eyeColor": EYE_COLORS[race], "accessory": 0 }


## Devuelve siempre un aspecto válido para esa raza, con lo que se pueda aprovechar de `raw`.
static func read(raw: Variant, race: StringName) -> Dictionary:
	var out := default_for(race)
	if not raw is Dictionary or str(raw.get("race", race)) != String(race):
		return out
	for entry: Array in [["skinPalette", SKINS[race].size()], ["traitStyle", TRAITS[race].names.size()], ["eyeStyle", EYES.size()], ["accessory", ACCESSORIES.size()]]:
		var value: Variant = raw.get(entry[0])
		if value is int or value is float:
			out[entry[0]] = clampi(int(value), 0, entry[1] - 1)
	for key: String in ["traitColor", "eyeColor"]:
		var text := str(raw.get(key, ""))
		if text.length() == 7 and text.begins_with("#") and text.is_valid_html_color():
			out[key] = text.to_lower()
	return out


static func random(race: StringName) -> Dictionary:
	return { "race": String(race), "skinPalette": randi() % SKINS[race].size(), "traitStyle": randi() % 4, "traitColor": DYES.pick_random(),
			"eyeStyle": randi() % EYES.size(), "eyeColor": EYE_DYES.pick_random(), "accessory": randi() % ACCESSORIES.size() }


## Versión corta para las tarjetas sociales, que viajan por mensajes con límite de tamaño.
static func pack(look: Dictionary) -> String:
	return "%d.%d.%s.%d.%s.%d" % [look.skinPalette, look.traitStyle, look.traitColor, look.eyeStyle, look.eyeColor, look.accessory]


static func unpack(raw: Variant, race: StringName) -> Dictionary:
	var parts := str(raw).split(".")
	if parts.size() != 6:
		return default_for(race)
	return read({ "skinPalette": parts[0].to_int(), "traitStyle": parts[1].to_int(), "traitColor": parts[2], "eyeStyle": parts[3].to_int(), "eyeColor": parts[4], "accessory": parts[5].to_int() }, race)


# --- Colores ----------------------------------------------------------------------------------------

## De un tono, los cinco con los que se sombrea: las sombras tiran a violeta y la luz a blanco.
static func ramp(main: Color) -> Array[Color]:
	var shade := Color("#2a1746")
	return [main.darkened(0.34).lerp(shade, 0.22), main.darkened(0.14).lerp(shade, 0.10), main, main.lerp(Color("#fffdf0"), 0.45), main.darkened(0.55).lerp(shade, 0.35)]


static func skin_ramp(look: Dictionary) -> Array[Color]:
	var race := StringName(look.race)
	return _painted(SKIN_RAMPS[race]) if look.skinPalette == 0 else ramp(Color(SKINS[race][look.skinPalette]))


static func trait_ramp(look: Dictionary) -> Array[Color]:
	var race := StringName(look.race)
	return _painted(TRAIT_RAMPS[race]) if look.traitColor == TRAIT_COLORS[race] else ramp(Color(look.traitColor))


static func _painted(text: String) -> Array[Color]:
	var out: Array[Color] = []
	for code in text.split(" "):
		out.append(Color(code))
	return out


## Cambios de color del cuerpo para fx/flash.gdshader: dos listas de diez tonos. Vacío si va con los de siempre.
static func dye(look: Dictionary) -> Dictionary:
	var race := StringName(look.race)
	if look.skinPalette == 0 and look.traitColor == TRAIT_COLORS[race]:
		return {}
	var from := PackedVector3Array()
	var to := PackedVector3Array()
	for color in _painted(SKIN_RAMPS[race]) + _painted(TRAIT_RAMPS[race]):
		from.append(Vector3(color.r, color.g, color.b))
	for color in skin_ramp(look) + trait_ramp(look):
		to.append(Vector3(color.r, color.g, color.b))
	return { "from": from, "to": to }


# --- Montar la cabeza -------------------------------------------------------------------------------

## Hoja pequeña de la cabeza: 4 columnas (qué ojos se ven: ninguno, izquierdo, derecho, los dos) por 5 direcciones.
## `bare`: sin rasgo ni accesorio, solo los ojos (lleva yelmo).
static func head_sheet(look: Dictionary, bare: bool = false) -> Texture2D:
	var key := look.race + pack(look) + ("y" if bare else "") as String
	if not _sheets.has(key):
		if _sheets.size() >= MAX_CACHED:
			_sheets.erase(_sheets.keys()[0])
		_sheets[key] = ImageTexture.create_from_image(_compose(look, bare))
	return _sheets[key]


## Retrato de frente de 48x48, para la HUD, la lista de amigos y el chat.
static func face(look: Dictionary) -> Texture2D:
	var key := look.race + pack(look) as String
	if not _faces.has(key):
		if _faces.size() >= MAX_CACHED:
			_faces.erase(_faces.keys()[0])
		var bust := ATLAS.get_region(Rect2i(Vector2i(RACE_ORDER.find(StringName(look.race)) * SPAN + BUST, 0) * CELL, Vector2i(CELL, CELL)))
		_swap(bust, _painted(SKIN_RAMPS[StringName(look.race)]) + _painted(TRAIT_RAMPS[StringName(look.race)]), skin_ramp(look) + trait_ramp(look))
		bust.blend_rect(_compose(look), Rect2i(CELL * 3, 0, CELL, CELL), Vector2i.ZERO)
		_faces[key] = ImageTexture.create_from_image(bust)
	return _faces[key]


static func _compose(look: Dictionary, bare: bool = false) -> Image:
	var first := RACE_ORDER.find(StringName(look.race)) * SPAN
	var hat := ATLAS.get_region(Rect2i((first + look.traitStyle) * CELL, 0, CELL, CELL * 5))
	var keys: Array[Color] = []
	for i in 5:
		keys.append(Color8(255, 0, i))
	_swap(hat, keys, trait_ramp(look))
	var out := Image.create_empty(CELL * 4, CELL * 5, false, Image.FORMAT_RGBA8)
	var iris := Color(look.eyeColor)
	var tones: Array[Color] = [iris, iris.lerp(Color.WHITE, 0.6), iris.darkened(0.72)]
	var column := Rect2i(0, 0, CELL, CELL * 5)
	for mask in 4:
		for row in EYE_AT.size():
			for side in 2:
				if mask & (1 << side) == 0 or EYE_AT[row][side] == 99:
					continue
				for pixel: Array in EYE_SHAPES[look.eyeStyle]:
					var x: int = EYE_AT[row][side] + (pixel[0] if side == 1 else -pixel[0])
					out.set_pixelv(Vector2i(mask * CELL + int(ANCHOR.x) + x, row * CELL + int(ANCHOR.y) + 1 + pixel[1]), tones[pixel[2]])
		if bare:
			continue
		if look.accessory > 0:
			out.blend_rect(ATLAS, Rect2i((first + 3 + look.accessory) * CELL, 0, CELL, CELL * 5), Vector2i(mask * CELL, 0))
		out.blend_rect(hat, column, Vector2i(mask * CELL, 0))
	return out


static func _swap(image: Image, from: Array[Color], to: Array[Color]) -> void:
	var table := {}
	for i in from.size():
		table[from[i].to_rgba32()] = to[i]
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a > 0.0:
				var other: Variant = table.get(color.to_rgba32())
				if other != null:
					image.set_pixel(x, y, other)
