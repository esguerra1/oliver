class_name MenuWorld
extends Node2D
## Fondo vivo del menú: la plaza de verdad, con su clima, su hora del día y su gente, vista por una cámara que pasea.
## Es solo decorado: no hay jugadores ni red. Al empezar la partida se suelta entero.

## Por dónde pasa la cámara y cada cuánto cambia el tiempo.
const WALK: Array[Vector2] = [Vector2(-60, 10), Vector2(-200, -30), Vector2(-60, -190), Vector2(130, -60), Vector2(210, 90), Vector2(0, 190)]
const SPEED: float = 9.0
static var MOODS: Array[int] = [WeatherManager.WeatherType.CLEAR, WeatherManager.WeatherType.DRIZZLE, WeatherManager.WeatherType.RAIN, WeatherManager.WeatherType.SNOW, WeatherManager.WeatherType.SPORE_FOG]
const WEATHER_EVERY := Vector2(35.0, 60.0)

var _camera: Camera2D
var _goal: int = 1
var _weather_left: float = 24.0


func _ready() -> void:
	var map := (load("res://world/maps/hub.tscn") as PackedScene).instantiate()
	add_child(map)
	_layer("fx_layer", 0)
	var entities := Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)
	entities.add_child((load("res://world/maps/hub_props.tscn") as PackedScene).instantiate())
	for plate in entities.find_children("*", "NpcPlate", true, false):
		plate.hide()
	var critters := Critters.new()
	add_child(critters)
	var breeze := Breeze.new()
	add_child(breeze)
	_layer("fx_over", 5).add_child(DebrisField.new())
	add_child((load("res://weather/weather_controller.tscn") as PackedScene).instantiate())
	_camera = Camera2D.new()
	_camera.position = WALK[0]
	add_child(_camera)
	_camera.make_current()
	critters.setup(&"hub")
	breeze.setup(&"hub")
	WeatherManager.indoors = false


func _layer(group: StringName, z: int) -> Node2D:
	var node := Node2D.new()
	node.add_to_group(group)
	node.z_index = z
	add_child(node)
	return node


func _process(delta: float) -> void:
	_camera.position = _camera.position.move_toward(WALK[_goal], SPEED * delta)
	if _camera.position.distance_to(WALK[_goal]) < 1.0:
		_goal = (_goal + 1) % WALK.size()
	_weather_left -= delta
	if _weather_left <= 0.0 and multiplayer.is_server():
		_weather_left = randf_range(WEATHER_EVERY.x, WEATHER_EVERY.y)
		WeatherManager.change_weather(MOODS.pick_random())
