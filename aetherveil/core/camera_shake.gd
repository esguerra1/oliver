class_name CameraShake
extends Camera2D
## Cámara con sacudida por "trauma": los golpes se suman, el temblor crece al cuadrado y decae solo.

const GROUP: StringName = &"camera_shake"

@export var max_offset: Vector2 = Vector2(9.0, 7.0)
@export var decay: float = 1.8
## Ajuste de accesibilidad: 0 la desactiva.
@export_range(0.0, 1.0, 0.05) var intensity: float = 1.0

var trauma: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)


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


func _process(delta: float) -> void:
	if trauma <= 0.0:
		return
	trauma = maxf(0.0, trauma - decay * delta)
	var power := trauma * trauma * intensity
	# Redondeado: la cámara se mueve en píxeles enteros.
	offset = (Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * max_offset * power).round()
