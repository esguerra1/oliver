class_name SocialToasts
extends Control
## Avisos de amigos arriba en el centro: invitaciones (✓ Unirse / ✕), solicitudes, susurros. No paran el juego:
## solo se quedan con los toques que caen en sus botones, también en mitad de un combate.

signal service_wanted(id: StringName)

const WIDE: float = 226.0
const TALL: float = 22.0
const EDGE: Dictionary[StringName, Color] = { &"invite": Color("#ffd98a"), &"request": Color("#8df0a0"), &"whisper": Color("#b9a4ff"), &"friend": Color("#8df0a0"), &"info": Color("#c79a4b") }

static var _one: SocialToasts

## { kind, tag, text, extra, left, total, slide }
var _cards: Array[Dictionary] = []


func _ready() -> void:
	_one = self
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 60
	Social.alerted.connect(show_card)


func show_card(kind: StringName, tag: String, text: String, extra: String) -> void:
	# Quien ya está leyendo ese susurro no necesita aviso.
	if kind == &"whisper" and ChatWindow.reading(tag):
		return
	for card in _cards:
		if card.kind == kind and card.tag == tag and kind != &"info":
			_cards.erase(card)
			break
	var time := 20.0 if kind == &"invite" else 9.0 if kind == &"request" else 4.0
	_cards.push_front({ "kind": kind, "tag": tag, "text": text, "extra": extra, "left": time, "total": time, "slide": 0.0 })
	if _cards.size() > 3:
		_cards.pop_back()
	Sfx.play(&"pick" if kind in [&"invite", &"request"] else &"ui", -2.0, Vector2.INF, 1.25)


## ¿Cae ese toque en un aviso? Los controles táctiles lo preguntan antes de hacerlo suyo.
static func covers(at: Vector2) -> bool:
	if not is_instance_valid(_one):
		return false
	for i in _one._cards.size():
		if _one._area(i).has_point(at):
			return true
	return false


func _area(i: int) -> Rect2:
	var card := _cards[i]
	return Rect2(Vector2(roundf((size.x - WIDE) * 0.5), 3.0 + i * (TALL + 4.0) - (1.0 - card.slide) * 30.0).round(), Vector2(WIDE, TALL))


func _yes(area: Rect2) -> Rect2:
	return Rect2(area.end - Vector2(76, TALL - 2), Vector2(52, TALL - 4))


func _no(area: Rect2) -> Rect2:
	return Rect2(area.end - Vector2(22, TALL - 2), Vector2(20, TALL - 4))


func _input(event: InputEvent) -> void:
	var at := Vector2.INF
	if event is InputEventScreenTouch and event.pressed:
		at = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		at = event.position
	if at == Vector2.INF:
		return
	for i in _cards.size():
		var area := _area(i)
		if not area.has_point(at):
			continue
		get_viewport().set_input_as_handled()
		var card := _cards[i]
		if _no(area).grow(3).has_point(at) or not _can(card):
			_cards.remove_at(i)
			Sfx.play(&"close", -8.0)
		elif card.kind != &"invite" or _yes(area).grow(3).has_point(at):
			_cards.remove_at(i)
			_go(card)
		return


func _can(card: Dictionary) -> bool:
	return card.kind in [&"invite", &"request", &"whisper"]


func _go(card: Dictionary) -> void:
	Sfx.play(&"ui", -4.0)
	match card.kind:
		&"invite":
			Social.room_wanted.emit(card.extra)
		&"request":
			SocialWindow.page = 1
			service_wanted.emit(&"social")
		&"whisper":
			ChatWindow.channel = StringName(card.tag)
			service_wanted.emit(&"chat")


func _process(delta: float) -> void:
	# También con la lista vacía: así se borra el último.
	queue_redraw()
	if _cards.is_empty():
		return
	for card in _cards:
		card.left -= delta
		card.slide = minf(1.0, card.slide + delta * 6.0)
	_cards.assign(_cards.filter(func(card: Dictionary) -> bool: return card.left > 0.0))


func _draw() -> void:
	for i in _cards.size():
		var card := _cards[i]
		var area := _area(i)
		var edge: Color = EDGE[card.kind]
		draw_rect(area.grow(2), UiKit.INK)
		draw_rect(area.grow(1), Color(edge, 0.95))
		draw_rect(area, Color("#1c1830"))
		draw_rect(Rect2(area.position + Vector2(0, TALL - 1), Vector2(WIDE * card.left / card.total, 1)), edge)
		draw_texture(EmoteWheel.icon(&"friends" if card.kind != &"whisper" else &"chat"), area.position + Vector2(3, 3))
		var room := WIDE - 24.0 - (80.0 if card.kind == &"invite" else 26.0)
		_fit(card.text, area.position + Vector2(22, 14), room)
		if card.kind == &"invite":
			var yes := _yes(area)
			draw_rect(yes, Color("#2f5a3a"))
			draw_rect(yes.grow(-0.5), Color("#8df0a0"), false, 1.0)
			draw_polyline(PackedVector2Array([yes.position + Vector2(5, 9), yes.position + Vector2(8, 12), yes.position + Vector2(13, 5)]), Color("#8df0a0"), 2.0)
			draw_string(UiKit.FONT, yes.position + Vector2(18, 12), "Unirse", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UiKit.TEXT)
		var no := _no(area)
		draw_rect(no, Color("#4a2338"))
		draw_rect(no.grow(-0.5), Color("#ff8a9a"), false, 1.0)
		var middle := no.get_center().floor()
		draw_line(middle - Vector2(3, 3), middle + Vector2(4, 4), Color("#ffb0bc"), 2.0)
		draw_line(middle + Vector2(4, -3), middle - Vector2(3, -4), Color("#ffb0bc"), 2.0)


func _fit(text: String, at: Vector2, room: float) -> void:
	var shown := text
	while shown.length() > 4 and UiKit.FONT.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x > room:
		shown = shown.left(-2).strip_edges() + "…"
	draw_string(UiKit.FONT, at, shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UiKit.TEXT)
