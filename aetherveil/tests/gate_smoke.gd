extends Node
## Lo que hace cualquiera: abrir la puerta del Santuario, subir la escalinata andando y pelear dentro sin que nada lo devuelva.
##   godot --headless --fixed-fps 60 --path . res://tests/gate_smoke.tscn -- --no-save

var fails: int = 0


func _ready() -> void:
	get_tree().create_timer(200.0).timeout.connect(func() -> void:
		check(false, "tiempo agotado")
		get_tree().quit(1))
	var main: Main = preload("res://main.tscn").instantiate()
	add_child(main)
	await wait(0.2)
	main._host(&"hub")
	await wait(0.6)
	# Repartidas en dos tandas: --part=0 y --part=1.
	var part := int("--part=1" in OS.get_cmdline_user_args())
	for id: StringName in Biomes.ARCS[part].maps:
		main.arena.travel(id)
		await wait(3.4)
		var me := PlayerController.local(self)
		var run := main.arena.run
		run.spawning = false
		me.server_teleport(Vector2(0, -400))
		await wait(0.6)
		await _walk(me, Vector2(0, -470), 1.2)
		check(me.global_position.y > RunDirector.GATE_AT.y, "%s: con la puerta cerrada no se pasa (%.0f)" % [id, me.global_position.y])
		run.open_gate()
		await wait(0.2)
		var steps := await _walk(me, Vector2(0, -545), 6.0)
		check(me.global_position.y < -535.0 and steps == 0, "%s: se sube andando (%.0f, %d devoluciones)" % [id, me.global_position.y, steps])
		run.spawning = true
		steps = await _walk(me, Vector2(0, -600), 4.0)
		await wait(0.3)
		check(is_instance_valid(run.boss), "%s: y sale el jefe" % id)
		run.spawning = false
		await wait(Boss.INTRO_TIME + 0.6)
		if not is_instance_valid(run.boss):
			continue
		run.boss.set_physics_process(false)
		steps = 0
		for at: Vector2 in [Vector2(-150, -650), Vector2(-150, -780), Vector2(150, -780), Vector2(150, -650), Vector2(0, -560)]:
			steps += await _walk(me, at, 3.5)
		check(steps == 0, "%s: se recorre toda la arena (%d devoluciones)" % [id, steps])
		run.boss.queue_free()
		main.arena.travel(&"hub")
		await wait(3.0)
	get_tree().quit(1 if fails > 0 else 0)


## Anda hacia un punto como lo haría el dedo. Devuelve cuántas veces algo lo ha hecho saltar de sitio.
func _walk(me: PlayerController, goal: Vector2, limit: float) -> int:
	var jumps := 0
	var before := me.global_position
	var left := limit
	while left > 0.0 and me.global_position.distance_to(goal) > 12.0:
		var way := me.global_position.direction_to(goal)
		for pair: Array in [[&"move_left", -way.x], [&"move_right", way.x], [&"move_up", -way.y], [&"move_down", way.y]]:
			if pair[1] > 0.05:
				Input.action_press(pair[0], pair[1])
			else:
				Input.action_release(pair[0])
		me.health = me.max_health()
		await get_tree().physics_frame
		left -= 1.0 / 60.0
		if me.global_position.distance_to(before) > 14.0:
			jumps += 1
		before = me.global_position
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(action)
	await get_tree().physics_frame
	return jumps


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["OK   " if ok else "FALLA", what])
	fails += 0 if ok else 1
