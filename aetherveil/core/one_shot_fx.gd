class_name OneShotFx
extends Sprite2D
## Reproduce una vez una hoja en rejilla (como las que exporta pixelfx) y se borra.

@export var fps: float = 15.0
@export var frame_count: int = 1

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	var current := int(_time * fps)
	if current >= frame_count:
		queue_free()
	else:
		frame = current
