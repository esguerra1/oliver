class_name BossWits
## Lo listo que es cada jefe. Son las mismas mañas para todos (Boss y BossMind) y cada uno las usa más que el anterior: el
## Coloso enseña a pelear y el Oráculo ya ha visto cómo peleas.

const CONE := TelegraphParams.Shape.CONE
const CIRCLE := TelegraphParams.Shape.CIRCLE
const LINE := TelegraphParams.Shape.LINE

## hits: por cuánto se multiplica su daño. tempo: por cuánto se multiplican sus tiempos (menos, más rápido). press: segundos seguidos de golpes que aguanta antes de pensar en
## cubrirse; guards: con qué probabilidad lo hace; rest: segundos hasta poder repetirlo; parries: ¿devuelve el golpe?
## chain: ataques de más que puede encadenar en cada fase; linked: probabilidad de cada uno. holds: de retrasar un golpe ya
## enseñado. punish: de castigar a quien bebe. reads: cuánto cambia de ataques según tu costumbre. circles: te rodea.
const ALL: Dictionary[StringName, Dictionary] = {
	# Maestro: se cubre de vez en cuando, pero no devuelve. Ahí se aprende a esperar.
	&"moss_colossus": { "hits": 1.0, "tempo": 1.0, "press": 6.0, "guards": 0.4, "rest": 15.0, "parries": false, "chain": [0, 1], "linked": 0.35, "holds": 0.0, "punish": 0.2, "reads": 0.0, "circles": false,
		"riposte": { "clip": &"a", "shape": CONE, "damage": 18.0, "options": { "radius": 120.0, "angle_degrees": 100.0, "knockback": 260.0, "fx": &"roots", "color": Color("#ff4d3d") } } },
	# Herrero: para con el yunque y devuelve. Primer parry de verdad.
	&"vulcanor": { "hits": 1.05, "tempo": 0.95, "press": 5.0, "guards": 0.6, "rest": 11.0, "parries": true, "chain": [1, 2], "linked": 0.4, "holds": 0.15, "punish": 0.45, "reads": 0.3, "circles": true,
		"riposte": { "clip": &"a", "shape": CONE, "damage": 22.0, "options": { "radius": 128.0, "angle_degrees": 96.0, "knockback": 320.0, "fx": &"magma", "element": &"fire", "color": Color("#ff2f55") } } },
	# Emboscador: no para golpes, se hunde y sale debajo.
	&"dune_devourer": { "hits": 1.1, "tempo": 0.93, "press": 4.6, "guards": 0.65, "rest": 10.0, "parries": false, "chain": [1, 2], "linked": 0.45, "holds": 0.2, "punish": 0.6, "reads": 0.4, "circles": false,
		"riposte": { "clip": &"a", "shape": CONE, "damage": 22.0, "options": { "radius": 120.0, "angle_degrees": 100.0, "knockback": 280.0, "fx": &"claw", "color": Color("#ff3a52") } } },
	# Cazador: cadenas largas, golpes que esperan y un coletazo por respuesta.
	&"salt_leviathan": { "hits": 1.16, "tempo": 0.9, "press": 4.2, "guards": 0.7, "rest": 9.0, "parries": true, "chain": [1, 2], "linked": 0.55, "holds": 0.3, "punish": 0.75, "reads": 0.6, "circles": true,
		"riposte": { "clip": &"e", "shape": CONE, "damage": 24.0, "options": { "radius": 132.0, "angle_degrees": 120.0, "knockback": 360.0, "fx": &"splash", "color": Color("#ff3a6a") } } },
	# Vidente: ya sabe lo que vas a hacer. Lo usa todo, y su respuesta alcanza en redondo.
	&"crystal_oracle": { "hits": 1.22, "tempo": 0.88, "press": 3.6, "guards": 0.85, "rest": 7.5, "parries": true, "chain": [1, 3], "linked": 0.6, "holds": 0.4, "punish": 0.9, "reads": 1.0, "circles": false,
		"riposte": { "clip": &"e", "shape": CIRCLE, "damage": 24.0, "options": { "radius": 116.0, "knockback": 380.0, "fx": &"prism_line", "element": &"prismatic", "color": Color("#ff2448") } } },
	# Los tres del segundo arco tienen tres fases: `marks` dice en qué parte de su vida cambian. `intro` y `reveal`: lo que dura
	# su entrada y cuándo ruge en ella. `change` y `fall`: lo que dura su cambio de fase y su caída, si no es lo de siempre.
	# Juez: no corre nunca. Su respuesta es una media luna que viene del lado del que pegas.
	&"ekkarion": { "hits": 1.42, "tempo": 0.87, "press": 3.3, "guards": 0.87, "rest": 7.0, "parries": true, "chain": [1, 2, 3], "linked": 0.62, "holds": 0.45, "punish": 0.92, "reads": 1.05, "circles": true, "marks": [0.66, 0.33],
		"riposte": { "clip": &"a", "shape": CONE, "damage": 26.0, "options": { "radius": 136.0, "angle_degrees": 130.0, "knockback": 360.0, "fx": &"claw", "color": Color("#ff4a2e") } } },
	# Doliente: aguanta y aguanta, y de pronto cae encima.
	&"naerun": { "hits": 1.5, "tempo": 0.86, "press": 3.1, "guards": 0.89, "rest": 6.5, "parries": true, "chain": [1, 2, 3], "linked": 0.64, "holds": 0.5, "punish": 0.94, "reads": 1.1, "circles": true, "marks": [0.66, 0.33],
		"riposte": { "clip": &"b", "shape": CIRCLE, "damage": 26.0, "options": { "radius": 122.0, "knockback": 380.0, "fx": &"splash", "element": &"water", "color": Color("#ff3f7e") } } },
	# Carcelero: lento con una llave; con seis manos, ya no.
	&"morvath": { "hits": 1.58, "tempo": 0.85, "press": 3.0, "guards": 0.92, "rest": 6.0, "parries": true, "chain": [1, 2, 3], "linked": 0.66, "holds": 0.55, "punish": 0.97, "reads": 1.15, "circles": false, "marks": [0.66, 0.33], "intro": 4.6, "reveal": 2.5,
		"riposte": { "clip": &"a", "shape": CONE, "damage": 28.0, "options": { "radius": 146.0, "angle_degrees": 150.0, "knockback": 380.0, "fx": &"claw", "color": Color("#ff2438") } } },
	# La última. Todo lo de los demás a la vez, y se cura con lo que te quita.
	&"maitehk": { "hits": 1.62, "tempo": 0.82, "press": 2.6, "guards": 0.95, "rest": 5.0, "parries": true, "chain": [1, 3, 4], "linked": 0.7, "holds": 0.6, "punish": 1.0, "reads": 1.2, "circles": true, "marks": [0.66, 0.33], "intro": 7.4, "reveal": 5.4, "change": 4.6, "fall": 6.2,
		"riposte": { "clip": &"b", "shape": CONE, "damage": 28.0, "options": { "radius": 150.0, "angle_degrees": 140.0, "knockback": 300.0, "fx": &"claw", "color": Color("#ff3a48") } } },
}


static func of(id: StringName) -> Dictionary:
	return ALL.get(id, ALL[&"moss_colossus"])
