class_name BossFlow
## Qué le ondea a cada jefe: crines de musgo y de fuego, tentáculos, bigotes, velos. Lo mueve Flow; los agarres (cabeza y
## espalda de cada dibujo) los escribe build_bosses.py en BossFrames.MARKS. Medidas en píxeles de su hoja.

enum { HEAD, BACK }

const MOSS := ["#93bd55", "#4f8440", "#2f5a38", "#1c3a30"]
## Los primeros tonos son los de la paleta que la furia cambia: así la melena arde del mismo color que el horno.
const FIRE := ["#fff8c8", "#ffb13d", "#ff6a24", "#8a1f5c"]
const EERIE := ["#47283c", "#6c3f48", "#47283c", "#35c4c0", "#8ff0dc"]
const WHISKER := ["#27577c", "#4f98ac", "#6fe2ff", "#d0fbff"]
const FIN := ["#7a2f8a", "#b052b8", "#e08ad8", "#ffd0f4"]
const VEIL := ["#463889", "#2e2460", "#2e2460", "#9ff0f4"]

const THREADS := ["#ffe2b0", "#ff7a5c", "#e03a4c", "#a01c3c"]
const MIST := ["#d8e6de", "#a3b7b8", "#6c7f8a", "#3a4854"]
const GAOL := ["#20233a", "#131524", "#320e1c", "#0a0b15"]

static var LOCKS: Dictionary[StringName, Array] = {
	&"moss_colossus": [
		_row(HEAD, Vector3(0, -12, 12), Vector3(0, -1, 0.3), 7, 4.5, 15.0, MOSS, { "stiff": 0.06, "weight": 0.4 }),
		_row(HEAD, Vector3(-9, -9, 10), Vector3(-0.25, -1, 0.2), 6, 4.5, 11.0, MOSS, { "stiff": 0.06, "weight": 0.4 }),
		_row(HEAD, Vector3(9, -9, 10), Vector3(0.25, -1, 0.2), 6, 4.5, 11.0, MOSS, { "stiff": 0.06, "weight": 0.4 }),
		_row(BACK, Vector3(0, 0, -12), Vector3(0, -1, -0.7), 10, 6.0, 24.0, MOSS, { "stiff": 0.05, "weight": 0.45 }),
		_row(BACK, Vector3(-20, 0, -8), Vector3(-0.4, -1, -0.6), 9, 5.5, 18.0, MOSS, { "stiff": 0.05, "weight": 0.45 }),
		_row(BACK, Vector3(20, 0, -8), Vector3(0.4, -1, -0.6), 9, 5.5, 18.0, MOSS, { "stiff": 0.05, "weight": 0.45 }),
	],
	&"vulcanor": [
		_row(HEAD, Vector3(0, 12, -6), Vector3(0, 0.8, -1), 9, 7.0, 26.0, FIRE, { "stiff": 0.1, "flicker": 0.32, "sparks": 5.0, "glows": true }),
		_row(HEAD, Vector3(-9, 9, -5), Vector3(-0.6, 0.6, -0.9), 8, 6.0, 20.0, FIRE, { "stiff": 0.1, "flicker": 0.32, "sparks": 2.0, "glows": true }),
		_row(HEAD, Vector3(9, 9, -5), Vector3(0.6, 0.6, -0.9), 8, 6.0, 20.0, FIRE, { "stiff": 0.1, "flicker": 0.32, "sparks": 2.0, "glows": true }),
		_row(HEAD, Vector3(0, 0, -10), Vector3(0, -0.3, -1), 9, 6.0, 20.0, FIRE, { "stiff": 0.07, "flicker": 0.28, "glows": true }),
		_row(HEAD, Vector3(0, -12, 11), Vector3(0, -1, 0.35), 7, 4.6, 14.0, FIRE, { "stiff": 0.08, "flicker": 0.25, "glows": true }),
		_row(HEAD, Vector3(-7, -9, 9), Vector3(-0.35, -1, 0.25), 6, 4.2, 11.0, FIRE, { "stiff": 0.08, "flicker": 0.25, "glows": true }),
		_row(HEAD, Vector3(7, -9, 9), Vector3(0.35, -1, 0.25), 6, 4.2, 11.0, FIRE, { "stiff": 0.08, "flicker": 0.25, "glows": true }),
	],
	&"dune_devourer": [
		_row(BACK, Vector3(-16, 6, 6), Vector3(-0.9, -0.5, 0.3), 11, 5.0, 6.0, EERIE, { "tip": 3.0, "stiff": 0.035, "weight": 0.25 }),
		_row(BACK, Vector3(16, 6, 6), Vector3(0.9, -0.5, 0.3), 11, 5.0, 6.0, EERIE, { "tip": 3.0, "stiff": 0.035, "weight": 0.25 }),
		_row(BACK, Vector3(-10, 0, -10), Vector3(-0.7, -0.3, -1), 12, 5.0, 7.0, EERIE, { "tip": 3.0, "stiff": 0.035, "weight": 0.2 }),
		_row(BACK, Vector3(10, 0, -10), Vector3(0.7, -0.3, -1), 12, 5.0, 7.0, EERIE, { "tip": 3.0, "stiff": 0.035, "weight": 0.2 }),
		_row(HEAD, Vector3(-9, -4, 8), Vector3(-0.3, -1, 0.5), 9, 4.0, 4.0, EERIE, { "tip": 2.0, "stiff": 0.03, "weight": 0.35 }),
		_row(HEAD, Vector3(9, -4, 8), Vector3(0.3, -1, 0.5), 9, 4.0, 4.0, EERIE, { "tip": 2.0, "stiff": 0.03, "weight": 0.35 }),
	],
	&"salt_leviathan": [
		_row(HEAD, Vector3(-7, 1, 2), Vector3(-0.9, -0.4, -0.3), 12, 5.0, 3.4, WHISKER, { "tip": 1.6, "stiff": 0.035, "weight": 0.1 }),
		_row(HEAD, Vector3(7, 1, 2), Vector3(0.9, -0.4, -0.3), 12, 5.0, 3.4, WHISKER, { "tip": 1.6, "stiff": 0.035, "weight": 0.1 }),
		_row(BACK, Vector3(0, 8, -6), Vector3(0, 0.1, -1), 10, 6.0, 18.0, FIN, { "stiff": 0.06, "weight": 0.1 }),
		_row(BACK, Vector3(-6, -4, -5), Vector3(-0.5, -0.5, -1), 9, 5.5, 14.0, FIN, { "stiff": 0.05, "weight": 0.15 }),
		_row(BACK, Vector3(6, -4, -5), Vector3(0.5, -0.5, -1), 9, 5.5, 14.0, FIN, { "stiff": 0.05, "weight": 0.15 }),
		_row(HEAD, Vector3(0, -6, 0), Vector3(0, -1, -0.1), 7, 4.4, 8.0, WHISKER, { "stiff": 0.06, "weight": 0.3 }),
	],
	# Su melena es hilo suelto y llega hasta el suelo; la capa, los jirones de lo que le fueron pidiendo.
	&"maitehk": [
		_row(HEAD, Vector3(0, 6, -9), Vector3(0, -0.5, -1), 13, 6.5, 15.0, THREADS, { "tip": 2.0, "stiff": 0.035, "weight": 0.14 }),
		_row(HEAD, Vector3(-7, 4, -7), Vector3(-0.6, -0.5, -0.9), 12, 6.5, 11.0, THREADS, { "tip": 1.5, "stiff": 0.03, "weight": 0.12 }),
		_row(HEAD, Vector3(7, 4, -7), Vector3(0.6, -0.5, -0.9), 12, 6.5, 11.0, THREADS, { "tip": 1.5, "stiff": 0.03, "weight": 0.12 }),
		_row(BACK, Vector3(-9, 2, -8), Vector3(-0.5, -0.8, -0.8), 11, 6.0, 4.0, THREADS, { "tip": 1.0, "stiff": 0.03, "weight": 0.1 }),
		_row(BACK, Vector3(9, 2, -8), Vector3(0.5, -0.8, -0.8), 11, 6.0, 4.0, THREADS, { "tip": 1.0, "stiff": 0.03, "weight": 0.1 }),
	],
	&"naerun": [
		_row(HEAD, Vector3(0, 2, -9), Vector3(0, -0.9, -0.8), 11, 6.0, 14.0, MIST, { "tip": 2.0, "stiff": 0.04, "weight": 0.2 }),
		_row(HEAD, Vector3(-7, 0, -6), Vector3(-0.4, -1, -0.5), 10, 6.0, 9.0, MIST, { "tip": 1.5, "stiff": 0.04, "weight": 0.2 }),
		_row(HEAD, Vector3(7, 0, -6), Vector3(0.4, -1, -0.5), 10, 6.0, 9.0, MIST, { "tip": 1.5, "stiff": 0.04, "weight": 0.2 }),
	],
	&"morvath": [
		_row(BACK, Vector3(-16, 8, -12), Vector3(-0.5, -0.8, -0.9), 10, 7.0, 20.0, GAOL, { "tip": 7.0, "stiff": 0.045, "weight": 0.3 }),
		_row(BACK, Vector3(16, 8, -12), Vector3(0.5, -0.8, -0.9), 10, 7.0, 20.0, GAOL, { "tip": 7.0, "stiff": 0.045, "weight": 0.3 }),
	],
	&"crystal_oracle": [
		_row(BACK, Vector3(-16, 4, -4), Vector3(-1, -0.7, -0.5), 12, 6.0, 16.0, VEIL, { "tip": 7.0, "stiff": 0.035, "weight": 0.12 }),
		_row(BACK, Vector3(16, 4, -4), Vector3(1, -0.7, -0.5), 12, 6.0, 16.0, VEIL, { "tip": 7.0, "stiff": 0.035, "weight": 0.12 }),
		_row(BACK, Vector3(-6, 4, -7), Vector3(-0.5, -0.9, -0.7), 13, 6.0, 15.0, VEIL, { "tip": 6.0, "stiff": 0.035, "weight": 0.16 }),
		_row(BACK, Vector3(6, 4, -7), Vector3(0.5, -0.9, -0.7), 13, 6.0, 15.0, VEIL, { "tip": 6.0, "stiff": 0.035, "weight": 0.16 }),
	],
}


static func _row(on: int, at: Vector3, way: Vector3, links: int, link: float, wide: float, tones: Array, more: Dictionary) -> Dictionary:
	return more.merged({ "on": on, "at": at, "way": way, "links": links, "link": link, "wide": wide, "tones": tones })


static func of(id: StringName) -> Flow:
	var flow := Flow.new()
	for info: Dictionary in LOCKS.get(id, []):
		var tones: Array[Color] = []
		for tone: String in info.tones:
			tones.append(Color(tone))
		flow.locks.append(Flow.make(info, tones))
	return flow
