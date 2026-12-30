class_name Relics
extends RefCounted
## Cartas de Reliquia: mejoras que duran solo la incursión. Una nueva es otra entrada de ALL; si hace algo más que sumar
## estadísticas, lo resuelve RelicSystem preguntando PlayerController.relic(id).

## tiers: cuántas veces se puede mejorar. stats: lo que suma cada nivel. seconds: si caduca.
const ALL: Dictionary[StringName, Dictionary] = {
	&"giant": { "name": "Bendición del Gigante", "icon": &"relic_giant", "tiers": 1, "seconds": 60.0, "stats": { &"health": 0.30 }, "text": "Creces y ganas +30% de vida durante 60 s.", "color": Color("#8df0a0") },
	&"thorns": { "name": "Corona de Espinas", "icon": &"relic_thorns", "tiers": 2, "stats": { &"thorns": 0.30 }, "text": "Devuelves el 30% del daño recibido.", "color": Color("#d0a578") },
	&"vital": { "name": "Vitalidad", "icon": &"relic_vital", "tiers": 3, "stats": { &"health": 0.25 }, "text": "+25% de vida máxima.", "color": Color("#ff9ad0") },
	&"storm": { "name": "Tormenta de Eco", "icon": &"relic_storm", "tiers": 2, "stats": {}, "text": "Tus críticos sueltan un rayo a dos enemigos cercanos.", "color": Color("#fff27a") },
	&"ghost": { "name": "Paso Fantasmal", "icon": &"relic_ghost", "tiers": 2, "stats": { &"dash": 0.25 }, "text": "La esquiva se recarga un 25% antes.", "color": Color("#d9ccff") },
	&"flame": { "name": "Estela Ardiente", "icon": &"relic_flame", "tiers": 2, "stats": {}, "text": "Al esquivar dejas una llamarada donde estabas.", "color": Color("#ff9a3d") },
	&"aegis": { "name": "Égida del Velo", "icon": &"relic_aegis", "tiers": 2, "stats": {}, "text": "Cada 14 s ganas un escudo del 12% de tu vida.", "color": Color("#9fd8ff") },
	&"breath": { "name": "Último Aliento", "icon": &"relic_breath", "tiers": 1, "stats": {}, "text": "Una vez: en lugar de caer, te levantas con el 35% de vida.", "color": Color("#ffd98a") },
	&"glass": { "name": "Corazón de Cristal", "icon": &"relic_glass", "tiers": 1, "stats": { &"power": 0.25, &"health": -0.15 }, "text": "+25% de daño, pero -15% de vida.", "color": Color("#8ff5e4") },
	&"edge": { "name": "Filo Resonante", "icon": &"t_power", "tiers": 3, "stats": { &"power": 0.12 }, "text": "+12% de daño.", "color": Color("#ff8a8a") },
	&"eye": { "name": "Ojo del Halcón", "icon": &"t_crit", "tiers": 3, "stats": { &"crit": 0.07, &"crit_damage": 0.12 }, "text": "+7% de crítico y +12% de daño crítico.", "color": Color("#ffd45e") },
	&"thirst": { "name": "Raíz Sedienta", "icon": &"rune_blood", "tiers": 2, "stats": { &"lifesteal": 0.03 }, "text": "Robas el 3% del daño como vida.", "color": Color("#ff6b6b") },
	&"tide": { "name": "Marea de Éter", "icon": &"t_ult", "tiers": 2, "stats": { &"ult": 0.30 }, "text": "La Ultimate se carga un 30% más rápido.", "color": Color("#7fb4ff") },
	&"haste": { "name": "Manos Ligeras", "icon": &"t_haste", "tiers": 2, "stats": { &"haste": 0.10 }, "text": "Las habilidades se recargan un 10% antes.", "color": Color("#8ff5e4") },
	&"luck": { "name": "Semilla Dorada", "icon": &"chest_gold", "tiers": 2, "stats": { &"luck": 0.25 }, "text": "+25% de suerte con el botín.", "color": Color("#ffc84a") },
}
## Fuerza de los efectos, por nivel de la reliquia.
const STORM: Array[float] = [0.35, 0.55]
const FLAME: Array[float] = [34.0, 54.0]
const AEGIS: Array[float] = [0.12, 0.18]
const AEGIS_EVERY: float = 14.0
const BREATH: float = 0.35
const GIANT_SIZE: float = 1.25
## Cambiar las tres cartas: precio en ámbar, el doble cada vez en la misma incursión.
const REROLL: int = 15

## XP de incursión que da cada enemigo según su rango; los élites, el doble.
const ORBS: Array[int] = [1, 2, 3, 0]
const MONOLITH_XP: int = 4
const RITUAL_XP: int = 9
const MAX_LEVEL: int = 10
## Los enemigos nuevos crecen con el escuadrón: las cartas dan ventaja, no un paseo.
const ENEMY_HEALTH: float = 0.05
const ENEMY_DAMAGE: float = 0.02


static func need(level: int) -> int:
	return 5 + 2 * level


static func reroll_price(times: int) -> int:
	return REROLL * int(pow(2, times))


## Tres cartas distintas que aún puedan mejorar.
static func offer(owned: Dictionary, amount: int = 3) -> Array[StringName]:
	var pool: Array[StringName] = []
	for id in ALL:
		if int(owned.get(id, 0)) < int(ALL[id].tiers):
			pool.append(id)
	pool.shuffle()
	return pool.slice(0, amount)


static func title(id: StringName, tier: int) -> String:
	return ALL[id].name + (" " + ["I", "II", "III"][clampi(tier, 1, 3) - 1] if int(ALL[id].tiers) > 1 else "")


static func stats(owned: Dictionary) -> Dictionary:
	var out := {}
	for id: StringName in owned:
		Stats.add(out, ALL[id].stats, float(owned[id]))
	return out


## Lo que llega de otro jugador: solo reliquias que existen y hasta su tope.
static func read(raw: Variant) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	if raw is Dictionary:
		for id in ALL:
			var tier: Variant = raw.get(String(id), 0)
			if (tier is int or tier is float) and int(tier) > 0:
				out[id] = mini(int(tier), ALL[id].tiers)
	return out
