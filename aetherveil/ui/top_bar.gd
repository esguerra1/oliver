class_name TopBar
extends Control
## Arriba a la derecha: menú, chat, mochila, la brújula de «Guiar objetivo» y la nube del guardado. También la vista previa del último mensaje.

signal service_wanted(id: StringName)

const SIDE := Vector2(24, 22)
## Aire entre botones, con el borde derecho y con el de arriba.
const GAP: float = 8.0
const EDGE := Vector2(6, 6)
const BUTTONS: Array[StringName] = [&"menu", &"chat", &"inventory"]
## El aviso breve: lo que dura, lo que tarda en irse y a qué altura del borde de abajo sale (sobre las pociones).
const HINT: float = 1.5
const HINT_FADE: float = 0.6
const HINT_UP: float = 44.0
const PREVIEW: float = 5.0
## Marcas (✓) de nube recién guardada, en segundos.
const SAVED: float = 2.5

var _author: String = ""
var _text: String = ""
var _channel: StringName = &"local"
var _left: float = 0.0
var _time: float = 0.0
var _saved_left: float = 0.0
var _hint: String = ""
var _hint_left: float = 0.0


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
		return Rect2(Vector2(size.x - 93, 35), Vector2(16, 15))
	return Rect2(Vector2(size.x - EDGE.x - SIDE.x - BUTTONS.find(id) * (SIDE.x + GAP), EDGE.y), SIDE)


func zones() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for id in BUTTONS:
		out.append(Rect2(_spot(id).position + position, SIDE))
	if _hint_left > 0.0:
		out.append(Rect2(position + Vector2(size.x * 0.5 - 60.0, size.y - HINT_UP - 14.0), Vector2(120, 20)))
	return out


## Aviso breve abajo en el centro, sobre los botones de las pociones.
func hint(text: String) -> void:
	_hint = text
	_hint_left = HINT


## Qué botón hay bajo ese punto; &"" si ninguno.
func button_at(at: Vector2) -> StringName:
	at -= position
	for id in BUTTONS:
		if _spot(id).grow(3).has_point(at):
			return id
	# La brújula y el propio minimapa hacen lo mismo.
	if _spot(&"guide_path").grow(8 if TouchControls.active else 2).has_point(at) or Rect2(Vector2(size.x - 6 - Minimap.EXTENT.x, Minimap.TOP), Minimap.EXTENT).has_point(at):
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
	_hint_left = maxf(0.0, _hint_left - delta)
	queue_redraw()


func _draw() -> void:
	var full := SaveManager.profile.bag_full()
	for id in BUTTONS:
		var area := _spot(id)
		var edge := Color("#c79a4b") if id == &"menu" else Color("#6b5aa0")
		if id == &"inventory" and full:
			edge = edge.lerp(Color("#ff3a52"), 0.55 + 0.45 * sin(_time * 4.0))
		draw_rect(area, UiKit.INK)
		draw_rect(area.grow(-1), edge)
		draw_rect(area.grow(-2), Color("#2b2546"))
		if id == &"menu":
			for i in 3:
				draw_rect(Rect2(area.position + Vector2(7, 6 + i * 4), Vector2(10, 2)), UiKit.GOLD)
		elif id == &"inventory":
			_draw_bag(area.get_center().floor())
			if full:
				var dot := area.position + Vector2(1, 3)
				draw_circle(dot, 4.5, UiKit.INK)
				draw_circle(dot, 3.5, Color("#ff3a52"))
				draw_rect(Rect2(dot + Vector2(-0.5, -2.5), Vector2(1, 3)), Color.WHITE)
				draw_rect(Rect2(dot + Vector2(-0.5, 1.5), Vector2(1, 1)), Color.WHITE)
			continue
		else:
			draw_texture(EmoteWheel.icon(&"chat"), (area.get_center() - Vector2(8, 8)).floor())
		var waiting: int = Social.unread() if id == &"chat" else MenuWindow.pending(&"social") + MenuWindow.pending(&"contracts") + MenuWindow.pending(&"daily") + mini(1, MenuWindow.pending(&"talents"))
		if waiting > 0:
			var dot := area.position + Vector2(1, 3)
			draw_circle(dot, 4.5 + sin(_time * 5.0) * 0.5, UiKit.INK)
			draw_circle(dot, 3.5, Color("#ff3a52"))
			CrispText.draw(self, dot + Vector2(-1.5, 3), str(mini(waiting, 9)), Color.WHITE)
	var spot := _spot(&"guide_path")
	draw_rect(spot, UiKit.INK)
	draw_rect(spot.grow(-1), Color("#8a6a2e"))
	draw_rect(spot.grow(-2), Color("#2b2546"))
	var nose := spot.get_center().floor() + Vector2(0.5, sin(_time * 3.0) * 0.8)
	draw_colored_polygon([nose + Vector2(0, -4.5), nose + Vector2(4, 4), nose + Vector2(0, 2), nose + Vector2(-4, 4)], PathGuide.COLOR)
	_draw_cloud()
	if _hint_left > 0.0:
		var shown := minf(1.0, _hint_left / HINT_FADE)
		var wide := CrispText.width(_hint)
		var from := Vector2(roundf((size.x - wide) * 0.5), size.y - HINT_UP)
		draw_rect(Rect2(from + Vector2(-6, -11), Vector2(wide + 12, 16)), Color(UiKit.INK, 0.6 * shown))
		draw_rect(Rect2(from + Vector2(-6, -11), Vector2(2, 16)), Color(Color("#ff3a52"), shown))
		CrispText.draw(self, from, _hint, Color(UiKit.TEXT, shown))
	if _left > 0.0:
		var color: Color = ChatWindow.COLORS.get(_channel, ChatWindow.COLORS[&"whisper"])
		var words := "%s: %s" % [_author, _text]
		words = CrispText.fit(words, size.x * 0.45)
		var from := Vector2(size.x - 6 - CrispText.width(words), 126)
		var alpha := minf(1.0, _left) * 0.95
		CrispText.draw(self, from, words, Color(color, alpha))


## Mochila.
func _draw_bag(at: Vector2) -> void:
	for part: Array in [[Rect2(-3, -8, 6, 3), "#c79a4b"], [Rect2(-6, -5, 12, 12), "#8a5a34"], [Rect2(-6, -5, 12, 5), "#b07a44"], [Rect2(-4, 2, 8, 4), "#6a4326"], [Rect2(-1, -1, 2, 3), "#ffe27a"]]:
		draw_rect(Rect2(part[0].position + at, part[0].size), Color(part[1]))
	draw_rect(Rect2(at + Vector2(-2, -7), Vector2(4, 2)), Color("#2b2546"))


## Solo aparece cuando pasa algo: subiendo (gira), guardado (✓) o sin conexión (!).
func _draw_cloud() -> void:
	var state: int = CloudSave.state
	if state == CloudSave.State.GUEST or (state == CloudSave.State.IDLE and _saved_left <= 0.0):
		return
	var at := Vector2(size.x - 91, 56)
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
