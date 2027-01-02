class_name Breeze
extends Node2D
## El viento, que se ve: ráfagas finas que cruzan la pantalla y lo que arrastra cada sitio (hojas, pétalos, pavesas, briznas,
## burbujas, esquirlas), con su sombra en el suelo. Solo adorno, propio de cada pantalla; un nodo lo dibuja todo.

const SHEET: Texture2D = preload("res://assets/weather/drift.png")
const CELL: float = 9.0
const FRAMES: int = 8
enum Kind { LEAF, PETAL, ASH, GRASS, BUBBLE, SHARD }

## Qué lleva el viento en cada mapa: cuántos, de qué color y cuánto caen.
const PLACES: Dictionary[StringName, Dictionary] = {
	&"grove": { "kinds": [Kind.LEAF, Kind.LEAF, Kind.PETAL], "count": 15, "colors": ["#6fbf7a", "#3f9a86", "#e07a8c", "#c9d86a"], "fall": 9.0 },
	&"hub": { "kinds": [Kind.PETAL, Kind.PETAL, Kind.LEAF], "count": 26, "colors": ["#9a7bf0", "#f2a4d4", "#c9a8ff", "#72c8c0"], "fall": 8.0 },
	&"island": { "kinds": [Kind.LEAF, Kind.PETAL, Kind.GRASS], "count": 15, "colors": ["#8fd07a", "#f2b8d8", "#ffe08a", "#5fae86"], "fall": 9.0 },
	&"cinder": { "kinds": [Kind.ASH], "count": 14, "colors": ["#ffb35c", "#ff7a3d", "#8a7480"], "fall": -5.0 },
	&"dunes": { "kinds": [Kind.GRASS, Kind.ASH], "count": 12, "colors": ["#e8c88a", "#b88a58", "#fff0c4"], "fall": 5.0 },
	&"sunken": { "kinds": [Kind.BUBBLE], "count": 12, "colors": ["#bff6ff", "#8fe0f0"], "fall": -9.0 },
	&"quartz": { "kinds": [Kind.SHARD], "count": 12, "colors": ["#c9a0ff", "#9ff0f4", "#ffe07a"], "fall": 7.0 },
	&"eclipse": { "kinds": [Kind.LEAF, Kind.PETAL, Kind.ASH], "count": 14, "colors": ["#c8503c", "#e89a4a", "#8a3a4e", "#ffd98a"], "fall": 8.0 },
	&"mire": { "kinds": [Kind.BUBBLE, Kind.PETAL], "count": 11, "colors": ["#8fb8b4", "#ff9cc4", "#55808a"], "fall": -5.0 },
	&"peaks": { "kinds": [Kind.SHARD, Kind.ASH], "count": 18, "colors": ["#ffffff", "#d6e4f2", "#aadcee"], "fall": 12.0 },
	&"court": { "kinds": [Kind.PETAL, Kind.SHARD], "count": 18, "colors": ["#fffaf2", "#eab04a", "#f0604c", "#ffb090"], "fall": 6.0 },
}
## Cuánto corre el aire con el viento a 1, y lo que se mueve aunque esté en calma.
const PACE: float = 120.0
const CALM: float = 20.0
const GUSTS: int = 5
const ROOM := Vector2(270, 165)

class Scrap:
	var at: Vector2
	## Altura sobre el suelo: la sombra va debajo.
	var high: float
	var phase: float
	var pace: float
	var kind: int
	var color: Color

class Gust:
	var at: Vector2
	var size: float
	var age: float
	var life: float
	var wave: float

var _info: Dictionary = {}
var _scraps: Array[Scrap] = []
var _gusts: Array[Gust] = []
var _next: float = 1.0
var _time: float = 0.0


func setup(map_id: StringName) -> void:
	_info = PLACES.get(map_id, {})
	z_index = 4
	_scraps.clear()
	_gusts.clear()
	var middle := _middle()
	for i in int(int(_info.get("count", 0)) * Settings.density):
		var one := Scrap.new()
		one.at = middle + Vector2(randf_range(-ROOM.x, ROOM.x), randf_range(-ROOM.y, ROOM.y))
		one.phase = randf() * TAU
		one.pace = randf_range(0.7, 1.35)
		one.high = randf_range(4.0, 46.0)
		one.kind = _info.kinds[i % _info.kinds.size()]
		one.color = Color(_info.colors[i % _info.colors.size()])
		_scraps.append(one)
	queue_redraw()


## Velocidad del aire en `x`, en píxeles por segundo: la misma racha que inclina los árboles.
static func flow(x: float) -> float:
	var air := Wind.at(x)
	return (-CALM if air < 0.0 else CALM) + PACE * air


func _middle() -> Vector2:
	var camera := get_viewport().get_camera_2d()
	return camera.get_screen_center_position() if camera != null else Vector2.ZERO


func _process(delta: float) -> void:
	visible = not WeatherManager.indoors
	if _info.is_empty() or not visible:
		return
	_time += delta
	var middle := _middle()
	for one in _scraps:
		one.at.x += flow(one.at.x) * one.pace * delta
		one.at.y += (sin(_time * 1.1 + one.phase) * 9.0 + float(_info.fall) * 0.5) * delta
		one.high -= float(_info.fall) * one.pace * delta * (0.6 + 0.6 * sin(_time * 1.7 + one.phase))
		# Al tocar el suelo vuelve a entrar por donde sopla, arriba.
		if one.high < 0.0 or one.high > 70.0:
			one.high = randf_range(30.0, 60.0) if float(_info.fall) > 0.0 else 2.0
			one.at = middle + Vector2(randf_range(-ROOM.x, ROOM.x), randf_range(-ROOM.y, ROOM.y))
			# Muchas hojas caen de un árbol, no de la nada.
			var top := GameMap.of(self).leafy_top() if one.kind <= Kind.PETAL and randf() < 0.6 else Vector2.INF
			if top != Vector2.INF:
				one.at = top + Vector2(randf_range(-22.0, 22.0), 2.0)
		var gap := one.at - middle
		if absf(gap.x) > ROOM.x:
			one.at.x = middle.x - signf(gap.x) * (ROOM.x - 2.0)
		if absf(gap.y) > ROOM.y:
			one.at.y = middle.y - signf(gap.y) * (ROOM.y - 2.0)
	_next -= delta * (1.0 + absf(WeatherManager.wind) * 4.0)
	if _next <= 0.0 and _gusts.size() < maxi(2, int(GUSTS * Settings.density)):
		_next = randf_range(0.9, 2.2)
		_blow(middle)
	for i in range(_gusts.size() - 1, -1, -1):
		_gusts[i].age += delta
		_gusts[i].at.x += flow(_gusts[i].at.x) * 2.4 * delta
		if _gusts[i].age >= _gusts[i].life:
			_gusts.remove_at(i)
	queue_redraw()


func _blow(middle: Vector2) -> void:
	var gust := Gust.new()
	gust.at = middle + Vector2(randf_range(-200, 160), randf_range(-120, 120))
	gust.size = randf_range(38.0, 84.0) * (1.0 + absf(WeatherManager.wind) * 0.6)
	gust.life = randf_range(0.7, 1.15)
	gust.wave = randf() * TAU
	_gusts.append(gust)


func _draw() -> void:
	for one in _scraps:
		var at := one.at.floor()
		var air_born := clampf(one.high / 46.0, 0.0, 1.0)
		if one.kind != Kind.ASH and one.kind != Kind.BUBBLE:
			draw_rect(Rect2(at - Vector2(1, 0), Vector2(3, 1)), Color(0.02, 0.04, 0.12, 0.26 - 0.16 * air_born))
		var frame := int(_time * 7.0 * one.pace + one.phase * 3.0) % FRAMES
		var bright := one.color
		if one.kind == Kind.ASH:
			bright.a = 0.6 + 0.4 * sin(_time * 5.0 + one.phase)
		elif one.kind == Kind.BUBBLE:
			bright.a = 0.55
		draw_texture_rect_region(SHEET, Rect2(at - Vector2(4, 4.0 + roundf(one.high)), Vector2(CELL, CELL)), Rect2(frame * CELL, one.kind * CELL, CELL, CELL), bright)
	var way := signf(WeatherManager.wind) if WeatherManager.wind != 0.0 else 1.0
	for gust in _gusts:
		_draw_gust(gust, way)


## Un trazo de un píxel que se estira, ondula y se afina por la cola.
func _draw_gust(gust: Gust, way: float) -> void:
	var t := gust.age / gust.life
	var long := gust.size * minf(1.0, t * 2.2)
	var alpha := 0.34 * minf(1.0, t * 5.0) * minf(1.0, (1.0 - t) * 2.5)
	var steps := 7
	for i in steps:
		var near := i / float(steps)
		var x := roundf(-long * (1.0 - near)) * way
		var y := roundf(sin(gust.wave + (gust.at.x + x) * 0.022) * 3.0)
		var wide := ceilf(long / steps)
		draw_rect(Rect2((gust.at + Vector2(x if way > 0.0 else x - wide, y)).floor(), Vector2(wide, 1)), Color(0.92, 1.0, 0.98, alpha * (0.25 + 0.75 * near)))
