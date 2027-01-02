extends Node
## Un jugador, partida real: perfil y guardado, equipo, combate, enemigos, incursión completa y derrota.
##   godot --headless --fixed-fps 60 --path . res://tests/game_smoke.tscn -- --no-save

var main: Main
var me: PlayerController
var fails: int = 0


func _ready() -> void:
	get_tree().create_timer(420.0).timeout.connect(func() -> void:
		check(false, "tiempo agotado")
		get_tree().quit(1))
	_profile()
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	await wait(0.2)
	main._host(&"grove")
	await wait(0.4)
	me = PlayerController.local(self)
	main.arena.run.spawning = false
	# En dos mitades, para que corran a la vez: todos los enemigos, y lo demás.
	if "--foes" in OS.get_cmdline_user_args():
		await _enemies()
	else:
		await _combat()
		await _run()
		await _windows()
	get_tree().quit(1 if fails > 0 else 0)


# --- Datos ------------------------------------------------------------------------------------------

func _profile() -> void:
	var profile := PlayerProfile.new()
	profile.player_name = PlayerProfile.clean_name("  Ñandú[b]\n ")
	profile.add_xp(5000)
	check(profile.level > 5 and profile.talent_points() == profile.level - 1, "subir de nivel da un punto por nivel (%d)" % profile.level)
	check(not profile.learn(Talents.BRANCHES.keys()[0], 4), "el último talento exige puntos previos")
	check(profile.learn(Talents.BRANCHES.keys()[0], 0), "el primero se aprende")
	var plain := profile.total_stats()
	for id: StringName in ItemDB.ITEMS:
		var item := ItemInstance.create(id, ItemDB.Rarity.MYTHIC, 10)
		profile.add_item(item)
		check(profile.equip(item), "se equipa %s" % id) if item.data().slot != ItemData.Slot.WEAPON else null
		profile.bag.clear()
	for slot: StringName in [&"chest", &"cape", &"nexus"]:
		profile.unequip(slot)
	var looks := {}
	for id: StringName in RaceDB.RACES:
		profile.adopt_race(id)
		looks[profile.loadout().weapons[0]] = true
	check(looks.size() == RaceDB.RACES.size(), "cada raza empuña un arma distinta: %s" % [looks.keys()])
	var old := PlayerProfile.new()
	old.load_dict({ "race": "galid", "level": 9, "gear": { "weapon_1": { "id": "axe", "r": 2, "u": 4, "l": 7 }, "weapon_2": { "id": "scythe" } } })
	check(old.gear[&"weapon_1"].upgrade == 2 and old.loadout().weapons == ["boreal_trident", "aether_scythe"], "una partida vieja conserva su mejora en el arma de linaje")
	profile.race = &"mycelid"
	check(_same(profile.total_stats(), plain), "quitar todo devuelve las estadísticas exactas")
	var gem := ItemInstance.create(&"chest_ash", ItemDB.Rarity.CORRUPT, 10)
	profile.add_item(gem)
	profile.add_rune(&"blood")
	check(profile.socket_rune(gem, 0, &"blood") and gem.stats().get(&"lifesteal", 0.0) > 0.029, "la runa engarzada cuenta")
	profile.restyle(Appearance.random(profile.race))
	var copy := PlayerProfile.new()
	copy.load_dict(JSON.parse_string(JSON.stringify(profile.to_dict())))
	check(copy.to_dict().hash() == profile.to_dict().hash() or JSON.stringify(copy.to_dict()) == JSON.stringify(profile.to_dict()), "guardar y cargar conserva todo")
	copy.load_dict({ "level": -9, "bag": "roto", "gear": 7, "currencies": { "ambar_savia": -50 } })
	check(copy.level >= 1 and copy.currencies[&"ambar_savia"] >= 0, "un archivo manipulado no rompe el perfil")
	check(DropTables.ODDS.values().all(func(row: Array) -> bool: return row.size() == 5 and absf(row.reduce(func(a: float, b: float) -> float: return a + b) - 100.0) < 0.01), "cada tabla de botín suma 100")
	var counts: Array[int] = [0, 0, 0, 0, 0]
	for i in 6000:
		counts[DropTables.roll(&"foe")] += 1
	check(counts[0] > counts[1] and counts[2] + counts[3] + counts[4] < 130, "un enemigo normal casi nunca da morado o mejor %s" % [counts])
	var most := DropTables.bonus(Stats.CAPS[&"luck"], 4, 2.5)
	check(DropTables.weights(&"foe", most)[4] < 0.25 and DropTables.weights(&"boss", most)[0] == 0.0, "ni con toda la suerte llueve oro, y un jefe nunca da blanco (x%.1f)" % most)
	var dry := {}
	var turns := range(DropTables.EPIC_AFTER).map(func(_i: int) -> int: return DropTables.after_drought(dry, 0))
	var bosses := range(DropTables.GOLD_AFTER).map(func(_i: int) -> bool: return DropTables.gold_due(dry, [1, 2, 1]))
	check(turns.count(2) == 1 and turns.back() == 2 and bosses.count(true) == 1 and bosses.back(), "la mala suerte tiene tope: un Épico y un Mítico asegurados")


## Cada enemigo tiene sus dibujos y sus efectos; avisa, golpea y vuelve a estar quieto.
func _bestiary() -> void:
	var bare: Array[StringName] = []
	for id: StringName in EnemyData.DB:
		if EnemyData.DB[id].tier < 3 and not (EnemyFlair.LOOKS.has(id) and EnemyFrames.of(id).size() == EnemyFrames.COUNT * 5 * 6 and DebrisField.MATERIALS.has(EnemyFlair.LOOKS[id].bits)):
			bare.append(id)
	check(bare.is_empty(), "cada enemigo tiene sus 34 dibujos por lado y sus efectos %s" % [bare])
	var foe := spawn(&"frost_golem", Vector2(60, 0))
	foe.set_physics_process(false)
	await wait(0.8)
	var seen: Array[StringName] = []
	for attack in 2:
		foe._act(foe.data.attacks[attack].clip, 0.3)
		await wait(0.25)
		seen.append(foe.visual.current())
		foe._strike(attack)
		await wait(0.05)
		seen.append(foe.visual.current())
		await wait(0.6)
	check(str(seen) == str([&"windup", &"strike", &"roar", &"cast"]), "dos ataques con aviso y golpe distintos %s" % [seen])
	check(foe.visual.current() in [&"idle", &"walk"], "y al acabar vuelve a su reposo")
	# Las patas siguen al suelo: el mismo bicho da más pasos cuanto más deprisa avanza.
	var paces: Array[float] = []
	for speed: float in [20.0, 40.0, 60.0]:
		for i in 30:
			foe.visual._gait.track(Vector2(speed * i / 60.0, 0), 1.0 / 60.0)
		paces.append(foe.visual.walk_pace())
	check(paces[0] < paces[1] and paces[1] < paces[2], "el paso va con lo que avanza, sin patinar %s" % [paces])
	# Un crítico se ve distinto de un golpe normal.
	var stars := [0, 0]
	for i in 2:
		var before := Fx.over(foe).get_child_count()
		foe._show_damage(10.0, i == 1, &"", 1)
		stars[i] = Fx.over(foe).get_child_count() - before
	check(stars[1] >= stars[0] + 2, "el crítico trae su destello y su anillo %s" % [stars])
	foe._strike(99)
	check(foe.visual.current() == &"strike", "un ataque desconocido que llega por la red no rompe nada")
	foe.queue_free()


func _same(a: Dictionary, b: Dictionary) -> bool:
	for key: StringName in a.merged(b):
		if absf(float(a.get(key, 0.0)) - float(b.get(key, 0.0))) > 0.0001:
			return false
	return true


# --- Combate ----------------------------------------------------------------------------------------

func _combat() -> void:
	var foe := spawn(&"frost_golem", Vector2(34, 0))
	foe.set_physics_process(false)
	await wait(0.8)
	foe.state = Enemy.State.CHASE
	var clips: Array[StringName] = []
	for step in 3:
		me._play_skill.rpc(0, WeaponData.Slot.BASIC, me.global_position, foe.global_position, step)
		clips.append(me.visual.current_action())
		await wait(0.35)
	check(clips.size() == 3 and clips[0] != clips[1] and clips[1] != clips[2], "combo de 3 golpes con 3 animaciones %s" % [clips])
	check(foe.health < foe.max_health, "los golpes hieren (%.0f/%.0f)" % [foe.health, foe.max_health])
	check(DebrisField.of(self).count() > 0, "cada golpe levanta partículas (%d)" % DebrisField.of(self).count())
	check(me.ultimate_charge > 0.0, "la Ultimate se carga con el tiempo")
	foe.queue_free()
	await _bestiary()
	# Cada habilidad de cada arma, raza y Ultimate, sin errores y con daño.
	for id: StringName in ItemDB.WEAPONS:
		me.weapons = [ItemDB.WEAPONS[id], me.weapons[1]]
		for slot: WeaponData.Slot in [WeaponData.Slot.BASIC, WeaponData.Slot.SKILL_1]:
			_clear_field()
			var target := spawn(&"frost_golem", Vector2(30, 0))
			await wait(0.6)
			me.health = me.max_health()
			target.set_physics_process(false)
			target.state = Enemy.State.CHASE
			target.global_position = me.global_position + Vector2(34, 0)
			await wait(0.1)
			me._play_skill.rpc(0, slot, me.global_position, target.global_position)
			await until(func() -> bool: return not is_instance_valid(target) or target.health < target.max_health, "%s: %s hace daño" % [id, me.get_skill(me.weapons[0], slot).display_name], 4.0)
			if is_instance_valid(target):
				target.queue_free()
			me.server_teleport(Vector2.ZERO)
			await wait(0.3)
	for race: StringName in RaceDB.RACES:
		me.race = RaceDB.get_race(race)
		for slot: WeaponData.Slot in [WeaponData.Slot.SKILL_2, WeaponData.Slot.RACE, WeaponData.Slot.ULTIMATE]:
			me.server_teleport(Vector2.ZERO)
			_clear_field()
			var target := spawn(&"frost_golem", Vector2(40, 0))
			await wait(0.7)
			me.health = me.max_health()
			target.set_physics_process(false)
			target.state = Enemy.State.CHASE
			target.global_position = me.global_position + Vector2(40, 0)
			await wait(0.1)
			var skill := me.get_skill(me.weapons[0], slot)
			var to := skill.pick_target(me, target.global_position)
			if slot == WeaponData.Slot.ULTIMATE:
				me._play_ultimate.rpc(0, me.global_position, to)
			else:
				me._play_skill.rpc(0, slot, me.global_position, to)
			await until(func() -> bool: return not is_instance_valid(target) or target.health < target.max_health, "%s: %s hace daño" % [race, skill.display_name], 4.0)
			if race == &"galid" and slot == WeaponData.Slot.ULTIMATE and is_instance_valid(target):
				check(target.state == Enemy.State.STUN, "la Era Glacial congela")
			if skill.id == &"race_noctalid":
				check(me.is_veiled(), "el Noctálido queda invisible")
			if is_instance_valid(target):
				target.queue_free()
			await wait(0.4)
	me.race = RaceDB.get_race(&"mycelid")
	# Curarse con animación.
	me.health = 20.0
	me._consume_left = 0.0
	me.use_consumable(&"potion")
	var drank := me.visual.current_action() == &"drink"
	await wait(0.6)
	check(drank and me.health > 55.0, "la poción cura el 40%% con su gesto (%.0f)" % me.health)
	for id: StringName in PlayerController.EMOTES:
		me.play_emote(id)
		await wait(0.1)
	me.health = me.max_health()


func _enemies() -> void:
	for kind: StringName in EnemyData.DB:
		if EnemyData.DB[kind].tier >= 3 or EnemyData.DB[kind].attacks.is_empty():
			continue
		me.server_teleport(Vector2(-20, -88))                   # en el camino: fuera hay arbustos y muros
		me.health = me.max_health()
		var foe := spawn(kind, Vector2(70, 0))
		await until(func() -> bool: return not is_instance_valid(foe) or me.health < me.max_health(), "%s ataca y acierta" % kind, 12.0)
		if is_instance_valid(foe):
			foe._die(Vector2.RIGHT)
		await wait(1.6)
		me.health = me.max_health()
	# El chamán invoca Esporines: también se van.
	for node in main.arena.get_node(^"Entities/Enemies").get_children():
		if (node as Enemy).is_alive():
			node._die(Vector2.ZERO)
	await wait(2.2)
	check(main.arena.get_node(^"Entities/Enemies").get_child_count() == 0, "los derrotados desaparecen")
	# Empuje contra un muro: nadie lo atraviesa, ni a gran velocidad.
	var foe := spawn(&"sporeling", Vector2(30, 0))
	await wait(0.7)
	for i in 6:
		foe.shove(Vector2.from_angle(i) * 2600.0)
		await wait(0.25)
		if not is_instance_valid(foe):
			break
	if is_instance_valid(foe):
		check(main.arena.map.bounds.has_point(foe.global_position) and _free(foe.global_position), "un empujón brutal no atraviesa muros")
		foe.queue_free()
	me.server_teleport(Vector2.ZERO)
	await wait(0.2)


## Nada de lo anterior puede herir al siguiente objetivo.
func _clear_field() -> void:
	for id in me.get_tree().get_nodes_in_group(ElementalZone.GROUP) + me.get_tree().get_nodes_in_group(&"sprouts_1"):
		id.queue_free()


func _free(at: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = PhysicsLayers.WORLD
	return main.arena.get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()


# --- Incursión --------------------------------------------------------------------------------------

func _run() -> void:
	var run := main.arena.run
	run.spawning = true
	var tears := EconomyManager.amount(EconomyManager.TEARS)
	for id: StringName in run.biome.monoliths:
		run.trials[id] = &"waves"
		me.server_teleport(run.biome.monoliths[id].at + Vector2(0, 50))
		await wait(0.2)
		run._request_purify.rpc_id(1, id)
		var ends := Time.get_ticks_msec() + 40000
		var top := 0
		while id not in run.purified and Time.get_ticks_msec() < ends:
			top = maxi(top, run.wave)
			me.health = me.max_health()
			for node in get_tree().get_nodes_in_group(&"enemies"):
				if node is Enemy and node.is_alive() and node.state != Enemy.State.APPEAR:
					node._die(Vector2.ZERO)
			await wait(0.2)
		check(id in run.purified and top == 3, "%s: 3 oleadas y purificado" % id)
	check(run.gate_open, "la puerta del Santuario se abre")
	me.server_teleport(Vector2(0, -600))
	await until(func() -> bool: return run.boss != null, "aparece el Coloso")
	await until(func() -> bool: return run.boss.state != Enemy.State.APPEAR, "acaba su presentación", 9.0)
	for step: Array in [[0.9, 1], [0.6, 1], [0.45, 2]]:
		run.boss.health = run.boss.max_health * step[0]
		for i in 25:
			me.health = me.max_health()
			await wait(0.2)
		check(run.boss.phase == step[1], "fase %d al %d%%" % [step[1], step[0] * 100])
	check(WeatherManager.current == WeatherManager.WeatherType.SPORE_FOG, "la furia trae la Tormenta de Esporas")
	var fallen: Boss = run.boss
	run.boss._die(Vector2.ZERO)
	await wait(1.0)
	check(run.won and SaveManager.profile.runs_won == 1, "victoria registrada")
	me.server_teleport(run.boss.global_position if is_instance_valid(run.boss) else Vector2(0, -690))
	await wait(4.0)
	check(not is_instance_valid(fallen), "el cuerpo se deshace")
	check(EconomyManager.amount(EconomyManager.TEARS) > tears, "las lágrimas se recogen (%d)" % EconomyManager.amount(EconomyManager.TEARS))
	main.arena.travel(&"hub")
	await until(func() -> bool: return main.arena.in_hub(), "vuelta al hub")
	await wait(0.5)
	main.arena.travel(&"grove")
	await until(func() -> bool: return not main.arena.in_hub(), "segunda incursión")
	await wait(1.0)
	check(run.purified.is_empty() and not run.gate_open and run.echo < 2.0, "la incursión nueva empieza de cero")
	var hit := HitInfo.new()
	hit.damage = 9999.0
	me._iframes_left = 0.0
	me.receive_hit(hit)
	await wait(0.3)
	check(me.life_state == PlayerController.LifeState.ALIVE, "a solas, el primer golpe mortal da un segundo aliento")
	me._iframes_left = 0.0
	me.receive_hit(hit)
	await until(func() -> bool: return main.arena.in_hub(), "si caen todos, vuelven al hub", 15.0)
	await wait(0.5)
	check(me.life_state == PlayerController.LifeState.ALIVE and me.health > 0.0, "y el jugador está en pie")


func _windows() -> void:
	InspectWindow.subject = { "tag": "Ana#0001", "card": SocialBook.card_of(me) }
	SaveManager.profile.currencies[&"ambar_savia"] = 5000
	SaveManager.profile.currencies[&"lagrimas_eter"] = 200
	SaveManager.profile.currencies[&"fragmentos_cromaticos"] = 200
	for service: StringName in GameUi.SERVICES:
		if service in [&"trade", &"boon"]:
			continue
		main.ui.open_service(service, null)
		await wait(0.2)
		# Pulsa todos los botones menos los que cierran o viajan.
		for round_index in 2:
			for node in main.ui._window.find_children("*", "Button", true, false):
				if is_instance_valid(node) and not node.disabled and node.text not in ["X", "Seguir", "Salir al menú", "¡Cruzar!", "Cruzar todos", "Entrar en la Grieta", "Zarpar", "Añadir amigo", "Ver la entrada"]:
					node.pressed.emit()
					await get_tree().process_frame
					# Los que construyen cierran, y otros llevan a otra ventana.
					if main.ui._window == null or main.ui._window.service != service:
						main.ui.open_service(service, null)
						await get_tree().process_frame
		check(main.ui.busy(), "ventana %s: todos sus botones responden" % service)
	SaveManager.profile.boons.clear()
	main.ui.open_service(&"boon", null)
	await wait(0.2)
	main.ui._window.find_children("*", "Button", true, false).filter(func(node: Button) -> bool: return node.text == "")[0].pressed.emit()
	await wait(0.2)
	check(SaveManager.profile.boons.size() == 1 and not main.ui.busy(), "se elige una bendición y cuenta: %s" % SaveManager.profile.boons)
	main.ui.close()
	check(SaveManager.profile.currencies.values().all(func(value: int) -> bool: return value >= 0), "ninguna moneda queda en negativo")
	await wait(0.3)


# --- Utilidades -------------------------------------------------------------------------------------

func spawn(kind: StringName, offset: Vector2) -> Enemy:
	return main.arena.enemies.spawn_enemy(kind, me.global_position + offset)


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
