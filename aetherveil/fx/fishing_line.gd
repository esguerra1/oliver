class_name FishingLine
extends Node2D
## Caña, sedal y corcho en el mundo. Solo dibuja: el ritmo lo lleva FishingGame.

var player: PlayerController
var target: Vector2

var _fly: float = 0.0
var _fly_total: float = 0.55
var _down: bool = false
var _dip: float = 0.0
var _time: float = 0.0


func cast(seconds: float) -> void:
	_fly = seconds
	_fly_total = seconds
	_down = false


func nibble() -> void:
	_dip = 1.0


func sink(on: bool) -> void:
	_down = on
	if on:
		Fx.pulse(self, PulseFx.Kind.RING, target, 26.0, Color("#bff6ff"), 0.5, null, true)
		Fx.debris(self, target, &"water", 12, Vector2.UP, 1.0, 4.0)


func _process(delta: float) -> void:
	_time += delta
	_fly = maxf(0.0, _fly - delta)
	_dip = move_toward(_dip, 0.0, delta * 3.5)
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(player):
		return
	var side := signf(target.x - player.global_position.x)
	side = 1.0 if side == 0.0 else side
	var hand := player.global_position + Vector2(7.0 * side, -15.0)
	var t := 1.0 - _fly / _fly_total
	var swing := lerpf(-1.9, 0.0, minf(1.0, t * 1.6))
	var tip := hand + Vector2(26.0 * side, -24.0).rotated(swing * side + (0.16 * side if _down else 0.0))
	draw_line(hand - Vector2(3.0 * side, -3.0), tip, Color("#2e1824"), 3.0)
	draw_line(hand - Vector2(3.0 * side, -3.0), tip, Color("#c08f57"), 1.0)
	var bob := target + Vector2(0, sin(_time * 2.6) * 1.0 + _dip * 3.0 + (5.0 if _down else 0.0))
	if _fly > 0.0:
		bob = tip.lerp(target, clampf((t - 0.35) / 0.65, 0.0, 1.0)) - Vector2(0, sin(clampf((t - 0.35) / 0.65, 0.0, 1.0) * PI) * 30.0)
	var points := PackedVector2Array()
	var slack := 2.0 if _down else 10.0
	for i in 9:
		var u := i / 8.0
		points.append((tip.lerp(bob, u) + Vector2(0, sin(u * PI) * slack)).round())
	draw_polyline(points, Color(1, 1, 1, 0.7), 1.0)
	bob = bob.round()
	if _down:
		draw_rect(Rect2(bob - Vector2(1, 5), Vector2(3, 2)), Color("#ff5a6e"))
		return
	draw_rect(Rect2(bob - Vector2(3, 5), Vector2(6, 7)), Color("#17101f"))
	draw_rect(Rect2(bob - Vector2(2, 4), Vector2(4, 3)), Color("#ff5a6e"))
	draw_rect(Rect2(bob - Vector2(2, 1), Vector2(4, 2)), Color.WHITE)
