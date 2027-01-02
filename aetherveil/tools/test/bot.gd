extends Node
## Juega solo: recorre todo el juego sin parar. Solo existe en la copia de pruebas.
var main: Node
var t := 0.0
var left := 0.0
var step := 0
var lap := 0
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	SaveManager.enabled = false
	_play.call_deferred()
func w(s: float) -> void: await get_tree().create_timer(s).timeout
func me() -> PlayerController: return PlayerController.local(main)
func _play() -> void:
	main = get_tree().root.get_node("Main")
	await w(1.0)
	while true:
		var race: StringName = RaceDB.RACES.keys()[lap % 4]
		if main.menu != null: main.menu._pick_race(race)
		await w(0.3)
		main._host(&"hub")
		await w(1.5)
		for service in [&"forge", &"shop", &"tavern", &"inventory", &"talents", &"contracts", &"pause"]:
			main.ui.open_service(service, null); await w(0.25); main.ui.close()
		main.arena.travel([&"court", &"peaks", &"mire", &"eclipse", &"quartz", &"sunken", &"cinder", &"dunes", &"grove"][lap % 9]); await w(4.0)
		print("BOT vuelta ", lap, " ", main.arena.map.map_id, " ", race, " t=", int(Time.get_ticks_msec() / 1000.0))
		for id: StringName in main.arena.run.biome.monoliths:
			if me() == null: break
			me().server_teleport(main.arena.run.biome.monoliths[id].at + Vector2(0, 50)); await w(0.3)
			main.arena.run._request_purify.rpc_id(1, id)
			await fight(12.0, func() -> bool: return id in main.arena.run.purified)
			if id not in main.arena.run.purified: main.arena.run.purify(id)
			await w(1.5); main.ui.close()
		if me() != null: me().server_teleport(Vector2(0, -600))
		await fight(24.0, func() -> bool: return main.arena.run.won)
		if lap % 2 == 0 and is_instance_valid(main.arena.run.boss) and main.arena.run.boss.is_alive(): main.arena.run.boss._die(Vector2.ZERO)
		await w(3.0)
		if lap % 2 == 1 and me() != null:
			me().health = 1; me().receive_hit(boom()); await w(9.0)
		main.ui.close()
		if not main.arena.in_hub(): main.arena.travel(&"hub")
		await w(4.0)
		NetworkManager.leave(); await w(1.0)
		lap += 1
func boom() -> HitInfo:
	var h := HitInfo.new(); h.damage = 999.0; h.origin = Vector2.ZERO; return h
func fight(seconds: float, done: Callable) -> void:
	var ends := Time.get_ticks_msec() + int(seconds * 1000)
	var sim := 0.0
	while sim < seconds and not done.call():
		var p := me()
		if p == null: return
		if p.health < 40.0 and p.life_state == PlayerController.LifeState.ALIVE: p.health = p.max_health()
		var best: Node2D = null
		for e in get_tree().get_nodes_in_group(&"enemies"):
			if e is Enemy and e.is_alive() and (best == null or e.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position)): best = e
		for a in [&"move_left", &"move_right", &"move_up", &"move_down"]: Input.action_release(a)
		if best != null and best.global_position.distance_to(p.global_position) < 260.0:
			var d := p.global_position.direction_to(best.global_position)
			p.aim_direction = d
			var at := best.global_position
			for slot: WeaponData.Slot in [WeaponData.Slot.RACE, WeaponData.Slot.SKILL_2, WeaponData.Slot.SKILL_1, WeaponData.Slot.BASIC]:
				if p.try_use_skill(slot): break
			if p.ultimate_charge >= 100.0: p._server_request_ultimate.rpc_id(1, p.weapon_index, at)
			if best.global_position.distance_to(p.global_position) > 60.0:
				Input.action_press(&"move_right" if d.x > 0 else &"move_left"); Input.action_press(&"move_down" if d.y > 0 else &"move_up")
		else:
			Input.action_press([&"move_left", &"move_right", &"move_up", &"move_down"].pick_random())
		if randf() < 0.08: Input.action_press(&"dash"); await get_tree().process_frame; Input.action_release(&"dash")
		if randf() < 0.02: p.swap_weapon()
		if randf() < 0.02: p.use_consumable(&"potion")
		if randf() < 0.01: WeatherManager.change_weather(randi() % 7, 20.0)
		await w(0.12); sim += 0.12
	for a in [&"move_left", &"move_right", &"move_up", &"move_down"]: Input.action_release(a)
