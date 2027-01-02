class_name RaceFlow
extends RefCounted
## Qué le ondea a cada raza, y a cada vecino (abajo): melena de brasas, capa rasgada y cola, cabellera y bufanda de hielo, hojas e hilos de luz.
## El color sale del aspecto elegido. Medidas en píxeles; [lado, alto, frente] desde la cabeza, los hombros o la cadera.

enum { HEAD, BACK, HIP }

## De qué color: "fire" y "frost" (salen del rasgo y giran hacia el violeta del éter), o una lista con "trait", "skin" y colores.
const LOOKS: Dictionary[StringName, Array] = {
	&"cinderforged": [
		{ "on": HEAD, "at": Vector3(0, 5, -4), "way": Vector3(0, 0.6, -1), "links": 8, "link": 4.2, "wide": 14.0, "stiff": 0.11, "flicker": 0.3, "tones": "fire", "sparks": 2.5, "hair": true },
		{ "on": HEAD, "at": Vector3(-5, 4, -3), "way": Vector3(-0.6, 0.5, -0.9), "links": 7, "link": 3.8, "wide": 11.0, "stiff": 0.12, "flicker": 0.32, "tones": "fire", "hair": true },
		{ "on": HEAD, "at": Vector3(5, 4, -3), "way": Vector3(0.6, 0.5, -0.9), "links": 7, "link": 3.8, "wide": 11.0, "stiff": 0.12, "flicker": 0.32, "tones": "fire", "hair": true },
		{ "on": HEAD, "at": Vector3(0, 9, -1), "way": Vector3(0, 1.1, -0.5), "links": 6, "link": 3.4, "wide": 10.0, "stiff": 0.17, "flicker": 0.35, "tones": "fire", "sparks": 2.0, "hair": true },
		{ "on": HEAD, "at": Vector3(0, -1, -6), "way": Vector3(0, -0.3, -1), "links": 7, "link": 3.8, "wide": 11.0, "stiff": 0.08, "flicker": 0.25, "tones": "fire" },
		{ "on": HIP, "at": Vector3(5, 1, -2), "way": Vector3(0.55, -1, -0.4), "links": 7, "link": 3.7, "wide": 7.0, "tip": 12.0, "stiff": 0.05, "weight": 0.5, "tones": ["#8a2a3c", "#8a2a3c", "#6a2036", "#f4a53d"] },
	],
	&"noctalid": [
		{ "on": BACK, "at": Vector3(-5, 1, -3), "way": Vector3(-0.4, -1, -0.55), "links": 8, "link": 4.6, "wide": 11.0, "stiff": 0.05, "weight": 0.32, "tones": ["#3d366c", "#2f2958", "#221d44", "trait"], "back": true },
		{ "on": BACK, "at": Vector3(0, 1, -4), "way": Vector3(0, -1, -0.6), "links": 9, "link": 4.6, "wide": 12.0, "stiff": 0.05, "weight": 0.32, "tones": ["#463e7a", "#332c5e", "#221d44", "trait"], "back": true },
		{ "on": BACK, "at": Vector3(5, 1, -3), "way": Vector3(0.4, -1, -0.55), "links": 8, "link": 4.6, "wide": 11.0, "stiff": 0.05, "weight": 0.32, "tones": ["#3d366c", "#2f2958", "#221d44", "trait"], "back": true },
		{ "on": HIP, "at": Vector3(-1, 1, -4), "way": Vector3(-0.5, 0.15, -1), "links": 9, "link": 3.6, "wide": 4.4, "tip": 4.0, "stiff": 0.09, "tones": ["skin", "skin", "skin", "trait"] },
		{ "on": BACK, "at": Vector3(-2, 5, -3), "way": Vector3(-0.35, 0.15, -1), "links": 8, "link": 3.8, "wide": 5.0, "tip": 3.0, "stiff": 0.05, "weight": 0.08, "tones": "fire" },
		{ "on": BACK, "at": Vector3(2, 5, -3), "way": Vector3(0.35, 0.0, -1), "links": 7, "link": 3.6, "wide": 4.0, "tip": 2.4, "stiff": 0.05, "weight": 0.1, "tones": "fire" },
	],
	&"galid": [
		{ "on": HEAD, "at": Vector3(-5, 3, -4), "way": Vector3(-0.4, -0.75, -0.7), "links": 8, "link": 4.0, "wide": 10.0, "stiff": 0.06, "weight": 0.2, "tones": "frost" },
		{ "on": HEAD, "at": Vector3(0, 4, -5), "way": Vector3(0, -0.75, -0.8), "links": 9, "link": 4.2, "wide": 12.0, "stiff": 0.06, "weight": 0.2, "tones": "frost" },
		{ "on": HEAD, "at": Vector3(5, 3, -4), "way": Vector3(0.4, -0.75, -0.7), "links": 8, "link": 4.0, "wide": 10.0, "stiff": 0.06, "weight": 0.2, "tones": "frost" },
		{ "on": BACK, "at": Vector3(-7, 1, -2), "way": Vector3(-0.6, -0.4, -1), "links": 8, "link": 4.2, "wide": 5.0, "tip": 8.0, "stiff": 0.04, "weight": 0.14, "tones": ["#28457a", "#3f6aa6", "#3f6aa6", "trait"], "back": true },
		{ "on": BACK, "at": Vector3(7, 1, -2), "way": Vector3(0.6, -0.4, -1), "links": 7, "link": 4.2, "wide": 5.0, "tip": 8.0, "stiff": 0.04, "weight": 0.14, "tones": ["#28457a", "#3f6aa6", "#3f6aa6", "trait"], "back": true },
	],
	&"mycelid": [
		{ "on": BACK, "at": Vector3(-5, 0, -3), "way": Vector3(-0.5, -1, -0.6), "links": 7, "link": 4.3, "wide": 11.0, "stiff": 0.07, "weight": 0.22, "tones": ["#6b9c48", "#44703a", "#2c4a2e"], "back": true },
		{ "on": BACK, "at": Vector3(5, 0, -3), "way": Vector3(0.5, -1, -0.6), "links": 7, "link": 4.3, "wide": 11.0, "stiff": 0.07, "weight": 0.22, "tones": ["#6b9c48", "#44703a", "#2c4a2e"], "back": true },
		{ "on": BACK, "at": Vector3(0, 0, -4), "way": Vector3(0, -1, -0.6), "links": 8, "link": 4.3, "wide": 12.0, "stiff": 0.07, "weight": 0.22, "tones": ["#7ba63c", "#54833c", "#35593a", "#2c4a2e"], "back": true },
		{ "on": HEAD, "at": Vector3(-10, 4, -1), "way": Vector3(-0.25, -1, -0.1), "links": 7, "link": 3.2, "wide": 1.2, "tip": 2.6, "stiff": 0.03, "weight": 0.35, "tones": ["#d9b9a0", "#f3dcc0", "#2fc6d2", "#7ff2ea"], "sparks": 0.6 },
		{ "on": HEAD, "at": Vector3(10, 4, -1), "way": Vector3(0.25, -1, -0.1), "links": 6, "link": 3.2, "wide": 1.2, "tip": 2.6, "stiff": 0.03, "weight": 0.35, "tones": ["#d9b9a0", "#f3dcc0", "#2fc6d2", "#7ff2ea"], "sparks": 0.6 },
		{ "on": HEAD, "at": Vector3(-4, 3, -9), "way": Vector3(-0.1, -1, -0.3), "links": 8, "link": 3.2, "wide": 1.2, "tip": 2.6, "stiff": 0.03, "weight": 0.35, "tones": ["#d9b9a0", "#f3dcc0", "#2fc6d2", "#7ff2ea"] },
		{ "on": HEAD, "at": Vector3(5, 3, -8), "way": Vector3(0.1, -1, -0.3), "links": 7, "link": 3.2, "wide": 1.2, "tip": 2.6, "stiff": 0.03, "weight": 0.35, "tones": ["#d9b9a0", "#f3dcc0", "#2fc6d2", "#7ff2ea"] },
	],
	&"kaelen": [
		{ "on": HIP, "at": Vector3(-4, 2, -8), "way": Vector3(-0.3, -1, -0.4), "links": 5, "link": 3.4, "wide": 3.0, "tip": 2.0, "stiff": 0.06, "weight": 0.4, "tones": ["#84563c", "#5c3a2e"] },
		{ "on": HIP, "at": Vector3(4, 2, -8), "way": Vector3(0.3, -1, -0.4), "links": 6, "link": 3.4, "wide": 3.0, "tip": 2.0, "stiff": 0.06, "weight": 0.4, "tones": ["#84563c", "#5c3a2e"] },
	],
	&"mira": [
		{ "on": HIP, "at": Vector3(-3, 3, -10), "way": Vector3(-0.4, -1, -0.5), "links": 6, "link": 3.4, "wide": 4.0, "tip": 5.0, "stiff": 0.05, "weight": 0.25, "tones": ["#aecb58", "#7ba63c", "#4f7a2e"] },
		{ "on": HIP, "at": Vector3(3, 3, -10), "way": Vector3(0.4, -1, -0.5), "links": 5, "link": 3.4, "wide": 4.0, "tip": 5.0, "stiff": 0.05, "weight": 0.25, "tones": ["#aecb58", "#7ba63c", "#4f7a2e"] },
	],
	&"vespera": [
		{ "on": BACK, "at": Vector3(-5, 0, -4), "way": Vector3(-0.5, -0.9, -0.8), "links": 9, "link": 4.2, "wide": 7.0, "tip": 9.0, "stiff": 0.04, "weight": 0.16, "tones": ["#8a3fc0", "#5b2a86", "#4a1f70", "#efc55a"] },
		{ "on": BACK, "at": Vector3(5, 0, -4), "way": Vector3(0.5, -0.9, -0.8), "links": 8, "link": 4.2, "wide": 7.0, "tip": 9.0, "stiff": 0.04, "weight": 0.16, "tones": ["#8a3fc0", "#5b2a86", "#4a1f70", "#efc55a"] },
	],
	&"lyra": [
		{ "on": HEAD, "at": Vector3(-2, 1, -8), "way": Vector3(-0.2, -1, -0.5), "links": 9, "link": 3.8, "wide": 8.0, "stiff": 0.05, "weight": 0.25, "tones": ["#b0bfd3", "#7886a3", "#4a8bc2"] },
		{ "on": HEAD, "at": Vector3(2, 1, -8), "way": Vector3(0.2, -1, -0.5), "links": 8, "link": 3.8, "wide": 8.0, "stiff": 0.05, "weight": 0.25, "tones": ["#b0bfd3", "#7886a3", "#4a8bc2"] },
	],
	&"tork": [
		{ "on": HEAD, "at": Vector3(0, 7, -9), "way": Vector3(0, -0.3, -1), "links": 7, "link": 3.8, "wide": 7.0, "stiff": 0.07, "weight": 0.2, "tones": ["#d5654f", "#ab4540", "#7b2f35"] },
		{ "on": BACK, "at": Vector3(-8, 0, -3), "way": Vector3(-0.5, -1, -0.5), "links": 8, "link": 4.4, "wide": 8.0, "tip": 9.0, "stiff": 0.05, "weight": 0.3, "tones": ["#ab4540", "#7b2f35", "#5a2230"] },
		{ "on": BACK, "at": Vector3(8, 0, -3), "way": Vector3(0.5, -1, -0.5), "links": 8, "link": 4.4, "wide": 8.0, "tip": 9.0, "stiff": 0.05, "weight": 0.3, "tones": ["#ab4540", "#7b2f35", "#5a2230"] },
	],
	&"bram": [
		{ "on": HEAD, "at": Vector3(-3, -2, -7), "way": Vector3(-0.2, -1, -0.3), "links": 7, "link": 3.4, "wide": 5.0, "stiff": 0.03, "weight": 0.04, "tones": ["#a6e4f5", "#69b4dd", "#3f7fb5"] },
		{ "on": HEAD, "at": Vector3(3, -2, -7), "way": Vector3(0.2, -1, -0.3), "links": 7, "link": 3.4, "wide": 5.0, "stiff": 0.03, "weight": 0.04, "tones": ["#a6e4f5", "#69b4dd", "#3f7fb5"], "sparks": 0.5 },
	],
}


## Los mechones de una raza con ese aspecto. `caped`: lleva una capa de tienda, que ocupa el sitio de la suya.
static func locks(race: StringName, look: Dictionary, caped: bool, helmed: bool = false) -> Array[Flow.Lock]:
	var out: Array[Flow.Lock] = []
	var ramp := Appearance.trait_ramp(look)
	var skin := Appearance.skin_ramp(look)
	for info: Dictionary in LOOKS.get(race, []):
		if caped and info.has("back"):
			continue
		# El yelmo tapa el pelo de arriba y el sombrero del micélido; lo que cae por la nuca sigue fuera.
		if helmed and (info.has("hair") or race == &"mycelid" and info.on == HEAD):
			continue
		# Cuernos y corona ya llenan la cabeza del forjado: con ellos solo arde la nuca.
		if info.has("hair") and look.traitStyle >= 2:
			continue
		var tones: Array[Color] = []
		if info.tones is String:
			tones = fire(ramp[2]) if info.tones == "fire" else frost(ramp[2])
		else:
			for tone: String in info.tones:
				tones.append(ramp[2] if tone == "trait" else skin[1] if tone == "skin" else Color(tone))
		out.append(Flow.make(info.merged({ "glows": info.tones is String, "over": info.has("hair") }), tones))
	return out


## Fuego de un color: casi blanco en la raíz, su tono en el medio, y hacia la punta gira a magenta y a violeta. Ese giro, y no
## oscurecer sin más, es lo que lo hace arder.
static func fire(main: Color) -> Array[Color]:
	return [main.lerp(Color("#fff8cc"), 0.68), main, main.lerp(Color("#e0307c"), 0.62), main.lerp(Color("#5a1ea6"), 0.8)]


static func frost(main: Color) -> Array[Color]:
	return [main.lerp(Color.WHITE, 0.72), main.lerp(Color("#a8dcff"), 0.55), main.lerp(Color("#5a86e0"), 0.7), main.lerp(Color("#5a3cc0"), 0.78)]
