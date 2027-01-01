class_name GameMap
extends Node2D
## Terreno de un mapa: suelo, agua, muros y motas de luz. Los objetos van aparte (Entities/Props) para ordenarse con
## los personajes. Un mapa nuevo es otra escena con este script y su propio `bounds`.

const FADED: float = 0.38

@export var bounds: Rect2
## Puntos de interés por nombre (campamento, monolitos, santuario): los usarán misiones, jefe y puntos de aparición.
@export var map_id: StringName = &"grove"
@export var music: StringName = &"explore_grove"
## Pisada: &"step" (piedra), &"step_grass" o &"step_sand".
@export var steps: StringName = &"step"
@export var peaceful: bool = false
## Suelo peligroso: &"lava" quema a quien la pisa; &"quicksand" frena y arrastra hacia el centro de `pits` (x, y, radio);
## &"water" frena un poco (y a los Gálidos los acelera); &"crystal" está pulido y resbala.
@export var hazard: StringName = &""
@export var hazard_mask: Texture2D
@export var pits: Array[Vector3] = []
@export var landmarks: Dictionary[StringName, Vector2] = {}

var _tall: Array[WorldProp] = []
var _blocks: Array[Block] = []
var _shown: Array[Block] = []
var _seen: Vector2 = Vector2.INF
var _sun_step: int = 0
var _soft: Array[WorldProp] = []
var _ground: Image
var _danger: Image
var _brush_left: float = 0.0
var _windy: Array[ShaderMaterial] = [WorldProp.SWAY]
var _shock_warn: float = 0.0
var _shock_live: float = 0.0
var _shock: float = 0.0


func _ready() -> void:
	# Los objetos entran al árbol después que el mapa.
	_collect.call_deferred()
	add_to_group(&"game_map")
	WorldProp.breaking = not peaceful
	for node in get_children():
		if node is GPUParticles2D:
			node.amount = maxi(6, int(node.amount * Settings.density))
	Sfx.music(music)
	var meadow := Meadow.of_map(scene_file_path)
	if meadow != null:
		add_child(meadow)
		_windy.append(meadow.material_shared)


func limit_camera(camera: Camera2D) -> void:
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)


func title() -> String:
	return Biomes.title(map_id)


## ¿Hierba o barro bajo los pies? Lo lee de la propia imagen del suelo (pasiva del Micélido).
static func is_living_ground(context: Node, at: Vector2) -> bool:
	var map := context.get_tree().get_first_node_in_group(&"game_map") as GameMap
	if map == null:
		return false
	if map._ground == null:
		map._ground = (map.get_node(^"Ground") as Sprite2D).texture.get_image()
		# Basta una muestra de cada 4 píxeles: 16 veces menos memoria.
		map._ground.resize(map._ground.get_width() / 4, map._ground.get_height() / 4, Image.INTERPOLATE_NEAREST)
	var pixel := Vector2i((at - (map.get_node(^"Ground") as Sprite2D).position) / 4.0)
	if not Rect2i(Vector2i.ZERO, map._ground.get_size()).has_point(pixel):
		return false
	var color := map._ground.get_pixelv(pixel)
	return (color.g > color.r * 1.12 and color.g >= color.b * 0.92) or color.r > color.b * 0.96


static func of(context: Node) -> GameMap:
	return context.get_tree().get_first_node_in_group(&"game_map") as GameMap


## Cómo suena pisar este mapa.
func step_sound(ground: StringName) -> StringName:
	return &"step_water" if ground == &"water" else steps


## Qué suelo peligroso hay en un punto; "" si ninguno. La máscara guarda una muestra cada 4 píxeles.
static func hazard_at(context: Node, at: Vector2) -> StringName:
	var map := GameMap.of(context)
	if map == null or map.hazard == &"":
		return &""
	if map._danger == null:
		map._danger = map.hazard_mask.get_image()
	var pixel := Vector2i((at - map.bounds.position) / 4.0)
	if not Rect2i(Vector2i.ZERO, map._danger.get_size()).has_point(pixel):
		return &""
	return map.hazard if map._danger.get_pixelv(pixel).a > 0.5 else &""


## Tirón de las arenas movedizas: más fuerte cuanto más cerca del centro.
static func undertow(context: Node, at: Vector2) -> Vector2:
	var map := GameMap.of(context)
	if map != null:
		for pit in map.pits:
			var gap := Vector2(pit.x, pit.y) - at
			var depth := 1.0 - (gap * Vector2(1.0, 1.45)).length() / pit.z
			if depth > 0.0:
				return gap.normalized() * minf(16.0 + 26.0 * depth, gap.length() * 6.0)
	# Remolinos del jefe (SandWhirl) y del mapa (DustDevil).
	var total := Vector2.ZERO
	for whirl in context.get_tree().get_nodes_in_group(SandWhirl.GROUP):
		total += whirl.call(&"pull", at) as Vector2
	return total.limit_length(90.0)


## Agua electrificada (Leviatán de Sal): `warn` segundos de aviso y `live` de descarga.
func electrify(warn: float, live: float) -> void:
	_shock_warn = warn
	_shock_live = live


## ¿Quema ahora mismo el agua?
func is_live() -> bool:
	return _shock_warn <= 0.0 and _shock_live > 0.0


func _tick_shock(delta: float) -> void:
	if _shock_warn > 0.0:
		_shock_warn -= delta
	elif _shock_live > 0.0:
		_shock_live -= delta
	elif _shock == 0.0:
		return
	_shock = 1.0 if is_live() else 0.4 if _shock_warn > 0.0 else 0.0
	var water := get_node_or_null(^"Water") as Sprite2D
	if water != null and water.material is ShaderMaterial:
		(water.material as ShaderMaterial).set_shader_parameter(&"shock", _shock)


func _process(delta: float) -> void:
	_tick_shock(delta)
	# El polvo y las brasas del aire acompañan a la cámara.
	var air := get_node_or_null(^"Air") as Node2D
	var camera := get_viewport().get_camera_2d()
	if air != null and camera != null:
		air.global_position = camera.get_screen_center_position().round()
	var heat := get_node_or_null(^"Heat") as Node2D
	if heat != null:
		heat.modulate.a = 0.30 + 0.12 * sin(Time.get_ticks_msec() * 0.0021)
	_brush_left -= delta
	if _brush_left <= 0.0:
		_brush_left = 0.06
		_brush()
	Wind.advance(delta, _windy)
	_cull(camera)
	# El sol se mueve despacio: se repintan las sombras a la vista, un bloque por cuadro.
	if not _shown.is_empty():
		_sun_step = (_sun_step + 1) % maxi(300, _shown.size())
		if _sun_step < _shown.size():
			for prop in _shown[_sun_step].props:
				if is_instance_valid(prop):
					prop.queue_redraw()
	var focus := _local_player_position()
	for prop in _tall:
		if not is_instance_valid(prop):
			continue
		var offset := focus - prop.position
		var hides := absf(offset.x) < 30.0 and offset.y < 0.0 and offset.y > -95.0
		var target := FADED if hides else 1.0
		if prop.modulate.a != target:
			prop.modulate.a = move_toward(prop.modulate.a, target, delta * 4.0)


# --- Solo cuenta lo que se ve -------------------------------------------------------------------------
# Un mapa tiene más de mil objetos y en pantalla caben unos cien. Se reparten en bloques y los que quedan fuera se
# ocultan: ni se ordenan por profundidad, ni animan su luz, ni se comprueban. No cambia nada de lo que se ve.

const BLOCK: float = 128.0
const MARGIN: float = 48.0

class Block:
	var area: Rect2
	var props: Array[WorldProp] = []
	var shown: bool = true


## Tras añadir o quitar objetos con el mapa ya puesto (los edificios de la isla).
func recollect() -> void:
	_shown.clear()
	_collect()


func _collect() -> void:
	# Un cambio de mapa pudo llegar mientras se esperaba.
	if not is_inside_tree():
		return
	var table: Dictionary[Vector2i, Block] = {}
	for prop: WorldProp in get_tree().get_nodes_in_group(WorldProp.GROUP):
		if prop.is_queued_for_deletion():
			continue
		var cell := Vector2i((prop.global_position / BLOCK).floor())
		if not table.has(cell):
			table[cell] = Block.new()
			table[cell].area = prop.extent()
		table[cell].area = table[cell].area.merge(prop.extent())
		table[cell].props.append(prop)
	_blocks.assign(table.values())
	_seen = Vector2.INF


func _cull(camera: Camera2D) -> void:
	if camera == null or _blocks.is_empty():
		return
	var center := camera.get_screen_center_position()
	if center.distance_squared_to(_seen) < 144.0:
		return
	_seen = center
	var view := Rect2(center - get_viewport_rect().size * 0.5, get_viewport_rect().size).grow(MARGIN)
	var changed := false
	for block in _blocks:
		var on := view.intersects(block.area)
		if on != block.shown:
			block.shown = on
			changed = true
			for prop in block.props:
				if is_instance_valid(prop):
					prop.reveal(on)
	if not changed and not _shown.is_empty():
		return
	_shown.clear()
	_tall.clear()
	_soft.clear()
	for block in _blocks:
		if not block.shown:
			continue
		_shown.append(block)
		for prop in block.props:
			if not is_instance_valid(prop):
				continue
			if prop.is_tall():
				_tall.append(prop)
			if prop.is_soft():
				_soft.append(prop)


## Copa de un árbol a la vista, de donde la racha puede soltar una hoja; Vector2.INF si no hay.
func leafy_top() -> Vector2:
	if _soft.is_empty():
		return Vector2.INF
	var prop := _soft[randi() % _soft.size()]
	return prop.position if is_instance_valid(prop) and prop.is_tall() else Vector2.INF


## Un golpe mece las plantas que alcanza.
func ruffle(attack: TelegraphedAttack) -> void:
	for prop in _soft:
		if is_instance_valid(prop):
			prop.react_to(attack)


## Quien pasa por un arbusto lo aparta.
func _brush() -> void:
	for group: StringName in [&"players", &"enemies"]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as CharacterBody2D
			if body == null or body.velocity.length_squared() < 900.0:
				continue
			for prop in _soft:
				if not is_instance_valid(prop):
					continue
				var gap := prop.position - body.global_position
				if absf(gap.x) < 14.0 and absf(gap.y) < 9.0:
					prop.nudge(signf(body.velocity.x if absf(body.velocity.x) > 8.0 else gap.x) * 1.1)


func _local_player_position() -> Vector2:
	for node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerController
		if player.is_local():
			return player.global_position
	return Vector2.INF
