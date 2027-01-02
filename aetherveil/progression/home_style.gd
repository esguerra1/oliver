class_name HomeStyle
extends RefCounted
## Cómo se ve la isla de cada cual: arquitectura de la casa, forma del establo, pared de dentro y el color de cada parte. Lo que se
## compra es para siempre y cambiarlo es gratis: se paga por tener, no por probar. No da fuerza.

const AMBER: StringName = &"ambar_savia"
const TEARS: StringName = &"lagrimas_eter"

## Lo que trae cada casa de serie no cuesta nada. smoke: boca de la chimenea en cada nivel, desde la base. door: la puerta, del centro.
const HOUSES: Dictionary[StringName, Dictionary] = {
	&"frame": { "name": "Casa de entramado", "text": "Cal, vigas y tejas. La de siempre.", "cost": {}, "door": [-1, -6, -10],
			"smoke": [Vector2(46, -128), Vector2(73, -146), Vector2(38, -172)] },
	&"north": { "name": "Salón del norte", "text": "Un tejado que llega al suelo, vigas talladas y escudos. Aguanta cualquier nevada.", "door": [0, -22, 0],
			"smoke": [Vector2(32, -113), Vector2(14, -139), Vector2(46, -162)], "cost": { AMBER: 14000, TEARS: 30, &"wood": 70, &"ore": 30 } },
	&"shroom": { "name": "Casa seta", "text": "Como las de los micélidos: redonda, tibia y con lunares.", "door": [-1, -26, -2],
			"smoke": [Vector2(37, -88), Vector2(16, -121), Vector2(50, -156)], "cost": { AMBER: 20000, TEARS: 40, &"glow": 40, &"fiber": 40, &"wood": 40 } },
	&"arcane": { "name": "Torres de éter", "text": "Sillares claros, chapiteles y vidrieras, como en la ciudad.", "door": [-6, -14, -1],
			"smoke": [], "cost": { AMBER: 32000, TEARS: 60, &"ore": 80, &"solar": 20, &"moonroot": 2 } },
	&"dunes": { "name": "Palacete de las dunas", "text": "Barro fresco, cúpulas de loza y toldos a rayas. Dentro nunca hace calor.", "door": [9, -7, 0], "needs": &"dunes",
			"smoke": [], "cost": { AMBER: 18000, TEARS: 35, &"ore": 50, &"fiber": 30, &"cactus": 15 } },
	&"forge": { "name": "Casa de la Fragua", "text": "Basalto con rescoldo y unas chimeneas que se ven desde el Nexo.", "door": [-7, -28, 1], "needs": &"cinder",
			"smoke": [Vector2(46, -143), Vector2(59, -177), Vector2(1, -223)], "cost": { AMBER: 17000, TEARS: 35, &"ore": 90, &"ember": 15 } },
	&"reef": { "name": "La Caracola", "text": "Creció sola, dicen. Si pegas la oreja, todavía se oye el Arrecife.", "door": [-3, -18, 1], "needs": &"sunken",
			"smoke": [], "cost": { AMBER: 24000, TEARS: 45, &"salt": 30, &"glow": 40, &"ore": 40 } },
	&"jade": { "name": "Pagoda de porcelana", "text": "Tejas de jade, puerta de luna y oro en cada grieta.", "door": [0, -20, 0], "needs": &"court",
			"smoke": [], "cost": { AMBER: 45000, TEARS: 80, &"wood": 80, &"ore": 60, &"sunheart": 2 } },
}
const BARNS: Dictionary[StringName, Dictionary] = {
	&"frame": { "name": "Granero", "text": "Tablas rojas y tejado quebrado.", "cost": {} },
	&"north": { "name": "Nave del norte", "text": "Bajo su tejado no entra el viento.", "cost": { AMBER: 7000, TEARS: 15, &"wood": 45 } },
	&"round": { "name": "Picadero redondo", "text": "Todos los animales tienen sitio en el corro.", "cost": { AMBER: 10000, TEARS: 20, &"wood": 40, &"ore": 25 } },
	&"shroom": { "name": "Gran seta", "text": "Huele a bosque mojado. A los bichos les encanta.", "cost": { AMBER: 13000, TEARS: 25, &"glow": 30, &"fiber": 30 } },
	&"dunes": { "name": "Caravasar", "text": "Sombra, agua y paja limpia, como en las rutas del desierto.", "needs": &"dunes", "cost": { AMBER: 11000, TEARS: 20, &"ore": 35, &"fiber": 20 } },
	&"forge": { "name": "Cuadra del horno", "text": "Duermen pegados a la pared caliente.", "needs": &"cinder", "cost": { AMBER: 10000, TEARS: 20, &"ore": 50, &"ember": 8 } },
	&"reef": { "name": "Gruta de nácar", "text": "Una caracola con la boca llena de paja.", "needs": &"sunken", "cost": { AMBER: 15000, TEARS: 25, &"salt": 18, &"glow": 25 } },
	&"jade": { "name": "Cuadra de porcelana", "text": "Nunca un animal durmió con tanta elegancia.", "needs": &"court", "cost": { AMBER: 24000, TEARS: 40, &"wood": 50, &"ore": 40 } },
}
## Paredes de dentro. level: la casa que la trae de serie.
const WALLS: Dictionary[StringName, Dictionary] = {
	&"logs": { "name": "Troncos", "level": 1, "cost": {} },
	&"plaster": { "name": "Cal y vigas", "level": 2, "cost": { AMBER: 3000, &"wood": 15 } },
	&"paper": { "name": "Papel de oro", "level": 3, "cost": { AMBER: 7000, &"fiber": 20 } },
	&"stone": { "name": "Sillares", "level": 0, "cost": { AMBER: 8000, &"ore": 40 } },
	&"stars": { "name": "Noche estrellada", "level": 0, "cost": { AMBER: 15000, TEARS: 20, &"moonroot": 1 } },
	&"forest": { "name": "Bosque pintado", "level": 0, "needs": &"grove", "cost": { AMBER: 7000, &"fiber": 30, &"glow": 15 } },
	&"adobe": { "name": "Barro y azulejo", "level": 0, "needs": &"dunes", "cost": { AMBER: 9000, &"ore": 25, &"cactus": 8 } },
	&"basalt": { "name": "Basalto vivo", "level": 0, "needs": &"cinder", "cost": { AMBER: 10000, &"ore": 40, &"ember": 10 } },
	&"waves": { "name": "Mural de olas", "level": 0, "needs": &"sunken", "cost": { AMBER: 11000, &"salt": 15 } },
	&"books": { "name": "Biblioteca", "level": 0, "cost": { AMBER: 18000, TEARS: 25, &"wood": 50 } },
	&"china": { "name": "Porcelana y oro", "level": 0, "needs": &"court", "cost": { AMBER: 22000, TEARS: 35, &"ore": 40 } },
}
const FLOORS: Dictionary[StringName, Dictionary] = {
	&"planks": { "name": "Tablas", "cost": {} },
	&"parquet": { "name": "Espiga", "cost": { AMBER: 2500, &"wood": 30 } },
	&"flags": { "name": "Losas", "cost": { AMBER: 3000, &"ore": 25 } },
	&"carpet": { "name": "Moqueta", "cost": { AMBER: 4500, &"fiber": 30 } },
	&"moss": { "name": "Musgo vivo", "needs": &"grove", "cost": { AMBER: 5000, &"fiber": 20, &"glow": 15 } },
	&"mosaic": { "name": "Mosaico", "needs": &"dunes", "cost": { AMBER: 8000, &"ore": 30, &"cactus": 6 } },
	&"checker": { "name": "Damero", "cost": { AMBER: 9000, &"ore": 45 } },
	&"lava": { "name": "Rescoldo", "needs": &"cinder", "cost": { AMBER: 14000, TEARS: 15, &"ember": 20 } },
	&"sky": { "name": "Cielo de cristal", "needs": &"quartz", "cost": { AMBER: 20000, TEARS: 30, &"stormbloom": 1 } },
}
const BEDS: Dictionary[StringName, Dictionary] = {
	&"plain": { "name": "Cama de retales", "cost": {} },
	&"leaf": { "name": "Cama del bosque", "needs": &"grove", "cost": { AMBER: 3500, &"wood": 25, &"fiber": 20 } },
	&"forge": { "name": "Cama de hierro", "needs": &"cinder", "cost": { AMBER: 4500, &"ore": 30 } },
	&"reef": { "name": "Cama de concha", "needs": &"sunken", "cost": { AMBER: 8000, &"salt": 12, &"fiber": 20 } },
	&"moon": { "name": "Cama con dosel", "needs": &"eclipse", "cost": { AMBER: 13000, TEARS: 15, &"fiber": 40 } },
	&"jade": { "name": "Cama de luna llena", "needs": &"court", "cost": { AMBER: 18000, TEARS: 25, &"wood": 40 } },
}
const HEARTHS: Dictionary[StringName, Dictionary] = {
	&"plain": { "name": "Hogar de piedra", "cost": {} },
	&"dunes": { "name": "Fogón de barro", "needs": &"dunes", "cost": { AMBER: 5000, &"ore": 25 } },
	&"forge": { "name": "Fuelle de basalto", "needs": &"cinder", "cost": { AMBER: 6000, &"ore": 35, &"ember": 8 } },
	&"arcane": { "name": "Hogar de éter", "cost": { AMBER: 15000, TEARS: 25, &"solar": 10 } },
	&"jade": { "name": "Hogar de porcelana", "needs": &"court", "cost": { AMBER: 17000, TEARS: 25, &"ore": 30 } },
}
const FENCES: Dictionary[StringName, Dictionary] = {
	&"plain": { "name": "Travesaños", "cost": {} },
	&"picket": { "name": "Estacas blancas", "cost": { AMBER: 3000, &"wood": 40 } },
	&"stone": { "name": "Muro bajo", "cost": { AMBER: 5000, &"ore": 50 } },
	&"hedge": { "name": "Seto con rosas", "cost": { AMBER: 6500, &"fiber": 50 } },
	&"iron": { "name": "Verja de lanzas", "cost": { AMBER: 9000, &"ore": 60 } },
}
## Tintes: uno comprado vale para todas las partes. Los hace la huerta, así que cada color pide su planta.
const DYES: Dictionary[StringName, Dictionary] = {
	&"ivory": { "name": "Marfil", "color": Color("#d9cba8"), "cost": { AMBER: 1500, &"wheat": 15 } },
	&"moss": { "name": "Musgo", "color": Color("#6c8a3e"), "cost": { AMBER: 1800, &"fiber": 15 } },
	&"clay": { "name": "Arcilla", "color": Color("#b0603c"), "cost": { AMBER: 1800, &"ore": 10 } },
	&"ash": { "name": "Ceniza", "color": Color("#77747e"), "cost": { AMBER: 2200, &"remains": 20 } },
	&"crimson": { "name": "Carmesí", "color": Color("#a8303c"), "cost": { AMBER: 4000, &"ember": 15 } },
	&"teal": { "name": "Arrecife", "color": Color("#2f8a90"), "cost": { AMBER: 4500, &"salt": 15 } },
	&"gold": { "name": "Mediodía", "color": Color("#d8a032"), "cost": { AMBER: 5000, &"cactus": 12 } },
	&"rose": { "name": "Rosa de coral", "color": Color("#cf7088"), "cost": { AMBER: 5500, &"salt": 10, &"ember": 10 } },
	&"sky": { "name": "Cielo abierto", "color": Color("#5a9ad0"), "cost": { AMBER: 6000, &"glow": 30 } },
	&"violet": { "name": "Éter", "color": Color("#7a55b8"), "cost": { AMBER: 8000, TEARS: 10, &"stormbloom": 1 } },
	&"night": { "name": "Medianoche", "color": Color("#3a3f78"), "cost": { AMBER: 10000, TEARS: 15, &"moonroot": 1 } },
	&"sun": { "name": "Corazón de Sol", "color": Color("#f07a28"), "cost": { AMBER: 12000, TEARS: 20, &"sunheart": 1 } },
}
## Partes que se tiñen y de qué dibujo son.
const PARTS: Dictionary[StringName, Dictionary] = {
	&"roof": { "name": "Tejado", "of": &"house" }, &"walls": { "name": "Paredes", "of": &"house" }, &"wood": { "name": "Madera", "of": &"house" },
	&"barn_roof": { "name": "Tejado", "of": &"barn" }, &"barn_walls": { "name": "Paredes", "of": &"barn" }, &"barn_wood": { "name": "Madera", "of": &"barn" },
	&"floor": { "name": "Suelo", "of": &"room" }, &"paint": { "name": "Paredes", "of": &"room" }, &"cloth": { "name": "Cortinas", "of": &"room" },
	&"fence": { "name": "Madera", "of": &"fence" },
}
const OF_NAMES: Dictionary[StringName, String] = { &"house": "Casa", &"barn": "Establo", &"room": "Por dentro", &"fence": "Vallas" }
## Lo que se elige entero: qué tabla y cómo se guarda lo comprado.
const CHOICES: Dictionary[StringName, Dictionary] = {
	&"house": HOUSES, &"barn": BARNS, &"rails": FENCES, &"room": WALLS, &"ground": FLOORS, &"bed": BEDS, &"hearth": HEARTHS,
}
## Lo que viene de serie en cada una.
const FIRST: Dictionary[StringName, StringName] = { &"house": &"frame", &"barn": &"frame", &"rails": &"plain", &"ground": &"planks", &"bed": &"plain", &"hearth": &"plain" }


## Con qué nombre se guarda en HomeState.owned_style.
static func token(choice: StringName, id: StringName) -> StringName:
	return StringName("%s_%s" % [choice, id])


static func owns(home: HomeState, choice: StringName, id: StringName) -> bool:
	if choice == &"room" and int(WALLS[id].level) > 0 and home.levels[&"cabin"] >= int(WALLS[id].level):
		return true
	return choice != &"dye" and CHOICES[choice][id].cost.is_empty() or token(choice, id) in home.owned_style


static func cost(choice: StringName, id: StringName) -> Dictionary:
	return DYES[id].cost if choice == &"dye" else CHOICES[choice][id].cost


## Qué falta para poder comprarlo; vacío si nada. Lo de una tierra se aprende al liberar a su guardián.
static func lock(profile: PlayerProfile, choice: StringName, id: StringName) -> String:
	var needs: StringName = &"" if choice == &"dye" else CHOICES[choice][id].get("needs", &"")
	return "" if needs == &"" or profile.cleared.has(needs) else "Libera antes a %s" % String(Biomes.ALL[needs].boss_name).get_slice(",", 0)


static func chosen(style: Dictionary, choice: StringName) -> StringName:
	return StringName(str(style.get(String(choice), FIRST[choice])))


## Cama y chimenea son muebles con otro dibujo.
static func furniture(style: Dictionary, kind: StringName) -> StringName:
	var choice: StringName = { &"home_bed": &"bed", &"fireplace": &"hearth" }.get(kind, &"")
	if choice == &"" or chosen(style, choice) == FIRST[choice]:
		return kind
	return StringName("%s_%s" % [kind, chosen(style, choice)])


## Todo lo que puede haber en owned_style.
static func tokens() -> Array[StringName]:
	var out: Array[StringName] = []
	for choice in CHOICES:
		for id: StringName in CHOICES[choice]:
			out.append(token(choice, id))
	for id in DYES:
		out.append(token(&"dye", id))
	return out


## La pared que toca: la elegida o la que trae la casa de ese nivel.
static func wall(style: Dictionary, level: int) -> StringName:
	var picked := StringName(str(style.get("room", "")))
	return picked if WALLS.has(picked) else [&"logs", &"plaster", &"paper"][clampi(level, 1, 3) - 1]


static func house_kind(style: Dictionary, level: int) -> StringName:
	var id := String(style.get("house", "frame"))
	return StringName("cabin_%d" % level if id == "frame" else "cabin_%s_%d" % [id, level])


static func barn_kind(style: Dictionary, level: int) -> StringName:
	var id := String(style.get("barn", "frame"))
	return StringName("barn_%d" % level if id == "frame" else "barn_%s_%d" % [id, level])


## Los tres tintes de un dibujo, en el orden de su máscara; vacío, sin teñir.
static func dyes(style: Dictionary, of: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for part in PARTS:
		if PARTS[part].of == of:
			out.append(StringName(str(style.get(String(part), ""))))
	return out


## Solo lo que existe, venga del disco o de un amigo. Todo texto, listo para mandar.
static func read(raw: Variant) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	for choice in CHOICES:
		var id := str(raw.get(String(choice), ""))
		if CHOICES[choice].has(StringName(id)):
			out[String(choice)] = id
	for part in PARTS:
		var dye := str(raw.get(String(part), ""))
		if DYES.has(StringName(dye)):
			out[String(part)] = dye
	return out
