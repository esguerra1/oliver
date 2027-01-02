class_name ChimneySmoke
extends Node2D
## Humo de chimenea: sube, se ensancha y el viento se lo lleva.

const PUFFS: int = 8
const COLOR := Color(0.86, 0.84, 0.92, 0.38)

var _time: float = randf() * 10.0


static func create(at: Vector2) -> ChimneySmoke:
	var node := ChimneySmoke.new()
	node.position = at
	node.z_index = 2
	return node


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for i in PUFFS:
		var life := fposmod(_time * 0.16 + float(i) / PUFFS, 1.0)
		var at := Vector2(sin(life * 7.0 + i) * 3.0 + life * (14.0 + WeatherManager.wind * 40.0), -life * 52.0)
		var wide := roundf(3.0 + life * 8.0)
		var tone := Color(COLOR, COLOR.a * (1.0 - life) * minf(1.0, life * 8.0))
		# Dos rectángulos cruzados: redondo sin dejar de ser píxel.
		draw_rect(Rect2((at - Vector2(wide, wide - 2.0) * 0.5).round(), Vector2(wide, wide - 2.0)), tone)
		draw_rect(Rect2((at - Vector2(wide - 2.0, wide) * 0.5).round(), Vector2(wide - 2.0, wide)), tone)
