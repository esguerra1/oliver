extends Node2D
## Nombre y nivel sobre el personaje; los aliados muestran además su vida.

const FONT: FontFile = preload("res://assets/fonts/tiny5.ttf")

@onready var player: PlayerController = get_parent()


func _process(_delta: float) -> void:
	position.y = -56.0 - player.visual.lift
	queue_redraw()


func _draw() -> void:
	if player.display_name != "":
		var text := "%s  %d" % [player.display_name, player.level]
		var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var at := Vector2(-roundf(width * 0.5), 0.0)
		draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color("#17101f"))
		draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#fff2c8") if player.is_local() else Color("#bfe6ff"))
	if player.life_state == PlayerController.LifeState.DOWNED:
		var ratio := player.revive_progress if player.revive_progress > 0.0 else player.bleedout_left / player.bleedout_time
		_bar(ratio, Color("#7bf08c") if player.revive_progress > 0.0 else Color("#ff5a6e"))
	elif not player.is_local():
		_bar(player.health / player.max_health(), Color("#6fdc7a"))


func _bar(ratio: float, color: Color) -> void:
	draw_rect(Rect2(-13, 3, 26, 4), Color("#17101f"))
	draw_rect(Rect2(-12, 4, roundf(24.0 * clampf(ratio, 0.0, 1.0)), 2), color)
