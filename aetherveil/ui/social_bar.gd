class_name SocialBar
extends Control
## Botones de amigos y chat, con su punto rojo y la vista previa del último mensaje.
## En táctil los botones los pone TouchControls; aquí quedan los puntos y la vista previa.

signal service_wanted(id: StringName)

const PREVIEW: float = 5.0

var _author: String = ""
var _text: String = ""
var _channel: StringName = &"local"
var _left: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Social.chatted.connect(func(channel: StringName, author: String, text: String, peer: int) -> void:
		# Lo propio ya se ve en el bocadillo.
		if peer == multiplayer.get_unique_id() or (peer == 0 and author == SaveManager.profile.player_name):
			return
		_channel = channel
		_author = author
		_text = text
		_left = PREVIEW)
	for i in 2:
		var zone := Control.new()
		zone.position = _spot(i, false) - Vector2(9, 9)
		zone.size = Vector2(18, 18)
		zone.tooltip_text = ["Amigos (O)", "Chat (Intro)"][i]
		zone.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and not TouchControls.active:
				zone.accept_event()
				service_wanted.emit([&"social", &"chat"][i]))
		add_child(zone)


func _spot(i: int, touch: bool) -> Vector2:
	return (TouchControls.BUTTONS[[&"social", &"chat"][i]][0] as Vector2) if touch else Vector2(192 + i * 20, 34)


func _process(delta: float) -> void:
	_time += delta
	_left = maxf(0.0, _left - delta)
	for zone: Control in get_children():
		zone.visible = not TouchControls.active
	queue_redraw()


func _draw() -> void:
	var touch := TouchControls.active
	for i in 2:
		var at := _spot(i, touch)
		if not touch:
			draw_rect(Rect2(at - Vector2(9, 9), Vector2(18, 18)), UiKit.INK)
			draw_rect(Rect2(at - Vector2(8, 8), Vector2(16, 16)), Color("#4a3f70"))
			draw_rect(Rect2(at - Vector2(7, 7), Vector2(14, 14)), Color("#2b2546"))
			draw_texture(EmoteWheel.icon([&"friends", &"chat"][i]), at - Vector2(8, 8))
		var waiting: int = Social.book("requests").size() if i == 0 else Social.unread()
		if waiting > 0:
			var dot := at + (Vector2(9, -9) if touch else Vector2(7, -7))
			draw_circle(dot, 4.5 + sin(_time * 5.0) * 0.5, UiKit.INK)
			draw_circle(dot, 3.5, Color("#ff3a52"))
			draw_string(UiKit.FONT, dot + Vector2(-1.5, 3), str(mini(waiting, 9)), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
	if _left > 0.0:
		var from := _spot(1, touch) + Vector2(16 if touch else 13, 3)
		var color: Color = ChatWindow.COLORS.get(_channel, ChatWindow.COLORS[&"whisper"])
		var words := "%s: %s" % [_author, _text]
		if words.length() > 38:
			words = words.left(37) + "…"
		var alpha := minf(1.0, _left) * 0.95
		draw_string_outline(UiKit.FONT, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color(UiKit.INK, alpha))
		draw_string(UiKit.FONT, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(color, alpha))
