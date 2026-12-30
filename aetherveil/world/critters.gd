class_name Critters
extends Node2D
## Vida de fondo: mariposas, brasas errantes, lagartijas, peces o luciérnagas que rondan cerca de la cámara y huyen al
## acercarse. Solo adorno, propio de cada pantalla; un nodo dibuja todas.

## kind -> cuántas, colores, si vuela, velocidad.
const KINDS: Dictionary[StringName, Dictionary] = {
	&"grove": { "count": 12, "colors": ["#f29bc8", "#8ff5e4", "#fff2a8"], "flies": true, "speed": 16.0 },
	&"hub": { "count": 12, "colors": ["#fff2a8", "#8ff5e4"], "flies": true, "speed": 14.0 },
	&"island": { "count": 14, "colors": ["#ffffff", "#ffd98a", "#f29bc8"], "flies": true, "speed": 16.0 },
	&"cinder": { "count": 8, "colors": ["#ff9a3d", "#ffd45e"], "flies": true, "speed": 24.0 },
	&"dunes": { "count": 7, "colors": ["#7a4a32", "#8f5f3a"], "flies": false, "speed": 14.0 },
	&"quartz": { "count": 10, "colors": ["#ece0ff", "#9ff0f4", "#ffe07a"], "flies": true, "speed": 22.0 },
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


func setup(map_id: StringName) -> void:
	_all.clear()
	_info = KINDS.get(map_id, {})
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


func _draw() -> void:
	for one in _all:
		var at := one.at.floor()
		if _info.flies:
			at.y -= 14.0 + roundf(sin(_time * 2.4 + one.phase) * 5.0)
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
