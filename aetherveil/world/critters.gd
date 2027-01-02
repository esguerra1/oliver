class_name Critters
extends Node2D
## Vida de fondo: mariposas, brasas errantes, lagartijas, peces o luciérnagas que rondan cerca de la cámara y huyen al
## acercarse. De noche las mariposas son luciérnagas, con su luz. Solo adorno, propio de cada pantalla; un nodo dibuja todas.

## mapa -> cuántas, color de su luz nocturna, colores, si vuela, velocidad.
const KINDS: Dictionary[StringName, Dictionary] = {
	&"grove": { "count": 12, "night": "#8ff5d8", "colors": ["#f29bc8", "#8ff5e4", "#fff2a8"], "flies": true, "speed": 16.0 },
	&"hub": { "count": 12, "night": "#a9c8ff", "colors": ["#fff2a8", "#8ff5e4"], "flies": true, "speed": 14.0 },
	&"island": { "count": 14, "night": "#d8f59a", "colors": ["#ffffff", "#ffd98a", "#f29bc8"], "flies": true, "speed": 16.0 },
	&"cinder": { "count": 8, "colors": ["#ff9a3d", "#ffd45e"], "flies": true, "speed": 24.0 },
	&"dunes": { "count": 7, "colors": ["#7a4a32", "#8f5f3a"], "flies": false, "speed": 14.0 },
	&"quartz": { "count": 10, "colors": ["#ece0ff", "#9ff0f4", "#ffe07a"], "flies": true, "speed": 22.0 },
	&"eclipse": { "count": 9, "night": "#ffcf8a", "colors": ["#3a2444", "#ffcf8a", "#c8603c"], "flies": true, "speed": 15.0 },
	&"mire": { "count": 15, "night": "#ff9cc4", "colors": ["#ff9cc4", "#8fb8b4", "#fff0f6"], "flies": true, "speed": 9.0 },
	&"peaks": { "count": 5, "colors": ["#2c3448", "#4a566e"], "flies": true, "speed": 30.0 },
	&"court": { "count": 14, "night": "#ffe7a8", "colors": ["#fffaf2", "#eab04a", "#f0604c"], "flies": true, "speed": 13.0 },
	&"sunken": { "count": 16, "colors": ["#ff9a92", "#ffd98a", "#bff6ff"], "flies": false, "speed": 20.0, "water": true },
}

class Critter:
	var at: Vector2
	var way: Vector2
	var phase: float
	var color: Color
	var fright: float = 0.0

var _all: Array[Critter] = []
var _info: Dictionary = {}
var _time: float = 0.0
## Las luces suman sobre lo pintado: van en su propio nodo.
var _lights: Node2D
## 0 mariposas, 1 luciérnagas.
var _dusk: float = 0.0


func setup(map_id: StringName) -> void:
	_all.clear()
	_dusk = 0.0
	_info = KINDS.get(map_id, {})
	if _lights == null:
		_lights = Node2D.new()
		_lights.material = Fx.GLOW_MATERIAL
		_lights.hide()
		_lights.draw.connect(_draw_lights)
		add_child(_lights)
	z_index = 4 if _info.get("flies", false) else 0
	for i in int(int(_info.get("count", 0)) * Settings.density):
		var one := Critter.new()
		one.at = Vector2(randf_range(-240, 240), randf_range(-140, 140)) + _middle()
		one.way = Vector2.from_angle(randf() * TAU)
		one.phase = randf() * TAU
		one.color = Color(_info.colors[i % _info.colors.size()])
		_all.append(one)
	queue_redraw()


func _middle() -> Vector2:
	var camera := get_viewport().get_camera_2d()
	return camera.get_screen_center_position() if camera != null else Vector2.ZERO


func _process(delta: float) -> void:
	if _all.is_empty():
		return
	_time += delta
	visible = not WeatherManager.indoors
	_dusk = smoothstep(0.35, 0.9, DayCycle.night()) if _info.has("night") else 0.0
	var middle := _middle()
	var bodies := get_tree().get_nodes_in_group(&"players")
	for one in _all:
		one.fright = maxf(0.0, one.fright - delta)
		for body: Node2D in bodies:
			var away := one.at - body.global_position
			if away.length_squared() < 900.0:
				one.way = away.normalized()
				one.fright = 0.8
		if randf() < delta * 0.8:
			one.way = one.way.rotated(randf_range(-1.1, 1.1))
		# Lagartijas y peces van a tirones; lo que vuela flota seguido.
		var pace := 1.0 if _info.flies or one.fright > 0.0 or sin(_time * 1.3 + one.phase) > 0.2 else 0.0
		one.at += one.way * float(_info.speed) * (4.0 if one.fright > 0.0 else 1.0) * pace * delta
		var gap := one.at - middle
		if absf(gap.x) > 270.0 or absf(gap.y) > 165.0:
			one.at = middle + Vector2(-signf(gap.x) * 255.0 if absf(gap.x) > 270.0 else gap.x, -signf(gap.y) * 150.0 if absf(gap.y) > 165.0 else gap.y)
	queue_redraw()
	_lights.visible = _dusk > 0.0
	if _lights.visible:
		_lights.queue_redraw()


## Se encienden y se apagan a su ritmo; con lluvia fuerte se esconden.
func _spark(one: Critter) -> float:
	return _dusk * maxf(0.0, sin(_time * 1.1 + one.phase * 3.0) * 0.75 + 0.35) * (1.0 - WeatherManager.rain * 0.7)


func _draw_lights() -> void:
	var color := Color(_info.night)
	for one in _all:
		var power := _spark(one)
		if power <= 0.02:
			continue
		var at := one.at.floor() - Vector2(0, 14.0 + roundf(sin(_time * 2.4 + one.phase) * 5.0))
		for reach: float in [24.0, 11.0]:
			_lights.draw_texture_rect(WorldProp.GLOW, Rect2(at - Vector2.ONE * reach, Vector2.ONE * reach * 2.0), false, Color(color, power * 0.5))
		# El reflejo en el suelo.
		_lights.draw_texture_rect(WorldProp.GLOW, Rect2(one.at.floor() - Vector2(20, 9), Vector2(40, 18)), false, Color(color, power * 0.3))


func _draw() -> void:
	for one in _all:
		var at := one.at.floor()
		if _info.flies:
			at.y -= 14.0 + roundf(sin(_time * 2.4 + one.phase) * 5.0)
			if _dusk > 0.5:
				var power := _spark(one)
				draw_rect(Rect2(at, Vector2(2, 1)), Color(Color(_info.night).lightened(0.6), 0.25 + 0.75 * power))
				continue
			var open := sin(_time * 16.0 + one.phase) > 0.0
			draw_rect(Rect2(at, Vector2(1, 2)), one.color.darkened(0.4))
			draw_rect(Rect2(at + Vector2(-2 if open else -1, -1), Vector2(2 if open else 1, 2)), one.color)
			draw_rect(Rect2(at + Vector2(1, -1), Vector2(2 if open else 1, 2)), one.color)
		else:
			if _info.get("water", false) and GameMap.hazard_at(self, one.at) != &"water":
				continue
			var side := signf(one.way.x) if one.way.x != 0.0 else 1.0
			var tail := roundf(sin(_time * 12.0 + one.phase))
			draw_rect(Rect2(at + Vector2(-2, 0), Vector2(4, 2)), Color(one.color, 0.85))
			draw_rect(Rect2(at + Vector2(-side * 3.0 - 0.5, tail), Vector2(2, 1)), Color(one.color.darkened(0.2), 0.8))
			draw_rect(Rect2(at + Vector2(side * 2.0, 0), Vector2(1, 1)), one.color.lightened(0.4))
