class_name FishingGame
extends Control
## Pesca: lanzar, esperar a que el corcho se hunda (!) y tirar a tiempo tocando en cualquier parte. Dura segundos y se repite
## sin cerrar nada; moverse, la X o recibir un golpe la terminan.

enum Step { OFF, CAST, WAIT, BITE, SHOW }

const CAST_TIME: float = 0.55
const SHOW_TIME: float = 1.7

var ui: GameUi
var step: Step = Step.OFF

var _spot: FishingSpot
var _line: FishingLine
var _left: float = 0.0
var _nibble: float = 0.0
var _age: float = 0.0
var _text: String = ""
var _icon: Texture2D
var _color: Color = UiKit.GOLD
var _luck: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()


func active() -> bool:
	return step != Step.OFF


func start(spot: FishingSpot) -> void:
	if active() or not is_instance_valid(ui.player) or not spot.enabled:
		return
	_spot = spot
	_luck = ui.player.stat(&"luck")
	_line = FishingLine.new()
	_line.player = ui.player
	_line.target = spot.surface()
	Fx.over(ui.player).add_child(_line)
	if not ui.player.hurt.is_connected(_on_hurt):
		ui.player.hurt.connect(_on_hurt)
	show()
	_cast()
	ui.guide(&"fishing")


func stop() -> void:
	step = Step.OFF
	hide()
	if is_instance_valid(_line):
		_line.queue_free()
	_line = null
	_spot = null


func _on_hurt(_amount: float) -> void:
	if active():
		stop()


func _cast() -> void:
	step = Step.CAST
	_left = CAST_TIME
	_text = ""
	_icon = null
	ui.player.aim_direction = ui.player.global_position.direction_to(_spot.surface())
	ui.player.visual.facing = ui.player.aim_direction
	ui.player.play_gesture(&"use")
	_line.cast(CAST_TIME)
	Sfx.play(&"dash", -10.0, Vector2.INF, 1.3)


func _process(delta: float) -> void:
	if not active():
		return
	if not is_instance_valid(_spot) or not is_instance_valid(ui.player) or ui.player.life_state != PlayerController.LifeState.ALIVE \
			or not Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down").is_zero_approx():
		stop()
		return
	_age += delta
	_left -= delta
	match step:
		Step.CAST:
			if _left <= 0.0:
				step = Step.WAIT
				_left = randf_range(FishDB.WAIT.x, FishDB.WAIT.y)
				_nibble = randf_range(0.5, 1.3)
				Sfx.play(&"splash", -8.0, Vector2.INF, 1.5)
		Step.WAIT:
			_nibble -= delta
			if _nibble <= 0.0 and _left > 0.5:
				# Toques de mentira: el corcho tiembla, pero no se hunde.
				_nibble = randf_range(0.7, 1.6)
				_line.nibble()
				Sfx.play(&"click", -12.0, Vector2.INF, 0.7)
			if _left <= 0.0:
				step = Step.BITE
				_left = FishDB.BITE
				_line.sink(true)
				Sfx.play(&"alert", 0.0)
				Sfx.play(&"splash", -4.0, Vector2.INF, 1.1)
		Step.BITE:
			if _left <= 0.0:
				_line.sink(false)
				_say("Se escapó…", null, UiKit.DIM)
		Step.SHOW:
			if _left <= 0.0:
				if _spot.enabled:
					_cast()
				else:
					ui.notice("Aquí ya no quedan peces")
					stop()
					return
	queue_redraw()


## El único botón: tirar. Antes de tiempo, espanta al pez.
func pull() -> void:
	match step:
		Step.WAIT:
			_line.nibble()
			_say("¡Muy pronto!", null, Color("#ff9a8a"))
		Step.BITE:
			_catch(FishDB.BITE - _left <= FishDB.PERFECT)
		Step.SHOW:
			_left = minf(_left, 0.05)


func _catch(perfect: bool) -> void:
	_line.sink(false)
	var got := FishDB.roll(_spot.place, perfect, _luck)
	var profile := SaveManager.profile
	var name := ""
	match got.kind:
		&"egg":
			profile.add_egg(got.id)
			name = "Huevo de %s" % PetDB.ALL[got.id].name
			_icon = ItemDB.icon(PetDB.ALL[got.id].egg)
			_color = PetDB.ALL[got.id].color
		&"rune":
			profile.add_rune(got.id)
			name = ItemDB.RUNES[got.id].display_name
			_icon = ItemDB.icon(ItemDB.RUNES[got.id].icon)
			_color = ItemDB.RUNES[got.id].color
		_:
			var info := EconomyManager.info(got.id)
			profile.add_material(got.id, 1)
			profile.track(&"fish")
			name = info.name
			_icon = ItemDB.icon(info.icon)
			_color = info.color
	_spot.spend()
	_say(("¡Perfecto! " if perfect else "") + name, _icon, _color)
	var rare: bool = got.kind != &"fish" or got.id == &"fish_gold"
	Sfx.play(&"fanfare" if rare else &"gem_2", -4.0, Vector2.INF, 1.0 if rare else 1.2)
	Fx.debris(ui.player, _line.target, &"water", 22, Vector2.UP, 1.4, 10.0)
	ui.player.play_gesture(&"cheer" if rare else &"pickup")
	if rare:
		ui.player.show_buff.rpc(_color)


func _say(text: String, icon: Texture2D, color: Color) -> void:
	step = Step.SHOW
	_left = SHOW_TIME if icon != null else 0.9
	_age = 0.0
	_text = text
	_icon = icon
	_color = color


func _quit_area() -> Rect2:
	return Rect2(size.x - 92, 44, 84, 22)


func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if _quit_area().has_point(press.position):
		stop()
	elif not ui.tap_guide(press.position):
		pull()


func _unhandled_input(event: InputEvent) -> void:
	if not active() or event.is_echo():
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"attack"):
		pull()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"pause"):
		stop()
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if not active() or not is_instance_valid(_line):
		return
	var at := (get_viewport().get_canvas_transform() * _line.target).round()
	if step == Step.BITE:
		var pop := 1.0 + 0.25 * absf(sin(_age * 18.0))
		draw_set_transform(at - Vector2(0, 26), 0.0, Vector2.ONE * pop)
		draw_circle(Vector2.ZERO, 13.0, UiKit.INK)
		draw_circle(Vector2.ZERO, 11.0, Color("#ff4f5e"))
		draw_string(UiKit.TITLE_FONT, Vector2(-3, 9), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
		draw_set_transform(Vector2.ZERO)
		draw_arc(at - Vector2(0, 26), 17.0, -PI * 0.5, -PI * 0.5 + TAU * _left / FishDB.BITE, 24, UiKit.GOLD, 2.0)
	if _icon != null and step == Step.SHOW:
		var rise := minf(1.0, _age * 5.0)
		draw_texture(_icon, (at - Vector2(_icon.get_width() * 0.5, 22.0 + 18.0 * rise)).round())
	var hint := _text if step == Step.SHOW else "¡YA! Toca" if step == Step.BITE else "Espera a que el corcho se hunda (!)…"
	var tint := _color if step == Step.SHOW else Color("#ff8a8a") if step == Step.BITE else UiKit.TEXT
	var wide := UiKit.FONT.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 16.0
	var strip := Rect2(roundf((size.x - wide) * 0.5), size.y - 74, wide, 16)
	draw_rect(strip, Color(UiKit.INK, 0.9))
	draw_rect(strip.grow(-1), tint, false, 1.0)
	draw_string(UiKit.FONT, strip.position + Vector2(8, 11), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, tint)
	var quit := _quit_area()
	draw_rect(quit, Color(UiKit.INK, 0.9))
	draw_rect(quit.grow(-1), Color("#6b5aa0"), false, 1.0)
	draw_string(UiKit.FONT, quit.position + Vector2(0, 14), "Dejar de pescar", HORIZONTAL_ALIGNMENT_CENTER, quit.size.x, 8, UiKit.TEXT)
