class_name Flow
extends Node2D
## Lo que ondea: melenas de fuego, pelo, telas, colas, lianas. No está en las hojas de dibujos: cada mechón es una cadena de
## nudos con inercia que llega tarde, se pasa de largo y vuelve. Por eso nunca se repite y un cuerpo quieto sigue vivo.
## No conoce a quién lo lleva: cada cuadro recibe con follow() dónde están sus puntos de agarre.

## Un mechón. Las medidas van en píxeles de la hoja; `at` y `way` son [lado, alto, frente] del cuerpo.
class Lock:
	## Punto de agarre (el índice de la lista de follow) y su sitio respecto a él.
	var grip: int = 0
	var at: Vector3
	## Hacia dónde tiende en reposo.
	var way: Vector3
	var links: int = 6
	var link: float = 3.0
	## Ancho en la raíz y en la punta.
	var wide: float = 4.0
	var tip: float = 0.0
	## Cuánto tira hacia su postura (0 cuelga, 1 rígido), peso y temblor de llama.
	var stiff: float = 0.12
	var weight: float = 0.0
	var flicker: float = 0.0
	## Tonos de la raíz a la punta, y el del borde.
	var tones: Array[Color] = []
	var ink: Color = Color("#2e1824")
	## Arde o brilla por dentro; si no, es tela y lleva un pliegue oscuro.
	var glows: bool = false
	## Siempre por encima del cuerpo (una melena que nace en lo alto de la cabeza).
	var over: bool = false
	## Brasas o esporas que suelta la punta por segundo.
	var sparks: float = 0.0
	var points: PackedVector2Array
	var past: PackedVector2Array
	var depth: float = 0.0
	var seed: float = randf() * TAU
	## Lo que no cambia de un cuadro a otro: ancho de cada nudo, y por capa (borde, cuerpo, corazón) sus tonos y triángulos.
	var half: PackedFloat32Array
	var tints: Array[PackedColorArray] = []
	var index: PackedInt32Array
	var spots: Array[PackedVector2Array] = []

	func prepare() -> void:
		half.resize(links)
		for i in links:
			half[i] = lerpf(wide, tip, pow(float(i) / (links - 1), 1.0 if tip > 0.0 else 1.5)) * 0.5
		index.clear()
		for i in links - 1:
			index.append_array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3])
		tints.clear()
		spots.clear()
		for layer in 3:
			var row := PackedColorArray()
			for i in links - 1:
				var pick := float(i + 1) / links * tones.size() - (0.9 if layer == 2 else 0.0)
				var tone := ink if layer == 0 else tones[clampi(int(pick), 0, tones.size() - 1)]
				if layer == 2:
					tone = tone.darkened(0.28) if not glows else tone.lightened(0.35) if pick < 0.0 else tone
				for k in 4:
					row.append(tone)
			tints.append(row)
			var blank := PackedVector2Array()
			blank.resize((links - 1) * 4)
			spots.append(blank)

const STEP: float = 1.0 / 30.0
const KEEP: float = 0.84
const MAX_SPARKS: int = 14

## En gráficos bajos se calcula la mitad de veces.
static var thrift: bool = false

var locks: Array[Lock] = []
## Suelo, en píxeles por debajo del origen; las puntas se arrastran por él.
var ground: float = 2.0
## Brillo de golpe: todo de un color (0 nada, 1 entero).
var flash: float = 0.0
var flash_tint: Color = Color.WHITE
var _front: Node2D
var _clock: float = 0.0
var _time: float = randf() * 20.0
var _where: Vector2 = Vector2.INF
var _fresh: bool = true
var _grips: PackedVector2Array
var _ahead: Vector2 = Vector2.DOWN
## x, y, velocidad x, velocidad y, vida, tono: brasas sueltas.
var _sparks: Array[PackedFloat32Array] = []
var _spark_tone: Array[Color] = []


## Un mechón a partir de su ficha: `on` es el agarre; lo demás, campos de Lock con su nombre.
static func make(info: Dictionary, tones: Array[Color]) -> Lock:
	var lock := Lock.new()
	lock.grip = info.on
	for key: String in ["at", "way", "links", "link", "wide", "tip", "stiff", "weight", "flicker", "sparks", "glows", "over"]:
		if info.has(key):
			lock.set(key, info[key])
	lock.tones = tones
	if lock.glows:
		# El fuego no lleva línea negra: su borde es su propio tono más frío.
		lock.ink = tones[-1].darkened(0.25)
	return lock


## Este nodo dibuja lo que queda detrás del cuerpo; `front`, puesto por encima de él, lo que queda delante.
func _init() -> void:
	_front = Node2D.new()
	_front.name = "FlowFront"
	_front.draw.connect(_paint.bind(_front, true))


func front() -> Node2D:
	return _front


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_front) and not _front.is_inside_tree():
		_front.free()


## Un tirón: el golpe recibido, un salto, un rugido.
func kick(push: Vector2) -> void:
	for lock in locks:
		for i in range(1, lock.points.size()):
			lock.past[i] -= push * randf_range(0.6, 1.2) * i / lock.points.size()


## Cambia tonos exactos por otros (la furia de un jefe).
func recolor(from: PackedColorArray, to: PackedColorArray) -> void:
	for lock in locks:
		for i in lock.tones.size():
			for k in from.size():
				if lock.tones[i].is_equal_approx(from[k]):
					lock.tones[i] = to[k]
					break
		lock.half.clear()


## Cada cuadro: agarres en píxeles desde los pies y hacia dónde mira el cuerpo.
func follow(grips: PackedVector2Array, ahead: Vector2, delta: float) -> void:
	_grips = grips
	_ahead = ahead.normalized() if ahead != Vector2.ZERO else Vector2.DOWN
	_clock += delta
	var step := STEP * (2.0 if thrift else 1.0)
	if _clock < step and not _fresh:
		return
	if not _seen():
		_fresh = true
		return
	var here := global_position
	var unit := maxf(global_transform.get_scale().x, 0.01)
	var moved := (here - _where) / unit if _where != Vector2.INF else Vector2.ZERO
	if moved.length() > 70.0:
		_fresh = true
	_where = here
	var beat := minf(_clock, 0.1)
	_clock = 0.0
	_time += beat
	var air := 0.0 if WeatherManager.indoors or not is_inside_tree() else Wind.at(here.x)
	for lock in locks:
		_swing(lock, moved, air)
	_fresh = false
	_drift(beat, moved)
	queue_redraw()
	_front.queue_redraw()


## Lo que no se ve no se calcula; al volver, aparece ya en su sitio.
func _seen() -> bool:
	return is_visible_in_tree() and get_viewport_rect().grow(90.0).has_point(get_global_transform_with_canvas().origin)


## De [lado, alto, frente] a la pantalla, girando con el cuerpo.
func _flat(v: Vector3) -> Vector2:
	var level := _ahead * v.z + _ahead.orthogonal() * v.x
	return Vector2(level.x, level.y * 0.45 - v.y)


func _swing(lock: Lock, moved: Vector2, air: float) -> void:
	var root := _grips[lock.grip] + _flat(lock.at)
	# Lo de la espalda solo pasa por delante cuando el cuerpo la enseña.
	lock.depth = _ahead.y * lock.at.z
	var way := _flat(lock.way)
	# De frente o de espaldas, lo que va hacia atrás se ve corto: se acorta, pero no desaparece.
	var long := lock.link * clampf(way.length(), 0.55, 1.0)
	way = way.normalized()
	if _fresh or lock.points.size() != lock.links:
		lock.points.resize(lock.links)
		for i in lock.links:
			lock.points[i] = root + way * long * i
		lock.past = lock.points.duplicate()
	var points := lock.points
	var past := lock.past
	# Los puntos se guardan respecto a los pies: lo que avanza el cuerpo, ellos lo retroceden.
	for i in range(1, lock.links):
		points[i] -= moved
		past[i] -= moved
	points[0] = root
	for i in range(1, lock.links):
		var u := float(i) / (lock.links - 1)
		var speed := ((points[i] - past[i]) * KEEP).limit_length(9.0)
		past[i] = points[i]
		var wave := sin(_time * 5.5 - i * 0.9 + lock.seed)
		var spot := points[i] + speed + Vector2(air * 0.9 * u + wave * 0.28, lock.weight + wave * 0.1)
		spot += (points[i - 1] + way * long - spot) * lock.stiff
		var gap := spot - points[i - 1]
		spot = points[i - 1] + (gap.normalized() if gap.length_squared() > 0.001 else way) * long
		if spot.y > ground + lock.depth * 0.45:
			spot.y = ground + lock.depth * 0.45
		points[i] = spot
	lock.points = points
	lock.past = past
	if lock.sparks > 0.0 and _sparks.size() < MAX_SPARKS and not thrift and randf() < lock.sparks * STEP:
		var end := points[lock.links - 1]
		_sparks.append(PackedFloat32Array([end.x, end.y, randf_range(-6.0, 6.0) + air * 14.0, randf_range(-20.0, -9.0), randf_range(0.5, 1.1)]))
		_spark_tone.append(lock.tones[mini(1, lock.tones.size() - 1)])


func _drift(delta: float, moved: Vector2) -> void:
	for i in range(_sparks.size() - 1, -1, -1):
		var spark := _sparks[i]
		spark[0] += spark[2] * delta - moved.x
		spark[1] += spark[3] * delta - moved.y
		spark[4] -= delta
		_sparks[i] = spark
		if spark[4] <= 0.0:
			_sparks.remove_at(i)
			_spark_tone.remove_at(i)


func _draw() -> void:
	_paint(self, false)


## Todos los bordes, luego todos los cuerpos y al final los corazones: los mechones se ven como una sola masa.
func _paint(canvas: Node2D, front_side: bool) -> void:
	var item := canvas.get_canvas_item()
	var mine := locks.filter(func(lock: Lock) -> bool: return (lock.over or lock.depth > 1.5) == front_side and lock.points.size() > 1)
	for lock: Lock in mine:
		_shape(lock)
	for layer in 3:
		for lock: Lock in mine:
			var tints := lock.tints[layer]
			if flash > 0.0 and layer > 0:
				tints = PackedColorArray([])
				tints.resize(lock.tints[layer].size())
				tints.fill(flash_tint)
			RenderingServer.canvas_item_add_triangle_array(item, lock.index, lock.spots[layer], tints)
	if front_side:
		for i in _sparks.size():
			var spark := _sparks[i]
			canvas.draw_rect(Rect2(Vector2(spark[0], spark[1]).round(), Vector2.ONE * (2.0 if spark[4] > 0.7 else 1.0)), _spark_tone[i])


## Las tres cintas de un mechón alrededor de sus nudos.
func _shape(lock: Lock) -> void:
	if lock.half.size() != lock.links:
		lock.prepare()
	var ink := lock.spots[0]
	var body := lock.spots[1]
	var core := lock.spots[2]
	var inner := 0.5 if lock.glows else 0.22
	var last := lock.links - 1
	var old_ink: PackedVector2Array = [Vector2.ZERO, Vector2.ZERO]
	var old_body: PackedVector2Array = [Vector2.ZERO, Vector2.ZERO]
	var old_core: PackedVector2Array = [Vector2.ZERO, Vector2.ZERO]
	for n in last + 1:
		var at := lock.points[n]
		var run := lock.points[mini(n + 1, last)] - lock.points[maxi(n - 1, 0)]
		var cross := Vector2(run.y, -run.x).normalized()
		var wide := lock.half[n]
		if lock.flicker > 0.0:
			var u := float(n) / last
			wide *= 1.0 + lock.flicker * sin(u * 8.0 - _time * 11.0 + lock.seed) * sin(u * PI)
		var rim := cross * (wide + 1.0)
		# La punta se cierra con el borde, también cuando es ancha (telas).
		var end := at + run.normalized() if n == last else at
		var flat := cross * maxf(wide, 0.5)
		var thin := cross * maxf(wide * inner - 0.25, 0.0)
		if n > 0:
			var k := (n - 1) * 4
			ink[k] = old_ink[0]
			ink[k + 1] = old_ink[1]
			ink[k + 2] = end - rim
			ink[k + 3] = end + rim
			body[k] = old_body[0]
			body[k + 1] = old_body[1]
			body[k + 2] = at - flat
			body[k + 3] = at + flat
			core[k] = old_core[0]
			core[k + 1] = old_core[1]
			core[k + 2] = at - thin
			core[k + 3] = at + thin
		old_ink[0] = end + rim
		old_ink[1] = end - rim
		old_body[0] = at + flat
		old_body[1] = at - flat
		old_core[0] = at + thin
		old_core[1] = at - thin
	lock.spots[0] = ink
	lock.spots[1] = body
	lock.spots[2] = core
