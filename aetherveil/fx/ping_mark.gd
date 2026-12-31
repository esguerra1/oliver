class_name PingMark
extends Node2D
## Marca que un jugador deja para su escuadrón: un punto del suelo o un enemigo, al que sigue. Late unos segundos.

const GROUP: StringName = &"ping_marks"
const LIFE: float = 5.0

var who: int = 0
var color: Color = Color("#8ff5e4")
var target: Node2D
var danger: bool = false

var _time: float = 0.0


static func place(context: Node, peer: int, at: Vector2, on: Node2D) -> void:
	var layer := Fx.over(context)
	if layer == null:
		return
	# Una por jugador: la nueva sustituye a la anterior.
	for node in context.get_tree().get_nodes_in_group(GROUP):
		if (node as PingMark).who == peer:
			node.queue_free()
	var mark := PingMark.new()
	mark.who = peer
	mark.position = at
	mark.target = on
	mark.danger = on != null
	mark.color = Color("#ff6b6b") if mark.danger else Color("#8ff5e4")
	mark.z_index = 18
	mark.add_to_group(GROUP)
	layer.add_child(mark)
	Fx.pulse(context, PulseFx.Kind.RING, at, 34.0, mark.color, 0.5, on, true)
	Sfx.play(&"ping", 0.0, at, 1.1 if not mark.danger else 0.8)


func _process(delta: float) -> void:
	_time += delta
	if _time > LIFE:
		queue_free()
	if is_instance_valid(target):
		global_position = target.global_position
	elif danger:
		queue_free()
	modulate = Color.WHITE / (WeatherManager.tint * WeatherManager.ambient_tint)
	modulate.a = clampf((LIFE - _time) * 3.0, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	for i in 2:
		var wave := fposmod(_time * 0.9 + i * 0.5, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, 6.0 + 20.0 * wave, 0.0, TAU, 24, Color(color, 1.0 - wave), 2.0)
	draw_set_transform(Vector2.ZERO)
	draw_icon(self, Vector2(0, -26.0 - absf(sin(_time * 5.0)) * 5.0 - (26.0 if danger else 0.0)).round(), color, danger)


## Rombo con flecha (o exclamación si marca a un enemigo). Lo usa también el HUD para las marcas fuera de pantalla.
static func draw_icon(canvas: CanvasItem, at: Vector2, tone: Color, alert: bool) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -11), at + Vector2(11, 0), at + Vector2(0, 11), at + Vector2(-11, 0)]), UiKit.INK)
	canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -9), at + Vector2(9, 0), at + Vector2(0, 9), at + Vector2(-9, 0)]), tone)
	if alert:
		canvas.draw_rect(Rect2(at + Vector2(-1, -5), Vector2(3, 6)), UiKit.INK)
		canvas.draw_rect(Rect2(at + Vector2(-1, 3), Vector2(3, 2)), UiKit.INK)
	else:
		canvas.draw_rect(Rect2(at + Vector2(-1, -5), Vector2(3, 5)), UiKit.INK)
		canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 0), at + Vector2(5, 0), at + Vector2(0.5, 5)]), UiKit.INK)
