extends Node
## Una incursión nueva: suelo peligroso, enemigos con mecánica propia, dificultad, presentación del jefe, fases y victoria.
##   godot --headless --fixed-fps 60 --path . res://tests/biome_smoke.tscn -- --no-save --biome=dunes

const W := WeatherManager.WeatherType
const NAMES_OK: Array[StringName] = [&"bloom", &"eruption", &"devils", &"tide", &"prisms", &"noon", &"names", &"avalanche", &"stitch"]
var main: Main
var me: PlayerController
var run: RunDirector
var biome: StringName = &"cinder"
var fails: int = 0
## Contra el jefe se miran sus ataques, no si quien prueba sabe esquivar.
var _steady: bool = false


func _physics_process(_delta: float) -> void:
	if _steady and me != null:
		me._iframes_left = maxf(me._iframes_left, 0.2)


func _ready() -> void:
	get_tree().create_timer(200.0).timeout.connect(func() -> void:
		check(false, "tiempo agotado")
		get_tree().quit(1))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--biome="):
			biome = StringName(arg.trim_prefix("--biome="))
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	await wait(0.2)
	main._host(&"hub")
	await wait(0.6)
	me = PlayerController.local(self)
	run = main.arena.run
	await _travel()
	await _ground()
	await _foes()
	await _boss()
	_quality()
	get_tree().quit(1 if fails > 0 else 0)


func _travel() -> void:
	check(not Biomes.unlocked(biome, PlayerProfile.new()), "%s está cerrada al empezar" % biome)
	SaveManager.profile.cleared[&"grove"] = 1
	if biome == &"sunken":
		check(not Biomes.unlocked(biome, SaveManager.profile), "y con la Arboleda sola, también")
		SaveManager.profile.cleared[&"dunes"] = 1
	elif biome == &"quartz":
		SaveManager.profile.cleared[&"sunken"] = 1
	elif Biomes.arc(biome) == 1:
		check(not Biomes.unlocked(biome, SaveManager.profile), "y con la Arboleda sola, también")
		SaveManager.profile.cleared[Biomes.ALL[biome].needs] = 1
	check(Biomes.unlocked(biome, SaveManager.profile), "se abre al vencer la anterior")
	main.ui.open_service(&"portal", null)
	await wait(0.2)
	main.arena.choose(biome, 2)
	await wait(0.2)
	check(main.arena.choice.map == biome and main.arena.choice.difficulty == 2 and main.ui.busy(), "la elección llega al selector")
	var go: Button = main.ui._window.find_children("*", "Button", true, false).filter(func(node: Button) -> bool: return node.text == "¡Cruzar!")[0]
	go.pressed.emit()
	await until(func() -> bool: return main.arena.map.map_id == biome, "el portal lleva a %s" % biome)
	run.spawning = false
	await wait(0.6)
	check(run.difficulty == 2 and run.biome.boss == Biomes.ALL[biome].boss, "en Cataclismo y con su jefe")
	check(int(WeatherManager.current) in Biomes.ALL[biome].weather, "clima propio (%s)" % WeatherManager.profile.display_name)
	main.arena.enemies.difficulty = 0
	var soft := main.arena.enemies.spawn_enemy(&"sporeling", Vector2(0, -60))
	main.arena.enemies.difficulty = 2
	var hard := main.arena.enemies.spawn_enemy(&"sporeling", Vector2(20, -60))
	check(hard.max_health > soft.max_health * 2.0 and hard.damage_scale > soft.damage_scale * 1.5, "Cataclismo: más vida y daño (%d frente a %d)" % [hard.max_health, soft.max_health])
	main.arena.enemies.difficulty = 0
	var found := {}
	for i in 300:
		var item := LootManager.roll_item(&"elite", 5, 1.0, run.biome.set)
		# Las piezas que solo caen aquí también son de la zona.
		var kind: StringName = run.biome.set if item.data().source == biome else item.data().set_id
		found[kind] = found.get(kind, 0) + 1
	check(found.get(run.biome.set, 0) > 120, "el botín favorece su conjunto %s" % found)
	_wipe()


func _ground() -> void:
	var map := main.arena.map
	if biome == &"cinder":
		var at := Vector2.INF
		for i in 60000:
			var spot := Vector2(randf_range(-500, 500), randf_range(-380, 60))
			if GameMap.hazard_at(self, spot) == &"lava" and NavGrid.of(self).is_open(spot):
				at = spot
				break
		check(at != Vector2.INF, "hay lava en la zona transitable (%s)" % at)
		me.server_teleport(at)
		me.health = me.max_health()
		await wait(0.05)
		me._iframes_left = 0.0
		await until(func() -> bool: return me.health < me.max_health(), "pisar la lava quema", 2.0)
		me.server_teleport(map.landmarks[&"camp"])
		await wait(0.2)
		me.health = me.max_health()
		await wait(1.2)
		check(me.health == me.max_health(), "y fuera de ella no")
	elif biome == &"sunken":
		me.server_teleport(RunDirector.LAIR + Vector2(0, 85))
		await wait(0.2)
		check(GameMap.hazard_at(self, me.global_position) == &"water", "el santuario está inundado")
		check(GameMap.hazard_at(self, Vector2(0, -710)) == &"" and GameMap.hazard_at(self, Vector2(0, -560)) == &"", "menos las islas de piedra")
		me.health = me.max_health()
		map.electrify(0.3, 5.0)
		await wait(0.15)
		me._iframes_left = 0.0
		check(me.health == me.max_health(), "el aviso todavía no hiere")
		await until(func() -> bool: return me.health < me.max_health(), "el agua electrificada quema", 2.0)
		me.server_teleport(Vector2(0, -710))
		await wait(0.3)
		me.health = me.max_health()
		await wait(1.0)
		check(map.is_live() and me.health == me.max_health(), "y la piedra seca salva")
	elif biome == &"quartz":
		var from := Vector2.INF
		for i in 60000:
			var spot := Vector2(randf_range(-600, 600), randf_range(-380, 60))
			if range(0, 61).all(func(ahead: int) -> bool: return GameMap.hazard_at(self, spot + Vector2(ahead, 0)) == &"crystal" and NavGrid.of(self).is_open(spot + Vector2(ahead, 0))) and not me.test_move(Transform2D(0.0, spot), Vector2(60, 0)):
				from = spot
				break
		check(from != Vector2.INF, "hay cristal pulido en la zona transitable (%s)" % from)
		var slid: Array[float] = []
		for at: Vector2 in [Vector2.ZERO, from]:
			me.server_teleport(at)
			await wait(0.3)
			me.velocity = Vector2(120, 0)
			await wait(0.3)
			slid.append(me.global_position.distance_to(at))
		check(slid[1] > slid[0] + 8.0, "sobre el cristal se resbala (%.0f px frente a %.0f)" % [slid[1], slid[0]])
	elif biome == &"dunes":
		var pit: Vector3 = map.pits[4]
		var middle := Vector2(pit.x, pit.y)
		var from := middle + Vector2(pit.z * 0.7, 0)
		me.server_teleport(from)
		await wait(0.6)
		check(GameMap.hazard_at(self, from) == &"quicksand" and me.global_position.distance_to(middle) < from.distance_to(middle) - 5.0, "las arenas movedizas tragan hacia el centro (%.0f → %.0f)" % [from.distance_to(middle), me.global_position.distance_to(middle)])
	me.server_teleport(Vector2.ZERO)
	await wait(0.2)


func _hit(foe: Enemy, from: Vector2, damage: float = 20.0) -> float:
	var hit := HitInfo.new()
	hit.damage = damage
	hit.origin = foe.global_position + from
	var before := foe.health
	foe.receive_hit(hit)
	return before - foe.health


func _foes() -> void:
	if biome == &"cinder":
		var guard := spawn(&"bronze_guard", Vector2(60, 0))
		await wait(0.7)
		guard.set_physics_process(false)
		guard.state = Enemy.State.CHASE
		guard.facing = Vector2.LEFT
		var front := _hit(guard, Vector2(-20, 0))
		var back := _hit(guard, Vector2(20, 0))
		check(front < 4.0 and back > 14.0, "el escudo para de frente y no por la espalda (%.1f / %.1f)" % [front, back])
		guard.queue_free()
		var golem := spawn(&"magma_golem", Vector2(30, 0))
		await wait(0.7)
		golem.set_physics_process(false)
		me.health = me.max_health()
		me._iframes_left = 0.0
		golem._die(Vector2.ZERO)
		await until(func() -> bool: return me.health < me.max_health(), "el Gólem de Magma estalla al morir", 2.0)
	elif biome == &"sunken":
		var idol := spawn(&"coral_sentinel", Vector2(120, 0))
		await until(func() -> bool: return idol.state == Enemy.State.WINDUP and idol._attack.count == 4, "el Centinela prepara sus cuatro orbes", 12.0)
		check(idol._tags.size() == 4, "en cruz")
		idol._cancel_attack()
		await wait(0.1)
		var left := main.arena.get_node(^"FxLayer").get_children().filter(func(node: Node) -> bool: return node is TelegraphedAttack and node.params.source_enemy == String(idol.name) and not node.is_queued_for_deletion())
		check(left.is_empty(), "y cortarle el ataque borra las cuatro líneas")
		idol.queue_free()
		me._iframes_left = 0.0
		me.health = me.max_health()
		var bell := spawn(&"ether_medusa", Vector2(50, 0))
		await until(func() -> bool:
			me._iframes_left = 0.0
			return me._dazed_left > 0.0, "la Medusa aturde", 14.0)
		check(bell.data.flies and me._dazed_left <= PlayerController.MAX_DAZE, "un instante")
	elif biome == &"quartz":
		me.server_teleport(Vector2(-10, -680))                      # el suelo ancho del Santuario: fuera hay paredes cerca
		await wait(0.3)
		var golem := spawn(&"prism_golem", Vector2(110, 0))
		await until(func() -> bool: return golem.state == Enemy.State.WINDUP and golem._attack.bounces > 0, "el Gólem de Prisma prepara su rayo", 12.0)
		check(golem._tags.size() == 3, "que rebota dos veces (%d tramos)" % golem._tags.size())
		golem.queue_free()
		var beetle := spawn(&"sun_beetle", Vector2(110, 0))
		await until(func() -> bool: return beetle.state == Enemy.State.RECOVER and not beetle._roll.is_empty(), "el Escarabajo Solar rueda", 12.0)
		var began := beetle.global_position
		await wait(0.9)
		check(beetle.global_position.distance_to(began) > 25.0, "y recorre sus tramos (%.0f px)" % beetle.global_position.distance_to(began))
		beetle.queue_free()
		var scorpion := spawn(&"quartz_scorpion", Vector2(120, 0))
		var rammed := [false]
		await wait(0.7)
		for i in 400:
			me.health = me.max_health()
			if scorpion.state == Enemy.State.WINDUP and scorpion._attack.lunge > 0.0 and scorpion.get_node_or_null(^"../Muro") == null:
				var wall := StaticBody2D.new()
				wall.name = "Muro"
				var shape := CollisionShape2D.new()
				var box := RectangleShape2D.new()
				box.size = Vector2(12, 90)
				shape.shape = box
				wall.add_child(shape)
				wall.collision_layer = PhysicsLayers.WORLD
				scorpion.get_parent().add_child(wall)
				wall.global_position = scorpion.global_position + scorpion._aim * 60.0
				wall.rotation = scorpion._aim.angle()
			rammed[0] = rammed[0] or (scorpion.state == Enemy.State.STUN and scorpion._state_left > 1.0)
			if rammed[0]:
				break
			await wait(0.05)
		check(rammed[0], "el Escorpión de Cuarzo se aturde si embiste un muro")
	elif Biomes.arc(biome) == 1:
		for kind: StringName in Biomes.ALL[biome].camps.reduce(func(all: Array, camp: Array) -> Array: return all + camp[1], []).map(func(id: StringName) -> StringName: return StringName(String(id).trim_suffix("!"))):
			if EnemyData.DB[kind].quirk == &"":
				continue
			me.health = me.max_health()
			var odd := spawn(kind, Vector2(60, 0))
			await wait(1.4)
			if is_instance_valid(odd):
				odd._die(Vector2.ZERO)
				await wait(0.2)
				check(not is_instance_valid(odd) or not odd.is_alive() or odd.quirk != null, "%s: su maña no lo rompe" % kind)
	else:
		var worm := spawn(&"sand_worm", Vector2(110, 0))
		await until(func() -> bool: return worm.state == Enemy.State.CHASE, "el gusano llega enterrado", 2.0)
		check(worm.buried() and worm.collision_layer == 0 and _hit(worm, Vector2(-20, 0)) == 0.0, "bajo tierra no recibe daño")
		await until(func() -> bool: return worm.state == Enemy.State.WINDUP, "sale para morder", 8.0)
		check(not worm.buried() and worm.collision_layer != 0 and _hit(worm, Vector2(-20, 0)) > 5.0, "y entonces sí")
	_wipe()
	await wait(1.8)
	# El fenómeno del mapa: avisa, y también hiere a los enemigos.
	me.health = me.max_health()
	var layer := main.arena.get_node(^"FxLayer")
	_steady = true
	var drawn := [0]
	var tally := func(node: Node) -> void: drawn[0] += 1 if node is TelegraphedAttack else 0
	layer.child_entered_tree.connect(tally)
	main.arena.events.play(run.biome.event, me.global_position)
	await wait(1.8 if run.biome.event == &"names" else 0.1)
	layer.child_entered_tree.disconnect(tally)
	var zones: int = drawn[0] + main.arena.events.get_child_count()
	check(zones >= 3 and NAMES_OK.has(run.biome.event), "el mapa se anima: %s (%d zonas)" % [run.biome.event, zones])
	await wait(4.5)
	main.arena.events.reset()
	me.health = me.max_health()
	me.server_teleport(Vector2.ZERO)
	await wait(0.4)


func _boss() -> void:
	run.spawning = true
	run.open_gate()
	me.server_teleport(Vector2(0, -600))
	await until(func() -> bool: return run.boss != null, "aparece el jefe")
	var boss := run.boss
	await wait(1.5)
	check(main.ui.cinema.playing and me.camera.held and not me.input_enabled and me.is_invulnerable(), "presentación: cámara en el jefe y jugador a salvo")
	check(_hit(boss, Vector2.DOWN) == 0.0, "el jefe tampoco recibe golpes")
	await until(func() -> bool: return not main.ui.cinema.playing, "termina sola", 6.0)
	check(main.ui.cinema._quote_left > 0.0, "y la batalla empieza con el jefe aún hablando")
	await wait(1.0)
	check(not me.camera.held and me.camera.global_position.distance_to(me.global_position) < 60.0 + Boss.LOOK_MOST.length() and me.input_enabled, "la cámara y el control vuelven")
	check(main.ui.hud._boss_shown > 0.9, "la barra del jefe se llena")
	await _defence(boss)
	var kinds := {}
	main.arena.get_node(^"FxLayer").child_entered_tree.connect(func(node: Node) -> void:
		if node is TelegraphedAttack:
			kinds[String(node.params.fx)] = true
			if node.params.inner > 0.0:
				kinds["anillo"] = true
		elif node is SandWhirl:
			kinds["remolino"] = true)
	# Cada movimiento de su repertorio, en las dos fases: actúa, avisa y acaba.
	var moves := boss._moveset()
	check(moves.size() >= 5, "%d movimientos" % moves.size())
	var acts := {}
	boss._body.acted.connect(func(clip: StringName) -> void: acts[clip] = true)
	for stage in boss.marks().size() + 1:
		if stage > 0:
			boss.health = boss.max_health * (float(boss.marks()[stage - 1]) - 0.01)
			boss._pause = 99.0
			me.health = me.max_health()
			await until(func() -> bool: return boss.phase == stage + 1, "al %d%% cambia de fase" % roundi(boss.marks()[stage - 1] * 100.0), 6.0)
			await until(func() -> bool: return main.ui.cinema._quote_left > 0.0, "y en plena batalla sigue hablando", 4.0)
			if boss is BossMaitehk:
				await _unstitch(boss)
			await until(func() -> bool: return boss.state == Enemy.State.CHASE, "y se recupera", 9.0)
			check(boss._body.burning, "con los ojos encendidos")
			check(main.arena.map.has_node(^"LairShift"), "y su sala se transforma")
			var ropes: Array = boss._body._dangles._ropes if boss._body._dangles != null else []
			check(ropes.all(func(rope: BossDangles.Rope) -> bool: return rope.points[0].distance_to(rope.points[-1]) < rope.info.long * 1.5), "lo que le cuelga no se estira")
		for move in moves:
			if move.phase > boss.phase:
				continue
			boss._pause = 99.0
			me.health = me.max_health()
			me.server_teleport(Vector2(0, -620))
			boss.target = me
			move.action.call()
			check(boss.state in [Enemy.State.WINDUP, Enemy.State.BURROW], "el movimiento empieza")
			var spent := 0.0
			while spent < 9.0 and (boss.state != Enemy.State.CHASE or not boss._queue.is_empty()):
				me.health = me.max_health()
				if boss.state == Enemy.State.BURROW:
					kinds["zambullida"] = true
				if main.arena.map.is_live():
					kinds["agua"] = true
				if not get_tree().get_nodes_in_group(DriftOrb.GROUP).is_empty():
					kinds["orbes"] = true
				await wait(0.1)
				spent += 0.1
			check(spent < 9.0, "y termina (%.1f s)" % spent)
	boss._pause = 99.0
	boss._charged_attack()
	check(boss.state == Enemy.State.WINDUP, "el ataque cargado empieza")
	await until(func() -> bool: return boss.state == Enemy.State.CHASE, "y acaba", 12.0)
	check(acts.size() == 5, "usa sus cinco animaciones de ataque %s" % [acts.keys()])
	# Lo que pinta cada ataque, tal como lo escribe su guion.
	var wanted: Array = {
		&"cinder": ["anillo", "magma", "lava_wave", "orbes"], &"sunken": ["water_line", "column", "agua", "orbes"], &"dunes": ["sand_burst", "sand", "orbes", "zambullida"],
		&"quartz": ["anillo", "prism_line", "shard", "zenith", "orbes"],
		&"eclipse": ["claw", "fire_ring", "lava_line", "prism_line", "quake", "spike", "zenith"],
		&"mire": ["claw", "splash", "water_line"],
		&"peaks": ["claw", "fissure", "glacier", "jab", "quake", "roots", "spike"],
		&"court": ["claw", "jab", "prism", "prism_line", "zenith"],
	}[biome]
	check(wanted.all(func(kind: String) -> bool: return kinds.has(kind)), "usa todos sus ataques %s" % [kinds.keys()])
	check(boss.global_position.distance_to(run.in_lair(boss.global_position)) < 30.0, "no sale de su arena")
	# Un anillo no hiere en el hueco.
	var ring := TelegraphParams.new()
	ring.radius = 80.0
	ring.inner = 50.0
	ring.windup = 5.0
	ring.position = me.global_position + Vector2(20, 0)
	var attack := TelegraphedAttack.spawn(self, ring)
	await get_tree().physics_frame
	check(me not in attack._find_targets(), "el hueco del anillo es seguro")
	attack.params.inner = 5.0
	check(me in attack._find_targets(), "y su franja no")
	attack.queue_free()
	boss._die(Vector2.ZERO)
	await wait(1.0)
	check(run.won and SaveManager.profile.cleared.get(biome, 0) == 3, "victoria en Cataclismo registrada")
	var copy := PlayerProfile.new()
	copy.load_dict(JSON.parse_string(JSON.stringify(SaveManager.profile.to_dict())))
	check(copy.cleared.get(biome, 0) == 3, "y se guarda")
	main.arena.travel(&"hub")
	await until(func() -> bool: return main.arena.in_hub(), "vuelta al hub")
	await wait(0.4)
	check(WeatherManager.current not in [W.SANDSTORM, W.ASHFALL, W.PRISM_RAIN], "el hub no hereda su clima")


## Maitehk se cose: intocable hasta que caen todos los husos, y entonces queda vendida.
func _unstitch(boss: BossMaitehk) -> void:
	await until(func() -> bool: return boss.weaving and boss._husks.size() >= 2, "se cose a sus husos", 9.0)
	check(_strike(boss, Vector2.UP) == 0.0, "cosida no recibe daño")
	boss._husks[0]._die(Vector2.ZERO)
	await wait(0.3)
	check(boss._window > 0.0 and boss.weaving, "el primer huso pone el reloj (%.1f s)" % boss._window)
	for husk: Variant in boss._husks.slice(1):
		if is_instance_valid(husk):
			(husk as Enemy)._die(Vector2.ZERO)
	await until(func() -> bool: return boss.state == Enemy.State.STUN, "con todos cortados queda vendida", 2.0)


## De frente desvía; por la espalda, no. Y cada uno se defiende a su manera.
func _defence(boss: Boss) -> void:
	await until(func() -> bool: return boss.state == Enemy.State.CHASE, "el jefe está libre", 9.0)
	boss._cancel_attack()
	DriftOrb.clear(boss)
	boss.state = Enemy.State.CHASE
	boss._pause = 99.0
	me.health = me.max_health()
	boss.facing = Vector2.DOWN
	boss._defend()
	if boss is BossDevourer:
		check(boss.buried() and _strike(boss, Vector2.DOWN) == 0.0, "se hunde en vez de cubrirse")
		await until(func() -> bool: return not boss.buried(), "y vuelve a salir", 4.0)
		boss._cancel_attack()
		boss.state = Enemy.State.CHASE
		return
	check(_strike(boss, Vector2.DOWN) > 20.0, "recién alzada, la guardia aún no desvía")
	await wait(BossRules.GUARD_RAISE + 0.1)
	boss.facing = Vector2.DOWN
	check(_strike(boss, Vector2.UP) > 20.0, "por la espalda entra el golpe entero")
	me.server_teleport(boss.global_position + Vector2(0, boss.data.radius + 30.0))
	check(_strike(boss, Vector2.DOWN) < 10.0, "de frente lo desvía")
	check(boss._riposting and boss.state == Enemy.State.WINDUP, "y responde")
	boss.was_dodged(me)
	check(boss._recover >= BossRules.RIPOSTE_OPEN, "esquivar su respuesta lo deja vendido")
	boss._cancel_attack()
	DriftOrb.clear(boss)
	boss.state = Enemy.State.CHASE
	boss._defend()
	await wait(BossRules.GUARD_RAISE + 0.1)
	boss.facing = Vector2.DOWN
	_strike(boss, Vector2.DOWN, true)
	check(boss.guard_left == 0.0 and boss.state == Enemy.State.RECOVER, "un golpe que corta le rompe la guardia")
	boss.saw_drink(me)
	boss._mind._tempting = me
	boss._mind._tempt_left = 0.0
	boss.state = Enemy.State.CHASE
	check(boss._mind.punish(), "castiga a quien bebe delante")
	boss._cancel_attack()
	DriftOrb.clear(boss)
	boss.state = Enemy.State.CHASE
	boss.health = boss.max_health


func _strike(boss: Boss, from: Vector2, cuts: bool = false) -> float:
	me.health = me.max_health()
	var hit := HitInfo.new()
	hit.damage = 40.0
	hit.origin = boss.global_position + from * 20.0
	hit.source_peer = me.peer_id
	hit.interrupts = cuts
	var before := boss.health
	boss.receive_hit(hit)
	return before - boss.health


func _quality() -> void:
	var rain: GPUParticles2D = main.arena.get_node(^"WeatherController/Emitters/Splashes")
	var amounts: Array[int] = []
	for id: StringName in [&"low", &"medium", &"high"]:
		Settings.set_quality(id, false)
		amounts.append(rain.amount)
	check(amounts[0] < amounts[1] and amounts[1] < amounts[2], "gráficos Bajo, Medio y Alto %s" % [amounts])
	Settings.set_quality(&"auto", false)
	check(Settings.quality == &"auto" and Settings.tier >= 0, "y Predeterminado elige solo (%d)" % Settings.tier)


func _wipe() -> void:
	for node in main.arena.get_node(^"Entities/Enemies").get_children():
		node.queue_free()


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
