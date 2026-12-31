class_name Backdrop
extends ColorRect
## Velo oscuro detrás de una ventana: tocarlo la cierra.

## El mismo toque que la abre no la cierra.
const GRACE: int = 220

signal tapped

var _born: int = 0


static func create(on_tap: Callable) -> Backdrop:
	var node := Backdrop.new()
	node.color = Color(UiKit.INK, 0.45)
	node.tapped.connect(on_tap)
	return node


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	_born = Time.get_ticks_msec()
	modulate.a = 0.0
	create_tween().tween_property(self, ^"modulate:a", 1.0, 0.12)


func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT and Time.get_ticks_msec() - _born > GRACE:
		accept_event()
		tapped.emit()
