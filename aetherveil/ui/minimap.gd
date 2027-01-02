class_name Minimap
extends Control
## Minimapa pequeño de la esquina: el terreno alrededor del jugador, el escuadrón y a dónde toca ir. Sale de la misma rejilla que usan los caminos (NavGrid): no hay que dibujar nada por mapa.

const EXTENT := Vector2(66, 46)
const TOP: float = 34.0
## Se repinta unas pocas veces por segundo: nada en él se mueve deprisa.
const EVERY: float = 0.12
const LAND := Color("#4a6478")
const WALL := Color("#141a28")
const SHORE := Color("#7d9db0")
## Lo que interesa ver en la plaza y en la isla.
const SPOTS: Dictionary[StringName, Color] = {
	&"portal": Color("#7ff0ff"), &"forge": Color("#ff9a5e"), &"shop": Color("#ffc84a"), &"tavern": Color("#ffc84a"), &"bazaar": Color("#f4d6ff"),
	&"contracts": Color("#8df0a0"), &"travel": Color("#7fb4ff"), &"home_farm": Color("#8fdc6a"),
}

var ui: GameUi
var _terrain: ImageTexture
var _origin: Vector2i
var _wait: float = 0.0
var _goal: Vector2 = Vector2.INF


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = EXTENT
	size = EXTENT
	set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_KEEP_SIZE)
	place()


## Bajo los botones, dentro de la zona segura.
func place() -> void:
	offset_right = -6.0 - SafeArea.right
	offset_left = offset_right - EXTENT.x
	offset_top = TOP + SafeArea.top
	offset_bottom = offset_top + EXTENT.y


## El mapa cambió: se vuelve a sacar el dibujo cuando la rejilla esté lista.
func forget() -> void:
	_terrain = null


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	visible = not ui.busy() and not ui.cinema.playing and is_instance_valid(ui.player)
	if not visible:
		return
	if _terrain == null:
		_read(ui.arena.nav)
	_goal = PathGuide.goal(ui.player, ui.arena)
	queue_redraw()


func _read(nav: NavGrid) -> void:
	var land := nav.land()
	if land.is_empty():
		return
	var area := Rect2i(land.keys()[0], Vector2i.ONE)
	for cell in land:
		area = area.expand(cell)
	area = area.grow(2)
	var image := Image.create(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	image.fill(WALL)
	for cell in land:
		var edge := not land.has(cell + Vector2i.UP) or not land.has(cell + Vector2i.LEFT) or not land.has(cell + Vector2i.RIGHT) or not land.has(cell + Vector2i.DOWN)
		image.set_pixelv(cell - area.position, SHORE if edge else LAND)
	_origin = area.position
	_terrain = ImageTexture.create_from_image(image)


## Punto del mundo → punto del minimapa. Un píxel, una casilla.
func _to_map(at: Vector2) -> Vector2:
	return (EXTENT * 0.5 + (at - ui.player.global_position) / NavGrid.CELL).round()


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, EXTENT)
	draw_rect(area.grow(2), CrispText.EDGE)
	draw_rect(area.grow(1), Color("#c79a4b"))
	draw_rect(area, WALL)
	if _terrain == null or not is_instance_valid(ui.player):
		return
	# Solo el trozo que cae dentro del marco.
	var shift := _to_map(Vector2(_origin * NavGrid.CELL))
	var seen := Rect2(shift, _terrain.get_size()).intersection(area)
	if seen.has_area():
		draw_texture_rect_region(_terrain, seen, Rect2(seen.position - shift, seen.size))
	for node: Interactable in get_tree().get_nodes_in_group(Interactable.GROUP):
		if SPOTS.has(node.service) and node.enabled:
			_dot(node.global_position, SPOTS[node.service], 2)
	for node: Node2D in get_tree().get_nodes_in_group(&"memory_echo"):
		_dot(node.global_position, MemoryEcho.LIGHT, 3)
	for node: Node2D in get_tree().get_nodes_in_group(Remnant.GROUP_NAME):
		_dot(node.global_position, Remnant.COLOR, 4)
	if not Settings.light:
		for node: Node2D in get_tree().get_nodes_in_group(&"enemies"):
			if node is Boss:
				_dot(node.global_position, Color("#ff3a4e"), 4)
			elif node is Enemy:
				_dot(node.global_position, Color("#ff7a6e"), 1)
	for node: PlayerController in get_tree().get_nodes_in_group(&"players"):
		if node != ui.player:
			_dot(node.global_position, Color("#8df0a0") if node.life_state == PlayerController.LifeState.ALIVE else Color("#ff6b6b"), 2)
	if _goal != Vector2.INF:
		# Lejos, se queda en el borde: así siempre dice hacia dónde.
		var at := _to_map(_goal).clamp(Vector2(3, 3), EXTENT - Vector2(4, 4))
		draw_rect(Rect2(at - Vector2(2, 2), Vector2(5, 5)), CrispText.EDGE)
		draw_rect(Rect2(at - Vector2.ONE, Vector2(3, 3)), PathGuide.COLOR)
	var me := EXTENT * 0.5
	draw_rect(Rect2(me - Vector2(2, 2), Vector2(4, 4)), CrispText.EDGE)
	draw_rect(Rect2(me - Vector2.ONE, Vector2(2, 2)), Color.WHITE)


func _dot(at: Vector2, color: Color, side: int) -> void:
	var spot := _to_map(at)
	if Rect2(Vector2.ONE, EXTENT - Vector2(2, 2)).has_point(spot):
		draw_rect(Rect2(spot - Vector2.ONE * floorf(side * 0.5), Vector2.ONE * side), color)
