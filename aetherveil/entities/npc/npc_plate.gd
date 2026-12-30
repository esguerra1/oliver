class_name NpcPlate
extends Node2D
## Nombre, título e icono flotante de un habitante de la plaza. El icono bota y brilla si tiene algo para ti.

var title: String = ""
var role: String = ""
var icon: StringName = &""
var _time: float = randf() * 6.0


func _ready() -> void:
	z_index = 3


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if icon == &"":
		return
	var calls := icon == &"quest" and (Story.is_done(SaveManager.profile))
	var lift := absf(sin(_time * (4.0 if calls else 1.8))) * (6.0 if calls else 3.0)
	var at := Vector2(0, -78.0 - lift).round()
	draw_circle(at, 12.0, Color("#17101f"))
	draw_circle(at, 11.0, Color("#ffd98a") if calls else Color("#8d7bd8"))
	draw_circle(at, 9.5, Color("#2b2546"))
	draw_texture_rect(ItemDB.icon(icon, true), Rect2(at - Vector2(8, 8), Vector2(16, 16)), false)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 11), at + Vector2(4, 11), at + Vector2(0, 16)]), Color("#8d7bd8") if not calls else Color("#ffd98a"))
	for line: Array in [[title, 10.0, UiKit.GOLD], [role, 19.0, UiKit.DIM]]:
		var from := Vector2(-UiKit.FONT.get_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x * 0.5, line[1]).round()
		draw_string_outline(UiKit.FONT, from, line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, UiKit.INK)
		draw_string(UiKit.FONT, from, line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, line[2])
