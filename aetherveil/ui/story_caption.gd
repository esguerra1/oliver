class_name StoryCaption
extends Control
## Subtítulo de quien habla mientras se juega: un recuerdo, la voz de una Grieta o la frase de un lugar. No para nada ni recibe toques.

const WIDE: float = 250.0
const TOP: float = 38.0
const READ: float = 0.062

var _who: String = ""
var _tone: Color
var _rows: PackedStringArray = []
var _left: float = 0.0
var _age: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func say(who: String, text: String, tone: Color = UiKit.GOLD, seconds: float = 0.0) -> void:
	_who = who
	_tone = tone
	_rows = CrispText.wrap(text, WIDE)
	_left = seconds if seconds > 0.0 else 2.4 + text.length() * READ
	_age = 0.0


func clear() -> void:
	_left = 0.0
	queue_redraw()


## Hasta dónde llega lo que se está diciendo; 0 si nadie habla.
func bottom() -> float:
	return TOP + SafeArea.top + (_rows.size() + (1 if _who != "" else 0)) * CrispText.LINE + 8.0 if _left > 0.0 else 0.0


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	_age += delta
	queue_redraw()


func _draw() -> void:
	if _left <= 0.0:
		return
	var alpha := clampf(minf(_left, _age) * 4.0, 0.0, 1.0)
	var head := 1 if _who != "" else 0
	var middle := roundf(size.x * 0.5)
	var half := WIDE * 0.5 + 34.0
	var top := TOP + SafeArea.top
	var tall := (_rows.size() + head) * CrispText.LINE + 8.0
	var dark := Color(0.03, 0.02, 0.07, 0.8 * alpha)
	var clear_tone := Color(dark, 0.0)
	draw_polygon([Vector2(middle - half, top), Vector2(middle, top), Vector2(middle, top + tall), Vector2(middle - half, top + tall)], [clear_tone, dark, dark, clear_tone])
	draw_polygon([Vector2(middle, top), Vector2(middle + half, top), Vector2(middle + half, top + tall), Vector2(middle, top + tall)], [dark, clear_tone, clear_tone, dark])
	if head > 0:
		CrispText.draw(self, Vector2(middle, top + 13.0), _who, Color(_tone, alpha), 0.5)
	for i in _rows.size():
		CrispText.draw(self, Vector2(middle, top + 13.0 + (i + head) * CrispText.LINE), _rows[i], Color(UiKit.TEXT if head > 0 else _tone, alpha), 0.5)
