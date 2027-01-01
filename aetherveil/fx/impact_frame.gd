class_name ImpactFrame
extends CanvasLayer
## El golpe decisivo: dos fotogramas en blanco y negro con líneas de velocidad. Se reserva para la furia y la caída de un jefe.
## Con los destellos apagados en Opciones, no sale.

const SHADER: Shader = preload("res://fx/impact_frame.gdshader")
const HOLD: float = 0.07

var _left: float = HOLD * 2.0
var _paint: ShaderMaterial


static func strike(context: Node, at: Vector2) -> void:
	if not CharacterVisual.flashes or DisplayServer.get_name() == "headless":
		return
	var view := context.get_viewport()
	var frame := ImpactFrame.new()
	# Encima del mundo y debajo de la interfaz.
	frame.layer = 1
	frame._paint = ShaderMaterial.new()
	frame._paint.shader = SHADER
	var size := view.get_visible_rect().size
	frame._paint.set_shader_parameter(&"focus", view.get_canvas_transform() * at / size)
	frame._paint.set_shader_parameter(&"aspect", size.x / size.y)
	var sheet := ColorRect.new()
	sheet.material = frame._paint
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(sheet)
	context.get_tree().root.add_child(frame)


func _process(delta: float) -> void:
	_left -= delta
	_paint.set_shader_parameter(&"flip", _left < HOLD)
	if _left <= 0.0:
		queue_free()
