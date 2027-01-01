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
## Hacia dónde huye el pez mientras pelea; 0 = no hay pelea.
var _flee: float = 0.0
var _swim: float = 0.0
var _splash: float = 0.0
## Lo pescado: salta del agua a las manos y se queda en alto.
var _trophy: Texture2D
var _rise: float = 0.0


func cast(seconds: float) -> void:
	_fly = seconds
	_fly_total = seconds
	_down = false
	_flee = 0.0
	_trophy = null


func nibble() -> void:
	_dip = 1.0


func sink(on: bool) -> void:
	_down = on
	if on:
		Fx.pulse(self, PulseFx.Kind.RING, target, 26.0, Color("#bff6ff"), 0.5, null, true)
		Fx.debris(self, target, &"water", 12, Vector2.UP, 1.0, 4.0)


## El pez tira hacia ese lado: el sedal lo sigue, la caña se dobla y salta agua.
func struggle(way: float) -> void:
	_flee = way
	if way != 0.0:
		_splash = 0.0


func hold_up(icon: Texture2D) -> void:
	_trophy = icon
	_rise = 0.0
	_flee = 0.0
	_down = false


func _process(delta: float) -> void:
	_time += delta
	_swim = lerpf(_swim, _flee * 17.0, 1.0 - exp(-5.0 * delta))
	_rise = minf(1.0, _rise + delta * 2.6)
	_splash -= delta
	if _flee != 0.0 and _splash <= 0.0:
		_splash = 0.28
		Fx.debris(self, target + Vector2(_swim, 0), &"water", 5, Vector2(_flee, -1.0), 0.8, 3.0)
	_fly = maxf(0.0, _fly - delta)
	_dip = move_toward(_dip, 0.0, delta * 3.5)
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(player):
		return
	var side := signf(target.x - player.global_position.x)
	side = 1.0 if side == 0.0 else side
	if _trophy != null:
		_draw_trophy(side)
		return
	var hand := player.global_position + Vector2(7.0 * side, -15.0)
	var t := 1.0 - _fly / _fly_total
	var swing := lerpf(-1.9, 0.0, minf(1.0, t * 1.6))
	var tip := hand + Vector2(26.0 * side, -24.0).rotated(swing * side + (0.16 * side if _down else 0.0) + _swim * 0.014)
	draw_line(hand - Vector2(3.0 * side, -3.0), tip, Color("#2e1824"), 3.0)
	draw_line(hand - Vector2(3.0 * side, -3.0), tip, Color("#c08f57"), 1.0)
	var bob := target + Vector2(_swim, sin(_time * 2.6) * 1.0 + _dip * 3.0 + (5.0 if _down else 0.0))
	if _fly > 0.0:
		bob = tip.lerp(target, clampf((t - 0.35) / 0.65, 0.0, 1.0)) - Vector2(0, sin(clampf((t - 0.35) / 0.65, 0.0, 1.0) * PI) * 30.0)
	var points := PackedVector2Array()
	var slack := 2.0 if _down else 10.0
	for i in 9:
		var u := i / 8.0
		points.append((tip.lerp(bob, u) + Vector2(0, sin(u * PI) * slack)).round())
	draw_polyline(points, Color(1, 1, 1, 0.7), 1.0)
	bob = bob.round()
	if _flee != 0.0:
		# La sombra del pez bajo el agua y la estela que deja.
		var ahead := bob + Vector2(_flee * 7.0, 1.0 + roundf(sin(_time * 11.0)))
		draw_rect(Rect2(ahead - Vector2(5, 1), Vector2(10, 3)), Color(0.02, 0.1, 0.22, 0.7))
		draw_rect(Rect2(ahead - Vector2(_flee * 7.0 + 1.0, 2.0 - roundf(sin(_time * 16.0))), Vector2(2, 4)), Color(0.02, 0.1, 0.22, 0.7))
		for i in 3:
			var age := fposmod(_time * 1.6 + i * 0.33, 1.0)
			draw_set_transform(bob - Vector2(_flee * age * 12.0, 0), 0.0, Vector2(1, 0.5))
			draw_arc(Vector2.ZERO, 3.0 + age * 9.0, 0, TAU, 14, Color(0.85, 1, 1, 0.7 * (1.0 - age)), 1.0)
			draw_set_transform(Vector2.ZERO)
	if _down:
		draw_rect(Rect2(bob - Vector2(1, 5), Vector2(3, 2)), Color("#ff5a6e"))
		return
	draw_rect(Rect2(bob - Vector2(3, 5), Vector2(6, 7)), Color("#17101f"))
	draw_rect(Rect2(bob - Vector2(2, 4), Vector2(4, 3)), Color("#ff5a6e"))
	draw_rect(Rect2(bob - Vector2(2, 1), Vector2(4, 2)), Color.WHITE)


## Del agua a las manos en un arco, y luego en alto, con destellos.
func _draw_trophy(side: float) -> void:
	var held := player.global_position + Vector2(8.0 * side, -15.0 + roundf(sin(_time * 4.0)))
	var t := _rise * _rise * (3.0 - 2.0 * _rise)
	var at := target.lerp(held, t) - Vector2(0, sin(_rise * PI) * 26.0)
	var size := 20.0
	draw_set_transform(at.round(), (1.0 - t) * 5.0 * side - 0.35 * side, Vector2(side, 1.0))
	draw_texture_rect(_trophy, Rect2(-size * 0.5, -size * 0.5, size, size), false)
	draw_set_transform(Vector2.ZERO)
	if _rise < 1.0:
		for i in 3:
			draw_rect(Rect2((at + Vector2((i - 1) * 5.0, 9.0 + i * 3.0)).round(), Vector2(1, 2)), Color(0.75, 0.96, 1.0, 1.0 - _rise))
