class_name Ahead
extends RefCounted
## Lo que le espera a este jugador, hoy o cuando vuelva. Solo lee la partida: nada de esto caduca ni se pierde por faltar.


## Hasta `limit` líneas { icon, text }, primero lo que ya se puede recoger.
static func list(profile: PlayerProfile, limit: int = 3) -> Array[Dictionary]:
	var now: Array[Dictionary] = []
	var later: Array[Dictionary] = []
	_remnant(profile, now)
	_story(profile, now, later)
	_temper(profile, now, later)
	if Awakening.is_open(profile, &"daily"):
		_gift(profile, now, later)
	_farm(profile, now, later)
	_helper(profile, now, later)
	if Awakening.whole(profile):
		_weekly(profile, later)
	_gold(profile, later)
	_gate(profile, later)
	now.append_array(later)
	return now.slice(0, limit)


## Lo que dejó en el suelo al caer.
static func _remnant(profile: PlayerProfile, now: Array[Dictionary]) -> void:
	if not profile.remnant.is_empty():
		now.append(_line(&"coin", "Tu rastro: %d de ámbar en %s" % [profile.remnant.amount, Biomes.ALL[StringName(profile.remnant.biome)].name]))


## La pieza dorada asegurada, cuando ya está cerca: la mala suerte también cuenta para algo.
static func _gold(profile: PlayerProfile, later: Array[Dictionary]) -> void:
	var left := DropTables.GOLD_AFTER - int(profile.droughts.get(&"gold", 0))
	if left <= DropTables.GOLD_AFTER / 2 and Awakening.whole(profile):
		later.append(_line(&"chest_gold", "Pieza dorada asegurada en %d jefes o antes" % left if left > 1 else "El próximo jefe suelta una pieza dorada"))


static func _gift(profile: PlayerProfile, now: Array[Dictionary], later: Array[Dictionary]) -> void:
	var prize := DailyRewards.info(DailyRewards.reward(profile, DailyRewards.next_day(profile)).keys()[0])
	if DailyRewards.can_claim(profile):
		now.append(_line(prize.iconKey, "Hoy tienes un regalo: %s" % prize.name))
	else:
		later.append(_line(prize.iconKey, "Mañana, otro regalo: %s" % prize.name))


static func _story(profile: PlayerProfile, now: Array[Dictionary], later: Array[Dictionary]) -> void:
	var step := Story.current(profile)
	if step.is_empty():
		return
	if Story.is_done(profile):
		now.append(_line(&"quest", "Lyra te debe un premio: «%s»" % step.title))
	else:
		later.append(_line(&"quest", "Historia: %s" % step.task))


## Lo más cerca de mejorar de lo que lleva puesto: ya, o cuánto falta.
static func _temper(profile: PlayerProfile, now: Array[Dictionary], later: Array[Dictionary]) -> void:
	var best: ItemInstance = null
	for item: ItemInstance in profile.gear.values():
		if item != null and item.upgrade < ItemDB.MAX_UPGRADE and (best == null or item.upgrade_cost() < best.upgrade_cost()):
			best = item
	if best == null:
		return
	var gap := best.upgrade_cost() - int(profile.currencies[EconomyManager.AMBER])
	if gap <= 0:
		now.append(_line(&"hammer", "Ya puedes mejorar en la Forja: %s +%d" % [best.data().display_name, best.upgrade + 1]))
	else:
		later.append(_line(&"hammer", "Te faltan %d de ámbar: %s +%d" % [gap, best.data().display_name, best.upgrade + 1]))


static func _farm(profile: PlayerProfile, now: Array[Dictionary], later: Array[Dictionary]) -> void:
	var ripe := 0
	var soonest := -1
	for i in profile.home.beds.size():
		var left := profile.home.left(i)
		if left == 0:
			ripe += 1
		elif left > 0:
			soonest = left if soonest < 0 else mini(soonest, left)
	if ripe > 0:
		now.append(_line(&"crop_wheat", "%d cultivos listos en tu Isla" % ripe if ripe > 1 else "Un cultivo listo en tu Isla"))
	elif soonest > 0:
		later.append(_line(&"crop_wheat", "Tu huerta estará lista en %s" % FarmWindow.clock(soonest)))


static func _helper(profile: PlayerProfile, now: Array[Dictionary], later: Array[Dictionary]) -> void:
	var left := Workers.left(profile.home)
	if left == 0:
		now.append(_line(&"worker", "Tu ayudante ha vuelto con materiales"))
	elif left > 0:
		later.append(_line(&"worker", "Tu ayudante vuelve en %s" % FarmWindow.clock(left)))


static func _weekly(profile: PlayerProfile, later: Array[Dictionary]) -> void:
	if WeeklyBoss.waiting(profile):
		later.append(_line(&"tears", "Jefe de la semana: %s" % String(Biomes.ALL[WeeklyBoss.biome(profile)].boss_name).get_slice(",", 0)))


## La siguiente mazmorra por abrir.
static func _gate(profile: PlayerProfile, later: Array[Dictionary]) -> void:
	for id: StringName in Biomes.ALL:
		var info: Dictionary = Biomes.ALL[id]
		if not Biomes.unlocked(id, profile) and not info.get("soon", false):
			later.append(_line(&"portal", "Por descubrir: %s" % info.name))
			return


static func _line(icon: StringName, text: String) -> Dictionary:
	return { "icon": icon, "text": text }
