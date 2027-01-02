extends Node2D
## Nombre y nivel sobre el personaje; los aliados muestran además su vida.

@onready var player: PlayerController = get_parent()


func _process(_delta: float) -> void:
	position.y = -56.0 - player.visual.lift
	queue_redraw()


func _draw() -> void:
	# Durante la presentación de un jefe no estorba.
	var me := PlayerController.local(self)
	if me != null and me.camera != null and me.camera.held:
		return
	if player.display_name != "":
		var text := "%s  %d" % [player.display_name, player.level]
		var width := CrispText.width(text)
		var at := Vector2(-roundf(width * 0.5), 0.0)
		CrispText.draw(self, at, text, Color("#fff2c8") if player.is_local() else Color("#bfe6ff"))
	var title := Titles.label(player.title)
	if title != "" and player.life_state == PlayerController.LifeState.ALIVE:
		title = "«%s»" % title
		CrispText.draw(self, Vector2(-roundf(CrispText.width(title) * 0.5), -10.0), title, Color(Titles.color(player.title), 0.85))
	if player.life_state == PlayerController.LifeState.DOWNED:
		var ratio := player.revive_progress if player.revive_progress > 0.0 else player.bleedout_left / player.bleedout_time
		_bar(ratio, Color("#7bf08c") if player.revive_progress > 0.0 else Color("#ff5a6e"))
	elif not player.is_local():
		_bar(player.health / player.max_health(), Color("#6fdc7a"))


func _bar(ratio: float, color: Color) -> void:
	draw_rect(Rect2(-13, 3, 26, 4), Color("#17101f"))
	draw_rect(Rect2(-12, 4, roundf(24.0 * clampf(ratio, 0.0, 1.0)), 2), color)
