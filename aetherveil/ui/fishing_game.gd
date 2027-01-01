class_name FishingGame
extends Control
## Pesca: lanzar, esperar a que el corcho se hunda (!), tocar a tiempo y ganar el tira y afloja (FishFight) arrastrando el dedo
## —o con izquierda y derecha— hacia donde se pide. Se repite sin cerrar nada; moverse, la X o recibir un golpe la terminan.

enum Step { OFF, CAST, WAIT, BITE, FIGHT, SHOW }

const CAST_TIME: float = 0.55
const SHOW_TIME: float = 2.2
## Cuánto hay que arrastrar el dedo para que cuente como tirón.
const DRAG: float = 8.0
## Radio y color del anillo de éter del tira y afloja.
const RING: float = 23.0
const ETHER := Color("#8ff5e4")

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
var _fight: FishFight
## Lo que ha picado (FishDB.roll) y cómo se enseña: { name, icon, color, rarity, rare }.
var _got: Dictionary = {}
var _seen: Dictionary = {}
var _perfect: bool = false
## Dónde se apoyó el dedo y hacia dónde tira; INF = sin tocar.
var _touch: Vector2 = Vector2.INF
var _drag: float = 0.0
## Tras la pelea se espera a que suelte las teclas: seguir pulsando no es querer irse.
var _let_go: bool = false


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
	_fight = null
	_seen = {}
	_left = CAST_TIME
	_text = ""
	_icon = null
	ui.player.aim_direction = ui.player.global_position.direction_to(_spot.surface())
	ui.player.visual.facing = ui.player.aim_direction
	ui.player.play_gesture(&"use")
	_line.cast(CAST_TIME)
	Sfx.play(&"reel")


func _process(delta: float) -> void:
	if not active():
		return
	var still := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down").is_zero_approx()
	_let_go = _let_go and not still
	if not is_instance_valid(_spot) or not is_instance_valid(ui.player) or ui.player.life_state != PlayerController.LifeState.ALIVE \
			or not (still or _let_go or step == Step.FIGHT):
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
				Sfx.play(&"click", -8.0, Vector2.INF, 0.7)
			if _left <= 0.0:
				step = Step.BITE
				_left = FishDB.BITE
				_line.sink(true)
				Sfx.play(&"bite")
				Sfx.play(&"splash", -4.0, Vector2.INF, 1.1)
		Step.BITE:
			if _left <= 0.0:
				_line.sink(false)
				_say("Se escapó…", UiKit.DIM)
		Step.FIGHT:
			_tug(delta)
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
			_say("¡Muy pronto!", Color("#ff9a8a"))
		Step.BITE:
			_hook(FishDB.BITE - _left <= FishDB.PERFECT)
		Step.SHOW:
			_left = minf(_left, 0.05)


## Ha picado de verdad: desde aquí se sabe qué es, y pelea según lo raro que sea.
func _hook(perfect: bool) -> void:
	_perfect = perfect
	_got = FishDB.roll(_spot.place, perfect, _luck)
	_seen = _describe(_got)
	_fight = FishFight.begin(_seen.rarity, perfect)
	step = Step.FIGHT
	_drag = 0.0
	_line.struggle(-_fight.side)
	Sfx.play(&"reel", -4.0, Vector2.INF, 1.2)


static func _describe(got: Dictionary) -> Dictionary:
	match got.kind:
		&"egg":
			return { "name": "Huevo de %s" % PetDB.ALL[got.id].name, "icon": ItemDB.icon(PetDB.ALL[got.id].egg), "color": PetDB.ALL[got.id].color, "rarity": 3, "rare": true }
		&"rune":
			var rune := ItemDB.RUNES[got.id]
			return { "name": rune.display_name, "icon": ItemDB.icon(rune.icon), "color": rune.color, "rarity": 3, "rare": true }
	var info := EconomyManager.info(got.id)
	return { "name": info.name, "icon": ItemDB.icon(info.iconKey), "color": ItemDB.RARITY_COLORS[info.rarity], "rarity": info.rarity, "rare": got.id == &"fish_gold" }


## Hacia dónde tira la mano: las teclas mandan; si no, lo que se arrastra el dedo.
func _hand() -> float:
	var keys := Input.get_axis(&"move_left", &"move_right")
	return signf(keys) if absf(keys) > 0.3 else _drag


func _tug(delta: float) -> void:
	if _fight.tick(delta, _hand()):
		_line.struggle(-_fight.side)
		Sfx.play(&"splash", -7.0, Vector2.INF, 1.25)
		Settings.buzz(18)
	match _fight.state:
		FishFight.State.WON:
			_catch()
		FishFight.State.LOST:
			_let_go = true
			_line.struggle(0.0)
			_line.sink(false)
			_say("Se soltó…", UiKit.DIM)


func _catch() -> void:
	_let_go = true
	var profile := SaveManager.profile
	match _got.kind:
		&"egg":
			profile.add_egg(_got.id)
		&"rune":
			profile.add_rune(_got.id)
		_:
			profile.add_material(_got.id, 1)
			profile.track(&"fish")
	_spot.spend()
	_say("", _seen.color)
	_icon = _seen.icon
	_left = SHOW_TIME
	Sfx.play(&"fanfare" if _seen.rare else &"pick")
	Fx.debris(ui.player, _line.target, &"water", 22, Vector2.UP, 1.4, 10.0)
	_line.hold_up(_icon)
	ui.player.play_gesture(&"cheer" if _seen.rare else &"pickup")
	if _seen.rare:
		ui.player.show_buff.rpc(_seen.color)


func _say(text: String, color: Color) -> void:
	step = Step.SHOW
	_left = 0.9
	_age = 0.0
	_text = text
	_icon = null
	_color = color


func _quit_area() -> Rect2:
	return Rect2(size.x - 104, 44, 98, 26)


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and _touch != Vector2.INF and step == Step.FIGHT:
		accept_event()
		var gap := motion.position.x - _touch.x
		if absf(gap) >= DRAG:
			_drag = signf(gap)
		# El punto de apoyo acompaña al dedo mientras sigue: para cambiar de lado basta volver un poco.
		if gap * _drag > 0.0:
			_touch.x = motion.position.x
		return
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT:
		return
	_touch = press.position if press.pressed else Vector2.INF
	# Apoyar el dedo ya tira hacia ese lado de la pantalla; arrastrarlo lo corrige.
	_drag = signf(press.position.x - size.x * 0.5) if press.pressed and step == Step.FIGHT else 0.0
	if not press.pressed:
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
		CrispText.draw(self, Vector2(1, 6), "!", Color.WHITE, 0.5, true)
		draw_set_transform(Vector2.ZERO)
		draw_arc(at - Vector2(0, 26), 17.0, -PI * 0.5, -PI * 0.5 + TAU * _left / FishDB.BITE, 24, UiKit.GOLD, 2.0)
	if step == Step.FIGHT:
		_draw_tug(at)
		_draw_hint()
	elif step == Step.SHOW and _icon != null:
		_draw_catch()
	else:
		_draw_hint()
	var quit := _quit_area()
	draw_rect(quit, Color(UiKit.INK, 0.9))
	draw_rect(quit.grow(-1), Color("#6b5aa0"), false, 1.0)
	CrispText.draw(self, quit.get_center() + Vector2(0, 4), "Dejar de pescar", UiKit.TEXT, 0.5)


func _draw_hint() -> void:
	var hint := _text if step == Step.SHOW else ("Tira a la derecha" if _fight.side > 0.0 else "Tira a la izquierda") if step == Step.FIGHT else "¡YA! Toca" if step == Step.BITE else "Espera a que el corcho se hunda (!)…"
	var tint := _color if step == Step.SHOW else ETHER if step == Step.FIGHT else Color("#ff8a8a") if step == Step.BITE else UiKit.TEXT
	var wide := CrispText.width(hint) + 16.0
	var strip := Rect2(roundf((size.x - wide) * 0.5), size.y - 76, wide, 18)
	draw_rect(strip, Color(UiKit.INK, 0.9))
	draw_rect(strip.grow(-1), tint, false, 1.0)
	CrispText.draw(self, strip.position + Vector2(8, 13), hint, tint)


## El anillo de éter que rodea el corcho: se cierra según lo tienes, tiembla si tiras mal, y sus puntas señalan hacia dónde.
func _draw_tug(at: Vector2) -> void:
	var right := _hand() == _fight.side
	if not right and _fight.grace <= 0.0:
		at.x += roundf(sin(_age * 46.0))
	var tone := Color("#ff6a5e").lerp(ETHER, clampf(_fight.grip * 1.8, 0.0, 1.0))
	draw_arc(at, RING, 0.0, TAU, 40, Color(UiKit.INK, 0.85), 5.0)
	draw_arc(at, RING, -PI * 0.5, -PI * 0.5 + TAU * _fight.grip, 40, tone, 3.0)
	draw_arc(at, RING + 1.0, -PI * 0.5, -PI * 0.5 + TAU * _fight.grip, 40, tone.lightened(0.5), 1.0)
	for i in 8:
		# Marcas de runa, como las del círculo de los jefes.
		var way := Vector2.from_angle(TAU * i / 8.0 + _age * 0.4)
		draw_line(at + way * (RING + 4.0), at + way * (RING + 7.0), Color(tone, 0.7), 1.0)
	for i in 3:
		var beat := fposmod(_age * 2.2 - i * 0.28, 1.0)
		var tip := (at + Vector2(_fight.side * (RING + 14.0 + i * 8.0 + (3.0 if right else 0.0)), 0)).round()
		for edge in 2:
			for row in range(-5, 6):
				# Punta de flecha por filas de píxeles: primero su borde oscuro, luego el color.
				var spot := tip - Vector2(_fight.side * absf(row) + 1.5, -row)
				if edge == 0:
					draw_rect(Rect2(spot - Vector2.ONE, Vector2(5, 3)), UiKit.INK)
				else:
					draw_rect(Rect2(spot, Vector2(3, 1)), UiKit.GOLD.lerp(tone, beat))


## Lo pescado, en pequeño y junto al personaje: su dibujo, su nombre y su rareza.
func _draw_catch() -> void:
	var body := (get_viewport().get_canvas_transform() * ui.player.global_position).round()
	var slide := 1.0 - pow(1.0 - clampf(_age * 4.5, 0.0, 1.0), 3.0)
	var grade := ItemDB.RARITY_NAMES[_seen.rarity] + (" · Tirón perfecto" if _perfect else "")
	var wide := 30.0 + maxf(CrispText.width(_seen.name), CrispText.width(grade))
	var side := body.x < size.x * 0.6
	var area := Rect2(Vector2(body.x + 24.0 if side else body.x - 24.0 - wide, body.y - 50.0 + roundf(8.0 * (1.0 - slide))), Vector2(wide, 30))
	draw_rect(area, Color(UiKit.INK, 0.92 * slide))
	draw_rect(area.grow(-1), Color(_seen.color, slide), false, 1.0)
	draw_texture_rect(_icon, Rect2(area.position + Vector2(4, 5), Vector2(20, 20)), false, Color(1, 1, 1, slide))
	CrispText.draw(self, area.position + Vector2(26, 13), _seen.name, Color(UiKit.TEXT, slide))
	CrispText.draw(self, area.position + Vector2(26, 25), grade, Color(_seen.color, slide))
