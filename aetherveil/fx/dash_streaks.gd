class_name DashStreaks
extends Node2D
## La salida de una esquiva: unas rayas rectas que salen de donde estabas y se afinan a pasos. La última es de un píxel.

const LIFE: float = 0.22
## Cada raya: [a cuánto del centro, dónde empieza, largo, grosor]
const LINES: Array[Array] = [[-15.0, -4.0, 34.0, 2.0], [-7.0, 6.0, 52.0, 3.0], [1.0, -2.0, 44.0, 3.0], [8.0, 10.0, 30.0, 2.0]]

var color: Color
var _way: Vector2
var _age: float = 0.0


static func leave(who: Node2D, way: Vector2, tint: Color) -> void:
	var layer := Fx.over(who)
	if layer == null or way == Vector2.ZERO:
		return
	var streaks := DashStreaks.new()
	streaks.color = tint
	streaks._way = way.normalized()
	streaks.position = who.global_position - Vector2(0, 22)
	layer.add_child(streaks)


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var t := _age / LIFE
	var run := 26.0 * ease(t, 0.3)
	var thin := 1.0 if t < 0.35 else 0.5 if t < 0.7 else 0.0
	for line in LINES:
		var from: Vector2 = Vector2(0, line[0]) + _way * (float(line[1]) + run)
		var to: Vector2 = from + _way * float(line[2]) * (1.0 - t * 0.6)
		var wide := maxf(1.0, float(line[3]) * thin)
		draw_line(from, to, color, wide + (1.0 if thin == 1.0 else 0.0))
		if thin > 0.0:
			draw_line(from.lerp(to, 0.25), to, Color.WHITE, wide * 0.5)
