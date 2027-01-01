class_name StoryScene
extends Control
## Conversación de la historia (Scenes): retrato, nombre y la frase letra a letra. Un toque la completa; otro pasa a la siguiente;
## «Saltar» la cierra. Solo la ve quien la tiene: no para la partida de los demás.

signal closed

const TALL: float = 76.0
const FACE := Vector2(62, 62)
const LETTERS: float = 46.0
## Ni un toque que venía de jugar ni uno doble se saltan una frase sin querer.
const GUARD: float = 0.25
## En las pruebas y capturas, sin partida que guardar, no se abre sola.
static var auto: bool = true

var id: StringName = &""
var _lines: Array = []
var _at: int = -1
var _first: int = 0
var _shown: float = 0.0
var _age: float = 0.0
var _open: float = 0.0
var _rows: PackedStringArray = []
var _faces: Dictionary[String, CharacterVisual] = {}
var _clip: Control
var _skip: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()
	auto = SaveManager.enabled
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.size = FACE
	_clip.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_clip)
	_skip = UiKit.button("Saltar", finish)
	add_child(_skip)


func playing() -> bool:
	return id != &""


## `from`: desde qué frase.
func play(scene: StringName, from: int = 0) -> void:
	if not Scenes.ALL.has(scene) or playing():
		return
	id = scene
	_lines = Scenes.ALL[scene].lines
	_at = from - 1
	_first = from
	_open = 0.0
	mouse_filter = MOUSE_FILTER_STOP
	show()
	_next()


func finish() -> void:
	if not playing():
		return
	SaveManager.profile.scenes[id] = 1
	SaveManager.profile.changed.emit()
	id = &""
	Sfx.hush_voice()
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()
	for face: CharacterVisual in _faces.values():
		face.queue_free()
	_faces.clear()
	closed.emit()


func _next() -> void:
	_at += 1
	if _at >= _lines.size():
		finish()
		return
	_shown = 0.0
	_age = 0.0
	var who: String = _lines[_at][0]
	_rows = CrispText.wrap(_lines[_at][1], _room())
	for other in _faces:
		_faces[other].visible = other == who
	if not _faces.has(who):
		var face := Speakers.body(who)
		face.scale = Vector2.ONE * 2.0
		face.position = Vector2(FACE.x * 0.5, FACE.y + 30.0)
		_clip.add_child(face)
		_faces[who] = face
	_faces[who].facing = Vector2.DOWN
	Sfx.hush_voice()
	Sfx.voice(Scenes.voice(id, _at))
	queue_redraw()


func _tap() -> void:
	if _age < GUARD:
		return
	var total := String(_lines[_at][1]).length()
	if _shown < total:
		_shown = total
	else:
		Sfx.play(&"ui", -8.0)
		_next()


func _gui_input(event: InputEvent) -> void:
	if playing() and ((event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed)):
		accept_event()
		_tap()


func _unhandled_key_input(event: InputEvent) -> void:
	if not playing() or not event.is_pressed() or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if (event as InputEventKey).keycode == KEY_ESCAPE:
		finish()
	else:
		_tap()


func _process(delta: float) -> void:
	if not playing():
		return
	_age += delta
	_open = minf(1.0, _open + delta * 5.0)
	_shown += delta * LETTERS
	var box := _box()
	_clip.position = box.position + Vector2(7, 7)
	_skip.position = Vector2(box.end.x - _skip.size.x, box.position.y - _skip.size.y - 3.0)
	queue_redraw()


func _box() -> Rect2:
	var wide := minf(430.0, size.x - SafeArea.left - SafeArea.right - 16.0)
	var x := roundf((size.x - wide) * 0.5)
	return Rect2(x, size.y - SafeArea.bottom - 6.0 - TALL + roundf((1.0 - _open) * 30.0), wide, TALL)


func _room() -> float:
	return _box().size.x - FACE.x - 30.0


func _draw() -> void:
	if not playing() or _at < 0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.07, 0.45 * _open))
	var box := _box()
	draw_rect(box.grow(2), UiKit.INK)
	draw_rect(box.grow(1), Color("#c79a4b"))
	draw_rect(box, Color("#1c1830"))
	var who: String = _lines[_at][0]
	var tone := Speakers.color(who)
	draw_rect(Rect2(_clip.position - Vector2.ONE, FACE + Vector2(2, 2)), tone.darkened(0.45))
	draw_rect(Rect2(_clip.position, FACE), Color("#120e22"))
	var left := box.position.x + FACE.x + 17.0
	CrispText.draw(self, Vector2(left, box.position.y + 17.0), who, tone)
	var budget := int(_shown)
	for i in _rows.size():
		if budget <= 0:
			break
		CrispText.draw(self, Vector2(left, box.position.y + 32.0 + i * CrispText.LINE), _rows[i].left(budget), UiKit.TEXT)
		budget -= _rows[i].length() + 1
	if _shown >= String(_lines[_at][1]).length():
		var bob := roundf(sin(_age * 6.0))
		var tip := Vector2(box.end.x - 13.0, box.end.y - 9.0 + bob)
		draw_colored_polygon([tip + Vector2(-4, -4), tip + Vector2(4, -4), tip + Vector2(0, 1)], UiKit.GOLD)
	CrispText.draw(self, Vector2(box.end.x - 22.0, box.end.y - 6.0), "%d/%d" % [_at + 1 - _first, _lines.size() - _first], UiKit.DIM, 1.0)
