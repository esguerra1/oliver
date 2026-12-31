extends Node
## Forja y Equilibrio: economía, equipo, huerta, ayudante, regalo diario, consumibles, guía y jefes con postura.
##   godot --headless --fixed-fps 60 --path . res://tests/v5_smoke.tscn -- --no-save --touch

var main: Main
var me: PlayerController
var profile: PlayerProfile
var fails: int = 0


func _ready() -> void:
	get_tree().create_timer(240.0).timeout.connect(func() -> void:
		check(false, "tiempo agotado")
		get_tree().quit(1))
	_old_save()
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	await wait(0.2)
	main._host(&"hub")
	await wait(0.8)
	me = PlayerController.local(self)
	profile = SaveManager.profile
	for id in Guides.ALL:
		profile.seen_guides[id] = true
	_gear()
	_farm()
	_helper()
	_gift()
	_care()
	await _windows()
	check(PathGuide.goal(me, main.arena) != Vector2.INF and PathGuide.lead(me, main.arena), "guía en la plaza")
	await _boss()
	await _trouble()
	get_tree().quit(1 if fails > 0 else 0)


func _old_save() -> void:
	var old := PlayerProfile.new()
	old.load_dict({ "version": 2, "level": 9, "home": { "levels": { "farm": 2, "cabin": 1 }, "beds": [{ "crop": "wheat", "planted": 1000 }] }, "pets": { "pet_spore": 3 } })
	var bed: Dictionary = old.home.beds[0]
	check(old.level == 9 and bed.crop == &"wheat" and int(bed.watered) == 0 and not bed.fertilized and old.home.worker.is_empty() and old.home.left(0) == 0, "una partida de la 4.0 carga con los campos nuevos vacíos")
	check(DailyRewards.can_claim(old) and DailyRewards.next_day(old) == 0 and old.quick == PlayerProfile.QUICK and old.hearts(&"pet_spore") == 0, "regalo diario, atajos y afinidad empiezan de cero")
	var bad := PlayerProfile.new()
	bad.load_dict({ "version": 2, "daily": { "day": 99, "last": "x" }, "quick": ["oro", 4], "bonds": { "pet_spore": 1e9, "x": 3 }, "home": { "worker": { "who": "rey", "job": 7 }, "chest_runes": { "echo": -4, "raro": 9 }, "chest_more": 900 } })
	check(DailyRewards.next_day(bad) < 7 and bad.quick == PlayerProfile.QUICK and bad.home.worker.is_empty() and bad.home.chest_runes.values().all(func(n: int) -> bool: return n >= 0) and bad.home.chest_size() <= 60 and bad.hearts(&"pet_spore") <= PetDB.HEARTS, "y una estropeada se corrige")


func _gear() -> void:
	profile.bag.clear()
	for i in 3:
		profile.add_item(ItemInstance.create(&"axe", ItemDB.Rarity.COMMON, 2))
	var best := ItemInstance.create(&"chest_dawn", ItemDB.Rarity.EPIC, 5)
	profile.add_item(best)
	profile.add_item(ItemInstance.create(&"cape_dawn", ItemDB.Rarity.EPIC, 5))
	var gain := Outfit.difference(profile, best, &"chest")
	check(gain.values().any(func(value: float) -> bool: return value > 0.0), "comparar dice qué se gana %s" % gain)
	var crit: float = profile.total_stats()[&"crit"]
	check(Outfit.equip_best(profile) >= 2 and profile.gear[&"chest"] == best, "equipar lo mejor se lo pone")
	check(profile.total_stats()[&"crit"] >= crit + 0.149 and profile.total_stats().get(&"dawn", 0.0) > 0.0, "2 piezas de Alba Solar: +15% de crítico y rayo de luz")
	check(Outfit.equip_best(profile) == 0, "y una segunda vez no hay nada que cambiar")
	var amber: int = profile.currencies[EconomyManager.AMBER]
	var haul := Salvage.recycle(profile, Salvage.commons(profile))
	check(haul[EconomyManager.AMBER] > 0 and profile.currencies[EconomyManager.AMBER] == amber + haul[EconomyManager.AMBER] and Salvage.commons(profile).is_empty(), "reciclar comunes dice cuánto ámbar da")
	var sage := ItemInstance.create(&"nexus_sage", ItemDB.Rarity.RARE, 5)
	profile.add_item(sage)
	profile.equip(sage)
	check(profile.run_xp_bonus() >= 0.2, "Nexus del Erudito: +20% de experiencia de incursión")


func _farm() -> void:
	var home := HomeState.new()
	home.levels[&"farm"] = 2
	home.plant(0, &"wheat")
	home.plant(1, &"wheat")
	var all := home.left(0)
	check(home.water(0) and not home.water(0) and home.left(0) < all * 0.8 and home.left(1) >= all - 1, "regar acelera un 30%% (%d frente a %d s)" % [home.left(0), all])
	check(home.fertilize(0) and not home.fertilize(0), "se abona una vez")
	check(home.rain() == 1 and not home.can_water(1), "la lluvia riega el resto")
	home.plant(2, &"wheat")
	home.beds[2].planted -= 999999
	check(home.left(2) == 0 and home.stage(2) == 2, "lo que está listo no se marchita")
	var dry: int = home.harvest(2).amount
	var more := 0
	var golden := 0
	for i in 200:
		home.plant(2, &"wheat")
		home.fertilize(2)
		home.beds[2].planted -= 999999
		var got := home.harvest(2)
		more += 1 if got.amount > dry else 0
		golden += 1 if got.golden else 0
	check(more == 200 and golden > 30 and golden < 95, "abonado siempre da más y a veces es Cosecha Dorada (%d de 200)" % golden)
	profile.cleared.erase(&"dunes")
	profile.cleared.erase(&"quartz")
	profile.materials[&"seed_cactus"] = 0
	check(HomeState.seed_cost(&"cactus", profile).is_empty(), "sin semilla ni mazmorra purificada no se planta cactus")
	profile.materials[&"seed_cactus"] = 1
	check(HomeState.seed_cost(&"cactus", profile) == { &"seed_cactus": 1 }, "con semilla, se gasta la semilla")
	home.levels[&"cabin"] = 1
	var size := home.chest_size()
	home.widen_chest()
	check(home.chest_size() == size + HomeState.CHEST_STEP, "el cofre se amplía")


func _helper() -> void:
	var home := HomeState.new()
	home.levels[&"cabin"] = 1
	check(Workers.hire(home, &"mycelid", 0) and not Workers.hire(home, &"galid", 1), "un ayudante de viaje a la vez")
	check(Workers.collect(home).is_empty() and Workers.left(home) > 3500, "hasta que vuelve no trae nada")
	home.worker.started -= 999999
	check(Workers.left(home) == 0 and not Workers.collect(home).is_empty() and Workers.left(home) < 0, "al volver entrega los materiales y queda libre")


func _gift() -> void:
	profile.daily = { "day": 0, "last": 0 }
	var amber: int = profile.currencies[EconomyManager.AMBER]
	check(not DailyRewards.claim(profile).is_empty() and profile.currencies[EconomyManager.AMBER] > amber and DailyRewards.claim(profile).is_empty(), "el regalo se cobra una vez al día")
	profile.eggs.clear()
	for day in range(1, 7):
		profile.daily.last = 0
		DailyRewards.claim(profile)
	check(profile.eggs.size() == 1 and DailyRewards.next_day(profile) == 0, "el séptimo día trae un huevo y vuelve a empezar")
	for id in PetDB.EGGS:
		profile.pets[id] = 0
	check(DailyRewards.reward(profile, 6).has(EconomyManager.FRAGMENTS), "con todas las mascotas, da Fragmentos Cromáticos")


func _care() -> void:
	var plain := PetDB.describe(&"pet_ember", 1, 0)
	check(profile.caress(&"pet_ember") and not profile.caress(&"pet_ember"), "una caricia al día por mascota")
	profile.treats = 30
	while profile.hearts(&"pet_ember") < PetDB.HEARTS and profile.feed_pet(&"pet_ember"):
		pass
	check(profile.hearts(&"pet_ember") == PetDB.HEARTS and PetDB.describe(&"pet_ember", 1, PetDB.HEARTS) != plain, "la afinidad sube con golosinas y mejora su pasiva")


func _windows() -> void:
	for service: StringName in [&"inventory", &"forge", &"home_farm", &"home_kitchen", &"home_craft", &"home_chest", &"home_pen", &"home_worker", &"daily", &"menu"]:
		main.ui.open_service(service, null)
		await wait(0.25)
		var window := main.ui._window
		var view := main.ui.get_viewport_rect().grow(1.0)
		check(is_instance_valid(window) and window.visible and view.encloses(window.get_global_rect()), "la ventana %s cabe en pantalla" % service)
		main.ui.close()
	main.ui.open_service(&"inventory", null)
	await wait(0.3)
	main.ui._tapped_outside()
	check(not main.ui.busy(), "tocar fuera cierra")


func _boss() -> void:
	main.arena.travel(&"cinder")
	await until(func() -> bool: return not main.arena.in_hub(), "a la incursión")
	await wait(0.6)
	var run := main.arena.run
	run.spawning = false
	run.echo = 0.0
	check(PathGuide.goal(me, main.arena).distance_to(run.next_spot(me.global_position)) < 1.0 and run.next_spot(me.global_position) != Vector2.INF, "guía al monolito más cercano")
	var easy := BossRules.health(0, 1)
	check(BossRules.health(1, 1) >= easy * 1.2 and BossRules.health(2, 1) <= easy * 1.25 and BossRules.health(2, 4) > BossRules.health(2, 1), "más vida en Corrupto y Cataclismo, y con 3 o 4 jugadores")
	run.gate_open = true
	me.server_teleport(RunDirector.BOSS_AT + Vector2(60, 40))
	var band := main.arena.find_children("*", "BattleMusic", true, false)[0] as BattleMusic
	check(band.track() == main.arena.map.music, "sin enemigos suena la exploración")
	run.channeling = run.biome.monoliths.keys()[0]
	check(band.track() == &"fight_cinder", "al pelear, el tema de combate de la mazmorra")
	run.channeling = &""
	check(band.track() == &"fight_cinder", "y aguanta un poco al acabar")
	run._start_boss()
	var boss := run.boss
	check(band.track() == &"", "silencio mientras el jefe despierta")
	await wait(Boss.REVEAL_AT + 0.2)
	check(band.track() == &"boss_cinder", "y con el rugido entra su tema")
	for place: StringName in Biomes.ALL:
		for kind: String in ["fight", "boss"]:
			check(ResourceLoader.exists("res://assets/music/%s_%s.ogg" % [kind, place]) and FileAccess.file_exists("res://tools/web/music/%s_%s.mp3" % [kind, place]), "hay tema de %s en %s" % [kind, place])
	check(run.next_spot(Vector2.ZERO) == boss.global_position, "con el jefe en pie, guía al jefe")
	await wait(Boss.INTRO_TIME + 0.4)
	boss._cancel_attack()
	boss.state = Enemy.State.CHASE
	boss._pause = 99.0
	boss._lose_posture(9.0)
	check(is_equal_approx(boss.poise, BossRules.POSTURE_FLOOR) and boss.state != Enemy.State.STUN, "fuera del Ataque Cargado la postura no se rompe")
	boss.target = me
	boss._charged_attack()
	await wait(0.1)
	check(boss.is_charging() and boss.charge_left >= 1.9 and not boss._tags.is_empty(), "Ataque Cargado con aviso largo")
	var hit := HitInfo.new()
	hit.damage = boss.max_health * BossRules.POSTURE
	hit.origin = me.global_position
	hit.stun = 0.5
	boss.receive_hit(hit)
	check(boss.state == Enemy.State.STUN and boss._tags.is_empty() and is_equal_approx(boss._state_left, 3.0), "daño y control la rompen: 3 s aturdido y sin ataque")
	check(is_equal_approx(boss._weakness(true), 1.35), "y recibe +35% de daño crítico")
	await wait(3.3)
	# Cegarlo corta su ataque una vez; luego se resiste.
	boss._pause = 0.0
	await until(func() -> bool: return boss.state == Enemy.State.WINDUP, "ataca", 6.0)
	boss.blind(3.0)
	check(boss.state == Enemy.State.RECOVER and boss.is_held(), "la Bomba de Esporas le corta el ataque")
	boss._blind_left = 0.0
	boss.state = Enemy.State.CHASE
	boss.blind(3.0)
	check(not boss.is_held(), "pero no dos veces seguidas")
	boss._pause = 99.0
	# Lejos demasiado tiempo: responde.
	me.health = me.max_health()
	me.shelter(60.0)
	me.server_teleport(RunDirector.BOSS_AT + Vector2(0, 150))
	boss.global_position = RunDirector.BOSS_AT + Vector2(0, -60)
	boss._mind._wait = 0.0
	boss._mind._far[me.peer_id] = BossRules.FAR_TIME + 1.0
	check(boss._mind.react() and boss.state == Enemy.State.WINDUP, "a quien se queda lejos le abre grietas bajo los pies")
	boss._cancel_attack()
	var one := Node2D.new()
	var two := Node2D.new()
	two.position = Vector2(20, 0)
	check(BossMind.crowd([one, two] as Array[Node]) == Vector2(10, 0) and BossMind.crowd([one] as Array[Node]) == Vector2.INF, "nota cuando dos se amontonan")
	one.free()
	two.free()
	boss.hunt(me)
	boss._pick_target()
	check(boss.target == me, "y se fija en quien reanima")
	# Frenesí.
	boss.phase = 2
	var calm := boss._tempo()
	var damage := boss.damage_scale
	boss._fight = BossRules.FRENZY_AT - 0.01
	boss._age(0.02)
	check(boss.frenzied and boss._tempo() < calm * 0.84 and boss.damage_scale > damage and run.echo >= 25.0, "a los 4 minutos, Frenesí de Éter y un nivel más de riesgo")
	check(boss._warned(0.6) >= BossRules.WINDUP_LEAST and boss._warned(BossRules.CHARGE_LEAST / boss._tempo()) >= 1.99, "ni furioso avisa con menos de medio segundo")
	# Consumibles nuevos, con el dedo.
	var pad := main.ui.touch
	profile.consumables = { &"potion": 1, &"ether": 1, &"bomb": 1, &"tonic": 1 }
	me._consume_left = 0.0
	pad._press(3, pad._place(&"use_consumable_3"))
	pad._fingers[3].drag = Vector2(-30, 0)
	pad._fingers[3].aimed = true
	pad._lift(3, false)
	await wait(0.4)
	check(profile.consumables[&"bomb"] == 0, "la bomba se lanza arrastrando")
	await wait(1.4)
	me.shield = 0.0
	me._consumed_at = -99999 # la prueba corre más rápido que el reloj
	pad._press(3, pad._place(&"use_consumable_4"))
	pad._lift(3, false)
	await wait(0.4)
	check(profile.consumables[&"tonic"] == 0 and me.shield > 0.0, "el Tónico levanta el escudo de piedra")
	profile.consumables[&"adrenaline"] = 1
	me.ultimate_charge = 0.0
	me._consume_left = 0.0
	me._consumed_at = -99999
	me.use_consumable(&"adrenaline")
	await wait(0.5)
	check(me.ultimate_charge >= PlayerController.MAX_ULTIMATE, "la Adrenalina carga la Ultimate")


func _trouble() -> void:
	NetworkManager.trouble = &"full"
	NetworkManager._address = "ABCDE"
	NetworkManager._drop("La sala ABCDE está llena.")
	await wait(0.3)
	var window := main.menu._window as RoomTrouble
	check(window != null and window.address == "ABCDE" and window.title == "Sala llena", "una sala llena se explica en el menú")
	window.go_home.emit()
	await wait(0.6)
	check(main.arena != null and main.arena.in_hub(), "Volver al Hub abre la plaza en solitario")
	await NetworkManager.leave()
	await wait(0.2)
	check(main.menu._window == null or not is_instance_valid(main.menu._window), "salir a propósito no enseña errores")


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func until(condition: Callable, what: String, limit: float = 8.0) -> void:
	var left := limit
	while not condition.call():
		left -= get_process_delta_time()
		if left < 0.0:
			check(false, what)
			return
		await get_tree().process_frame
	check(true, what)


func check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["OK   " if ok else "FALLA", what])
	fails += 0 if ok else 1
