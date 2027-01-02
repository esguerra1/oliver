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
	var map := arena.map
	var fails := 0
	var way := arena.run.way
	if way != null:
		fails += _sealed(arena, way)
		for id in way._doors:
			way.open.append(id)
		way._refresh(false)
	arena.run.open_gate()
	for i in 3:
		await get_tree().physics_frame
	var walk := _flood(arena)
	var reached: Dictionary[Vector2i, bool] = walk[0]
	var escaped: bool = walk[1]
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
	# Los tramos, los grupos, los monolitos y las charcas: todo lo que Biomes coloca a mano.
	var spots: Array = arena.run.biome.route.map(func(part: Dictionary) -> Vector2: return part.at)
	spots.append_array(arena.run.biome.camps.map(func(camp: Array) -> Vector2: return camp[0]))
	spots.append_array(arena.run.biome.monoliths.values().map(func(stone: Dictionary) -> Vector2: return stone.at + Vector2(0, 50)))
	spots.append_array(arena.run.biome.get("fishing", []))
	if way != null:
		spots.append_array(way._rests)
		for id in way._switches:
			var node := way._switches[id]
			if not reached.keys().any(func(cell: Vector2i) -> bool: return Vector2(cell * STEP).distance_to(node.position) < node.reach - 6.0):
				print("  FALLA  no se llega a usar ", id)
				fails += 1
	for part: Dictionary in arena.run.biome.route:
		spots.append_array(part.get("along", []))
	for at: Vector2 in spots:
		if not reached.keys().any(func(cell: Vector2i) -> bool: return Vector2(cell * STEP).distance_to(at) < 16.0):
			print("  FALLA  no se puede pisar ", at)
			fails += 1
	# Y con sitio para un cuerpo entero: si no, ni el minimapa ni los enemigos ven lo que hay detrás.
	for at: Vector2 in spots:
		if not NavGrid.of(self).is_inside(at):
			print("  FALLA  paso demasiado estrecho hasta ", at)
			fails += 1
	fails += _scatter(arena, reached)
	print("  %s  nadie sale del mapa (%d casillas alcanzables)" % ["FALLA" if escaped else "OK   ", reached.size()])
	fails += await _push(arena, reached)
	get_tree().quit(1 if fails > 0 or escaped else 0)



## Todo lo que se alcanza andando desde el Campamento, y si alguien puede salirse.
func _flood(arena: Arena) -> Array:
	var map := arena.map
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = CircleShape2D.new()
	query.shape.radius = 7.0
	query.collision_mask = PhysicsLayers.WORLD
	var space := arena.get_world_2d().direct_space_state
	var start := Vector2i(map.landmarks[&"camp"] / STEP)
	var reached: Dictionary[Vector2i, bool] = { start: true }
	var pending: Array[Vector2i] = [start]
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
	return [reached, escaped]


## Con todo cerrado no hay atajos: ni a los monolitos ni al jefe.
func _sealed(arena: Arena, way: RunWay) -> int:
	var reached: Dictionary[Vector2i, bool] = _flood(arena)[0]
	var open: Array = arena.run.biome.monoliths.keys().filter(func(id: StringName) -> bool:
		var at: Vector2 = arena.run.biome.monoliths[id].at + Vector2(0, 50)
		return reached.keys().any(func(cell: Vector2i) -> bool: return Vector2(cell * STEP).distance_to(at) < 16.0))
	# En las Cumbres el primero está al final del risco: no lo cierra ninguna reja.
	var shut := open.is_empty() or (arena.map.map_id == &"peaks" and open.size() == 1)
	var far := reached.keys().any(func(cell: Vector2i) -> bool: return cell.y * STEP < -470)
	print("  %s  sin resolver nada no se pasa (%d pasos, a mano %s)" % ["OK   " if shut and not far else "FALLA", way._doors.size(), open])
	return 0 if shut and not far else 1

## Lo que se reparte al azar (ecos, recursos, enemigos) cae donde se llega andando: había ecos entre las rocas de fuera.
func _scatter(arena: Arena, reached: Dictionary[Vector2i, bool]) -> int:
	var spots: Array = arena.run.biome.chests + arena.run.biome.camps.map(func(camp: Array) -> Vector2: return camp[0])
	spots.append_array(arena.run.biome.monoliths.values().map(func(stone: Dictionary) -> Vector2: return stone.at + Vector2(0, 60)))
	var fails := 0
	for center: Vector2 in spots:
		var lost := 0
		for i in 300:
			var cell := Vector2i((NavGrid.of(self).random_open(center, 50.0, 110.0) / STEP).round())
			if not [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(side: Vector2i) -> bool: return reached.has(cell + side)):
				lost += 1
		if lost > 0:
			print("  FALLA  cerca de %s, %d de 300 cosas caen donde no se llega" % [center, lost])
			fails += 1
	return fails


## Un golpe brutal contra cada muro no saca a nadie del mapa (pasó en las Dunas).
func _push(_arena: Arena, reached: Dictionary[Vector2i, bool]) -> int:
	var bodies: Array[Array] = []
	for cell in reached:
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if reached.has(cell + side) or reached.has(cell + side * 3) or (cell.x + cell.y * 3) % 17 != 0 or bodies.size() >= 160:
				continue
			var body := CharacterBody2D.new()
			body.collision_layer = 0
			body.collision_mask = PhysicsLayers.WORLD
			body.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
			var shape := CollisionShape2D.new()
			shape.shape = CircleShape2D.new()
			shape.shape.radius = 7.0
			body.add_child(shape)
			body.position = Vector2(cell * STEP)
			add_child(body)
			bodies.append([body, Vector2(side)])
	for step in 20:
		await get_tree().physics_frame
		for entry in bodies:
			var body: CharacterBody2D = entry[0]
			var before := body.global_position
			body.velocity = entry[1] * 900.0
			body.move_and_slide()
			Fence.hold(body, before)
	var out := bodies.filter(func(entry: Array) -> bool:
		var cell := Vector2i((entry[0].position / STEP).round())
		for x in range(-2, 3):
			for y in range(-2, 3):
				if reached.has(cell + Vector2i(x, y)):
					return false
		return true)
	for entry in out:
		print("  fuera: ", entry[0].position)
	print("  %s  %d empujones contra los muros, %d fuera" % ["OK   " if out.is_empty() else "FALLA", bodies.size(), out.size()])
	return out.size()
