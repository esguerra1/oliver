class_name Cape
extends Node2D
## Capa de tela: una cadena de puntos que cuelga de los hombros y arrastra con el movimiento.

const LINKS: int = 5
const LINK: float = 4.2

var info: Dictionary
var visual: CharacterVisual
var _points: PackedVector2Array
var _before: PackedVector2Array
var _time: float = randf() * 9.0
var _clasp: Node2D


func _ready() -> void:
	_points.resize(LINKS)
	_reset()
	_clasp = Node2D.new()
	_clasp.draw.connect(func() -> void:
		if show_behind_parent:
			var middle := visual.facing.normalized() * Vector2(2.0, 0.0) + Vector2(0, -31.0 - visual.lift)
			var half := roundf(lerpf(6.0, 3.0, absf(visual.facing.normalized().x)))
			_clasp.draw_rect(Rect2((middle + Vector2(-half - 1.0, -1)).round(), Vector2(half * 2.0 + 2.0, 3)), Color("#17101f"))
			_clasp.draw_rect(Rect2((middle + Vector2(-half, 0)).round(), Vector2(half * 2.0, 1)), info.color)
			_clasp.draw_rect(Rect2((middle + Vector2(-1, -1)).round(), Vector2(2, 3)), info.trim))
	visual.add_child(_clasp)
	tree_exiting.connect(_clasp.queue_free)


func _reset() -> void:
	for i in LINKS:
		_points[i] = global_position + Vector2(0, -32 + i * LINK)
	_before = _points.duplicate()


func _process(delta: float) -> void:
	delta = minf(delta, 0.04)
	_time += delta
	var look := visual.facing.normalized() if visual.facing != Vector2.ZERO else Vector2.DOWN
	var unit := global_transform.get_scale().x
	var root := global_position + Vector2(-look.x * 3.0, -32.0 - visual.lift) * unit
	if root.distance_to(_points[0]) > 60.0 * unit:
		_reset()
	_points[0] = root
	var air := 0.0 if WeatherManager.indoors else Wind.at(global_position.x)
	var wind := Vector2(sin(_time * 2.6) * (34.0 + 50.0 * absf(air)) - look.x * 60.0 + air * 150.0, 0)
	for i in range(1, LINKS):
		var now := _points[i]
		_points[i] += (now - _before[i]) * 0.86 + (Vector2(0, 330) + wind * (i / 4.0)) * unit * delta * delta
		_before[i] = now
	for step in 3:
		for i in range(1, LINKS):
			var gap := _points[i] - _points[i - 1]
			var long := LINK * unit
			_points[i] = _points[i - 1] + (gap.normalized() if gap.length() > 0.01 else Vector2.DOWN) * long
	# De espaldas la capa tapa el cuerpo; de frente asoma por detrás.
	show_behind_parent = look.y > -0.35
	z_index = 0
	queue_redraw()


func _draw() -> void:
	var base: Color = info.color
	var look := visual.facing.normalized()
	var wide := lerpf(1.3 if show_behind_parent else 1.0, 0.7, absf(look.x))
	var local := PackedVector2Array()
	for point in _points:
		local.append(to_local(point).round())
	for i in LINKS - 1:
		var a := (5.0 + i * 1.5) * wide
		var b := (6.5 + i * 1.5) * wide
		var shade := base.darkened(0.12 + 0.07 * i) if show_behind_parent else base.darkened(0.05 * i)
		_strip(local[i], local[i + 1], a + 1.0, b + 1.0, Color("#17101f"))
		_strip(local[i], local[i + 1], a, b, shade)
		_strip(local[i], local[i + 1], a * 0.34, b * 0.34, base.lightened(0.16))
	var last := local[LINKS - 1]
	var hem := (6.5 + (LINKS - 2) * 1.5) * wide
	var lay := (last - local[LINKS - 2]).orthogonal().normalized() * hem
	draw_line(last - lay, last + lay, info.trim, 2.0)
	if info.has("stars"):
		for i in 5:
			var at := local[1 + i % 3] + Vector2(sin(i * 2.4) * 5.0 * wide, i % 2)
			draw_rect(Rect2(at.round(), Vector2.ONE), Color(1, 1, 1, 0.35 + 0.65 * absf(sin(_time * 1.7 + i * 1.3))))
	# El borde arde y suelta chispas.
	if info.has("embers"):
		for i in 7:
			var life := fposmod(_time * 0.9 + i * 0.37, 1.0)
			var at := last + lay * sin(i * 2.4) + Vector2(sin(_time * 3.0 + i) * 2.0, -life * 15.0)
			draw_rect(Rect2(at.round(), Vector2.ONE * (2.0 if life < 0.4 else 1.0)), Color((info.trim as Color).lerp(Color("#ffe9a0"), 1.0 - life), 1.0 - life))
	# Tablillas con los nombres que alguien llevaba a cuestas.
	if info.has("tags"):
		for i in 4:
			var at := (local[1 + i % 3] + Vector2((-4.5 + i * 3.0) * wide, sin(_time * 2.0 + i) * 0.8)).round()
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(4, 6)), Color("#17101f"))
			draw_rect(Rect2(at, Vector2(2, 4)), info.trim)
			draw_rect(Rect2(at + Vector2(0, 1), Vector2(2, 1)), Color("#8a5a48"))
	if info.has("glow") or info.has("embers"):
		draw_line(last - lay - Vector2(0, 2), last + lay - Vector2(0, 2), Color((info.trim as Color).lightened(0.4), 0.5 + 0.5 * sin(_time * 4.0)), 1.0)
	# El broche: de frente es lo que más se ve.
	if show_behind_parent and _clasp != null:
		_clasp.queue_redraw()


func _strip(from: Vector2, to: Vector2, a: float, b: float, color: Color) -> void:
	if to.y - from.y < 0.5 and absf(to.x - from.x) < 0.5:
		return
	var side := (to - from).orthogonal().normalized()
	if side.x > 0.0:
		side = -side
	draw_primitive(PackedVector2Array([from + side * a, from - side * a, to - side * b, to + side * b]), PackedColorArray([color, color, color, color]), PackedVector2Array())
