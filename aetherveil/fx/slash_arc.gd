class_name SlashArc
extends Node2D
## Tajo en media luna: la punta recorre el arco en un suspiro y la cola la persigue y se afina.
## Sigue al personaje que golpea. Si alcanza algo, freeze() lo detiene (hitstop).

const POINTS: int = 20

var radius: float = 50.0
var thickness: float = 15.0
## Apertura en radianes y sentido (+1 horario, -1 antihorario).
var arc: float = 2.6
var side: float = 1.0
var color: Color = Color("#7ff0e0")
var core: Color = Color.WHITE
## Un remate vertical: la media luna cae de arriba abajo delante del personaje.
var overhead: bool = false
var sweep_time: float = 0.10
var fade_time: float = 0.15
var follow: Node2D
## Temple del arma: 1 (+3) añade una segunda hoja por fuera; 2 (+5), otra y chispas en la punta.
var tier: int = 0
var height: float = 14.0

var _time: float = 0.0
var _hold: float = 0.0
var _points := PackedVector2Array()
var _tints := PackedColorArray()
var _index := PackedInt32Array()


func freeze(seconds: float) -> void:
	_hold = maxf(_hold, seconds)


func _process(delta: float) -> void:
	if is_instance_valid(follow):
		global_position = follow.global_position - Vector2(0.0, height)
	if _hold > 0.0:
		_hold -= delta
		return
	_time += delta
	if _time >= sweep_time + fade_time:
		queue_free()
	queue_redraw()


## El final va a saltos, como dibujado a mano: 0, 1/4, 1/2 y 3/4.
static func stepped(t: float) -> float:
	return minf(floorf(clampf(t, 0.0, 1.0) * 4.0) / 4.0, 0.75)


func _draw() -> void:
	var head := 1.0 - pow(1.0 - clampf(_time / sweep_time, 0.0, 1.0), 2.0)
	var fade := clampf((_time - sweep_time * 0.6) / (fade_time + sweep_time * 0.4), 0.0, 1.0)
	var tail := fade * fade * 0.9
	if head - tail < 0.02:
		return
	# No se transparenta: adelgaza y se deshace en hilos. Así se lee igual sobre suelo claro y oscuro.
	var step := stepped(fade)
	var wide := thickness * (1.0 - step * 0.75)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45 if overhead else 1.0))
	_crescent(tail, head, radius + 1.0, wide + 2.5, color.darkened(0.45))
	_crescent(tail, head, radius, wide, color)
	_crescent(lerpf(tail, head, 0.22), head, radius, wide * 0.5, color.lerp(core, 0.55))
	if step < 0.5:
		_crescent(lerpf(tail, head, 0.5), head, radius, wide * 0.24, core)
	# Hilos por dentro: llegan tarde, y más tarde cuanto más cerca de la mano.
	for i in 3:
		var late := head - 0.10 - 0.09 * i
		var inner := radius - thickness * (0.95 + i * 0.3)
		_crescent(lerpf(tail, late, 0.15 * i), late, inner, 1.2, color.darkened(0.12 * i))
	for i in tier:
		# Hojas gemelas, finas y algo retrasadas: se ve que el arma ha crecido sin tapar el golpe.
		var late := maxf(tail, head - 0.10 * (i + 1))
		_crescent(lerpf(tail, late, 0.35), late, radius + 7.0 + i * 6.0, wide * 0.28, color.lerp(core, 0.5 - i * 0.25))
	_flush()
	if tier >= 2 and head < 0.98:
		var tip := Vector2.from_angle((head - 0.5) * arc * side) * radius
		for i in 3:
			draw_rect(Rect2((tip + Vector2(randf_range(-7, 7), randf_range(-7, 7))).round(), Vector2(2, 2)), core)


## Apunta una media luna; _flush las pinta todas de una vez, que en el celular cuesta como una sola.
func _crescent(from: float, to: float, outer: float, wide: float, tint: Color) -> void:
	if to - from < 0.02:
		return
	for i in POINTS + 1:
		var t := float(i) / POINTS
		var way := Vector2.from_angle((lerpf(from, to, t) - 0.5) * arc * side)
		# Fina en la cola y en la punta, gruesa tras la cabeza.
		var w := wide * sin(PI * pow(t, 1.6)) + 0.6
		if i > 0:
			var at := _points.size()
			_index.append_array([at - 2, at, at + 1, at - 2, at + 1, at - 1])
		_points.append(way * outer)
		_points.append(way * (outer - w))
		_tints.append(tint)
		_tints.append(tint)


func _flush() -> void:
	if not _index.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _index, _points, _tints)
	_points.clear()
	_tints.clear()
	_index.clear()
