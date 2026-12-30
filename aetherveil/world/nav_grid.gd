class_name NavGrid
extends Node2D
## Rejilla de caminos de 16 px que el servidor saca de la física del mapa: no hay que dibujar nada a mano.

const GROUP: StringName = &"nav_grid"
const CELL: int = 16
const BODY: float = 9.0

var _grid: AStarGrid2D
var _space: PhysicsDirectSpaceState2D


static func of(context: Node) -> NavGrid:
	return context.get_tree().get_first_node_in_group(GROUP) as NavGrid


func _ready() -> void:
	add_to_group(GROUP)


## Llamar cuando la física del mapa ya existe (un par de fotogramas después de cargarlo).
func build(bounds: Rect2) -> void:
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
	for y in range(_grid.region.position.y, _grid.region.end.y):
		for x in range(_grid.region.position.x, _grid.region.end.x):
			query.transform = Transform2D(0.0, (Vector2(x, y) + Vector2(0.5, 0.5)) * CELL)
			if not _space.intersect_shape(query, 1).is_empty():
				_grid.set_point_solid(Vector2i(x, y))


## El mapa cambió: hasta el próximo build() no vale ningún camino.
func clear() -> void:
	_grid = null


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


func random_open(center: Vector2, near: float, far: float) -> Vector2:
	for i in 24:
		var at := center + Vector2.from_angle(randf() * TAU) * randf_range(near, far)
		if is_open(at) and (is_clear(center, at) or i > 14):
			return at
	return center


func _nearest_open(at: Vector2) -> Vector2i:
	var cell := Vector2i((at / CELL).floor())
	for reach in 4:
		for y in range(-reach, reach + 1):
			for x in range(-reach, reach + 1):
				var next := cell + Vector2i(x, y)
				if _grid.is_in_boundsv(next) and not _grid.is_point_solid(next):
					return next
	return Vector2i.MAX
