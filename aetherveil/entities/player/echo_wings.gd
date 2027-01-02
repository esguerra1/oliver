class_name EchoWings
extends Cape
## Alas de los Nueve: nueve plumas de luz por ala, una por guardián liberado. Ocupan el sitio de la capa y se abren al correr.

const FEATHERS: int = 9
## Cada pluma lleva el color de su zona (Biomes).
static var _hues: Array[Color] = []

var _open: float = 0.5


func _ready() -> void:
	if _hues.is_empty():
		for id in Seals.all():
			_hues.append((Biomes.ALL[id].color as Color).lerp(Color.WHITE, 0.25))


func _process(delta: float) -> void:
	_time += delta
	var moving := 1.0 if visual._state in [&"run", &"dash"] else 0.35
	_open = lerpf(_open, moving, 1.0 - exp(-7.0 * delta))
	show_behind_parent = visual.facing.normalized().y > -0.35
	queue_redraw()


func _draw() -> void:
	var look := visual.facing.normalized() if visual.facing != Vector2.ZERO else Vector2.DOWN
	var root := Vector2(-look.x * 3.0, -31.0 - visual.lift)
	var beat := sin(_time * (2.4 + _open * 5.0)) * (0.07 + 0.1 * _open)
	for side: float in [-1.0, 1.0]:
		# De perfil, el ala de atrás se encoge.
		var near := 1.0 - 0.55 * maxf(0.0, side * look.x) - 0.2 * absf(look.x)
		for i in range(FEATHERS - 1, -1, -1):
			var t := i / float(FEATHERS - 1)
			var angle := lerpf(-1.05, 0.95, t) + beat * (1.0 - t) - 0.25 * _open * (1.0 - t)
			var long := (lerpf(33.0, 13.0, t) + sin(t * PI) * 5.0) * (0.82 + 0.18 * _open)
			var way := Vector2(cos(angle) * side * near, sin(angle))
			var from := root + Vector2(side * (2.0 + 2.0 * t), 3.0 * t)
			var hue: Color = _hues[i % _hues.size()]
			_feather(from, from + way * long, way.orthogonal(), hue)


func _feather(from: Vector2, to: Vector2, across: Vector2, hue: Color) -> void:
	var middle := from.lerp(to, 0.6)
	draw_colored_polygon(PackedVector2Array([from.round(), (middle + across * 3.4).round(), to.round(), (middle - across * 2.6).round()]), Color(hue.darkened(0.45), 0.5))
	draw_line(from.round(), to.round(), Color(hue, 0.9), 1.0)
	draw_rect(Rect2(to.round() - Vector2.ONE * 0.5, Vector2.ONE * 2.0), Color(hue.lightened(0.6), 0.75 + 0.25 * sin(_time * 4.0 + to.x)))
