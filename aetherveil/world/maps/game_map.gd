class_name GameMap
extends Node2D
## Terreno de un mapa: suelo, agua, muros y motas de luz. Los objetos van aparte (Entities/Props) para ordenarse con
## los personajes. Un mapa nuevo es otra escena con este script y su propio `bounds`.

const FADED: float = 0.38

@export var bounds: Rect2
## Puntos de interés por nombre (campamento, monolitos, santuario): los usarán misiones, jefe y puntos de aparición.
@export var landmarks: Dictionary[StringName, Vector2] = {}

var _tall: Array[Node2D] = []


func _ready() -> void:
	# Los objetos entran al árbol después que el mapa.
	_collect_tall.call_deferred()


func limit_camera(camera: Camera2D) -> void:
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)


func _process(delta: float) -> void:
	WorldProp.SWAY.set_shader_parameter(&"wind", WeatherManager.wind)
	var focus := _local_player_position()
	for prop: Node2D in _tall:
		var offset := focus - prop.global_position
		var hides := absf(offset.x) < 30.0 and offset.y < 0.0 and offset.y > -95.0
		var target := FADED if hides else 1.0
		if prop.modulate.a != target:
			prop.modulate.a = move_toward(prop.modulate.a, target, delta * 4.0)


func _collect_tall() -> void:
	_tall.assign(get_tree().get_nodes_in_group(WorldProp.TALL_GROUP))


func _local_player_position() -> Vector2:
	for node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerController
		if player.is_local():
			return player.global_position
	return Vector2.INF
