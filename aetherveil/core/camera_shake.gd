class_name CameraShake
extends Camera2D
## Cámara con sacudida por "trauma": los golpes se suman, el temblor crece al cuadrado y decae solo.

const GROUP: StringName = &"camera_shake"

@export var max_offset: Vector2 = Vector2(9.0, 7.0)
@export var decay: float = 1.8
## Ajuste de accesibilidad: 0 la desactiva.
static var strength: float = 1.0

var trauma: float = 0.0
## Empujón en una dirección (el golpe se nota hacia dónde fue); vuelve como un muelle.
var _wave: float = 0.0
var _kick: Vector2 = Vector2.ZERO
var _kick_speed: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group(GROUP)
	# El personaje se mueve en el paso de física: seguirlo en otro ritmo haría vibrar la imagen.
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


## Sacude la cámara activa. Con reach > 0, el efecto baja con la distancia a `at`.
static func shake(context: Node, amount: float, at: Vector2 = Vector2.ZERO, reach: float = 0.0) -> void:
	for node in context.get_tree().get_nodes_in_group(GROUP):
		var shaker := node as CameraShake
		if not shaker.is_current():
			continue
		var falloff := 1.0
		if reach > 0.0:
			falloff = clampf(1.0 - shaker.global_position.distance_to(at) / reach, 0.0, 1.0)
		shaker.add_trauma(amount * falloff)


static func kick(context: Node, amount: Vector2) -> void:
	for node in context.get_tree().get_nodes_in_group(GROUP):
		var shaker := node as CameraShake
		if shaker.is_current():
			shaker._kick_speed += amount * 34.0 * shaker.strength


func _process(delta: float) -> void:
	trauma = maxf(0.0, trauma - decay * delta)
	_wave += delta * 30.0
	var power := trauma * trauma * strength
	_kick_speed += -_kick * 620.0 * delta
	_kick_speed *= exp(-19.0 * delta)
	_kick += _kick_speed * delta
	# Ondas sumadas en vez de azar puro: tiembla, no zumba. Redondeado: la cámara se mueve en píxeles enteros.
	var sway := Vector2(sin(_wave * 1.7) + sin(_wave * 2.9 + 1.0) * 0.5, sin(_wave * 2.3) + sin(_wave * 3.7 + 2.0) * 0.5) / 1.5
	offset = (sway * max_offset * power + _kick).round()
