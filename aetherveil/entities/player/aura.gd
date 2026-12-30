class_name Aura
extends Node2D
## Aura de Nexo a los pies del personaje. Se dibuja a mano, sin partículas: cuesta lo mismo en cualquier teléfono.

var info: Dictionary
var _time: float = randf() * 9.0


func _ready() -> void:
	show_behind_parent = true


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var color: Color = info.color
	match info.style:
		&"orbit":
			for i in 5:
				var a := _time * 1.7 + i * TAU / 5.0
				var at := Vector2(cos(a) * 17.0, sin(a) * 7.0 - 9.0 - 5.0 * sin(_time * 2.0 + i)).round()
				draw_rect(Rect2(at - Vector2(2, 1), Vector2(4, 2)), Color(color, 0.95))
				draw_rect(Rect2(at - Vector2(1, 2), Vector2(2, 1)), Color(color.lightened(0.5), 0.9))
		&"rise":
			_ellipse(15.0, Color(color, 0.28 + 0.1 * sin(_time * 5.0)), 2.0)
			for i in 9:
				var life := fposmod(_time * 0.7 + i * 0.377, 1.0)
				var at := Vector2(sin(i * 2.399) * 15.0 + sin(_time * 3.0 + i) * 2.0, cos(i * 2.399) * 5.0 - life * 34.0).round()
				draw_rect(Rect2(at, Vector2.ONE * (2.0 if life < 0.5 else 1.0)), Color(color.lightened(0.4 * (1.0 - life)), 1.0 - life))
		&"ring":
			_ellipse(19.0, Color(color, 0.8), 1.0)
			_ellipse(14.0, Color(color, 0.4), 1.0)
			for i in 8:
				var a := _time * 0.8 + i * TAU / 8.0
				var at := Vector2(cos(a) * 16.5, sin(a) * 7.4).round()
				draw_rect(Rect2(at - Vector2.ONE, Vector2(2, 3 if i % 2 == 0 else 2)), color.lightened(0.45))
		&"void":
			_ellipse(17.0 + sin(_time * 2.0), Color("#2a0f4a", 0.55), 8.0)
			for i in 14:
				var life := fposmod(_time * 0.55 + i / 14.0, 1.0)
				var a := i * 2.399 + life * 3.2
				var at := (Vector2(cos(a), sin(a) * 0.45) * 26.0 * (1.0 - life)).round()
				draw_rect(Rect2(at, Vector2.ONE * (1.0 + roundf(life))), Color(color, life))


func _ellipse(radius: float, color: Color, width: float) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, color, width)
	draw_set_transform(Vector2.ZERO)
