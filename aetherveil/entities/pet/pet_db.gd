class_name PetDB
extends RefCounted
## Mascotas: nombre, hoja, papel, pasiva y crecimiento. El nivel (1 a 5) sale de lo comido; los corazones, de mimarla y de vencer jefes con ella.
## Con nivel y corazones evoluciona (FORMS). Los Ecos son crías de cada jefe (Biomes): nacen de su huevo en el nido del establo.

const MAX_LEVEL: int = 5
## Golosinas acumuladas para alcanzar cada nivel.
const NEEDED: Array[int] = [0, 2, 6, 12, 20]
## Afinidad: puntos por corazón, y cuánto mejora la pasiva cada uno.
const HEART_POINTS: int = 4
const HEARTS: int = 5
const HEART_BONUS: float = 0.04
const CARESS_POINTS: int = 1
const FEED_POINTS: int = 2
const TRIUMPH_POINTS: int = 2
## Cosecha por comida y lo que alimenta, según el escalón del cultivo.
const CROPS_PER_MEAL: Array[int] = [4, 2, 1]
const MEAL: Array[int] = [1, 1, 4]
## Forma adulta y forma plena: nivel y corazones que piden.
const FORMS: Array[Array] = [[1, 0], [3, 2], [5, 4]]
const FORM_NAMES: Array[String] = ["Cría", "Adulta", "Plena"]
## Las que salen de huevos, en el orden del bazar.
const EGGS: Array[StringName] = [&"pet_spore", &"pet_ember", &"pet_shade", &"pet_drop", &"pet_moth", &"pet_beast"]
## Estas se pagan con Fragmentos Cromáticos.
const RARE_EGGS: Array[StringName] = [&"pet_shade", &"pet_drop", &"pet_moth"]
const BUBBLE_EVERY: float = 20.0

## Papeles: qué hacen y cómo se llaman.
const ROLES: Dictionary[StringName, String] = { &"gather": "Recolectora", &"heal": "De apoyo", &"crit": "De apoyo", &"scout": "Exploradora" }
## Un Eco hace lo que su puesto en la lista de zonas: así una zona nueva ya trae el suyo.
const ECHO_ROLES: Array[StringName] = [&"gather", &"crit", &"scout", &"heal"]
## Huevo de Eco: probabilidad por jefe vencido y racha que lo asegura.
const ECHO_CHANCE: float = 0.05
const ECHO_AFTER: int = 25
## Lo que tarda en el nido, y lo que adelanta cada incursión ganada.
const NEST_TIME: int = 36000
const NEST_RUN: int = 7200
const ECHO: String = "echo_"

## Celda de las hojas y dónde pisan en ella (tools/characters/build_pets.py).
const CELL: int = 80
const FEET: int = 62

static var ALL: Dictionary[StringName, Dictionary] = _build()


static func _build() -> Dictionary[StringName, Dictionary]:
	var out: Dictionary[StringName, Dictionary] = {
		&"pet_spore": { "name": "Honguito Recolector", "role": &"gather", "egg": &"egg_spore", "color": Color("#ff9fb6") },
		&"pet_ember": { "name": "Brasita", "role": &"crit", "egg": &"egg_ember", "color": Color("#ff9a3d") },
		&"pet_shade": { "name": "Murciélago Sombrío", "role": &"scout", "egg": &"egg_shade", "color": Color("#ff5a6e") },
		&"pet_drop": { "name": "Gotita Rúnica", "role": &"heal", "egg": &"egg_drop", "color": Color("#7fe6f5") },
		&"pet_moth": { "name": "Mariposa de Éter", "role": &"scout", "egg": &"egg_moth", "color": Color("#8ff5e4") },
		&"pet_beast": { "name": "Cervatillo de Raíz", "role": &"gather", "egg": &"egg_beast", "color": Color("#c98a5a") },
	}
	var i := 0
	for zone: StringName in Biomes.ALL:
		if Biomes.ALL[zone].get("soon", false):
			continue
		out[StringName(ECHO + String(zone))] = { "name": "Eco de %s" % String(Biomes.ALL[zone].boss_name).get_slice(",", 0), "role": ECHO_ROLES[i % ECHO_ROLES.size()], "zone": zone,
				"egg": StringName("egg_echo_%s" % zone), "color": Biomes.ALL[zone].color }
		i += 1
	return out


static func echo_of(zone: StringName) -> StringName:
	return StringName(ECHO + String(zone))


static func is_echo(id: StringName) -> bool:
	return ALL.has(id) and ALL[id].has("zone")


## Solo los Ecos se incuban; los demás huevos se abren en la mano.
static func needs_nest(id: StringName) -> bool:
	return is_echo(id)


## ¿Tiene ese papel?
static func does(id: StringName, role: StringName) -> bool:
	return ALL.has(id) and ALL[id].role == role


static func level_for(treats: int) -> int:
	var level := 1
	for i in NEEDED.size():
		if treats >= NEEDED[i]:
			level = i + 1
	return level


static func grown(level: int, bond: int) -> bool:
	return level >= MAX_LEVEL and bond >= HEARTS


## 0 cría, 1 adulta, 2 plena.
static func form(level: int, bond: int) -> int:
	var out := 0
	for i in FORMS.size():
		if level >= FORMS[i][0] and bond >= FORMS[i][1]:
			out = i
	return out


static func egg_cost(id: StringName) -> Dictionary:
	return { EconomyManager.FRAGMENTS: EconomyManager.EGG_FRAGMENTS } if id in RARE_EGGS else { EconomyManager.AMBER: EconomyManager.EGG_AMBER }


static func hearts(points: int) -> int:
	return clampi(points / HEART_POINTS, 0, HEARTS)


static func reach(level: int, bond: int = 0) -> float:
	return (150.0 + 25.0 * level) * (1.0 + HEART_BONUS * bond)


static func crit(level: int, bond: int = 0) -> float:
	return (0.05 + 0.005 * (level - 1)) * (1.0 + HEART_BONUS * bond)


## Parte de la vida máxima que cura cada burbuja.
static func bubble(level: int, bond: int = 0) -> float:
	return (0.05 + 0.005 * (level - 1)) * (1.0 + HEART_BONUS * bond)


## A qué distancia huele un cofre o un acertijo.
static func nose(level: int, bond: int = 0) -> float:
	return (190.0 + 20.0 * level) * (1.0 + HEART_BONUS * bond)


## Lo que suma a quien la lleva.
static func stats(id: StringName, level: int, bond: int) -> Dictionary:
	return { &"crit": crit(level, bond) } if does(id, &"crit") else {}


static func describe(id: StringName, level: int, bond: int = 0) -> String:
	var head := "%s · %s. " % [ROLES[ALL[id].role], FORM_NAMES[form(level, bond)]]
	match ALL[id].role:
		&"gather": return head + "Recoge sola el ámbar, las lágrimas y los frascos a %d pasos." % int(reach(level, bond) / 10.0)
		&"crit": return head + "+%.1f%% de crítico y un rastro cálido." % (crit(level, bond) * 100.0)
		&"heal": return head + "Cada %d s te cura el %.1f%% de la vida." % [int(BUBBLE_EVERY), bubble(level, bond) * 100.0]
	return head + "Avisa en rojo de los golpes fuertes del jefe, y husmea cofres y acertijos a %d pasos." % int(nose(level, bond) / 10.0)


## Cómo llegar a la forma siguiente; vacío si ya es plena.
static func next_form(level: int, bond: int) -> String:
	var at := form(level, bond)
	return "" if at >= FORMS.size() - 1 else "%s al nivel %d con %d corazones" % [FORM_NAMES[at + 1], FORMS[at + 1][0], FORMS[at + 1][1]]
