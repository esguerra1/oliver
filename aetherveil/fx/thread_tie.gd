class_name ThreadTie
extends Node2D
## Un hilo tenso entre dos cosas: un jugador y otro, un huso y Maitehk, el telar y su cuerpo. Cada extremo es un nodo o un punto.
## Vive en Fx.over, así que cada pantalla pinta el suyo. Al cortarse, los dos cabos saltan.

const SAG: float = 9.0

var left: float = 1.0
var tone: Color = Color("#ff5a48")
## Altura de cada extremo sobre el suelo.
var lift := Vector2(18, 18)

var _ends: Array = []
var _age: float = 0.0
var _cut: float = -1.0
var _last: PackedVector2Array = [Vector2.ZERO, Vector2.ZERO]


static func spawn(context: Node, a: Variant, b: Variant, seconds: float, color: Color, p_lift := Vector2(18, 18)) -> ThreadTie:
	var layer := Fx.over(context)
	if layer == null:
		return null
	var tie := ThreadTie.new()
	tie._ends = [a, b]
	tie.left = seconds
	tie.tone = color
	tie.lift = p_lift
	layer.add_child(tie)
	return tie


func cut() -> void:
	if _cut >= 0.0:
		return
	_cut = 0.0
	for at in _last:
		Fx.debris(self, at, &"spark", 5, Vector2.ZERO, 1.2, 6.0)


func _process(delta: float) -> void:
	_age += delta
	left -= delta
	for i in 2:
		var end: Variant = _ends[i]
		if end is Vector2:
			_last[i] = end - Vector2(0, lift[i])
		elif is_instance_valid(end) and (not end is Enemy or (end as Enemy).is_alive()):
			_last[i] = (end as Node2D).global_position - Vector2(0, lift[i])
		else:
			cut()
	if left <= 0.0:
		cut()
	if _cut >= 0.0:
		_cut += delta * 3.0
		if _cut >= 1.0:
			queue_free()
	queue_redraw()


func _draw() -> void:
	var a := _last[0]
	var b := _last[1]
	var way := b - a
	var side := way.orthogonal().normalized()
	if _cut >= 0.0:
		# Dos cabos que se recogen.
		for end: Array in [[a, way], [b, -way]]:
			var points: PackedVector2Array = []
			for i in 9:
				var t := i / 8.0
				points.append((end[0] + end[1] * 0.5 * t * (1.0 - _cut) + side * sin(t * 9.0 + _cut * 8.0) * 9.0 * _cut).round())
			draw_polyline(points, Color(tone, 1.0 - _cut), 1.0)
		return
	var line: PackedVector2Array = []
	var shown := minf(1.0, _age * 5.0)
	for i in 13:
		var t := i / 12.0 * shown
		line.append((a + way * t + Vector2(0, SAG * sin(PI * t)) + side * sin(_age * 42.0 + t * 7.0) * 1.3 * sin(PI * t)).round())
	draw_polyline(line, Color("#1c0810"), 3.0)
	draw_polyline(line, tone, 1.0)
	# Un brillo que corre por el hilo.
	var spot := line[int(fposmod(_age * 14.0, 12.0))]
	draw_rect(Rect2(spot - Vector2.ONE, Vector2(2, 2)), Color("#fff4e0"))
