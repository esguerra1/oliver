class_name ThrownFlask
extends Node2D
## Frasco que vuela en arco y revienta. Es solo la imagen: quien lo lanza decide qué pasa al caer.

const SPORE := Color("#b8f07a")
const CLOUD_TIME: float = 2.4

var _icon: Texture2D
var _from: Vector2
var _to: Vector2
var _time: float
var _age: float = 0.0
var _radius: float
var _landed: Callable


static func spawn(context: Node, icon: StringName, from: Vector2, to: Vector2, seconds: float, radius: float, landed: Callable) -> void:
	var layer := Fx.over(context)
	if layer == null:
		return
	var flask := ThrownFlask.new()
	flask._icon = ItemDB.icon(icon, true)
	flask._from = from
	flask._to = to
	flask._time = maxf(0.1, seconds)
	flask._radius = radius
	flask._landed = landed
	layer.add_child(flask)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= _time:
		_burst()
		return
	queue_redraw()


func _burst() -> void:
	set_physics_process(false)
	Fx.pulse(self, PulseFx.Kind.RING, _to, _radius, SPORE, 0.35, null, true)
	Fx.pulse(self, PulseFx.Kind.DOTTED_RING, _to, _radius, SPORE, CLOUD_TIME, null, true)
	Fx.light(self, _to, SPORE, 1.4, 0.3)
	Fx.debris(self, _to, &"spore", 26, Vector2.ZERO, 1.6)
	Fx.debris(self, _to, &"dust", 10, Vector2.ZERO, 1.2)
	Sfx.play(&"slime", 0.0, _to, 0.8)
	_landed.call()
	queue_free()


func _draw() -> void:
	var u := _age / _time
	var ground := _from.lerp(_to, u)
	var arch := clampf(_from.distance_to(_to) * 0.45, 12.0, 70.0)
	draw_set_transform(ground + Vector2(0, 14.0 * (1.0 - u)), 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 5.0, Color(0, 0, 0, 0.3))
	draw_set_transform((ground - Vector2(0, sin(u * PI) * arch)).round(), _age * 11.0)
	draw_texture(_icon, -_icon.get_size() * 0.5)
	draw_set_transform(Vector2.ZERO)
