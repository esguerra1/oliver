class_name FloatingText
extends Node2D
## Número de daño, curación o reacción: salta, se frena y se desvanece. Los críticos entran grandes y se asientan.

const FONT: FontFile = preload("res://assets/fonts/tiny5.ttf")
const BIG_FONT: FontFile = preload("res://assets/fonts/jersey10.ttf")

enum Style { NORMAL, CRIT, HEAL, REACTION, HURT, INFO }

const COLORS: Dictionary[Style, Color] = {
	Style.NORMAL: Color.WHITE, Style.CRIT: Color("#ffd93d"), Style.HEAL: Color("#7bf08c"),
	Style.REACTION: Color("#7ff0ff"), Style.HURT: Color("#ff6b6b"), Style.INFO: Color("#e6ddff"),
}

var text: String = ""
var style: Style = Style.NORMAL
var tint: Color = Color.WHITE

var _time: float = 0.0
var _velocity: Vector2
var _life: float = 0.75


static func spawn(context: Node, at: Vector2, p_text: String, p_style: Style = Style.NORMAL, p_tint: Color = Color.TRANSPARENT) -> void:
	var layer := Fx.over(context)
	if layer == null:
		return
	var label := FloatingText.new()
	label.text = p_text
	label.style = p_style
	label.tint = COLORS[p_style] if p_tint == Color.TRANSPARENT else p_tint
	label.position = at + Vector2(randf_range(-7.0, 7.0), randf_range(-3.0, 3.0))
	label._velocity = Vector2(randf_range(-26.0, 26.0), -82.0)
	label.z_index = 20
	if p_style in [Style.REACTION, Style.INFO]:
		label._velocity = Vector2(0.0, -46.0)
		label._life = 1.3
	elif p_style == Style.CRIT:
		label._life = 0.95
	layer.add_child(label)


func _process(delta: float) -> void:
	_time += delta
	_velocity = _velocity.move_toward(Vector2(0.0, -8.0), 210.0 * delta)
	position += _velocity * delta
	if _time >= _life:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var big := style in [Style.CRIT, Style.REACTION]
	var font := BIG_FONT if big else FONT
	var size := 20 if big else 8
	if style == Style.CRIT and _time < 0.07:
		size = 30
	var fade := clampf((_life - _time) * 4.0, 0.0, 1.0)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := Vector2(-roundf(width * 0.5), 0.0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0.09, 0.05, 0.14, fade))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(Color.WHITE if style == Style.CRIT and _time < 0.05 else tint, fade))
