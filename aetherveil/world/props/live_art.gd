class_name LiveArt
extends Sprite2D
## Lo que se mueve en un objeto: llama, Velo, agua. Una tira de dibujos en bucle (tools/world/live.py); el objeto la pide en KINDS.

const FOLDER := "res://assets/world/live/%s.png"
## Cuántos dibujos tiene cada tira y a cuántos por segundo va.
const SHEETS: Dictionary[StringName, Array] = {
	&"fire_s": [10, 11.0], &"fire_m": [10, 11.0], &"fire_l": [10, 10.0], &"veil": [16, 9.0], &"fountain": [10, 10.0], &"fish": [24, 7.0],
}

var _pace: float = 10.0
## Cada llama empieza en un momento: dos iguales juntas no van a la vez.
var _time: float = 0.0


## `at`: el centro de su base.
static func create(sheet: StringName, at: Vector2) -> LiveArt:
	var node := LiveArt.new()
	node.texture = load(FOLDER % sheet)
	node.hframes = SHEETS[sheet][0]
	node._pace = SHEETS[sheet][1]
	node.position = at
	node.offset.y = -node.texture.get_height() * 0.5
	node._time = absf(at.x * 0.37 + at.y * 0.11) + randf()
	return node


func _process(delta: float) -> void:
	_time += delta
	frame = int(_time * _pace) % hframes
