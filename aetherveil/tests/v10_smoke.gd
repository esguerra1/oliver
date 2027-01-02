extends Node
## v10: tu camino y sus premios, el rastro al caer, adornos de la isla, comercio con tope, jefes en grupo y efectos que dejan ver.
##   godot --path . res://tests/v10_smoke.tscn -- --no-save --touch

var main: Node
var fails: int = 0


func _ready() -> void:
	_seals()
	_remnant_rules()
	_decor()
	_crowd()
	StoryScene.auto = false
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	await _path()
	await _trade()
	await _fall()
	await _polish()
	print("salida ", fails)
	get_tree().quit(1 if fails > 0 else 0)


func _seals() -> void:
	check(Seals.all().size() == 9 and Seals.all().all(func(id: StringName) -> bool: return Seals.PRIZES.has(id) and Cosmetics.ALL[Seals.PRIZES[id]].get("earned", false)), "cada guardián da una apariencia que solo se gana")
	var sold := range(60).any(func(day: int) -> bool: return Cosmetics.daily(day).any(func(id: StringName) -> bool: return Cosmetics.ALL[id].get("earned", false)))
	check(not sold, "y ninguna sale a la venta")
	var old := PlayerProfile.new()
	old.load_dict({ "version": 2, "name": "Ana", "cleared": { "grove": 3, "cinder": 1 } })
	check(Seals.PRIZES[&"grove"] in old.cosmetics and Seals.PRIZES[&"cinder"] in old.cosmetics and old.cosmetics.size() == 2 + PlayerProfile.new().cosmetics.size(), "quien ya los había vencido recibe lo suyo")
	for id in Seals.all():
		old.cleared[id] = 1
	Seals.grant(old)
	check(Seals.CROWN in old.cosmetics and Seals.next(old) == &"" and Seals.grant(old).is_empty(), "con los nueve, las alas; y nada se da dos veces")


## 10.1: la Ultimate va por tiempo, los avisos por encima de todo y el jefe tiene la palabra.
func _polish() -> void:
	for id: StringName in [&"noctalid", &"galid", &"cinderforged", &"mycelid"]:
		var wait_time := RaceDB.get_race(id).ultimate.cooldown
		check(wait_time >= 25.0 and wait_time <= 40.0, "la Ultimate de %s tarda %.0f s" % [id, wait_time])
	var me: PlayerController = main.ui.player
	me.life_state = PlayerController.LifeState.ALIVE
	me.health = me.max_health()
	me.ultimate_charge = 0.0
	var full := me.ultimate_left()
	check(full > 20.0, "vacía, faltan %.0f s" % full)
	await wait(1.6)
	check(me.ultimate_left() < full - 1.0 and me.ultimate_left() > full - 2.5, "se carga sola, al ritmo del reloj (%.1f)" % me.ultimate_left())
	var before := me.ultimate_charge
	me.rush_ultimate(3.0)
	check(is_equal_approx(me.ultimate_charge - before, 300.0 / me.race.ultimate.cooldown), "jugar bien adelanta 3 s")
	var hit := HitInfo.new()
	hit.source_peer = me.peer_id
	before = me.ultimate_charge
	Damage.credit(me, hit, 50.0)
	check(me.ultimate_charge == before, "golpear ya no la carga")
	var params := TelegraphParams.new()
	params.windup = 3.0
	params.position = me.global_position + Vector2(900, 0)
	var foe := TelegraphedAttack.spawn(me, params)
	var own := TelegraphParams.new()
	own.windup = 3.0
	own.source_peer = 77
	own.position = params.position
	var ally := TelegraphedAttack.spawn(me, own)
	var over: int = (get_tree().get_first_node_in_group(&"fx_over") as Node2D).z_index
	check(foe._rim != null and foe._rim.z_index > over and ally._rim == null, "el aviso del enemigo va por encima de todos los efectos")
	foe.queue_free()
	ally.queue_free()
	var chosen := Settings.ally_fx
	for id: StringName in Settings.ALLY_FX:
		Settings.set_ally_fx(id, false)
		check(Fx.presence(me, 77) == Settings.ALLY_FX[id] and Fx.presence(me, me.peer_id) == 1.0, "efectos de aliados en %s" % id)
	Settings.set_ally_fx(chosen, false)
	Sfx.hush_voice()
	Sfx._duck_left = 0.0
	Sfx._shout_wait = 0.0
	Sfx._floor_left = 0.0
	Sfx.shout(&"ult_galid", Vector2.INF)
	check(Sfx._shouting, "un jugador habla")
	Sfx.give_floor(3.0)
	check(not Sfx._shouting and not Sfx._speaker.playing, "y el jefe le corta")
	Sfx._shout_wait = 0.0
	Sfx._duck_left = 0.0
	Sfx.shout(&"ult_galid", Vector2.INF)
	check(not Sfx._shouting, "nadie pisa al jefe")
	Sfx._floor_left = 0.0
	Sfx.shout(&"ult_galid", Vector2.INF)
	Sfx._duck_left = 0.0
	Sfx._shouting = false
	Sfx.shout(&"ult_noctalid", Vector2.INF)
	check(not Sfx._shouting, "y entre dos frases de jugadores pasan 10 s")
	Sfx.hush_voice()


func _remnant_rules() -> void:
	var p := PlayerProfile.new()
	p.wake = Awakening.Stage.LIGHT + 20
	p.level = 1
	p.currencies[EconomyManager.AMBER] = 1000
	check(Remnant.toll(p) == 200, "al caer se queda una parte")
	p.currencies[EconomyManager.AMBER] = 900000
	check(Remnant.toll(p) == int(Remnant.MOST), "con tope: quien ahorra no lo pierde todo")
	p.currencies[EconomyManager.AMBER] = 50
	check(Remnant.toll(p) == 0, "y quien empieza no pierde calderilla")
	p.remnant = { "biome": "grove", "amount": 90, "x": 5.0, "y": 6.0 }
	var again := PlayerProfile.new()
	again.load_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	check(int(again.remnant.amount) == 90 and again.remnant.biome == "grove", "el rastro se guarda")
	var cloud := PlayerProfile.new()
	cloud.load_dict(CloudDoc.to_save(JSON.parse_string(JSON.stringify(CloudDoc.from_save(p.to_dict(), {}, 1.0)))))
	check(int(cloud.remnant.get("amount", 0)) == 90, "también en la nube")
	check(Remnant.read({ "biome": "nada", "amount": 5 }).is_empty() and Remnant.read("x").is_empty() and int(Remnant.read({ "biome": "grove", "amount": 1e12 }).amount) < 5000, "y uno trucado no cuela")


func _decor() -> void:
	var broken := Decor.ALL.keys().filter(func(id: StringName) -> bool: return not ResourceLoader.exists(WorldProp.FOLDER % id) or (Decor.ALL[id].needs != &"" and not Biomes.ALL.has(Decor.ALL[id].needs)))
	check(broken.is_empty(), "los adornos existen y dicen qué piden %s" % [broken])
	var home := HomeState.new()
	home.place_decor(0, "palm")
	check(home.decor[0] == "", "no se pone lo que no se tiene")
	home.owned_decor.append(&"palm")
	home.place_decor(0, "palm")
	home.place_decor(3, "palm")
	check(home.decor[0] == "" and home.decor[3] == "palm", "moverlo lo cambia de rincón")
	var again := HomeState.new()
	again.load_dict(JSON.parse_string(JSON.stringify(home.to_dict())))
	check(again.decor[3] == "palm" and &"palm" in again.owned_decor, "y se guarda")
	var seen := HomeState.read_view({ "decor": ["palm", "palm", 7, "../../x"] })
	check(seen.decor.size() == Decor.SPOTS.size() and seen.decor[0] == "palm" and seen.decor.count("palm") == 1 and seen.decor[3] == "", "las visitas solo ven adornos de verdad")


## Cada persona de más suma algo más de lo que ella sola quita: en grupo el jefe dura, no cae en medio minuto.
func _crowd() -> void:
	var fair := true
	for players: int in [2, 3, 4]:
		var life: float = (1.0 + EnemySpawner.HEALTH_PER_PLAYER * (players - 1)) * BossRules.CROWD_HEALTH[players - 1]
		fair = fair and life / players > 0.88 and life / players < 1.25
	check(fair, "por persona, el jefe aguanta parecido solo o algo más en grupo")


func _path() -> void:
	var p := SaveManager.profile
	p.player_name = "Ana"
	for id in Guides.ALL:
		p.seen_guides[id] = true
	p.wake = Awakening.Stage.LIGHT + 20
	p.daily = { "day": 1, "last": Contracts.today() }
	p.seen_guides.erase(&"path")
	main._host(&"hub")
	await wait(3.0)
	check(main.ui._window is PathWindow, "quien aún no sabe para qué juega lo lee al llegar a la plaza")
	var seals: Array = main.arena.find_children("*", "SealRing", true, false)
	check(seals.size() == 1, "los nueve sellos rodean el cristal")
	main.ui.close()
	await wait(0.2)


func _trade() -> void:
	var trades: TradeManager = main.arena.trades
	var me: int = main.ui.player.peer_id
	trades._tables[me] = { "with": 99, "offer": { "items": [], "amber": 0 }, "ok": false }
	trades._tables[99] = { "with": me, "offer": { "items": [], "amber": 0 }, "ok": false }
	var high := ItemInstance.create(&"axe", ItemDB.Rarity.MYTHIC, 30)
	var fair := ItemInstance.create(&"axe", ItemDB.Rarity.COMMON, 2)
	SaveManager.profile.currencies[EconomyManager.AMBER] = 90000
	trades.offered = [high, fair]
	trades._offer.rpc_id(1, { "items": [high.to_dict(), fair.to_dict()], "amber": 90000 })
	await wait(0.1)
	var offer: Dictionary = trades._tables[me].offer
	check(offer.items.size() == 1 and offer.amber == TradeManager.AMBER_MOST, "a alguien de nivel 1 no se le regala el juego")
	check(trades.offered == [fair], "y lo que no entra se queda en mi bolsa")
	trades._tables.clear()
	trades.offered = []


func _fall() -> void:
	var p := SaveManager.profile
	main.arena.travel(&"grove", 0, {})
	await wait(3.0)
	main.ui.close()
	var run: RunDirector = main.arena.run
	main.arena.enemies.clear()
	run.camps.clear()
	p.currencies[EconomyManager.AMBER] = 1000
	var me: PlayerController = main.ui.player
	var at := me.global_position
	me.life_state = PlayerController.LifeState.DEAD
	await wait(0.3)
	check(p.currencies[EconomyManager.AMBER] == 800 and int(p.remnant.amount) == 200, "al morir dejo 200 de 1000 (queda %d)" % p.currencies[EconomyManager.AMBER])
	var marks := run.find_children("*", "Remnant", false, false)
	check(marks.size() == 1 and marks[0].global_position.distance_to(at) < 20.0, "donde he caído")
	me.server_respawn(at, 1.0)
	await wait(0.5)
	marks[0].used.emit(me)
	await wait(0.8)
	check(p.currencies[EconomyManager.AMBER] == 1000 and p.remnant.is_empty() and run.find_children("*", "Remnant", false, false).is_empty(), "y volviendo lo recupero")
	Settings.set_ally_fx(&"medium", false)
	# Lo ajeno, tenue y al suelo; los avisos del enemigo, encima.
	var params := TelegraphParams.new()
	params.radius = 60.0
	params.windup = 5.0
	params.position = at
	var foe := TelegraphedAttack.spawn(me, params)
	var friend_params: TelegraphParams = params.duplicate()
	friend_params.source_peer = 77
	var friend := TelegraphedAttack.spawn(me, friend_params)
	await wait(0.1)
	check(friend.get_index() < foe.get_index() and friend.modulate.a < 0.6 and foe.modulate.a > 0.99, "los avisos del jefe se leen por encima de lo que hacen los compañeros")
	var sheets := [0]
	Fx.as_caster(77, func() -> void: Fx.impact(me, &"frost", at, 150.0))
	for node in Fx.over(me).get_children():
		if node is SheetFx and node.scale.x >= 0.65:
			sheets[0] += 1
	check(sheets[0] == 0 and Fx.caster == 0, "y sus áreas grandes no tapan a nadie")


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func check(ok: bool, what: String) -> void:
	print("OK  " if ok else "FALLA  ", what)
	if not ok:
		fails += 1
