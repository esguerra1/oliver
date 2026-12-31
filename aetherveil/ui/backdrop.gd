class_name Backdrop
extends ColorRect
## Velo oscuro detrás de una ventana: tocarlo la cierra.

## El mismo toque que la abre no la cierra.
const GRACE: float = 0.22

signal tapped

var _age: float = 0.0


static func create(on_tap: Callable) -> Backdrop:
	var node := Backdrop.new()
	node.color = Color(UiKit.INK, 0.45)
	node.tapped.connect(on_tap)
	return node


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	modulate.a = 0.0
	create_tween().tween_property(self, ^"modulate:a", 1.0, 0.12)


func _process(delta: float) -> void:
	_age += delta


func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT and _age > GRACE:
		accept_event()
		tapped.emit()
