class_name EmoteWheel
extends Control
## Rueda radial: mantener Ctrl, apuntar y soltar.

const NAMES: Dictionary[StringName, String] = {
	&"wave": "Hola", &"heart": "Gracias", &"star": "¡Bien!", &"help": "¡Ayuda!", &"skull": "Peligro", &"laugh": "Ja, ja",
}

static var _icons: Dictionary[StringName, Texture2D] = {}

## En táctil, arrastre del dedo; INF = usar el ratón.
var touch_way: Vector2 = Vector2.INF

var _open: float = 0.0
var _chosen: int = -1


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


static func icon(id: StringName) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = load("res://assets/ui/emote_%s.png" % id)
	return _icons[id]


func is_open() -> bool:
	return visible and _open > 0.0


func tick(player: PlayerController, allowed: bool, delta: float) -> void:
	if allowed and Input.is_action_pressed(&"emote_wheel"):
		_open = minf(1.0, _open + delta * 9.0)
		var way := get_global_mouse_position() - size * 0.5 if touch_way == Vector2.INF else touch_way
		_chosen = posmod(roundi((way.angle() + PI / 2.0) / (TAU / NAMES.size())), NAMES.size()) if way.length() > 14.0 else -1
	elif _open > 0.0:
		if _chosen >= 0 and allowed:
			player.play_emote(NAMES.keys()[_chosen])
		_chosen = -1
		_open = 0.0
	queue_redraw()


func _draw() -> void:
	if _open <= 0.0:
		return
	var center := size * 0.5
	var ease_out := 1.0 - pow(1.0 - _open, 3.0)
	draw_circle(center, 62.0 * ease_out, Color(UiKit.INK, 0.55))
	for i in NAMES.size():
		var id: StringName = NAMES.keys()[i]
		var at := center + Vector2.from_angle(-PI / 2.0 + TAU * i / NAMES.size()) * 44.0 * ease_out
		var hot := i == _chosen
		draw_circle(at, 16.0 if hot else 13.0, UiKit.GOLD if hot else Color("#6b5aa0"))
		draw_circle(at, 15.0 if hot else 12.0, Color("#2b2340"))
		var icon: Texture2D = EmoteWheel.icon(id)
		draw_texture(icon, (at - icon.get_size() * 0.5).round())
	if _chosen >= 0:
		var text: String = NAMES.values()[_chosen]
		var width := UiKit.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		draw_string(UiKit.FONT, center + Vector2(-roundf(width * 0.5), 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UiKit.GOLD)
