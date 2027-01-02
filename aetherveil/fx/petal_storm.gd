class_name PetalStorm
extends Node2D
## La tormenta de pétalos de hilo de Maitehk. Cubre lo que ve la cámara, así que cuesta lo mismo en cualquier sala. `power`
## manda: 0 nada, 1 la que acompaña su segunda forma, 2 la de la última. `calm()` deja los pétalos cayendo despacio.

const VIEW := Vector2(560, 350)
const MOST: int = 130
const TONES: Array[Color] = [Color("#ff5a48"), Color("#ff9a78"), Color("#c4243c"), Color("#ffe0c4")]

var power: float = 0.0
## Hacia dónde sopla; gira despacio alrededor de ella.
var wind := Vector2(70, 26)
var eye: Node2D

var _shown: float = 0.0
var _age: float = 0.0
var _calm: bool = false


static func over(boss: Node2D) -> PetalStorm:
	var layer := Fx.over(boss)
	if layer == null:
		return null
	var storm := PetalStorm.new()
	storm.eye = boss
	layer.add_child(storm)
	return storm


func calm() -> void:
	_calm = true
	power = 1.4


func _process(delta: float) -> void:
	_age += delta
	if not _calm and not is_instance_valid(eye):
		power = 0.0
	if _calm:
		power = maxf(0.0, power - delta * 0.16)
		wind = wind.lerp(Vector2(8, 22), 1.0 - exp(-1.5 * delta))
	_shown = move_toward(_shown, power, delta * 0.8)
	if _shown <= 0.0 and (_calm or not is_instance_valid(eye)):
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null or _shown <= 0.0:
		return
	var corner := camera.get_screen_center_position() - VIEW * 0.5
	var amount := int(MOST * clampf(_shown * 0.5, 0.0, 1.0) * lerpf(0.3, 1.0, Settings.density))
	for i in amount:
		# Su sitio sale del tiempo: no hay lista que mantener. Los de delante van más deprisa y son más grandes.
		var near := 0.5 + 0.5 * fposmod(i * 0.731, 1.0)
		var way := wind * near * (0.8 + 0.5 * _shown) * _age
		var at := Vector2(fposmod(i * 97.3 + way.x + 16.0 * sin(_age * 1.7 + i), VIEW.x), fposmod(i * 61.7 + way.y + 9.0 * sin(_age * 2.3 + i * 1.3), VIEW.y))
		at = (corner + Vector2(fposmod(at.x - corner.x, VIEW.x), fposmod(at.y - corner.y, VIEW.y))).round()
		var turn := sin(_age * (2.0 + 2.0 * near) + i)
		var tone := TONES[i % TONES.size()]
		tone.a = clampf(_shown, 0.0, 1.0) * (0.45 + 0.5 * near)
		var long := roundf(2.0 + 3.0 * near)
		if absf(turn) < 0.35:
			draw_rect(Rect2(at, Vector2(long, 1)), tone)
		else:
			draw_rect(Rect2(at, Vector2(long, 2)), tone)
			draw_rect(Rect2(at + Vector2(1, -1 if turn > 0.0 else 2), Vector2(long - 2.0, 1)), tone.darkened(0.2))
