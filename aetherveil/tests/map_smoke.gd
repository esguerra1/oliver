extends Node
## Comprueba con la física real que del Campamento se llega a cada punto de interés y que nadie sale del mapa.
##   godot --headless --path . res://tests/map_smoke.tscn -- --map=dunes

const STEP: int = 8


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--map="):
			Arena.start_map = StringName(arg.trim_prefix("--map="))
	var arena: Arena = preload("res://world/arena.tscn").instantiate()
	add_child(arena)
	for i in 4:
		await get_tree().physics_frame
	arena.run.open_gate()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var map := arena.map
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = CircleShape2D.new()
	query.shape.radius = 7.0
	query.collision_mask = PhysicsLayers.WORLD
	var space := arena.get_world_2d().direct_space_state
	var reached: Dictionary[Vector2i, bool] = { Vector2i.ZERO: true }
	var pending: Array[Vector2i] = [Vector2i.ZERO]
	var escaped := false
	while not pending.is_empty():
		var cell: Vector2i = pending.pop_back()
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + side
			if reached.has(next):
				continue
			var at := Vector2(next * STEP)
			if not map.bounds.has_point(at):
				escaped = true
				continue
			query.transform = Transform2D(0.0, at)
			if space.intersect_shape(query, 1).is_empty():
				reached[next] = true
				pending.append(next)
	var fails := 0
	for landmark: StringName in map.landmarks:
		var near := false
		for cell in reached:
			near = near or Vector2(cell * STEP).distance_to(map.landmarks[landmark]) < 60.0
		print("  %s  se llega a %s" % ["OK   " if near else "FALLA", landmark])
		fails += 0 if near else 1
	if "--spots" in OS.get_cmdline_user_args():
		for cell in reached:
			if cell.x % 5 == 0 and cell.y % 5 == 0:
				print("spot ", cell * STEP)
	for at in arena.run.biome.chests:
		var free := reached.keys().any(func(cell: Vector2i) -> bool: return Vector2(cell * STEP).distance_to(at) < 9.0)
		print("  %s  el cofre de %s está a mano" % ["OK   " if free else "FALLA", at])
		fails += 0 if free else 1
	print("  %s  nadie sale del mapa (%d casillas alcanzables)" % ["FALLA" if escaped else "OK   ", reached.size()])
	get_tree().quit(1 if fails > 0 or escaped else 0)
