class_name BossCinema
extends Control
## Presentación de un jefe, en menos de cuatro segundos: franjas negras, la cámara va hasta él y se acerca, despierta, ruge
## y se lee su nombre. Vale para cualquiera: play_boss_intro() recibe sus datos (BossIntro).
## El ritmo es el de los clásicos: un presagio al abrirse el velo, silencio mientras despierta, el rugido con la música de
## golpe, su nombre, y solo entonces su barra de vida. Al repetir el jefe va más corta.
## Corre en cada pantalla por su cuenta; tocar o pulsar una tecla la salta solo para quien lo hace. También anuncia su caída.

const BAR: float = 28.0
const PAN_TIME: float = 0.8
const BACK_TIME: float = 0.4
## Lo menos que se ve una frase; una larga, lo que se tarda en decirla.
const QUOTE_TIME: float = 3.0
## Lo que sobresale por encima de la cabeza: alas, cuernos, la jaula.
const CROWN: float = 34.0
## Segundos por letra cuando provoca en plena pelea: se lee de un golpe de vista.
const TAUNT_PACE: float = 0.008
## Desde cuándo se puede saltar: que no la salte el toque con el que se venía jugando.
const SKIP_FROM: float = 0.35
const LETTER: float = 0.035
## Segundos por letra de lo que dice, al paso de su voz.
const TALK_PACE: float = 0.05
## La música tarda un poco en arrancar: se pide antes para que entre con el rugido.
const MUSIC_LEAD: float = 0.25
## Lo que dura tras el rugido si ya lo habías visto en esta sesión.
const AGAIN: float = 1.0

static var _seen: Dictionary[String, bool] = {}

var ui: GameUi
var playing: bool = false
## Solo bandas y pantalla limpia: la cámara la mueve otro (FirstNight).
var watching: bool = false

var _bars: float = 0.0
var _card: float = 0.0
var _config: BossIntro
var _boss: Boss
var _fx: BossIntroFx
## Lo que está diciendo el jefe, por si se juega sin sonido.
var _quote: String = ""
var _quote_left: float = 0.0
var _pace: float = TALK_PACE
var _quote_time: float = QUOTE_TIME
var _fallen: float = -1.0
## Quién era de verdad (Lore.GUARDIANS).
var _rest: String = ""
var _time: float = 0.0
var _camera: CameraShake
var _pan: Tween
var _run_id: int = 0
var _dark: GradientTexture2D


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	add_to_group(&"boss_cinema")
	_dark = GradientTexture2D.new()
	_dark.width = 120
	_dark.height = 68
	_dark.fill = GradientTexture2D.FILL_RADIAL
	_dark.fill_from = Vector2(0.5, 0.5)
	_dark.fill_to = Vector2(1.08, 0.5)
	_dark.gradient = Gradient.new()
	_dark.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	_dark.gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.02, 0.01, 0.05, 1)])


func play_boss_intro(config: BossIntro, boss: Boss) -> void:
	var player := ui.player
	if not is_instance_valid(player) or player.camera == null:
		return
	ui.close()
	ui.hush()
	ui.caption.clear()
	_config = config
	_boss = boss
	_time = 0.0
	_card = 0.0
	_run_id += 1
	var id := _run_id
	playing = true
	mouse_filter = MOUSE_FILTER_STOP
	player.shelter(boss.intro_time())
	_camera = player.camera
	_camera.held = true
	_pan = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_pan.tween_property(_camera, ^"global_position", _eye(boss, config.zoom), PAN_TIME)
	# Se acerca despacio durante toda la entrada, no de golpe.
	_pan.tween_property(_camera, ^"zoom", Vector2.ONE * config.zoom, boss.reveal_at())
	_fx = BossIntroFx.spawn(boss, config)
	var again := _seen.has(config.title)
	_seen[config.title] = true
	Sfx.music(&"")
	Sfx.play(&"rumble", -2.0, Vector2.INF, 0.7)
	await get_tree().create_timer(boss.reveal_at() - MUSIC_LEAD).timeout
	if id != _run_id or not playing:
		return
	Sfx.music(config.music)
	await get_tree().create_timer(MUSIC_LEAD + 0.15).timeout
	if id != _run_id or not playing:
		return
	_card = 0.001
	await get_tree().create_timer((AGAIN if again else boss.intro_time() - boss.reveal_at() - BACK_TIME) - 0.15).timeout
	if id != _run_id or not playing:
		return
	finish()
	if again and is_instance_valid(boss):
		boss.hurry()


## Adónde mira la cámara: a los más altos, más arriba, para que se les vea entera la corona entre las dos bandas.
func _eye(boss: Boss, zoom: float) -> Vector2:
	var half := (size.y * 0.5 - BAR) / zoom
	return boss.global_position - Vector2(0, clampf(boss.data.bar_height + CROWN - half, 46.0, 96.0))


## Un plano corto en plena pelea: bandas, y la cámara se acerca a él y vuelve. Nadie puede pegarle mientras (Boss). Con
## `hush`, además, se va la música hasta que acabe.
func scene(boss: Boss, seconds: float, zoom: float, hush: bool) -> void:
	var player := ui.player
	if playing or not is_instance_valid(player) or player.camera == null or player.life_state != PlayerController.LifeState.ALIVE:
		return
	_config = BossIntro.of(boss.data.id)
	watching = true
	player.shelter(seconds)
	var camera := player.camera
	camera.held = true
	if hush:
		Sfx.music(&"")
	var start := camera.global_position
	var pan := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	pan.tween_property(camera, ^"global_position", _eye(boss, zoom), minf(0.9, seconds * 0.3))
	pan.tween_property(camera, ^"zoom", Vector2.ONE * zoom, seconds * 0.7)
	await get_tree().create_timer(seconds - BACK_TIME).timeout
	pan.kill()
	watching = false
	if hush and is_instance_valid(boss) and boss.is_alive():
		Sfx.music(_config.music)
	if not is_instance_valid(camera) or not camera.is_inside_tree():
		return
	start = camera.global_position
	var near := camera.zoom
	var back := create_tween()
	back.tween_method(func(t: float) -> void:
		if is_instance_valid(camera) and camera.held:
			camera.global_position = start.lerp(camera.goal(), t)
			camera.zoom = near.lerp(Vector2.ONE, t), 0.0, 1.0, BACK_TIME).set_trans(Tween.TRANS_SINE)
	back.tween_callback(func() -> void:
		if is_instance_valid(camera):
			camera.zoom = Vector2.ONE
			camera.held = false)


## Devuelve la cámara y el control. `cut`: se ha saltado, y todo vuelve al instante.
func finish(cut: bool = false) -> void:
	playing = false
	mouse_filter = MOUSE_FILTER_IGNORE
	if cut:
		_card = 0.0
		_quote_left = 0.0
		if is_instance_valid(_fx):
			_fx.stop()
		Sfx.music(_config.music)
		if is_instance_valid(_boss):
			_boss.hurry()
	if not is_instance_valid(_camera) or not _camera.is_inside_tree():
		return
	var camera := _camera
	var start := camera.global_position
	var near := camera.zoom
	# Si el desplazamiento aún está en marcha, que no pelee con la vuelta.
	if _pan != null:
		_pan.kill()
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		if is_instance_valid(camera) and camera.held:
			camera.global_position = start.lerp(camera.goal(), t)
			camera.zoom = near.lerp(Vector2.ONE, t), 0.0, 1.0, 0.18 if cut else BACK_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		if is_instance_valid(camera):
			camera.zoom = Vector2.ONE
			camera.held = false)


## Lo que dice un jefe (VoiceLines), también en plena batalla.
func quote(line: StringName) -> void:
	say(VoiceLines.text(line))


func say(text: String, quick: bool = false) -> void:
	_pace = TAUNT_PACE if quick else TALK_PACE
	_quote = "«%s»" % text
	_quote_time = maxf(QUOTE_TIME, 1.6 + text.length() * 0.06)
	_quote_left = _quote_time
	Sfx.give_floor(_quote_time)


## Cartel de victoria.
func fallen() -> void:
	ui.caption.clear()
	_rest = Lore.rest(ui.arena.run.biome.boss)
	await get_tree().create_timer(ui.arena.run.boss.fall_time() if is_instance_valid(ui.arena.run.boss) else BossRules.LAST_FLASH).timeout
	_fallen = 0.0
	_quote_left = 0.0
	Sfx.play(&"boss_fallen")


func _gui_input(event: InputEvent) -> void:
	if playing and _time > SKIP_FROM and ((event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed)):
		finish(true)


func _unhandled_key_input(event: InputEvent) -> void:
	if playing and _time > SKIP_FROM and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		finish(true)


func _process(delta: float) -> void:
	if not playing and not watching and _bars <= 0.0 and _fallen < 0.0 and _quote_left <= 0.0:
		return
	_time += delta
	_quote_left -= delta
	var wide := playing or watching
	_bars = move_toward(_bars, 1.0 if wide else 0.0, delta * (2.6 if wide else 3.4))
	if playing and _card > 0.0:
		_card += delta
	elif _card > 0.0:
		_card = 0.0 if _bars <= 0.0 else _card + delta
	if _fallen >= 0.0:
		_fallen += delta
		if _fallen > 4.2:
			_fallen = -1.0
	for part: CanvasItem in [ui.hud, ui.top, ui.minimap, ui.steps]:
		part.modulate.a = 1.0 - _bars
	ui.veil_guide(1.0 - _bars)
	ui.touch.shown = 1.0 - _bars
	queue_redraw()


func _draw() -> void:
	var ease_in := _bars * _bars * (3.0 - 2.0 * _bars)
	if _bars > 0.0 and _config != null:
		draw_texture_rect(_dark, Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, 0.75 * ease_in))
	var tall := roundf(BAR * ease_in)
	if tall > 0.0:
		draw_rect(Rect2(0, 0, size.x, tall), Color("#07050c"))
		draw_rect(Rect2(0, size.y - tall, size.x, tall), Color("#07050c"))
	if _card > 0.0:
		_draw_card(ease_in)
	if _quote_left > 0.0:
		var shown := clampf(minf(_quote_left, _quote_time - _quote_left) * 4.0, 0.0, 1.0)
		var y := BAR + 22.0 if playing else 84.0
		_shade(y - 13.0, 19.0, (0.7 if playing else 0.9) * shown)
		_draw_quote(y, _quote_time - _quote_left, shown)
	if playing and _time > SKIP_FROM:
		CrispText.draw(self, Vector2(size.x - SafeArea.right - 10.0, size.y - SafeArea.bottom - 9.0), "Toca para saltar" if TouchControls.active else "Pulsa una tecla para saltar",
				Color(UiKit.DIM, (0.45 + 0.25 * sin(_time * 4.0)) * ease_in), 1.0)
	if _fallen >= 0.0:
		var alpha := clampf(minf(_fallen * 1.6, (4.2 - _fallen) * 1.4), 0.0, 1.0)
		var y := 104.0
		_shade(y - 34.0, 70.0, 0.85 * alpha)
		_line(y, "Jefe abatido", Color(Color("#ffd98a"), alpha), true, 2)
		_line(y + 20.0, _rest, Color(Color("#d9f7f0"), alpha * clampf((_fallen - 0.7) * 2.0, 0.0, 1.0)))


## Las letras asoman una tras otra sin mover las que ya están.
func _draw_quote(y: float, said: float, shown: float) -> void:
	var at := Vector2(roundf((size.x - CrispText.width(_quote)) * 0.5), y)
	for i in _quote.length():
		var t := clampf((said - i * _pace) * 7.0, 0.0, 1.0)
		if t <= 0.0:
			return
		CrispText.draw(self, at + Vector2(CrispText.width(_quote.left(i)), 0), _quote[i], Color(Color("#fff4dc"), shown * t))


## Nombre letra a letra con un brillo que lo recorre, el adorno que se abre y el sobrenombre; alrededor, sus partículas.
func _draw_card(alpha: float) -> void:
	var y := size.y - 60.0
	var title := _config.title.to_upper()
	_shade(y - 26.0, 50.0, 0.78 * alpha * minf(1.0, _card * 4.0))
	_draw_motes(y, alpha * minf(1.0, _card * 2.5))
	var total := CrispText.width(title, true)
	var x := roundf((size.x - total) * 0.5)
	var glint := x - 20.0 + maxf(0.0, _card - 0.35) * total * 1.9
	for i in title.length():
		var t := clampf((_card - i * LETTER) * 5.0, 0.0, 1.0)
		var at := x + CrispText.width(title.left(i), true)
		if t > 0.0 and title[i] != " ":
			var near := clampf(1.0 - absf(at + 5.0 - glint) / 16.0, 0.0, 1.0)
			var tone := Color("#f2dfb8").lerp(Color.WHITE, near) if near > 0.0 else Color("#f2dfb8")
			CrispText.draw(self, Vector2(at, y - roundf((1.0 - t) * (1.0 - t) * 9.0) - roundf(near)), title[i], Color(tone, t * alpha), 0.0, true)
	var open := clampf((_card - 0.2) * 2.4, 0.0, 1.0)
	open = 1.0 - pow(1.0 - open, 3.0)
	var half := roundf(maxf(110.0, total * 0.62) * open)
	var middle := roundf(size.x * 0.5)
	for side: float in [-1.0, 1.0]:
		var tip := middle + side * half
		draw_line(Vector2(middle + side * 7.0, y + 7.5), Vector2(tip, y + 7.5), Color(_config.tone, alpha * open), 1.0)
		draw_rect(Rect2(tip - 1.0, y + 6, 3, 3), Color(_config.tone, alpha * open))
	draw_colored_polygon([Vector2(middle - 5, y + 7.5), Vector2(middle, y + 3), Vector2(middle + 5, y + 7.5), Vector2(middle, y + 12)], Color(_config.tone, alpha * open))
	draw_rect(Rect2(middle - 1, y + 6.5, 2, 2), Color(1, 1, 1, alpha * open))
	_line(y + 23, _config.subtitle, Color(_config.tone.lightened(0.25), alpha * clampf((_card - 0.45) * 4.0, 0.0, 1.0)))


## Flotan despacio por detrás del nombre. Su sitio sale del tiempo: no hay lista que mantener.
func _draw_motes(y: float, alpha: float) -> void:
	for i in 12 if Settings.light else 24:
		var seed := i * 7.31
		var pace := 9.0 + fposmod(seed * 3.7, 13.0)
		var at := Vector2(size.x * 0.5 + (fposmod(seed * 0.173 + _card * pace * 0.004, 1.0) - 0.5) * 330.0, y - 2.0 + sin(_card * 1.3 + seed) * 20.0)
		if _config.kind == &"embers":
			at.y = y + 20.0 - fposmod(seed * 5.0 + _card * pace * 1.6, 44.0)
		var side := 1.0 + float(i % 3 == 0)
		draw_rect(Rect2(at.round(), Vector2(side, side + float(_config.kind == &"shards") * 2.0)), Color(_config.colors[i % _config.colors.size()], alpha * (0.35 + 0.35 * sin(_card * 3.0 + seed))))


## Franja oscura que se desvanece hacia los lados.
func _shade(y: float, tall: float, alpha: float) -> void:
	var dark := Color(0.03, 0.02, 0.05, alpha)
	var clear := Color(dark, 0.0)
	var half := size.x * 0.5
	draw_polygon([Vector2(0, y), Vector2(half, y), Vector2(half, y + tall), Vector2(0, y + tall)], [clear, dark, dark, clear])
	draw_polygon([Vector2(half, y), Vector2(size.x, y), Vector2(size.x, y + tall), Vector2(half, y + tall)], [dark, clear, clear, dark])


func _line(y: float, text: String, color: Color, title: bool = false, scale: int = 1) -> void:
	CrispText.draw(self, Vector2(size.x * 0.5, y), text, color, 0.5, title, scale)
