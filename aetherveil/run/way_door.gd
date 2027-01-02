class_name WayDoor
extends StaticBody2D
## Un paso cerrado de un mapa largo. Cada mapa lo cierra con lo suyo: luz que quema, agua, hierro o hilo.

const THICK: float = 14.0
const TALL: float = 46.0
## Cuánto tarda en abrirse o cerrarse a la vista.
const FADE: float = 0.7
const TONES: Dictionary[StringName, Array] = {
	&"light": [Color("#a8541e"), Color("#ffd76a"), Color("#fffdf0")],
	&"water": [Color("#080d17"), Color("#284a58"), Color("#8fb8b4")],
	&"bars": [Color("#0c101c"), Color("#4a566e"), Color("#e4f1f8")],
	&"thread": [Color("#4c0a1c"), Color("#d83a38"), Color("#ffb090")],
}
const DUST: Dictionary[StringName, StringName] = { &"light": &"ember", &"water": &"water", &"bars": &"stone", &"thread": &"thread" }

var look: StringName = &"bars"
## Lo que mide el paso y hacia dónde corre la barrera (0, de lado a lado).
var length: float = 120.0
var along: Vector2 = Vector2.RIGHT
var shut: bool = true

var _seen: float = 1.0
var _time: float = 0.0
var _shape: CollisionShape2D


static func create(at: Vector2, p_length: float, p_look: StringName, angle: float = 0.0) -> WayDoor:
	var door := WayDoor.new()
	door.position = at
	door.length = p_length
	door.look = p_look
	door.along = Vector2.from_angle(angle)
	return door


func _ready() -> void:
	collision_layer = PhysicsLayers.WORLD
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(length, THICK)
	_shape.shape = box
	_shape.rotation = along.angle()
	add_child(_shape)
	z_index = 1 if look == &"water" else 2


func set_shut(value: bool, loud: bool = true) -> void:
	if value == shut:
		return
	shut = value
	_shape.set_deferred(&"disabled", not value)
	set_process(true)
	show()
	if not loud:
		_seen = 1.0 if shut else 0.0
		return
	for i in 7:
		Fx.debris(self, global_position + along * length * (i / 6.0 - 0.5), DUST[look], 8, Vector2.ZERO, 1.3, 24.0)
	Fx.light(self, global_position - Vector2(0, 16), TONES[look][1], 2.4, 0.6)
	CameraShake.shake(self, 0.3, global_position, 420.0)
	Sfx.play(&"gate", -4.0, global_position, 1.2)


func _process(delta: float) -> void:
	_time += delta
	_seen = move_toward(_seen, 1.0 if shut else 0.0, delta / FADE)
	if _seen <= 0.0:
		hide()
		set_process(false)
	elif Engine.get_process_frames() % 4 == 0:
		queue_redraw()


func _draw() -> void:
	var tones: Array = TONES[look]
	var half := along * length * 0.5
	match look:
		&"light":
			for i in 9:
				var at := half * (i / 4.0 - 1.0)
				var high := TALL * _seen * (1.0 + 0.12 * sin(_time * 5.0 + i * 1.7))
				draw_line(at, at - Vector2(0, high), Color(tones[0], 0.5), 7.0)
				draw_line(at, at - Vector2(0, high * 0.94), Color(tones[1], 0.85), 3.0)
				draw_line(at, at - Vector2(0, high * 0.8), tones[2], 1.0)
		&"water":
			var across := along.orthogonal() * 30.0 * _seen
			draw_colored_polygon([half + across, half - across, -half - across, -half + across], Color(tones[0], 0.94 * _seen))
			for i in 7:
				var u := fposmod(i / 7.0 + _time * 0.06, 1.0) * 2.0 - 1.0
				var wide := 0.5 + 0.3 * sin(i * 2.1 + _time)
				draw_line(across * u - half * wide, across * u + half * wide * 0.6, Color(tones[2] if i % 3 == 0 else tones[1], 0.7 * _seen), 1.0)
		&"bars":
			var high := TALL * _seen
			for i in 9:
				var at := (half * (i / 4.0 - 1.0)).round()
				draw_line(at + Vector2(0, 2), at - Vector2(0, high), tones[0], 5.0)
				draw_line(at, at - Vector2(0, high), tones[1], 3.0)
				draw_line(at - Vector2(1, 0), at - Vector2(1, high), Color(tones[2], 0.5), 1.0)
			for y: float in [0.3, 0.8]:
				draw_line(-half - Vector2(0, high * y), half - Vector2(0, high * y), tones[0], 5.0)
				draw_line(-half - Vector2(0, high * y), half - Vector2(0, high * y), tones[1], 3.0)
			draw_line(-half - Vector2(0, high), half - Vector2(0, high), tones[2], 2.0)
		&"thread":
			for i in 13:
				var from := half * (i / 6.0 - 1.0)
				var to := half * (fposmod(i * 5.0, 13.0) / 6.0 - 1.0) - Vector2(0, TALL)
				var end := from.lerp(to, _seen)
				var sway := Vector2(0, 2.0 * sin(_time * 3.0 + i))
				draw_polyline([from, from.lerp(end, 0.5) + sway, end], tones[0], 3.0)
				draw_polyline([from, from.lerp(end, 0.5) + sway, end], tones[2] if i % 4 == 0 else tones[1], 1.0)
