class_name BossCinema
extends Control
## Presentación de un jefe: franjas negras, la cámara viaja hasta él, aparece, grita y se lee su nombre.
## Corre en cada pantalla por su cuenta; tocar o pulsar una tecla la salta solo para quien lo hace.
## También anuncia su caída.

const BAR: float = 30.0
const PAN_TIME: float = 1.0
const QUOTE_TIME: float = 3.4

var ui: GameUi
var playing: bool = false

var _bars: float = 0.0
var _card: float = 0.0
var _name: String = ""
var _epithet: String = ""
var _tone: Color = UiKit.GOLD
## Lo que está diciendo el jefe, por si se juega sin sonido.
var _quote: String = ""
var _quote_left: float = 0.0
var _fallen: float = -1.0
var _time: float = 0.0
var _camera: CameraShake
var _run_id: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	add_to_group(&"boss_cinema")


func present(boss: Boss) -> void:
	var player := ui.player
	if not is_instance_valid(player) or player.camera == null:
		return
	ui.close()
	var info := ui.arena.run.biome
	_name = info.boss_name.get_slice(",", 0)
	_epithet = info.epithet
	_tone = info.color
	_time = 0.0
	_run_id += 1
	var id := _run_id
	playing = true
	mouse_filter = MOUSE_FILTER_STOP
	player.shelter(Boss.INTRO_TIME)
	_camera = player.camera
	_camera.held = true
	var tween := create_tween()
	tween.tween_property(_camera, ^"global_position", boss.global_position - Vector2(0, 46), PAN_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	Sfx.music(StringName("boss_%s" % ui.arena.run.biome_id))
	Sfx.play(&"alert")
	await get_tree().create_timer(Boss.REVEAL_AT + 0.35).timeout
	if id != _run_id or not playing:
		return
	create_tween().tween_property(self, ^"_card", 1.0, 0.45)
	await get_tree().create_timer(Boss.INTRO_TIME - Boss.REVEAL_AT - 1.05).timeout
	if id == _run_id and playing:
		finish()


## Devuelve la cámara y el control.
func finish() -> void:
	playing = false
	mouse_filter = MOUSE_FILTER_IGNORE
	create_tween().tween_property(self, ^"_card", 0.0, 0.25)
	if not is_instance_valid(_camera) or not _camera.is_inside_tree():
		return
	var camera := _camera
	var start := camera.global_position
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		if is_instance_valid(camera) and camera.held:
			camera.global_position = start.lerp(camera.goal(), t), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		if is_instance_valid(camera):
			camera.held = false)


func quote(text: String) -> void:
	_quote = "«%s»" % text
	_quote_left = QUOTE_TIME


## Cartel de victoria.
func fallen() -> void:
	_fallen = 0.0
	Sfx.play(&"boss_fallen")


func _gui_input(event: InputEvent) -> void:
	if playing and _time > 1.2 and ((event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed)):
		finish()


func _unhandled_key_input(event: InputEvent) -> void:
	if playing and _time > 1.2 and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		finish()


func _process(delta: float) -> void:
	if not playing and _bars <= 0.0 and _fallen < 0.0 and _quote_left <= 0.0:
		return
	_time += delta
	_quote_left -= delta
	_bars = move_toward(_bars, 1.0 if playing else 0.0, delta * 2.6)
	if _fallen >= 0.0:
		_fallen += delta
		if _fallen > 4.2:
			_fallen = -1.0
	ui.hud.modulate.a = 1.0 - _bars
	ui.touch.modulate.a = 1.0 - _bars
	ui.top.modulate.a = 1.0 - _bars
	ui.minimap.modulate.a = 1.0 - _bars
	queue_redraw()


func _draw() -> void:
	var ease_in := _bars * _bars * (3.0 - 2.0 * _bars)
	var tall := roundf(BAR * ease_in)
	if tall > 0.0:
		draw_rect(Rect2(0, 0, size.x, tall), Color("#07050c"))
		draw_rect(Rect2(0, size.y - tall, size.x, tall), Color("#07050c"))
	if _card > 0.0:
		var y := size.y - 58.0
		var wide := roundf(150.0 * _card)
		_shade(y - 26.0, 46.0, 0.75 * _card)
		draw_rect(Rect2(size.x * 0.5 - wide, y + 4, wide * 2.0, 1), Color(_tone, _card))
		draw_rect(Rect2(size.x * 0.5 - 2, y + 3, 4, 3), Color(_tone, _card))
		_line(y, _name, Color(Color("#fff4dc"), _card), true)
		_line(y + 17, _epithet, Color(_tone, _card))
	if _quote_left > 0.0:
		var shown := clampf(minf(_quote_left, QUOTE_TIME - _quote_left) * 4.0, 0.0, 1.0)
		var y := BAR + 24.0 if playing else 92.0
		_shade(y - 13.0, 19.0, 0.7 * shown)
		_line(y, _quote, Color(Color("#fff4dc"), shown))
	if playing and _time > 1.6:
		_line(size.y - 10.0, "Toca para saltar" if TouchControls.active else "Pulsa una tecla para saltar", Color(UiKit.DIM, 0.45 + 0.25 * sin(_time * 4.0)))
	if _fallen >= 0.0:
		var alpha := clampf(minf(_fallen * 1.6, (4.2 - _fallen) * 1.4), 0.0, 1.0)
		var y := size.y * 0.5 + 6.0
		_shade(y - 34.0, 56.0, 0.85 * alpha)
		_line(y, "Jefe abatido", Color(Color("#ffd98a"), alpha), true, 2)


## Franja oscura que se desvanece hacia los lados.
func _shade(y: float, tall: float, alpha: float) -> void:
	var dark := Color(0.03, 0.02, 0.05, alpha)
	var clear := Color(dark, 0.0)
	var half := size.x * 0.5
	draw_polygon([Vector2(0, y), Vector2(half, y), Vector2(half, y + tall), Vector2(0, y + tall)], [clear, dark, dark, clear])
	draw_polygon([Vector2(half, y), Vector2(size.x, y), Vector2(size.x, y + tall), Vector2(half, y + tall)], [dark, clear, clear, dark])


func _line(y: float, text: String, color: Color, title: bool = false, scale: int = 1) -> void:
	CrispText.draw(self, Vector2(size.x * 0.5, y), text, color, 0.5, title, scale)
