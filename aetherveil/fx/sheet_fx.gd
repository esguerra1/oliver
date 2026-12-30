class_name SheetFx
extends Sprite2D
## Reproduce una hoja de assets/vfx/fx_*.png una vez (o en bucle durante `loop_time`).

const SHEETS: Dictionary[StringName, Array] = {
	&"hit": [6, 6, 31], &"magic": [7, 7, 41], &"fire": [8, 8, 61], &"frost": [10, 10, 86], &"spore": [10, 10, 91],
	&"casting": [9, 9, 73], &"nebula": [8, 8, 61], &"phantom": [8, 8, 61], &"circle": [8, 8, 61], &"flame": [7, 7, 46],
	&"vortex": [8, 8, 61], &"midnight": [8, 8, 61],
}

var frames: int = 1
var fps: float = 60.0
var loop_time: float = 0.0
var follow: Node2D

var _time: float = 0.0


static func create(sheet: StringName, speed: float, size: float, tint: Color) -> SheetFx:
	var fx := SheetFx.new()
	fx.texture = load("res://assets/vfx/fx_%s.png" % sheet)
	fx.hframes = SHEETS[sheet][0]
	fx.vframes = SHEETS[sheet][1]
	fx.frames = SHEETS[sheet][2]
	fx.fps = speed
	fx.scale = Vector2.ONE * size
	fx.modulate = tint
	return fx


func _process(delta: float) -> void:
	_time += delta
	if follow != null:
		if not is_instance_valid(follow):
			queue_free()
			return
		global_position = follow.global_position
	var current := int(_time * fps)
	if loop_time > 0.0:
		if _time >= loop_time:
			queue_free()
		modulate.a = minf(modulate.a, clampf((loop_time - _time) * 3.0, 0.0, 1.0))
		frame = current % frames
	elif current >= frames:
		queue_free()
	else:
		frame = current
