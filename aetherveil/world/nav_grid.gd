class_name NavGrid
extends Node2D
## Rejilla de caminos de 16 px que el servidor saca de la física del mapa: no hay que dibujar nada a mano.

const GROUP: StringName = &"nav_grid"
const CELL: int = 16
const BODY: float = 9.0

var _grid: AStarGrid2D
var _space: PhysicsDirectSpaceState2D
## Habitaciones fuera del terreno (el interior de la cabaña): también son sitio bueno.
var rooms: Array[Rect2] = []
var _inside: Dictionary[Vector2i, bool] = {}


static func of(context: Node) -> NavGrid:
	return context.get_tree().get_first_node_in_group(GROUP) as NavGrid


func _ready() -> void:
	add_to_group(GROUP)


## Llamar cuando la física del mapa ya existe (un par de fotogramas después de cargarlo).
## `home` es un punto desde el que se llega andando a todo lo jugable.
## `doors`: puertas que se abrirán después; no cuentan como muro, o lo que hay detrás quedaría como fuera del mapa.
func build(bounds: Rect2, home: Vector2 = Vector2.ZERO, doors: Array[RID] = []) -> void:
	_space = get_world_2d().direct_space_state
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(Vector2i((bounds.position / CELL).floor()), Vector2i((bounds.size / CELL).ceil()))
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = Vector2(CELL, CELL) * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var query := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = BODY
	query.shape = circle
	query.collision_mask = PhysicsLayers.WORLD
	query.exclude = doors
	for y in range(_grid.region.position.y, _grid.region.end.y):
		for x in range(_grid.region.position.x, _grid.region.end.x):
			query.transform = Transform2D(0.0, (Vector2(x, y) + Vector2(0.5, 0.5)) * CELL)
			if not _space.intersect_shape(query, 1).is_empty():
				_grid.set_point_solid(Vector2i(x, y))
	_flood(home)


## Marca todo lo que se alcanza andando desde `home`.
func _flood(home: Vector2) -> void:
	_inside.clear()
	var todo: Array[Vector2i] = [_nearest_open(home)]
	if todo[0] == Vector2i.MAX:
		return
	_inside[todo[0]] = true
	while not todo.is_empty():
		var cell: Vector2i = todo.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if not _inside.has(next) and _grid.is_in_boundsv(next) and not _grid.is_point_solid(next):
				_inside[next] = true
				todo.append(next)


## ¿Está dentro de la zona jugable, o pegado a ella? Con margen: rincones y puertas estrechas no cuentan como fuera.
func is_inside(at: Vector2) -> bool:
	if _inside.is_empty() or rooms.any(func(room: Rect2) -> bool: return room.has_point(at)):
		return true
	var cell := Vector2i((at / CELL).floor())
	for y in range(-2, 3):
		for x in range(-2, 3):
			if _inside.has(cell + Vector2i(x, y)):
				return true
	return false


## Casillas a las que se llega andando (para el minimapa). Vacío mientras se carga el mapa.
func land() -> Dictionary[Vector2i, bool]:
	var none: Dictionary[Vector2i, bool] = {}
	return _inside if _grid != null else none


## El mapa cambió: hasta el próximo build() no vale ningún camino.
func clear() -> void:
	_grid = null
	rooms.clear()


func is_ready() -> bool:
	return _grid != null


func is_open(at: Vector2) -> bool:
	var cell := Vector2i((at / CELL).floor())
	return _grid != null and _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell)


## Recta libre, con el ancho de un cuerpo.
func is_clear(from: Vector2, to: Vector2) -> bool:
	if _space == null:
		return true
	var side := from.direction_to(to).orthogonal() * BODY * 0.8
	for offset: Vector2 in [side, -side]:
		var ray := PhysicsRayQueryParameters2D.create(from + offset, to + offset, PhysicsLayers.WORLD)
		if not _space.intersect_ray(ray).is_empty():
			return false
	return true


func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	if _grid == null:
		return []
	var start := _nearest_open(from)
	var goal := _nearest_open(to)
	if start == Vector2i.MAX or goal == Vector2i.MAX:
		return []
	return _grid.get_point_path(start, goal, true)


## Un sitio libre al azar al que se llega andando: entre las rocas de fuera también hay huecos libres, pero nadie llega.
## Da el centro de la casilla, que es el punto comprobado con la física.
func random_open(center: Vector2, near: float, far: float) -> Vector2:
	for i in 24:
		var cell := Vector2i(((center + Vector2.from_angle(randf() * TAU) * randf_range(near, far)) / CELL).floor())
		var at := (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
		if _inside.has(cell) and (is_clear(center, at) or i > 14):
			return at
	# Sitio apretado: lo pisable más cercano.
	var best := center
	var least := INF
	for cell in _inside:
		var at := (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
		if at.distance_squared_to(center) < least:
			least = at.distance_squared_to(center)
			best = at
	return best


## ¿Pegado a una pared? Lo que crece o se pica sale ahí, no en mitad del camino.
func by_wall(at: Vector2) -> bool:
	return [Vector2(30, 0), Vector2(-30, 0), Vector2(0, -30), Vector2(0, 30)].any(func(step: Vector2) -> bool: return not is_open(at + step))


func _nearest_open(at: Vector2) -> Vector2i:
	var cell := Vector2i((at / CELL).floor())
	for reach in 4:
		for y in range(-reach, reach + 1):
			for x in range(-reach, reach + 1):
				var next := cell + Vector2i(x, y)
				if _grid.is_in_boundsv(next) and not _grid.is_point_solid(next):
					return next
	return Vector2i.MAX
