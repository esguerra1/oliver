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
		&"rank":
			# Discreta: un anillo fino a los pies y tres destellos que lo recorren.
			_ellipse(17.0, Color(color, 0.35 + 0.1 * sin(_time * 2.0)), 1.0)
			for i in 3:
				var a := _time * 1.1 + i * TAU / 3.0
				var at := Vector2(cos(a) * 17.0, sin(a) * 7.6).round()
				var long := 2.0 + absf(sin(_time * 3.0 + i)) * 2.0
				draw_rect(Rect2(at - Vector2(0, long), Vector2(1, long * 2.0 + 1.0)), color)
				draw_rect(Rect2(at - Vector2(long * 0.5, 0), Vector2(long + 1.0, 1)), color.lightened(0.5))
		&"void":
			_ellipse(17.0 + sin(_time * 2.0), Color("#2a0f4a", 0.55), 8.0)
			for i in 14:
				var life := fposmod(_time * 0.55 + i / 14.0, 1.0)
				var a := i * 2.399 + life * 3.2
				var at := (Vector2(cos(a), sin(a) * 0.45) * 26.0 * (1.0 - life)).round()
				draw_rect(Rect2(at, Vector2.ONE * (1.0 + roundf(life))), Color(color, life))
		&"petals":
			for i in 11:
				var life := fposmod(_time * 0.32 + i * 0.618, 1.0)
				var a := i * 2.399 + _time * 0.9
				var at := Vector2(cos(a) * (12.0 + 8.0 * life), sin(a) * 5.0 - 40.0 * (1.0 - life)).round()
				var fade := minf(1.0, minf(life, 1.0 - life) * 6.0)
				var wide := 3.0 if fposmod(_time * 2.0 + i, 2.0) < 1.0 else 2.0
				draw_rect(Rect2(at, Vector2(wide, 2)), Color(color.darkened(0.12) if i % 3 == 0 else color, fade))
				draw_rect(Rect2(at, Vector2(1, 1)), Color(1, 1, 1, fade * 0.8))
		&"tide":
			for ring in 2:
				var high := -4.0 - ring * 13.0
				for i in 18:
					var a := _time * (2.0 - ring * 0.7) + i * 0.16 + ring * PI
					var at := (Vector2(cos(a) * 19.0, sin(a) * 7.0 + high + sin(a * 2.0 + _time) * 2.0)).round()
					var fade := float(i) / 17.0
					draw_rect(Rect2(at, Vector2(2, 1.0 + roundf(fade * 2.0))), Color(color.lerp(Color.WHITE, fade * fade * 0.7), 0.25 + 0.75 * fade))
		&"eclipse":
			# El sol que Ekkarion no dejó caer, detrás de la cabeza.
			var at := Vector2(0, -48)
			draw_circle(at, 13.0, Color(color, 0.16 + 0.04 * sin(_time * 2.0)))
			for i in 12:
				var a := i * TAU / 12.0 + _time * 0.25
				var long := 16.0 + (4.0 if i % 3 == 0 else 1.0) + sin(_time * 3.0 + i * 1.7) * 1.5
				draw_line((at + Vector2.from_angle(a) * 12.0).round(), (at + Vector2.from_angle(a) * long).round(), Color(color.lightened(0.3), 0.9), 1.0)
			draw_arc(at, 11.0, 0.0, TAU, 28, color, 2.0)
			draw_arc(at, 9.0, 0.0, TAU, 28, Color("#2a1020", 0.75), 2.0)
		&"threads":
			for i in 6:
				var a := _time * 0.7 + i * TAU / 6.0
				var from := Vector2(cos(a) * 20.0, sin(a) * 7.0 - 3.0)
				var before := from
				for step in range(1, 7):
					var t := step / 6.0
					var now := from.lerp(Vector2(cos(a + 1.2) * 11.0, -46.0), t) + Vector2(sin(_time * 2.2 + i + t * 5.0) * 4.0, 0)
					draw_line(before.round(), now.round(), Color(color if i % 2 == 0 else Color("#ffd98a"), 0.85 * (1.0 - t * 0.6)), 1.0)
					before = now
				draw_line((from + Vector2(0, -3)).round(), (from + Vector2(0, 3)).round(), Color("#fff6e0"), 1.0)
				draw_rect(Rect2(from.round() + Vector2(0, -4), Vector2.ONE), color)


func _ellipse(radius: float, color: Color, width: float) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, color, width)
	draw_set_transform(Vector2.ZERO)
