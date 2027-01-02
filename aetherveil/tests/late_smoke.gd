extends "res://tests/net_smoke.gd"
## Llegar tarde a un mapa largo: --host --biome=eclipse, y --join=127.0.0.1 --biome=eclipse cuando el otro ya va por la mitad.

var biome: StringName = &"eclipse"


func _ready() -> void:
	is_host = "--host" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--biome="):
			biome = StringName(arg.trim_prefix("--biome="))
	get_tree().create_timer(40.0).timeout.connect(func() -> void: _finish("tiempo agotado"))
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	await until(func() -> bool: return main.arena != null, "conectado", 20.0)
	var run := main.arena.run
	run.spawning = false
	if is_host:
		main.arena.travel(biome)
		await until(func() -> bool: return run.way != null, "el mapa largo", 15.0)
		await wait(0.5)
		# Lo que lleva hecho: todas las puertas menos una, un número del acertijo y el primer descanso.
		for id: StringName in run.way._doors.keys().slice(1):
			run.way.unlock(id)
		run.way.put(&"prueba", 2)
		run.way.rest = 0
		run.refresh()
		await until(func() -> bool: return players().size() == 2, "entra alguien a mitad", 25.0)
		await wait(1.0)
		check(remote().life_state == PlayerController.LifeState.ALIVE, "y sigue en pie")
		await wait(4.0)                                       # que al otro le dé tiempo a mirar
	else:
		await until(func() -> bool: return run.way != null and run.way.num(&"prueba") == 2, "quien llega tarde recibe el camino como está", 20.0)
		await wait(1.0)
		var wrong: Array = run.way._doors.keys().filter(func(id: StringName) -> bool: return run.way.is_open(id) and run.way._doors[id].shut)
		check(run.way.rest == 0 and wrong.is_empty() and run.way.open.size() >= run.way._doors.size() - 1, "con sus puertas abiertas %s y su descanso" % [wrong])
		check(main.arena.map.map_id == GameMap.of(run).map_id and local().global_position.distance_to(remote().global_position) < 400.0, "y aparece con su gente (%.0f px)" % local().global_position.distance_to(remote().global_position))
		await wait(3.0)
	_finish("")
