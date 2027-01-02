class_name HomePaint
extends RefCounted
## Tiñe un dibujo con su máscara (assets/world/masks, las escriben houses.py, styles.py y build_house.py): cada píxel dice de qué parte es
## y lo claro que es, y aquí se cambia por el tono que toca del tinte. Se hace una vez por combinación y se guarda.

const MASK: String = "res://assets/world/masks/%s.png"
const SHADE := Color("#1d1230")
const LIGHT := Color("#fff1cf")
## Escalones de un tinte: pocos, como las rampas con que se dibuja todo lo demás.
const TONES: int = 7
const KEPT: int = 16

static var _cache: Dictionary[String, Texture2D] = {}


## `name`: el del archivo, sin carpeta. `dyes`: uno por parte (HomeStyle.dyes); vacío, como se dibujó.
static func picture(path: String, name: String, dyes: Array[StringName]) -> Texture2D:
	var plain: Texture2D = load(path)
	if dyes.all(func(id: StringName) -> bool: return not HomeStyle.DYES.has(id)) or not ResourceLoader.exists(MASK % name):
		return plain
	var key := "%s|%s" % [name, "|".join(dyes)]
	if _cache.has(key):
		return _cache[key]
	if _cache.size() >= KEPT:
		_cache.erase(_cache.keys()[0])
	_cache[key] = _dye(plain.get_image(), (load(MASK % name) as Texture2D).get_image(), dyes)
	return _cache[key]


static func prop(kind: StringName, dyes: Array[StringName]) -> Texture2D:
	return picture(WorldProp.FOLDER % kind, kind, dyes)


## Tono de un tinte, de 0 (sombra) a 1 (luz): la sombra tira a violeta y la luz a crema.
static func tone(color: Color, light: float) -> Color:
	return SHADE.lerp(color, 0.22 + light * 1.56) if light < 0.5 else color.lerp(LIGHT, (light - 0.5) * 1.3)


static func _dye(image: Image, mask: Image, dyes: Array[StringName]) -> Texture2D:
	if image.is_compressed():
		image.decompress()
	if mask.is_compressed():
		mask.decompress()
	image.convert(Image.FORMAT_RGBA8)
	mask.convert(Image.FORMAT_L8)
	# 256 colores ya resueltos: dos bits de parte y seis de claridad.
	var table := PackedInt32Array()
	table.resize(256)
	table.fill(-1)
	for part in dyes.size():
		if not HomeStyle.DYES.has(dyes[part]):
			continue
		for i in 64:
			table[(part + 1) * 64 + i] = tone(HomeStyle.DYES[dyes[part]].color, roundf(i / 63.0 * (TONES - 1)) / (TONES - 1)).to_abgr32()
	var pixels := image.get_data()
	var marks := mask.get_data()
	for i in marks.size():
		if marks[i] >= 64 and table[marks[i]] != -1:
			pixels.encode_s32(i * 4, table[marks[i]])
	return ImageTexture.create_from_image(Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, pixels))
