class_name ArcaneRing
extends Sprite2D
## La luz del círculo de la plaza: late despacio y se aviva cuando alguien lo pisa. El dibujo del suelo ya está en el mapa.

const LIGHT: Texture2D = preload("res://assets/world/arcane_ring.png")
## Cuánto hay que acercarse para que responda.
const REACH: float = 150.0

var _time: float = 0.0
var _near: float = 0.0
var _power: float = 1.0


func _ready() -> void:
	texture = LIGHT
	material = Fx.GLOW_MATERIAL


## Con la plaza a oscuras apenas se adivina (PlazaWake).
func set_power(power: float) -> void:
	_power = power


func _process(delta: float) -> void:
	_time += delta
	var player := PlayerController.local(self)
	var inside := player != null and player.global_position.distance_to(global_position) < REACH
	_near = move_toward(_near, 1.0 if inside else 0.0, delta * 1.6)
	modulate.a = (0.5 + 0.16 * sin(_time * 1.5) + 0.06 * sin(_time * 4.1) + 0.26 * _near) * _power
