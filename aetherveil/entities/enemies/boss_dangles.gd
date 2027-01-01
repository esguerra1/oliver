class_name BossDangles
extends Node2D
## Lo que le cuelga a un jefe: cadenas con yunques, lianas, un ancla, cascabeles, prismas. Cada una es una cuerda con peso
## (integración de Verlet): llega tarde, se balancea y se arrastra por el suelo. No están en la hoja; por eso nunca se
## repiten igual. Una pieza dibuja lo que va delante del cuerpo y otra lo que va detrás.

## Cuerda: [lado, alto, frente] del cuerpo donde se agarra, largo, grosor, [contorno, tono, luz], qué lleva en la punta y cada
## cuántos eslabones asoma algo (una hoja, un eslabón claro). Los números van en píxeles de la hoja del jefe.
const ROPES: Dictionary[StringName, Array] = {
	&"moss_colossus": [
		{ "at": Vector3(-38, 62, 12), "long": 46, "thick": 2, "tones": ["#1c2a24", "#3f7a3c", "#8cc65c"], "tip": &"pod", "leaf": 2 },
		{ "at": Vector3(38, 60, 12), "long": 40, "thick": 2, "tones": ["#1c2a24", "#3f7a3c", "#8cc65c"], "tip": &"pod", "leaf": 2 },
		{ "at": Vector3(-20, 78, -16), "long": 54, "thick": 2, "tones": ["#1c2a24", "#35683a", "#6fae50"], "tip": &"", "leaf": 2 },
		{ "at": Vector3(22, 76, -16), "long": 58, "thick": 2, "tones": ["#1c2a24", "#35683a", "#6fae50"], "tip": &"pod", "leaf": 3 },
	],
	&"vulcanor": [
		{ "at": Vector3(-36, 56, 8), "long": 44, "thick": 3, "tones": ["#1a1418", "#6b5a58", "#c9b09a"], "tip": &"anvil", "leaf": 2 },
		{ "at": Vector3(36, 56, 8), "long": 38, "thick": 3, "tones": ["#1a1418", "#6b5a58", "#c9b09a"], "tip": &"hook", "leaf": 2 },
		{ "at": Vector3(0, 58, -20), "long": 56, "thick": 3, "tones": ["#1a1418", "#5c4c4c", "#a8907e"], "tip": &"anvil", "leaf": 2 },
	],
	&"dune_devourer": [
		{ "at": Vector3(-20, 62, 10), "long": 34, "thick": 3, "tones": ["#3c1830", "#b23a50", "#f0867a"], "tip": &"bell", "leaf": 0 },
		{ "at": Vector3(20, 60, 10), "long": 40, "thick": 3, "tones": ["#3c1830", "#b23a50", "#f0867a"], "tip": &"bell", "leaf": 0 },
		{ "at": Vector3(0, 66, -16), "long": 46, "thick": 3, "tones": ["#3c1830", "#96304a", "#e0685c"], "tip": &"bell", "leaf": 0 },
	],
	&"salt_leviathan": [
		{ "at": Vector3(-8, 62, 14), "long": 34, "thick": 3, "tones": ["#14202c", "#5d6c78", "#b4c6c8"], "tip": &"anchor", "leaf": 2 },
		{ "at": Vector3(-20, 74, -10), "long": 44, "thick": 2, "tones": ["#123028", "#3f7a4c", "#8cc67c"], "tip": &"", "leaf": 2 },
		{ "at": Vector3(18, 70, -10), "long": 50, "thick": 2, "tones": ["#123028", "#3f7a4c", "#8cc67c"], "tip": &"", "leaf": 2 },
	],
	&"crystal_oracle": [
		{ "at": Vector3(-34, 84, 4), "long": 30, "thick": 1, "tones": ["#3b2780", "#f3c64e", "#fff1a8"], "tip": &"prism", "leaf": 0 },
		{ "at": Vector3(34, 84, 4), "long": 38, "thick": 1, "tones": ["#3b2780", "#f3c64e", "#fff1a8"], "tip": &"prism", "leaf": 0 },
		{ "at": Vector3(-20, 70, 12), "long": 22, "thick": 1, "tones": ["#3b2780", "#f3c64e", "#fff1a8"], "tip": &"prism", "leaf": 0 },
		{ "at": Vector3(20, 70, 12), "long": 18, "thick": 1, "tones": ["#3b2780", "#f3c64e", "#fff1a8"], "tip": &"prism", "leaf": 0 },
	],
}
## Lo que va en la punta, dibujado a mano: una letra por píxel. `heavy`: cuánto manda su peso en la cuerda.
const TIPS: Dictionary[StringName, Dictionary] = {
	&"pod": { "heavy": 1.0, "ink": { "k": "#1c2a24", "a": "#8c3a86", "b": "#c25fa8", "c": "#ffd0e8", "g": "#8ff5e4" }, "rows": [
		"..kkk..", ".kbcbk.", "kabccbk", "kabbbbk", "kaabbak", ".kagak.", "..kgk..", "...k..."] },
	&"anvil": { "heavy": 3.0, "ink": { "k": "#1a1418", "a": "#3e3a4a", "b": "#6a6678", "c": "#b8b4c0", "g": "#ff7a2e" }, "rows": [
		"....kkk....", "...kcbk....", "kkkkkkkkkkk", "kccccccccck", "kbbbbbbbbk.", ".kkabbakk..", "...kabk....", "..kabbak...", ".kaabbaak..", ".kkgkgkkk.."] },
	&"hook": { "heavy": 2.0, "ink": { "k": "#1a1418", "a": "#6a6678", "b": "#b8b4c0" }, "rows": [
		"..kkk..", "..kbk..", "..kak..", "..kakk.", "..kabk.", "kk.kabk", "kbk.kak", "kabkabk", ".kaaak.", "..kkk.."] },
	&"bell": { "heavy": 1.6, "ink": { "k": "#42231c", "a": "#a4642d", "b": "#f3c64e", "c": "#fff1a8" }, "rows": [
		"...k...", "..kbk..", ".kbcbk.", ".kbcbk.", "kabcbak", "kaabbak", "kkkkkkk", "..kak..", "...k..."] },
	&"anchor": { "heavy": 3.0, "ink": { "k": "#14202c", "a": "#4a5a68", "b": "#8fa2ac", "c": "#a4642d" }, "rows": [
		".....kkk.....", "....kbkbk....", ".....kak.....", "..kkkkakkkk..", "..kbbbabbbk..", "..kkkkakkkk..", ".....kak.....", "kk...kak...kk", "kbk..kak..kbk", "kabk.kck.kbak", ".kaakkakkaak.", "..kkaacaakk..", "....kkkkk...."] },
	&"prism": { "heavy": 1.4, "ink": { "k": "#3b2780", "a": "#7f62c4", "b": "#c29cff", "c": "#f3e6ff", "g": "#8ff5e4" }, "rows": [
		"...k...", "..kck..", ".kbcgk.", ".kbcgk.", "kabcggk", "kabcbak", "kabcbak", ".kabak.", ".kabak.", "..kak..", "...k..."] },
}
const LINK: float = 6.0
const GRAVITY: float = 520.0
const DRAG: float = 2.6
const ROUNDS: int = 5

class Rope:
	var info: Dictionary
	var points: PackedVector2Array
	var past: PackedVector2Array
	var depth: float = 0.0
	var tones: Array[Color] = []
	var heavy: float = 1.0

static var _icons: Dictionary[StringName, ImageTexture] = {}

var _ropes: Array[Rope] = []
var _visual: EnemyVisual
var _behind: Node2D
var _still: float = 1.0
var _tall: float = 1.0
var _step: float = 0.0


## Se las cuelga a un jefe. Sin cuerdas para él, no hace nada.
static func hang(visual: EnemyVisual, id: StringName) -> BossDangles:
	if not ROPES.has(id):
		return null
	var all := BossDangles.new()
	all.name = "Dangles"
	all._visual = visual
	all._behind = Node2D.new()
	all._behind.draw.connect(all._draw_side.bind(all._behind, false))
	for info: Dictionary in ROPES[id]:
		var rope := Rope.new()
		rope.info = info
		for tone: String in info.tones:
			rope.tones.append(Color(tone))
		rope.heavy = TIPS[info.tip].heavy if info.tip != &"" else 1.0
		rope.points.resize(int(info.long / LINK) + 1)
		all._ropes.append(rope)
	visual.add_child(all._behind)
	visual.move_child(all._behind, 0)
	visual.add_child(all)
	return all


func _ready() -> void:
	draw.connect(_draw_side.bind(self, true))
	# Alto de pie: el primer dibujo del reposo.
	_still = maxf(1.0, -_visual._table[5])
	for rope in _ropes:
		var from := _grip(rope)
		for i in rope.points.size():
			rope.points[i] = from + Vector2(0, i * LINK)
		rope.past = rope.points.duplicate()


## Un golpe, un salto o un rugido las sacude.
func kick(way: Vector2) -> void:
	for rope in _ropes:
		for i in range(1, rope.points.size()):
			rope.past[i] -= way * randf_range(0.5, 1.2) * i / rope.points.size()


## Dónde se agarra ahora, en la pantalla: gira con el cuerpo y sube y baja con la pose.
func _grip(rope: Rope) -> Vector2:
	var at: Vector3 = rope.info.at
	var ahead := Vector2.from_angle(_visual._octant * PI / 4.0)
	var ground := ahead * at.z + ahead.orthogonal() * at.x
	rope.depth = ground.y
	return _visual.global_position + _visual.sprite.position + Vector2(ground.x, ground.y * 0.45 - at.y * _tall) * _visual.sprite.scale


func _process(delta: float) -> void:
	# La pose se mide por lo alto que es el dibujo: agachado, las cuerdas bajan con él.
	var high := -_visual.sprite.offset.y
	_tall = lerpf(_tall, clampf(high / _still, 0.25, 1.12), 1.0 - exp(-16.0 * delta))
	visible = _tall > 0.4 and _visual._appear > 0.5
	_behind.visible = visible
	# Paso fijo: el balanceo es el mismo en un celular lento.
	_step = minf(_step + delta, 0.05)
	while _step >= 1.0 / 60.0:
		_step -= 1.0 / 60.0
		for rope in _ropes:
			_swing(rope, 1.0 / 60.0)
	queue_redraw()
	_behind.queue_redraw()


func _swing(rope: Rope, delta: float) -> void:
	var points := rope.points
	var last := points.size() - 1
	var from := _grip(rope)
	# Un salto enorme es que lo han recolocado: la cuerda va con él, sin látigo.
	var jump := from - points[0]
	if jump.length() > 60.0:
		for i in points.size():
			points[i] += jump
			rope.past[i] += jump
	points[0] = from
	var keep := exp(-DRAG * delta)
	var floor_y := _visual.global_position.y + rope.depth * 0.45 + 3.0
	for i in range(1, points.size()):
		var speed := ((points[i] - rope.past[i]) * keep).limit_length(9.0)
		rope.past[i] = points[i]
		points[i] += speed + Vector2(0, GRAVITY * delta * delta)
		if points[i].y > floor_y:
			points[i] = Vector2(lerpf(points[i].x, rope.past[i].x, 0.6), floor_y)
	for turn in ROUNDS:
		for i in last:
			var gap := points[i + 1] - points[i]
			var off := gap.length() - LINK
			if absf(off) < 0.01:
				continue
			var fix := gap.normalized() * off
			if i == 0:
				points[1] -= fix
			else:
				# La punta pesa más que la cuerda: tira de ella.
				var share := 1.0 / (1.0 + rope.heavy) if i + 1 == last else 0.5
				points[i] += fix * (1.0 - share)
				points[i + 1] -= fix * share
	rope.points = points


func _draw_side(canvas: Node2D, front: bool) -> void:
	for rope in _ropes:
		if (rope.depth > -3.0) == front:
			_draw_rope(canvas, rope)


func _draw_rope(canvas: Node2D, rope: Rope) -> void:
	var thick := float(rope.info.thick)
	var every: int = rope.info.leaf
	var spots: PackedVector2Array = []
	for i in rope.points.size() - 1:
		for k in 4:
			spots.append(((rope.points[i].lerp(rope.points[i + 1], k / 4.0) - _visual.global_position) / _visual.scale).round())
	for at in spots:
		canvas.draw_rect(Rect2(at - Vector2.ONE * (floorf(thick / 2.0) + 1.0), Vector2.ONE * (thick + 2.0)), rope.tones[0])
	for i in spots.size():
		var at := spots[i] - Vector2.ONE * floorf(thick / 2.0)
		canvas.draw_rect(Rect2(at, Vector2.ONE * thick), rope.tones[1])
		if every > 0 and i % (every * 2) < every:
			canvas.draw_rect(Rect2(at, Vector2.ONE), rope.tones[2])
		if every > 0 and thick < 3.0 and i % 8 == 5:
			var side := 1.0 if i % 16 == 5 else -1.0
			canvas.draw_rect(Rect2(at + Vector2(side * 2.0 - 0.0, -1), Vector2(3, 2)), rope.tones[1])
			canvas.draw_rect(Rect2(at + Vector2(side * 3.0, -1), Vector2(1, 1)), rope.tones[2])
	if rope.info.tip != &"":
		var icon := _icon(rope.info.tip)
		canvas.draw_texture(icon, (spots[-1] - Vector2(icon.get_width() / 2.0, 1.0)).round())


static func _icon(tip: StringName) -> ImageTexture:
	if not _icons.has(tip):
		var rows: Array = TIPS[tip].rows
		var image := Image.create_empty(String(rows[0]).length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in String(rows[y]).length():
				var tone: String = TIPS[tip].ink.get(rows[y][x], "")
				if tone != "":
					image.set_pixel(x, y, Color(tone))
		_icons[tip] = ImageTexture.create_from_image(image)
	return _icons[tip]
