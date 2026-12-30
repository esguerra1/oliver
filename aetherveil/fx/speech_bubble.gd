class_name SpeechBubble
extends Node2D
## Bocadillo de pixel art sobre quien habla: dorado en el hub, morado en el escuadrón. Dura unos segundos.

const LIFE: float = 4.0
const WIDE: float = 112.0
const EDGE: Dictionary[StringName, Color] = { &"local": Color("#c79a4b"), &"party": Color("#9a6cf0") }

var _lines: PackedStringArray = []
var _edge: Color
var _time: float = 0.0
var _extent: Vector2


static func say(player: Node2D, text: String, channel: StringName) -> void:
	for child in player.get_children():
		if child is SpeechBubble:
			child.queue_free()
	var bubble := SpeechBubble.new()
	bubble._edge = EDGE.get(channel, EDGE[&"local"])
	bubble._wrap(text)
	bubble.z_index = 16
	player.add_child(bubble)
	Sfx.play(&"pick", -12.0, player.global_position, 1.6)


## Corta por palabras y, si una no cabe, por letras.
func _wrap(text: String) -> void:
	var line := ""
	for word in text.split(" ", false):
		while _wide(word) > WIDE:
			var fit := word.length()
			while fit > 1 and _wide(word.left(fit)) > WIDE:
				fit -= 1
			if line != "":
				_lines.append(line)
				line = ""
			_lines.append(word.left(fit))
			word = word.substr(fit)
		if line != "" and _wide(line + " " + word) > WIDE:
			_lines.append(line)
			line = word
		else:
			line = word if line == "" else line + " " + word
	if line != "":
		_lines.append(line)
	for each in _lines:
		_extent.x = maxf(_extent.x, _wide(each))
	_extent = (_extent + Vector2(10, _lines.size() * 9.0 + 6.0)).ceil()


func _wide(text: String) -> float:
	return UiKit.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x


func _process(delta: float) -> void:
	_time += delta
	position = Vector2(0, -68.0 + roundf(sin(_time * 3.0)))
	scale = Vector2.ONE * minf(1.0, _time * 9.0)
	modulate.a = clampf((LIFE - _time) * 3.0, 0.0, 1.0)
	if _time > LIFE:
		queue_free()


func _draw() -> void:
	var area := Rect2(Vector2(-roundf(_extent.x * 0.5), -_extent.y), _extent)
	draw_rect(area.grow(2), UiKit.INK)
	draw_rect(area.grow(1), _edge)
	draw_rect(area, Color("#1c1830"))
	for corner: Vector2 in [area.position - Vector2(2, 2), area.position + Vector2(area.size.x + 1, -2), area.position + Vector2(-2, area.size.y + 1), area.end + Vector2.ONE]:
		draw_rect(Rect2(corner, Vector2.ONE), Color("#17101f00"))
	for i in 4:
		draw_rect(Rect2(-4 + i, i + 1.0, 8 - i * 2, 1), UiKit.INK)
		if i < 3:
			draw_rect(Rect2(-3 + i, i + 0.0, 6 - i * 2, 1), Color("#1c1830") if i == 0 else _edge)
	for i in _lines.size():
		draw_string(UiKit.FONT, Vector2(-roundf(_wide(_lines[i]) * 0.5), area.position.y + 10.0 + i * 9.0), _lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UiKit.TEXT)
