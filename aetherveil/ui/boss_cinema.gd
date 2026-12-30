class_name BossCinema
extends Control
## Presentación de un jefe: franjas negras, la cámara viaja hasta él, aparece, grita y se lee su nombre.
## Corre en cada pantalla por su cuenta; tocar o pulsar una tecla la salta solo para quien lo hace.
## También anuncia su caída.

const BAR: float = 30.0
const PAN_TIME: float = 1.0

var ui: GameUi
var playing: bool = false

var _bars: float = 0.0
var _card: float = 0.0
var _name: String = ""
var _epithet: String = ""
var _tone: Color = UiKit.GOLD
var _fallen: float = -1.0
var _time: float = 0.0
var _camera: Camera2D
var _home: Vector2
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
	_home = _camera.position
	var from := _camera.global_position
	_camera.top_level = true
	_camera.global_position = from
	var tween := create_tween()
	tween.tween_property(_camera, ^"global_position", boss.global_position - Vector2(0, 46), PAN_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	Sfx.music(&"boss")
	Sfx.play(&"alert", 2.0)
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
	var owner_node := camera.get_parent() as Node2D
	var start := camera.global_position
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		if is_instance_valid(camera) and camera.top_level:
			camera.global_position = start.lerp(owner_node.global_position + _home, t), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		if is_instance_valid(camera):
			camera.top_level = false
			camera.position = _home)


## Cartel de victoria.
func fallen() -> void:
	_fallen = 0.0
	Sfx.play(&"gem_2", 3.0, Vector2.INF, 0.5)


func _gui_input(event: InputEvent) -> void:
	if playing and _time > 1.2 and ((event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed)):
		finish()


func _unhandled_key_input(event: InputEvent) -> void:
	if playing and _time > 1.2 and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		finish()


func _process(delta: float) -> void:
	if not playing and _bars <= 0.0 and _fallen < 0.0:
		return
	_time += delta
	_bars = move_toward(_bars, 1.0 if playing else 0.0, delta * 2.6)
	if _fallen >= 0.0:
		_fallen += delta
		if _fallen > 4.2:
			_fallen = -1.0
	ui.hud.modulate.a = 1.0 - _bars
	ui.touch.modulate.a = 1.0 - _bars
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
		_line(UiKit.TITLE_FONT, 30, y, _name.to_upper(), Color(Color("#fff4dc"), _card))
		_line(UiKit.FONT, 8, y + 15, _epithet, Color(_tone, _card))
	if playing and _time > 1.6:
		_line(UiKit.FONT, 8, size.y - 10.0, "Toca para saltar" if TouchControls.active else "Pulsa una tecla para saltar", Color(UiKit.DIM, 0.45 + 0.25 * sin(_time * 4.0)))
	if _fallen >= 0.0:
		var alpha := clampf(minf(_fallen * 1.6, (4.2 - _fallen) * 1.4), 0.0, 1.0)
		var y := size.y * 0.5 + 6.0
		_shade(y - 34.0, 56.0, 0.85 * alpha)
		_line(UiKit.TITLE_FONT, 40, y, "JEFE ABATIDO", Color(Color("#ffd98a"), alpha))


## Franja oscura que se desvanece hacia los lados.
func _shade(y: float, tall: float, alpha: float) -> void:
	var dark := Color(0.03, 0.02, 0.05, alpha)
	var clear := Color(dark, 0.0)
	var half := size.x * 0.5
	draw_polygon([Vector2(0, y), Vector2(half, y), Vector2(half, y + tall), Vector2(0, y + tall)], [clear, dark, dark, clear])
	draw_polygon([Vector2(half, y), Vector2(size.x, y), Vector2(size.x, y + tall), Vector2(half, y + tall)], [dark, clear, clear, dark])


func _line(font: Font, points: int, y: float, text: String, color: Color) -> void:
	var from := Vector2(roundf((size.x - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x) * 0.5), roundf(y))
	draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 4, Color(UiKit.INK, color.a))
	draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)
