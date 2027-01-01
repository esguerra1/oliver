class_name WeeklyBoss
extends RefCounted
## Jefe de la semana: uno de los que ya se pueden visitar paga un premio aparte la primera vez que se le vence.
## Cambia los lunes y vuelve a salir más adelante: saltarse una semana no cierra nada.

const PRIZE: Dictionary[StringName, int] = { &"lagrimas_eter": 40, &"fragmentos_cromaticos": 20 }


## La incursión de esta semana; vacío para quien aún no ha ganado ninguna. Queda fijada aunque luego se abran otras.
static func biome(profile: PlayerProfile) -> StringName:
	if profile.cleared.is_empty():
		return &""
	var week := Contracts.week()
	if int(profile.weekly.week) != week:
		var open := Biomes.ALL.keys().filter(func(id: StringName) -> bool: return Biomes.unlocked(id, profile))
		profile.weekly = { "week": week, "biome": String(open[week % open.size()]), "done": false }
	return StringName(str(profile.weekly.biome))


static func waiting(profile: PlayerProfile) -> bool:
	return biome(profile) != &"" and not profile.weekly.done


## Al ganar en esa incursión: entrega el premio y dice si tocaba.
static func win(profile: PlayerProfile, where: StringName) -> bool:
	if biome(profile) != where or not waiting(profile):
		return false
	profile.weekly.done = true
	for id in PRIZE:
		EconomyManager.add(id, PRIZE[id])
	return true


static func restore(raw: Dictionary) -> Dictionary:
	var place := StringName(str(raw.get("biome", "")))
	if not Biomes.ALL.has(place):
		return blank()
	return { "week": maxi(0, int(raw.get("week", 0))), "biome": String(place), "done": bool(raw.get("done", false)) }


static func blank() -> Dictionary:
	return { "week": 0, "biome": "", "done": false }
