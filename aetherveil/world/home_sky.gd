class_name HomeSky
extends Node2D
## Lo que se ve por las ventanas de la casa: el cielo de la hora que es, con sus estrellas o su lluvia, y la luz que entra y cae en el suelo.

const EVERY: float = 0.12
const TOP := { "day": Color("#7fc0ee"), "dusk": Color("#e8875c"), "night": Color("#1c1a44") }
const LOW := { "day": Color("#d6f0f6"), "dusk": Color("#ffd28a"), "night": Color("#54479c") }

var _level: int = 1
## La luz del suelo va encima del cuarto; el cielo, detrás.
var _floor: bool = false
var _left: float = 0.0


static func create(level: int, on_floor: bool) -> HomeSky:
	var node := HomeSky.new()
	node._level = level
	node._floor = on_floor
	node.z_index = -2 if on_floor else -3
	return node


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 and is_visible_in_tree():
		_left = EVERY if not _floor else 1.0
		queue_redraw()


static func _mix(table: Dictionary) -> Color:
	var low := DayCycle.beams()
	return (table.day as Color).lerp(table.dusk, low).lerp(table.night, DayCycle.night())


func _draw() -> void:
	var top := -HomeLayout.ROOMS[_level - 1].y * 0.5
	for x: float in HomeLayout.WINDOWS[_level - 1]:
		if _floor:
			_draw_light(Vector2(x, top + 9.0))
		else:
			_draw_sky(Rect2(Vector2(x - HomeLayout.GLASS.x * 0.5, top - HomeLayout.WALL + 15.0), HomeLayout.GLASS))


func _draw_sky(pane: Rect2) -> void:
	var rain := WeatherManager.profile.rain > 0.0
	for i in 5:
		var color := _mix(TOP).lerp(_mix(LOW), i / 4.0)
		draw_rect(Rect2(pane.position + Vector2(0, pane.size.y * i / 5.0), Vector2(pane.size.x, ceilf(pane.size.y / 5.0))), color.darkened(0.35) if rain else color)
	var night := DayCycle.night()
	var time := Time.get_ticks_msec() / 1000.0
	var dice := RandomNumberGenerator.new()
	dice.seed = int(pane.position.x)
	if rain:
		for i in 9:
			var fall := fposmod(dice.randf() + time * (1.5 + dice.randf()), 1.0)
			draw_rect(Rect2((pane.position + Vector2(dice.randf() * (pane.size.x - 1.0), fall * (pane.size.y - 4.0))).round(), Vector2(1, 4)), Color(0.8, 0.9, 1.0, 0.6))
	elif night > 0.4:
		draw_circle(pane.position + Vector2(22, 8), 4.0, Color(0.96, 0.94, 1.0, night))
		for i in 9:
			var shine := 0.5 + 0.5 * sin(time * (1.0 + dice.randf() * 2.0) + i)
			draw_rect(Rect2((pane.position + Vector2(dice.randf() * 30.0, dice.randf() * 18.0)).round(), Vector2.ONE), Color(1, 1, 1, night * shine))
	else:
		for i in 2:
			var drift := fposmod(time * 1.2 + i * 24.0 + pane.position.x, pane.size.x + 20.0) - 10.0
			var puff := Rect2(pane.position + Vector2(drift, 6 + i * 8), Vector2(10, 3)).intersection(pane)
			draw_rect(puff, Color(1, 1, 1, 0.55))


## El hueco de la ventana, tumbado en el suelo y cortado por sus cuarterones.
func _draw_light(at: Vector2) -> void:
	if WeatherManager.profile.rain > 0.0:
		return
	var night := DayCycle.night()
	var tone := Color(1.0, 0.86, 0.56, 0.17).lerp(Color(0.66, 0.66, 1.0, 0.13), night)
	for row in 2:
		for side in 2:
			var y := at.y + row * 20.0
			var x := at.x - 15.0 + side * 16.0
			draw_colored_polygon([Vector2(x + row * 7, y), Vector2(x + 14 + row * 7, y), Vector2(x + 20.5 + row * 7, y + 18), Vector2(x + 6.5 + row * 7, y + 18)], tone)
