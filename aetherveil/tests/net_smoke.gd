extends Node
## Prueba de red con procesos reales:
##   godot --headless --path . res://tests/net_smoke.tscn -- --host --race=cinderforged
##   godot --headless --path . res://tests/net_smoke.tscn -- --join=127.0.0.1 --race=noctalid
## Con --far-host y --far-join van por el relevo MQTT de --relay=, como quien no logra conexión directa.
## Ambos salen con código 0 si todo pasa.

var main: Main
var fails: int = 0
var is_host: bool


func _ready() -> void:
	# Sin cajas que suelten monedas: las cuentas del comercio deben cuadrar al céntimo.
	var args := OS.get_cmdline_user_args()
	is_host = "--host" in args or "--far-host" in args
	get_tree().create_timer(60.0).timeout.connect(func() -> void: _finish("tiempo agotado"))
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	if "--far-host" in args or "--far-join" in args:
		_connect_far()
	if is_host:
		main.arena.run.spawning = false # sin enemigos de por medio
	await until(func() -> bool: return players().size() == 2, "se ven los 2 jugadores")
	await wait(0.5)
	if is_host:
		await _host()
	else:
		await _client()
	_finish("")


func _process(_delta: float) -> void:
	WorldProp.breaking = false


func _connect_far() -> void:
	var hub := RelayHub.new()
	add_child(hub)
	var key := "0123456789abcdef0123456789abcdef"
	var peer := RoomPeer.server() if is_host else RoomPeer.client(77)
	if is_host:
		peer.offer_line(hub.add_line(77, key, true))
		Arena.start_map = &"grove"
	else:
		peer.use_line(hub.add_line(1, key, false))
	multiplayer.multiplayer_peer = peer
	if is_host:
		NetworkManager.session_started.emit()


func _host() -> void:
	var me := local()
	var ally := remote()
	check(me.race.id == &"cinderforged" and ally.race.id == &"noctalid", "cada uno con su raza")
	check(ally.health == ally.race.max_health, "vida inicial de la raza")
	var from := ally.global_position
	await until(func() -> bool: return ally.global_position.distance_to(from) > 40.0, "el movimiento del cliente llega al anfitrión")
	await until(func() -> bool: return ally.weapon_index == 1, "el cambio de arma se replica")
	check(ally.visual.weapon.texture == ally.weapons[1].sheet, "se ve la segunda arma en su mano")
	await until(func() -> bool: return ally.is_dashing, "el dash se replica")
	await until(func() -> bool: return ally.ultimate_charge > 0.0, "golpear al muñeco carga la Ultimate en el servidor")
	ally.add_ultimate_charge(100.0)
	await until(func() -> bool: return ally.ultimate_charge == 0.0, "el servidor gasta la Ultimate")
	# Coraza de Ceniza: 20 físicos deben quitar 17.
	hit(me.global_position, 20.0)
	await wait(0.5)
	check(is_equal_approx(me.health, 103.0), "daño físico reducido (%s)" % me.health)
	# Ahora tumba al cliente y lo reanima manteniendo [E].
	await until(func() -> bool: return ally.is_moving == false, "el cliente se detiene")
	await wait(1.2)
	hit(ally.global_position, 999.0)
	await until(func() -> bool: return ally.life_state == PlayerController.LifeState.DOWNED, "el cliente cae")
	# Cada pantalla juzga los golpes de su jugador: aquí el mismo golpe puede estar aún por caer.
	await wait(0.5)
	me.global_position = ally.global_position + Vector2(18, 0)
	Input.action_press(&"revive")
	await until(func() -> bool: return ally.life_state == PlayerController.LifeState.ALIVE, "reanimar manteniendo E")
	Input.action_release(&"revive")
	check(is_equal_approx(ally.health, 85.0 * 0.4), "vuelve con el 40%% de vida (%s)" % ally.health)
	var trades := main.arena.trades
	trades.requested.connect(func(from: int) -> void: trades.accept(from))
	# Enemigos: los crea el servidor y el cliente los hiere.
	var foe := main.arena.enemies.spawn_enemy(&"frost_golem", ally.global_position + Vector2(60, 0))
	await until(func() -> bool: return foe.health < foe.max_health, "el cliente hiere a un enemigo del servidor")
	foe.set_physics_process(false)
	await wait(1.0)
	foe.queue_free()
	# Comercio: el cliente pide, el anfitrión acepta y cada uno pone algo.
	var profile := SaveManager.profile
	await until(func() -> bool: return trades.partner != 0, "se abre el intercambio")
	trades.offer([], 25)
	await wait(1.0)
	trades.confirm()
	await until(func() -> bool: return trades.partner == 0, "los dos confirman")
	check(profile.bag.size() == 1 and profile.bag[0].base_id == &"nexus_prism", "recibe el objeto del cliente")
	check(EconomyManager.amount(EconomyManager.AMBER) == 35, "y paga 25 de ámbar (queda %d)" % EconomyManager.amount(EconomyManager.AMBER))
	main.arena.travel(&"hub")
	await until(func() -> bool: return main.arena.in_hub(), "el grupo viaja al hub")
	await wait(2.0)


func _client() -> void:
	var me := local()
	me.health_changed.connect(func(value: float, _m: float) -> void: print("  [cliente] vida ", value))
	Input.action_press(&"move_right")
	await wait(0.6)
	Input.action_press(&"move_down")
	await wait(0.2)
	check(me.velocity.length() <= me.base_speed * 1.2 + 1.0, "la diagonal no corre más")
	Input.action_release(&"move_right")
	Input.action_release(&"move_down")
	await wait(0.4)
	check(me.velocity.is_zero_approx(), "la fricción lo detiene")
	Input.action_press(&"swap_weapon"); await wait(0.1); Input.action_release(&"swap_weapon")
	check(me.weapon_index == 1, "Q cambia de arma")
	await wait(0.3)
	# i-frames: un golpe instantáneo durante el dash no hace daño.
	Input.action_press(&"dash"); await get_tree().physics_frame; await get_tree().physics_frame
	check(me.is_invulnerable(), "el dash da i-frames")
	var before := me.health
	me.receive_hit(_params(me.global_position, 50.0).to_hit())
	Input.action_release(&"dash")
	await wait(0.4)
	check(me.health == before, "el golpe durante el dash se esquiva")
	# Golpea al muñeco.
	var dummy: TrainingDummy = main.arena.get_node(^"Entities/Dummy")
	me.global_position = dummy.global_position + Vector2(-20, 0)
	await wait(0.2)
	me._cooldowns.clear()
	me._play_skill.rpc(0, WeaponData.Slot.SKILL_1, me.global_position, dummy.global_position)
	await until(func() -> bool: return dummy.health < dummy.max_health, "el daño al muñeco vuelve del servidor")
	await until(func() -> bool: return me.ultimate_charge >= 100.0, "la barra de Ultimate llega al cliente")
	me._server_request_ultimate.rpc_id(1, 0, dummy.global_position)
	await until(func() -> bool: return me.life_state == PlayerController.LifeState.DOWNED, "el cliente se ve caído")
	await until(func() -> bool: return remote().is_reviving, "ve al aliado agachado reanimando")
	await until(func() -> bool: return me.life_state == PlayerController.LifeState.ALIVE, "el cliente se ve reanimado")
	await until(func() -> bool: return get_tree().get_node_count_in_group(&"enemies") > 3, "ve aparecer al enemigo")
	var foe: Enemy = get_tree().get_nodes_in_group(&"enemies").filter(func(n: Node) -> bool: return n is Enemy)[0]
	await wait(0.8)
	me._play_skill.rpc(0, WeaponData.Slot.SKILL_1, me.global_position, foe.global_position)
	await until(func() -> bool: return foe.health < foe.max_health, "la vida del enemigo baja en el cliente")
	await wait(0.4)
	var trades := main.arena.trades
	SaveManager.profile.bag.append(ItemInstance.create(&"nexus_prism", ItemDB.Rarity.RARE, 3))
	trades.ask(1)
	await until(func() -> bool: return trades.partner == 1, "el intercambio se abre también aquí")
	var theirs := [0]
	trades.updated.connect(func(_mine: Dictionary, other: Dictionary, _a: bool, _b: bool) -> void: theirs[0] = other.amber)
	trades.offer([SaveManager.profile.bag[0]], 0)
	# Confirmar antes de que el otro termine su oferta no vale: la oferta nueva lo anula.
	trades.confirm()
	await until(func() -> bool: return theirs[0] == 25, "ve la oferta del otro")
	check(trades.partner == 1, "confirmar una oferta vieja no cierra el trato")
	trades.confirm()
	await until(func() -> bool: return trades.partner == 0, "trato cerrado")
	check(SaveManager.profile.bag.is_empty() and EconomyManager.amount(EconomyManager.AMBER) == 85, "entrega el objeto y cobra 25 de ámbar (%d, bolsa %d)" % [EconomyManager.amount(EconomyManager.AMBER), SaveManager.profile.bag.size()])
	await until(func() -> bool: return main.arena.in_hub(), "llega al hub con el grupo")
	await wait(0.5)
	check(me.global_position.distance_to(main.arena.map.landmarks[&"camp"]) < 60.0, "aparece en su sitio del hub")


func _params(at: Vector2, damage: float) -> TelegraphParams:
	var params := TelegraphParams.new()
	params.position = at
	params.radius = 10.0
	params.windup = 0.1
	params.damage = damage
	return params


func hit(at: Vector2, damage: float) -> void:
	main.arena.relay._spawn_telegraph.rpc(_params(at, damage).to_dict())


func players() -> Array[Node]:
	return get_tree().get_nodes_in_group(&"players")


func local() -> PlayerController:
	return players().filter(func(p: PlayerController) -> bool: return p.is_local())[0]


func remote() -> PlayerController:
	return players().filter(func(p: PlayerController) -> bool: return not p.is_local())[0]


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func until(condition: Callable, what: String, limit: float = 8.0) -> void:
	var end := Time.get_ticks_msec() + int(limit * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() > end:
			check(false, what)
			return
		await get_tree().process_frame
	check(true, what)


func check(ok: bool, what: String) -> void:
	print("%s [%s] %s" % ["OK   " if ok else "FALLA", "anfitrión" if is_host else "cliente", what])
	if not ok:
		fails += 1


func _finish(error: String) -> void:
	if error != "":
		check(false, error)
	get_tree().quit(1 if fails > 0 else 0)
