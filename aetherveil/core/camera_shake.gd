class_name CameraShake
extends Camera2D
## Cámara del jugador: seguimiento suave sin vibración y sacudida reservada a los impactos fuertes.
##
## Lo que se suaviza no es la posición de la cámara sino su retraso respecto del jugador, y ese retraso va en píxeles enteros.
## Así jugador y cámara redondean a la vez: andando a velocidad constante el personaje no baila ni un píxel sobre el fondo.

const GROUP: StringName = &"camera_shake"
## Rapidez con la que alcanza al jugador.
const FOLLOW: float = 8.0
## Un golpe por debajo de esto no mueve la cámara.
const WORTH_IT: float = 0.3
## El retraso cambia de píxel con este margen: sin él, un valor a medio camino iría y vendría.
const STICKY: float = 0.62

@export var max_offset: Vector2 = Vector2(5.0, 4.0)
@export var decay: float = 2.2
## Ajuste de accesibilidad: 0 la desactiva.
static var strength: float = 1.0

var trauma: float = 0.0
## La cinemática del jefe mueve la cámara por su cuenta.
var held: bool = false

## Píxeles que se adelanta para enseñar algo (un jefe que no se mueve de su sitio). Cambia poco a poco.
var lookout: Vector2 = Vector2.ZERO

var _look: Vector2 = Vector2.ZERO
var _follow: Node2D
var _last: Vector2
var _lag: Vector2 = Vector2.ZERO
var _step: Vector2 = Vector2.ZERO
var _wave: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_follow = get_parent() as Node2D
	position_smoothing_enabled = false
	# El personaje se mueve en el paso de física: seguirlo en otro ritmo haría vibrar la imagen.
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	top_level = true
	settle()


## Se coloca ya sobre el jugador (viajes, puertas).
func settle() -> void:
	_lag = Vector2.ZERO
	_step = Vector2.ZERO
	_last = _follow.global_position
	global_position = goal()


## Donde le toca estar.
func goal() -> Vector2:
	return _pixel(_follow.global_position) - _step + _look.round()


func _physics_process(delta: float) -> void:
	var at := _follow.global_position
	if at.distance_to(_last) > 90.0:
		_last = at
		_lag = Vector2.ZERO
	_lag = (_lag + at - _last) * exp(-FOLLOW * delta)
	_last = at
	for axis in 2:
		if absf(_lag[axis] - _step[axis]) > STICKY:
			_step[axis] = roundf(_lag[axis])
	_look = _look.move_toward(lookout, 60.0 * delta)
	if not held:
		global_position = goal()


## El mismo redondeo que aplica el motor al dibujar.
static func _pixel(at: Vector2) -> Vector2:
	return (at + Vector2(0.5, 0.5)).floor()


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


## Sacude la cámara activa. Solo cuentan los impactos fuertes. Con reach > 0, el efecto baja con la distancia a `at`.
static func shake(context: Node, amount: float, at: Vector2 = Vector2.ZERO, reach: float = 0.0) -> void:
	if amount < WORTH_IT:
		return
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
	_wave += delta * 30.0
	# Ondas sumadas en vez de azar puro: tiembla, no zumba. Redondeado: la cámara se mueve en píxeles enteros.
	var sway := Vector2(sin(_wave * 1.7) + sin(_wave * 2.9 + 1.0) * 0.5, sin(_wave * 2.3) + sin(_wave * 3.7 + 2.0) * 0.5) / 1.5
	offset = (sway * max_offset * trauma * trauma * strength).round()
