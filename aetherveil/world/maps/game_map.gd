class_name GameMap
extends Node2D
## Terreno de un mapa: suelo, agua, muros y motas de luz. Los objetos van aparte (Entities/Props) para ordenarse con
## los personajes. Un mapa nuevo es otra escena con este script y su propio `bounds`.

const FADED: float = 0.38

@export var bounds: Rect2
## Puntos de interés por nombre (campamento, monolitos, santuario): los usarán misiones, jefe y puntos de aparición.
@export var map_id: StringName = &"grove"
@export var music: StringName = &"grove"
@export var peaceful: bool = false
@export var landmarks: Dictionary[StringName, Vector2] = {}

var _tall: Array[Node2D] = []
var _soft: Array[WorldProp] = []
var _ground: Image
var _brush_left: float = 0.0
var _gust: float = 0.0
var _sun_left: float = 0.0


func _ready() -> void:
	# Los objetos entran al árbol después que el mapa.
	_collect_tall.call_deferred()
	add_to_group(&"game_map")
	WorldProp.breaking = not peaceful
	Sfx.music(music)


func limit_camera(camera: Camera2D) -> void:
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)


func title() -> String:
	return "La Raíz Flotante" if map_id == &"hub" else "Arboleda Susurrante"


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


func _process(delta: float) -> void:
	_brush_left -= delta
	if _brush_left <= 0.0:
		_brush_left = 0.06
		_brush()
	_gust += delta * (1.1 + absf(WeatherManager.wind) * 5.0)
	WorldProp.SWAY.set_shader_parameter(&"wind", WeatherManager.wind)
	WorldProp.SWAY.set_shader_parameter(&"clock", _gust)
	# El sol se mueve despacio: basta repintar las sombras de vez en cuando.
	_sun_left -= delta
	if _sun_left <= 0.0:
		_sun_left = 5.0
		get_tree().call_group(WorldProp.SHADED_GROUP, &"queue_redraw")
	var focus := _local_player_position()
	for prop: Node2D in _tall:
		if not is_instance_valid(prop):
			continue
		var offset := focus - prop.global_position
		var hides := absf(offset.x) < 30.0 and offset.y < 0.0 and offset.y > -95.0
		var target := FADED if hides else 1.0
		if prop.modulate.a != target:
			prop.modulate.a = move_toward(prop.modulate.a, target, delta * 4.0)


func _collect_tall() -> void:
	_tall.assign(get_tree().get_nodes_in_group(WorldProp.TALL_GROUP).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion()))
	for node in get_tree().get_nodes_in_group(WorldProp.REACTIVE_GROUP):
		var prop := node as WorldProp
		if not prop.is_queued_for_deletion() and prop.kind not in WorldProp.BREAKABLE:
			_soft.append(prop)


## Quien pasa por un arbusto lo aparta.
func _brush() -> void:
	for group: StringName in [&"players", &"enemies"]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as CharacterBody2D
			if body == null or body.velocity.length_squared() < 900.0:
				continue
			for prop in _soft:
				var gap := prop.global_position - body.global_position
				if absf(gap.x) < 14.0 and absf(gap.y) < 9.0:
					prop.nudge(signf(body.velocity.x if absf(body.velocity.x) > 8.0 else gap.x) * 1.1)


func _local_player_position() -> Vector2:
	for node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerController
		if player.is_local():
			return player.global_position
	return Vector2.INF
