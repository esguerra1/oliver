class_name Opening
extends Control
## La entrada: unos veinte segundos que cuentan por qué el mundo está así, y terminan con tu personaje abriendo los ojos.
## Son tres cuadros pintados por capas (tools/story/build_opening.py) con gente del juego en silueta, y las tres primeras frases del
## prólogo con su voz. Se salta con un botón o una tecla; se vuelve a ver desde la Guía.

const SCENE: StringName = &"prologue"
## Cuántas frases del prólogo cuenta: en la plaza, Lyra sigue desde la siguiente.
const LINES: int = 3
const WIDE: float = 720.0
const BAR: float = 26.0
const FADE: float = 0.55
## Lo que tardan los párpados en abrirse.
const LIDS: float = 2.3
const SKIP := Rect2(0, 6, 62, 20)
const SKIP_EDGE: float = 8.0
const DARK := Color("#07050f")
const SHADE := Color(0.045, 0.04, 0.10)
## time: lo que dura, con su frase. pan: desde y hasta dónde pasea la cámara. layers: [dibujo, cuánto la sigue].
## people: [quién, sitio, tamaño, tinte, mira hacia].
const CUTS: Array[Dictionary] = [
	{ "time": 7.0, "pan": [-34.0, 26.0], "layers": [[&"valley_back", 0.3], [&"valley_mid", 0.6]], "front": &"valley_front", "people": [
		[&"noctalid", Vector2(318, 217), 1.0, SHADE, Vector2.UP], [&"mycelid", Vector2(360, 216), 0.65, SHADE, Vector2.UP], [&"galid", Vector2(400, 217), 1.0, SHADE, Vector2.UP],
	] },
	{ "time": 4.9, "pan": [18.0, -6.0], "layers": [[&"table_back", 0.75]], "front": &"table_front", "people": [
		[&"cinderforged", Vector2(150, 224), 2.0, Color(0.66, 0.44, 0.36), Vector2.DOWN], [&"mycelid", Vector2(236, 224), 2.0, Color(0.8, 0.56, 0.44), Vector2.DOWN],
		[&"galid", Vector2(486, 224), 2.0, Color(0.8, 0.56, 0.44), Vector2.DOWN], [&"noctalid", Vector2(572, 224), 2.0, Color(0.66, 0.44, 0.36), Vector2.DOWN],
	] },
	{ "time": 7.3, "pan": [0.0, 0.0], "layers": [[&"tear_back", 0.5]], "front": &"tear_front", "people": [] },
]
## Gente sin nombre: aquí no sale ningún vecino ni se ve quién rasgó el Velo (docs/biblia.md lo guarda).
## Los que vuelven por la grieta: [quién, dónde se paran, cuándo salen].
const BACK: Array[Array] = [
	[&"galid", Vector2(284, 232), 2.9], [&"mycelid", Vector2(436, 233), 3.3], [&"cinderforged", Vector2(234, 231), 3.8], [&"noctalid", Vector2(486, 231), 4.2], [&"mycelid", Vector2(186, 233), 4.7],
]
const TEAR := Vector2(360, 128)
const TEAR_AT: float = 1.5
const ECHO := Color("#8ff5e4")
## Ancho de cada hilo del Velo, y cuántas veces por segundo se repinta la luz: es pixel art, más no se nota y en un celular pesa.
const COLUMN: float = 4.0
const LIGHT_FPS: float = 20.0

## Todavía se está viendo: no se juega.
var playing: bool = false

var _cut: int = -1
var _time: float = 0.0
var _age: float = 0.0
var _lids: float = -1.0
var _wakes: bool = false
var _rows: PackedStringArray = []
var _stage: Control
var _light: Control
var _front: Control
var _over: Control
var _crowd: Node2D
var _flakes: Array[Vector3] = []
var _light_wait: float = 0.0
var _lit_cut: int = -1
var _strip: PackedVector2Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _tones: PackedColorArray = [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]
var _blank: PackedVector2Array = []
## Los cuadros cargados, solo mientras se ven.
var _arts: Dictionary[StringName, Texture2D] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_stage = _sheet(_draw_stage)
	_light = _sheet(_draw_light)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = add
	_crowd = Node2D.new()
	add_child(_crowd)
	_front = _sheet(_draw_front)
	_over = _sheet(_draw_over)
	for i in 70:
		_flakes.append(Vector3(randf(), randf(), randf_range(0.5, 1.0)))
	hide()


func _sheet(paint: Callable) -> Control:
	var sheet := Control.new()
	sheet.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sheet.mouse_filter = MOUSE_FILTER_IGNORE
	sheet.draw.connect(paint)
	add_child(sheet)
	return sheet


## `story`: los cuadros; sin ellos, solo los párpados. `wakes`: al final se abren los ojos (en el repaso de la Guía, no).
func play(story: bool, wakes: bool = true) -> void:
	_wakes = wakes
	_lids = -1.0
	_cut = -1
	show()
	if not story:
		_open_eyes()
		return
	playing = true
	mouse_filter = MOUSE_FILTER_STOP
	Sfx.music(&"menu")
	_next()


func skip() -> void:
	if playing:
		Sfx.play(&"ui", -8.0)
		_finish()


## Se corta del todo (un viaje).
func stop() -> void:
	if visible:
		_wakes = false
		_finish()


func _next() -> void:
	_cut += 1
	_time = 0.0
	_empty()
	if _cut >= CUTS.size():
		_finish()
		return
	for who: Array in CUTS[_cut].people:
		_bring(who[0], who[1], who[2], who[3], who[4])
	if _cut == 2:
		for who in BACK:
			_bring(who[0], who[1], 1.0, Color(0.55, 1.1, 1.25, 0.0), Vector2.DOWN)
	_rows = CrispText.wrap(Scenes.ALL[SCENE].lines[_cut][1], minf(size.x - 60.0, 400.0))
	Sfx.hush_voice()
	Sfx.voice(Scenes.voice(SCENE, _cut))


func _bring(who: StringName, at: Vector2, grow: float, tone: Color, facing: Vector2) -> void:
	var body := CharacterVisual.portrait(who)
	body.position = at
	body.scale = Vector2.ONE * grow
	body.modulate = tone
	body.facing = facing
	_crowd.add_child(body)


func _empty() -> void:
	for body in _crowd.get_children():
		_crowd.remove_child(body)
		body.queue_free()


func _finish() -> void:
	_empty()
	_cut = -1
	Sfx.hush_voice()
	if GameMap.of(self) != null:
		Sfx.music(GameMap.of(self).music)
	if _wakes:
		_open_eyes()
	else:
		_close()


func _open_eyes() -> void:
	_lids = 0.0
	playing = false
	mouse_filter = MOUSE_FILTER_IGNORE


func _close() -> void:
	_arts.clear()
	playing = false
	_lids = -1.0
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()


func _skip_box() -> Rect2:
	return Rect2(size.x - SKIP.size.x - SKIP_EDGE - SafeArea.right, SKIP.position.y + SafeArea.top, SKIP.size.x, SKIP.size.y)


func _gui_input(event: InputEvent) -> void:
	var at := Vector2.INF
	if event is InputEventMouseButton and event.pressed:
		at = event.position
	elif event is InputEventScreenTouch and event.pressed:
		at = event.position
	if at == Vector2.INF:
		return
	accept_event()
	if _skip_box().grow(8).has_point(at):
		skip()


func _unhandled_key_input(event: InputEvent) -> void:
	if playing and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		if (event as InputEventKey).keycode in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE]:
			skip()


func _process(delta: float) -> void:
	if not visible:
		return
	# Un tirón de carga no se come la escena.
	delta = minf(delta, 0.05)
	_age += delta
	if _lids >= 0.0:
		_lids += delta
		if _lids >= LIDS:
			_close()
	elif _cut >= 0:
		_time += delta
		if _time >= CUTS[_cut].time:
			_next()
		_act(delta)
	_light_wait -= delta
	if _light_wait <= 0.0 or _cut != _lit_cut:
		_light_wait = 1.0 / LIGHT_FPS
		_lit_cut = _cut
		_light.queue_redraw()
	for sheet in [_stage, _front, _over]:
		sheet.queue_redraw()


## La gente del último cuadro: salen de la luz y caminan hasta su sitio.
func _act(delta: float) -> void:
	if _cut < 0:
		return
	_crowd.position = Vector2(_shift(1.0), _rise())
	if _cut != 2:
		return
	if _time >= TEAR_AT and _time - delta < TEAR_AT:
		Sfx.play(&"break", -2.0, Vector2.INF, 0.5)
		Sfx.play(&"gate", -4.0)
	for i in BACK.size():
		var body: CharacterVisual = _crowd.get_child(i)
		var t := clampf((_time - float(BACK[i][2])) / 1.5, 0.0, 1.0)
		var from := TEAR + Vector2(0, 78)
		body.position = from.lerp(BACK[i][1], ease(t, 0.6)).round()
		body.modulate.a = minf(t * 3.0, 0.92)
		body.scale = Vector2.ONE * lerpf(0.6, 1.0, t)
		body.facing = Vector2(signf(body.position.x - TEAR.x), 0.4) if t < 1.0 else Vector2.DOWN
		body.set_state(&"run" if t > 0.0 and t < 1.0 else &"idle")


# --- Dibujo ---------------------------------------------------------------------------------------------

func _pan() -> float:
	var cut := CUTS[_cut]
	return lerpf(cut.pan[0], cut.pan[1], _time / float(cut.time))


## El dibujo es más ancho que la pantalla; cada capa sigue a la cámara según lo lejos que esté.
func _shift(follow: float) -> float:
	return roundf((size.x - WIDE) * 0.5 + _pan() * follow)


## En pantallas más altas el dibujo va centrado, y las bandas tapan lo que sobre.
func _rise() -> float:
	return roundf((size.y - 270.0) * 0.5)


func _art(id: StringName) -> Texture2D:
	if not _arts.has(id):
		_arts[id] = load("res://assets/story/%s.png" % id)
	return _arts[id]


func _draw_stage() -> void:
	if _cut < 0:
		return
	_stage.draw_rect(Rect2(Vector2.ZERO, size), DARK)
	for layer: Array in CUTS[_cut].layers:
		_stage.draw_texture(_art(layer[0]), Vector2(_shift(layer[1]), _rise()))
	if _cut == 1:
		# Nieva al otro lado del cristal.
		for flake in _flakes:
			var x := 313.0 + fmod(flake.x * 94.0 + sin(_age * 0.8 + flake.y * 9.0) * 5.0 + 94.0, 94.0)
			var y := 51.0 + fmod(flake.y * 70.0 + _age * 13.0 * flake.z, 70.0)
			if absf(x - 360.5) > 2.0 and absf(y - 85.5) > 2.0:
				_stage.draw_rect(Rect2(roundf(x) + _shift(0.75), roundf(y) + _rise(), 1, 1), Color(0.82, 0.9, 1.0, flake.z))


func _draw_light() -> void:
	match _cut:
		0: _draw_veil()
		1: _draw_candles()
		2: _draw_tear()


## El Velo: cortinas de luz, y las almas que suben hasta él.
func _draw_veil() -> void:
	var left := _shift(0.35)
	for band in 3:
		var tone: Color = [Color("#3b2a78"), Color("#2a5f8a"), Color("#5f3a9a")][band]
		for i in int(WIDE / COLUMN):
			var x := i * COLUMN
			if left + x > size.x or left + x + COLUMN < 0.0:
				continue
			var wave := sin(x * 0.011 + _age * 0.35 + band * 2.1) * 16.0 + sin(x * 0.027 - _age * 0.5 + band) * 8.0
			var tall := 78.0 + 20.0 * sin(x * 0.05 + _age * 0.9 + band * 1.3) + 8.0 * sin(x * 0.21 + band)
			var power := maxf(0.38 + 0.24 * sin(x * 0.018 - _age * 0.6 + band * 1.7), 0.06)
			var top := roundf(38.0 + band * 15.0 + wave) + _rise()
			_strip[0] = Vector2(left + x, top)
			_strip[1] = Vector2(left + x + COLUMN, top)
			_strip[2] = Vector2(left + x + COLUMN, roundf(top + tall))
			_strip[3] = Vector2(left + x, _strip[2].y)
			_tones[0] = Color(tone, power)
			_tones[1] = _tones[0]
			_tones[2] = Color(tone, 0.0)
			_tones[3] = _tones[2]
			_light.draw_primitive(_strip, _tones, _blank)
	for i in 4:
		var t := clampf((_time - 0.5 - i * 0.9) / 4.2, 0.0, 1.0)
		if t <= 0.0 or t >= 1.0:
			continue
		var start := Vector2([356, 300, 430, 250][i], [206, 214, 212, 214][i])
		var at := start + Vector2(sin(t * 7.0 + i) * 9.0, -152.0 * ease(t, 1.5))
		_soul(Vector2(_shift(1.0), _rise()) + at.round(), sin(t * PI))


func _soul(at: Vector2, power: float) -> void:
	for ring: Array in [[9.0, 0.10], [5.0, 0.24], [2.5, 0.9]]:
		_light.draw_circle(at, ring[0], Color(ECHO, float(ring[1]) * power))
	for i in 5:
		_light.draw_rect(Rect2(at + Vector2(roundf(sin(_age * 3.0 + i) * 2.0), 4 + i * 4), Vector2(1, 2)), Color(ECHO, (0.6 - i * 0.11) * power))


func _draw_candles() -> void:
	for x: float in [196.5, 524.5]:
		var at := Vector2(_shift(1.0) + x, 180.0 + _rise())
		var beat := 1.0 + 0.08 * sin(_age * 9.0 + x) + 0.05 * sin(_age * 23.0)
		for ring: Array in [[62.0, 0.05], [40.0, 0.07], [20.0, 0.12]]:
			_light.draw_circle(at, float(ring[0]) * beat, Color(1.0, 0.62, 0.25, ring[1]))
		_light.draw_rect(Rect2((at + Vector2(-1.5, -3)).round(), Vector2(3, 6)), Color("#ffb84d"))
		_light.draw_rect(Rect2((at + Vector2(-0.5, -6.0 * beat)).round(), Vector2(1, 5)), Color("#fff2c0"))


## La rasgadura: un filo de luz quebrado que se abre de arriba abajo.
func _draw_tear() -> void:
	var open := clampf((_time - TEAR_AT) / 0.9, 0.0, 1.0)
	if open <= 0.0:
		return
	var at := Vector2(_shift(1.0), _rise()) + TEAR
	var wide := ease(open, 3.0) * (1.0 + 0.05 * sin(_age * 5.0))
	for shell: Array in [[3.4, Color("#2c1f63"), 0.5], [2.1, Color("#4b35a0"), 0.6], [1.35, Color("#5fc6dc"), 0.55], [0.8, Color("#eafffb"), 1.0]]:
		var tone := Color(shell[1], shell[2])
		var left_was := Vector2.ZERO
		var right_was := Vector2.ZERO
		for i in 15:
			var v := i / 14.0
			var y := lerpf(-112.0, 100.0, v) * minf(1.0, open * 1.5)
			var swell := sin(v * PI)
			var lean := (5.0 if i % 3 == 0 else -4.0) * swell
			var half := maxf((21.0 + (4.0 if i % 2 == 0 else -2.0)) * swell * wide * float(shell[0]), 0.6)
			var left := (at + Vector2(lean - half, y)).round()
			var right := (at + Vector2(lean + half, y)).round()
			if i > 0:
				_light.draw_primitive([left_was, right_was, right], [tone, tone, tone], [])
				_light.draw_primitive([left_was, right, left], [tone, tone, tone], [])
			left_was = left
			right_was = right
	# Jirones del Velo que salen volando.
	for i in _flakes.size():
		var flake := _flakes[i]
		var t := fmod(_age * 0.34 * flake.z + flake.x, 1.0)
		var spot := at + Vector2.from_angle(flake.y * TAU) * Vector2(190, 118) * t
		_light.draw_rect(Rect2(spot.round(), Vector2(2, 1)), Color(ECHO, (1.0 - t) * 0.8 * open))


func _draw_front() -> void:
	if _cut >= 0:
		_front.draw_texture(_art(CUTS[_cut].front), Vector2(_shift(1.0), _rise()))


func _draw_over() -> void:
	if _lids >= 0.0:
		_draw_lids()
		return
	if _cut < 0:
		return
	var total: float = CUTS[_cut].time
	var dark := maxf(1.0 - _time / FADE, 1.0 - (total - _time) / FADE)
	# Cuando se abre la grieta, todo se vuelve blanco un instante.
	if _cut == 2:
		var flash := clampf(1.0 - absf(_time - TEAR_AT - 0.75) / 0.22, 0.0, 1.0)
		_over.draw_rect(Rect2(Vector2.ZERO, size), Color(0.86, 1.0, 0.98, flash * 0.55))
	_over.draw_rect(Rect2(Vector2.ZERO, size), Color(DARK, clampf(dark, 0.0, 1.0)))
	var tall := maxf(BAR, _rise() + 2.0)
	_over.draw_rect(Rect2(0, 0, size.x, tall), DARK)
	_over.draw_rect(Rect2(0, size.y - tall - 16.0, size.x, tall + 16.0), DARK)
	var words := clampf(minf(_time - 0.15, total - _time) * 4.0, 0.0, 1.0)
	var top := size.y - SafeArea.bottom * 0.5 - 21.0 - (_rows.size() - 1) * CrispText.LINE * 0.5
	for i in _rows.size():
		CrispText.draw(_over, Vector2(roundf(size.x * 0.5), roundf(top + i * CrispText.LINE)), _rows[i], Color(UiKit.TEXT, words), 0.5)
	var box := _skip_box()
	_over.draw_rect(box, Color("#4a3f78"))
	_over.draw_rect(box.grow(-1), Color("#17122a"))
	CrispText.draw(_over, Vector2(box.get_center().x, box.position.y + 14.0), "Saltar", UiKit.DIM, 0.5)


## Dos parpadeos y se abren.
func _draw_lids() -> void:
	var t := _lids
	var open := 0.0
	if t < 1.1:
		open = 0.22 * sin(clampf((t - 0.3) / 0.8, 0.0, 1.0) * PI)
	else:
		open = ease(clampf((t - 1.25) / (LIDS - 1.25), 0.0, 1.0), 2.0) * 1.35
	var half := size * 0.5
	for lid: Array in [[1.0, 1.0], [1.16, 0.55]]:
		for side: float in [-1.0, 1.0]:
			var points := PackedVector2Array([Vector2(0, half.y + side * (half.y + 2.0))])
			for i in 25:
				var x := size.x * i / 24.0
				var arch := 1.0 - pow(absf(x - half.x) / (half.x * 1.25), 2.0)
				points.append(Vector2(x, half.y + side * minf(half.y * open * arch * float(lid[0]) - (0.5 if open <= 0.0 else 0.0), half.y + 2.0)).round())
			points.append(Vector2(size.x, half.y + side * (half.y + 2.0)))
			if absf(points[13].y - points[0].y) > 1.0:
				_fill(points, side, half.y, Color(DARK, lid[1]))


## Columnas de 1 a 1: un polígono que se toca a sí mismo no se puede rellenar.
func _fill(points: PackedVector2Array, side: float, middle: float, tone: Color) -> void:
	var edge := middle + side * (middle + 2.0)
	for i in range(1, points.size() - 2):
		var a := points[i]
		var b := points[i + 1]
		if absf(a.y - edge) < 0.5 and absf(b.y - edge) < 0.5:
			continue
		_over.draw_primitive([Vector2(a.x, edge), a, b], [tone, tone, tone], [])
		_over.draw_primitive([Vector2(a.x, edge), b, Vector2(b.x, edge)], [tone, tone, tone], [])
