class_name GuardFx
extends Node2D
## Guardia de un jefe: media luna de luz hacia donde mira. Por ahí desvía; por la espalda, no hay luz y no hay guardia.

const STEPS: int = 14
const TINT := Color("#ffe9a8")

var _boss: Boss
var _age: float = 0.0
var _seconds: float = 1.0


static func raise(boss: Boss, seconds: float) -> void:
	var fx := GuardFx.new()
	fx._boss = boss
	fx._seconds = seconds
	boss.add_child(fx)


func _process(delta: float) -> void:
	_age += delta
	if _boss.guard_left <= 0.0 or _age > _seconds:
		queue_free()
		return
	position = Vector2(0, _boss.body_center().y - _boss.global_position.y + 12.0)
	queue_redraw()


func _draw() -> void:
	var open := clampf(_age / BossRules.GUARD_RAISE, 0.0, 1.0)
	var half := acos(BossRules.GUARD_FRONT) * 0.8 * open
	var radius := _boss.data.radius + 30.0
	var aim := _boss.facing.angle()
	for ring in 3:
		var points := PackedVector2Array()
		for i in STEPS + 1:
			points.append((Vector2.from_angle(aim + half * (2.0 * i / STEPS - 1.0)) * (radius - ring * 3.0) * Vector2(1.0, 0.72)).round())
		draw_polyline(points, [Color("#6a3c1c"), TINT, Color.WHITE][ring], [4.0, 3.0, 1.0][ring])
