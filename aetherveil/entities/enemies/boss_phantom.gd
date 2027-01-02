class_name BossPhantom
extends Node2D
## Un eco del jefe: su silueta de hilo espera un instante, se lanza hasta un punto y se deshace. No hiere: lo que hiere es
## el aviso del suelo, que cae justo cuando pasa.

const RUSH: float = 0.14
const FADE: float = 0.3

var _to: Vector2
var _wait: float = 0.6
var _age: float = 0.0
var _from: Vector2
var _tone: Color


static func spawn(visual: BossVisual, from: Vector2, to: Vector2, wait: float, tone: Color) -> void:
	var node := BossPhantom.new()
	node._from = from
	node._to = to
	node._wait = wait
	node._tone = tone
	node.position = from
	var sprite := Sprite2D.new()
	visual.pose(sprite, &"a", from.angle_to_point(to))
	node.add_child(sprite)
	Fx.over(visual).add_child(node)


func _process(delta: float) -> void:
	_age += delta
	var run := clampf((_age - _wait) / RUSH, 0.0, 1.0)
	position = _from.lerp(_to, run * run)
	var shown := minf(_age * 4.0, 1.0) * 0.62
	if run >= 1.0:
		shown *= 1.0 - (_age - _wait - RUSH) / FADE
	modulate = Color(_tone, maxf(shown, 0.0))
	if _age > _wait + RUSH + FADE:
		queue_free()
