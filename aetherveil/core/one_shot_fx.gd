class_name OneShotFx
extends Sprite2D
## Reproduce una vez una hoja en rejilla (como las que exporta pixelfx) y se borra.

@export var fps: float = 15.0
@export var frame_count: int = 1
## Para saltarse la carga del efecto, si el aviso ya la hizo un telegráfico.
@export var first_frame: int = 0

var _time: float = 0.0


func _ready() -> void:
	frame = first_frame


func _process(delta: float) -> void:
	_time += delta
	var current := first_frame + int(_time * fps)
	if current >= frame_count:
		queue_free()
	else:
		frame = current
