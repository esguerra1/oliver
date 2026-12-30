class_name EmoteBubble
extends Node2D
## Gesto sobre la cabeza: aparece con un muelle, flota y se va.

var _time: float = 0.0


static func show_on(player: Node2D, id: StringName) -> void:
	for child in player.get_children():
		if child is EmoteBubble:
			child.queue_free()
	var bubble := EmoteBubble.new()
	var icon := Sprite2D.new()
	icon.texture = load("res://assets/ui/emote_%s.png" % id)
	bubble.add_child(icon)
	bubble.z_index = 15
	player.add_child(bubble)


func _process(delta: float) -> void:
	_time += delta
	var pop := 1.0 + sin(minf(_time * 9.0, PI)) * 0.4 if _time < 0.35 else 1.0
	scale = Vector2.ONE * pop * clampf(_time * 12.0, 0.0, 1.0)
	position = Vector2(0, -72.0 + sin(_time * 4.0) * 2.0).round()
	modulate.a = clampf((2.6 - _time) * 4.0, 0.0, 1.0)
	if _time > 2.6:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2(0, 0), 12.0, Color("#17101f"))
	draw_circle(Vector2(0, 0), 11.0, Color("#fff8ea"))
	draw_colored_polygon(PackedVector2Array([Vector2(-4, 9), Vector2(4, 9), Vector2(0, 16)]), Color("#fff8ea"))
