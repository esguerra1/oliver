class_name TopBar
extends Control
## Arriba a la derecha: ☰, chat y la nube del guardado. También la vista previa del último mensaje.

signal service_wanted(id: StringName)

const SIDE := Vector2(24, 22)
const PREVIEW: float = 5.0
## Marcas (✓) de nube recién guardada, en segundos.
const SAVED: float = 2.5

## Ancho del texto del objetivo (lo pone el HUD): la brújula va a su izquierda.
var goal_width: float = 0.0

var _author: String = ""
var _text: String = ""
var _channel: StringName = &"local"
var _left: float = 0.0
var _time: float = 0.0
var _saved_left: float = 0.0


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
	CloudSave.state_changed.connect(func() -> void:
		if CloudSave.state == CloudSave.State.IDLE:
			_saved_left = SAVED)


func _spot(id: StringName) -> Rect2:
	if id == &"guide_path":
		return Rect2(Vector2(size.x - 6 - goal_width - 21, 25), Vector2(16, 15))
	return Rect2(Vector2(size.x - (28 if id == &"menu" else 55), 4), SIDE)


## Qué botón hay bajo ese punto; &"" si ninguno.
func button_at(at: Vector2) -> StringName:
	for id: StringName in [&"menu", &"chat"]:
		if _spot(id).grow(3).has_point(at):
			return id
	if goal_width > 0.0 and _spot(&"guide_path").grow(8 if TouchControls.active else 2).has_point(at):
		return &"guide_path"
	return &""


func _unhandled_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT or TouchControls.active:
		return
	var id := button_at(press.position)
	if id != &"":
		get_viewport().set_input_as_handled()
		service_wanted.emit(id)


func _process(delta: float) -> void:
	_time += delta
	_left = maxf(0.0, _left - delta)
	_saved_left = maxf(0.0, _saved_left - delta)
	queue_redraw()


func _draw() -> void:
	for id: StringName in [&"menu", &"chat"]:
		var area := _spot(id)
		draw_rect(area, UiKit.INK)
		draw_rect(area.grow(-1), Color("#c79a4b") if id == &"menu" else Color("#6b5aa0"))
		draw_rect(area.grow(-2), Color("#2b2546"))
		if id == &"menu":
			for i in 3:
				draw_rect(Rect2(area.position + Vector2(7, 6 + i * 4), Vector2(10, 2)), UiKit.GOLD)
		else:
			draw_texture(EmoteWheel.icon(&"chat"), (area.get_center() - Vector2(8, 8)).floor())
		var waiting: int = Social.unread() if id == &"chat" else MenuWindow.pending(&"social") + MenuWindow.pending(&"contracts") + MenuWindow.pending(&"daily") + mini(1, MenuWindow.pending(&"talents"))
		if waiting > 0:
			var dot := area.position + Vector2(1, 3)
			draw_circle(dot, 4.5 + sin(_time * 5.0) * 0.5, UiKit.INK)
			draw_circle(dot, 3.5, Color("#ff3a52"))
			draw_string(UiKit.FONT, dot + Vector2(-1.5, 3), str(mini(waiting, 9)), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
	if goal_width > 0.0:
		var spot := _spot(&"guide_path")
		draw_rect(spot, UiKit.INK)
		draw_rect(spot.grow(-1), Color("#8a6a2e"))
		draw_rect(spot.grow(-2), Color("#2b2546"))
		var nose := spot.get_center().floor() + Vector2(0.5, sin(_time * 3.0) * 0.8)
		draw_colored_polygon([nose + Vector2(0, -4.5), nose + Vector2(4, 4), nose + Vector2(0, 2), nose + Vector2(-4, 4)], PathGuide.COLOR)
	_draw_cloud()
	if _left > 0.0:
		var color: Color = ChatWindow.COLORS.get(_channel, ChatWindow.COLORS[&"whisper"])
		var words := "%s: %s" % [_author, _text]
		if words.length() > 38:
			words = words.left(37) + "…"
		var from := Vector2(size.x - 6 - UiKit.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x, 88 if TouchControls.active else 60)
		var alpha := minf(1.0, _left) * 0.95
		draw_string_outline(UiKit.FONT, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color(UiKit.INK, alpha))
		draw_string(UiKit.FONT, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(color, alpha))


## Solo aparece cuando pasa algo: subiendo (gira), guardado (✓) o sin conexión (!).
func _draw_cloud() -> void:
	var state: int = CloudSave.state
	if state == CloudSave.State.GUEST or (state == CloudSave.State.IDLE and _saved_left <= 0.0):
		return
	var at := Vector2(size.x - 70, 8)
	for part: Rect2 in [Rect2(3, 0, 5, 3), Rect2(1, 2, 10, 3), Rect2(0, 4, 12, 4)]:
		draw_rect(Rect2(part.position + at, part.size).grow(1), UiKit.INK)
	for part: Rect2 in [Rect2(3, 0, 5, 3), Rect2(1, 2, 10, 3), Rect2(0, 4, 12, 4)]:
		draw_rect(Rect2(part.position + at, part.size), Color("#d9e4ff"))
	var mark := at + Vector2(6, 12)
	match state:
		CloudSave.State.SYNCING:
			for i in 3:
				var way := Vector2.from_angle(_time * 7.0 + i * TAU / 3.0) * 3.0
				draw_rect(Rect2((mark + way).round(), Vector2(2, 2)), Color("#8ff5e4"))
		CloudSave.State.IDLE:
			draw_polyline([mark + Vector2(-3, 0), mark + Vector2(-1, 2), mark + Vector2(4, -3)], Color("#6fdc7a"), 2.0)
		CloudSave.State.OFFLINE:
			draw_rect(Rect2(mark + Vector2(-1, -4), Vector2(2, 4)), Color("#ffb35c"))
			draw_rect(Rect2(mark + Vector2(-1, 1), Vector2(2, 2)), Color("#ffb35c"))
