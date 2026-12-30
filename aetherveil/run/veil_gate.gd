class_name VeilGate
extends Node2D
## Cortina de éter que cierra el Santuario. Con portal() dibuja un vórtice de salida.

var _portal: bool = false
var _time: float = 0.0


static func portal() -> VeilGate:
	var gate := VeilGate.new()
	gate._portal = true
	return gate


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if _portal:
		for arm in 5:
			for i in 16:
				var step := i / 16.0
				var angle := arm * TAU / 5.0 - _time * 2.4 + step * 3.0
				var at := Vector2(cos(angle) * 24.0, sin(angle) * 15.0) * step + Vector2(0, -18)
				draw_rect(Rect2(at.floor(), Vector2(3, 3)), Color("#8ff5e4").lerp(Color("#7f6be0"), step))
		draw_arc(Vector2(0, -18), 24.0, 0, TAU, 30, Color("#d9ccff"), 2.0)
		return
	for x in range(-62, 63, 4):
		var tall := 44.0 + 9.0 * sin(x * 0.12 + _time * 2.2) + 5.0 * sin(x * 0.31 - _time * 3.4)
		for part in 5:
			var from := tall * part / 5.0
			var shade := Color("#5a48b8").lerp(Color("#8ff5e4"), part / 5.0)
			draw_rect(Rect2(x, -from - tall / 5.0, 3, tall / 5.0), Color(shade, 0.62 - part * 0.1))
	for i in 5:
		var at := Vector2(-48 + i * 24, -26 + sin(_time * 2.0 + i) * 4.0)
		draw_rect(Rect2(at.floor() - Vector2(3, 3), Vector2(6, 6)), Color("#d9ccff"), false, 1.0)
		draw_rect(Rect2(at.floor() - Vector2(1, 1), Vector2(2, 2)), Color.WHITE)
