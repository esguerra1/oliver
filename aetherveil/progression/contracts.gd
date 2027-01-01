class_name Contracts
extends RefCounted
## Contratos diarios y semanales. Salen de la fecha, así todos los jugadores ven los mismos.

const DAILY: Array[Dictionary] = [
	{ "goal": &"kill", "text": "Derrota a %d enemigos", "count": 25, "amber": 120, "fragments": 6 },
	{ "goal": &"kill_sporeling", "text": "Aplasta %d Esporines", "count": 10, "amber": 100, "fragments": 5 },
	{ "goal": &"kill_sapro_beast", "text": "Caza %d Sapro-Bestias", "count": 6, "amber": 140, "fragments": 7 },
	{ "goal": &"kill_frost_golem", "text": "Quiebra %d Gólems Gálidos", "count": 3, "amber": 160, "fragments": 8 },
	{ "goal": &"purify", "text": "Purifica %d monolitos", "count": 2, "amber": 150, "fragments": 8 },
	{ "goal": &"crit", "text": "Asesta %d golpes críticos", "count": 60, "amber": 110, "fragments": 5 },
	{ "goal": &"reaction", "text": "Provoca %d reacciones elementales", "count": 5, "amber": 150, "fragments": 8 },
	{ "goal": &"gather", "text": "Recoge %d materiales en las incursiones", "count": 12, "amber": 110, "fragments": 6 },
	{ "goal": &"fish", "text": "Pesca %d peces", "count": 6, "amber": 110, "fragments": 6 },
	{ "goal": &"ritual", "text": "Supera %d Cámaras de Ritual", "count": 1, "amber": 160, "fragments": 8 },
	{ "goal": &"perfect", "text": "Haz %d esquivas perfectas", "count": 8, "amber": 130, "fragments": 7 },
	{ "goal": &"elite", "text": "Vence a %d élites", "count": 4, "amber": 140, "fragments": 7 },
	{ "goal": &"upgrade", "text": "Mejora equipo %d veces en la Forja", "count": 2, "amber": 90, "fragments": 5 },
]
const WEEKLY: Array[Dictionary] = [
	{ "goal": &"boss", "text": "Derriba a %d jefes de incursión", "count": 3, "amber": 500, "fragments": 40 },
	{ "goal": &"kill", "text": "Derrota a %d enemigos esta semana", "count": 180, "amber": 450, "fragments": 35 },
	{ "goal": &"rift", "text": "Cierra %d Grietas Fracturadas", "count": 3, "amber": 600, "fragments": 45 },
	{ "goal": &"gather", "text": "Recoge %d materiales esta semana", "count": 70, "amber": 450, "fragments": 35 },
]


static func today() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)


## Las semanas empiezan en lunes.
static func week(day: int = today()) -> int:
	@warning_ignore("integer_division")
	return (day + 3) / 7


## Lista vigente: tres diarios y uno semanal, cada uno con su clave de progreso.
static func current(day: int = today()) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 7919
	var pool := DAILY.duplicate()
	var list: Array[Dictionary] = []
	for i in 3:
		var pick: Dictionary = pool.pop_at(rng.randi() % pool.size()).duplicate()
		pick["key"] = "d%d_%s" % [day, pick.goal]
		pick["weekly"] = false
		list.append(pick)
	var this_week := week(day)
	var big: Dictionary = WEEKLY[this_week % WEEKLY.size()].duplicate()
	big["key"] = "w%d_%s" % [this_week, big.goal]
	big["weekly"] = true
	list.append(big)
	return list
