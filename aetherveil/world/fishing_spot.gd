class_name FishingSpot
extends Interactable
## Sitio donde lanzar la caña: el muelle de la isla o un charco brillante del Santuario Hundido.

## De dónde sale lo que se pesca (FishDB.PLACES).
@export var place: StringName = &"island"
## Dónde cae el corcho, respecto al sitio.
@export var water: Vector2 = Vector2(36, -4)
## Capturas que quedan; -1 = sin fin.
@export var catches: int = -1

var _time: float = randf() * 6.0
## El brillo va en la capa del suelo: quien se mete en el agua lo pisa.
var _shine: Node2D


static func create(at: Vector2, p_place: StringName) -> FishingSpot:
	var spot := FishingSpot.new()
	spot.position = at
	spot.place = p_place
	spot.water = Vector2.ZERO
	spot.catches = FishDB.SPOT_CATCHES
	spot.reach = 52.0
	return spot


func _ready() -> void:
	super()
	service = &"fishing"
	prompt = "Pescar"
	_shine = Node2D.new()
	_shine.position = surface()
	_shine.draw.connect(_paint)
	Fx.under(self).add_child(_shine)


func _exit_tree() -> void:
	if is_instance_valid(_shine):
		_shine.queue_free()


func surface() -> Vector2:
	return global_position + water


## Una captura menos. Al agotarse deja de brillar.
func spend() -> void:
	if catches < 0:
		return
	catches -= 1
	if catches == 0:
		enabled = false
		_shine.create_tween().tween_property(_shine, ^"modulate:a", 0.0, 1.2)


func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(_shine):
		_shine.queue_redraw()


func _paint() -> void:
	var glow := 0.5 + 0.5 * sin(_time * 2.2)
	_shine.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5))
	if catches >= 0:
		_shine.draw_circle(Vector2.ZERO, 30.0, Color(0.45, 1.0, 0.95, 0.12 + 0.06 * glow))
		_shine.draw_circle(Vector2.ZERO, 21.0, Color(0.6, 1.0, 0.95, 0.16 + 0.10 * glow))
	for i in 2:
		var age := fposmod(_time * 0.45 + i * 0.5, 1.0)
		_shine.draw_arc(Vector2.ZERO, 6.0 + 22.0 * age, 0.0, TAU, 22, Color(0.8, 1.0, 1.0, 0.8 * (1.0 - age)), 1.5)
	_shine.draw_set_transform(Vector2.ZERO)
	# Sombras de peces dando vueltas.
	for i in 3 if catches < 0 else catches:
		var angle := _time * (0.7 + 0.13 * i) + i * 2.1
		var at := Vector2(cos(angle) * (9.0 + 3.0 * i), sin(angle) * (4.0 + 1.4 * i))
		_shine.draw_rect(Rect2((at - Vector2(3, 1)).floor(), Vector2(6, 2)), Color(0.02, 0.1, 0.22, 0.6))
	for i in 3:
		var spark := fposmod(_time * 0.6 + i * 0.37, 1.0)
		_shine.draw_rect(Rect2(Vector2(-12.0 + i * 11.0, 4.0 - spark * 18.0).floor(), Vector2.ONE), Color(1, 1, 1, 1.0 - spark))
