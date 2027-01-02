class_name HomeEditor
extends Control
## Modo decorar: se toca una cosa de la casa o de la isla y se arrastra. Lo verde cabe; lo rojo vuelve a su sitio y dice por qué.
## Con teclado: Tab cambia de cosa, las flechas la mueven, R la gira, Supr la guarda y Esc termina. Arrastrar el suelo mueve la vista.

const PICK: float = 10.0
const BAR: float = 30.0
const GOOD := Color("#8df0a0")
const BAD := Color("#ff7a6b")
## Cuánto puede alejarse la vista de donde está el personaje.
const FAR := Vector2(900, 560)

var ui: GameUi

var _on: bool = false
var _ground: HomeGround
var _key: String = ""
var _from: Vector2
var _grab: Vector2
var _dragging: bool = false
var _panning: bool = false
var _pan: Vector2 = Vector2.ZERO
var _why: String = ""
var _checked: Vector2 = Vector2.INF
var _bar: HBoxContainer
var _hint: Label
var _time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = UiKit.theme()
	_hint = UiKit.label("", UiKit.GOLD)
	_hint.add_theme_color_override(&"font_outline_color", UiKit.INK)
	_hint.add_theme_constant_override(&"outline_size", 5)
	_hint.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_hint.offset_top = 6
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)
	_bar = HBoxContainer.new()
	_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_bar.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_bar.offset_top = -BAR - 4
	_bar.offset_bottom = -4
	add_child(_bar)
	hide()


func active() -> bool:
	return _on


## Empieza a decorar donde esté el jugador; `key`, lo que se acaba de poner.
func start(key: String = "") -> void:
	_ground = get_tree().get_first_node_in_group(&"home_ground") as HomeGround
	if _ground == null or not ui.arena.home.is_mine() or not is_instance_valid(ui.player):
		return
	_on = true
	_pan = Vector2.ZERO
	show()
	_pick(key if _ground.movable().has(key) else "")
	if key != "":
		_look_at(_key)


func stop() -> void:
	if not _on:
		return
	if _dragging:
		_drop()
	_on = false
	_key = ""
	hide()
	if is_instance_valid(ui.player):
		ui.player.camera.lookout = Vector2.ZERO
		if is_instance_valid(_ground):
			_ground.make_room(ui.player)
	Sfx.play(&"close", -8.0)


func _where() -> StringName:
	return StringName(str(SaveManager.profile.home.levels[&"cabin"])) if _ground.is_inside() else &"y"


func _flags(key: String) -> int:
	var moved: Dictionary = SaveManager.profile.home.layout[_where()]
	return int(moved[key][2]) if moved.has(key) else 0


func _pick(key: String) -> void:
	_key = key
	_checked = Vector2.INF
	_why = ""
	UiKit.clear(_bar)
	if key != "":
		_from = _ground.spot_of(key)
		_button("Girar", _flip)
		if _can_store():
			_button("Guardar", _store)
		if SaveManager.profile.home.layout[_where()].has(key):
			_button("A su sitio", _put_back)
	_button("Catálogo", func() -> void:
		var inside := _ground.is_inside()
		stop()
		ui.open_service(&"home_room" if inside else &"home_decor", null))
	_button("Listo", stop, true)
	_say("")


func _button(text: String, action: Callable, main: bool = false) -> void:
	var button := UiKit.primary_button(text, action) if main else UiKit.big_button(text, action)
	button.focus_mode = FOCUS_NONE
	_bar.add_child(button)


func _say(why: String) -> void:
	_hint.text = why if why != "" else _name(_key) if _key != "" else "Toca una cosa y arrástrala" if TouchControls.active else "Arrastra una cosa, o Tab y flechas"
	_hint.add_theme_color_override(&"font_color", BAD if why != "" else UiKit.GOLD)


func _name(key: String) -> String:
	var kind := HomeGround.kind_of(_ground.movable()[key])
	return Decor.ALL[kind].name if Decor.ALL.has(kind) else HomeLayout.NAMES.get(kind, "Trofeo" if kind.begins_with("trophy") else "Adorno de la isla")


## Se guarda lo comprado y lo que venía con el prado; los muebles de la casa y los trofeos se quedan.
func _can_store() -> bool:
	return _key.begins_with("d") and _key != "dais" or ":" in _key


# --- Cosas --------------------------------------------------------------------------------------------

func _store() -> void:
	var home := SaveManager.profile.home
	var key := _key
	_pick("")
	if ":" in key:
		home.move(&"y", key, _ground_spot(key), _flags(key) | HomeLayout.STORED)
	else:
		home.place_decor(int(key.substr(1)), "", _ground.is_inside())
	Sfx.play(&"pickup", -4.0)


func _ground_spot(key: String) -> Vector2:
	return _ground.spot_of(key) if _ground.movable().has(key) else Vector2.ZERO


func _flip() -> void:
	SaveManager.profile.home.move(_where(), _key, _ground.spot_of(_key), _flags(_key) ^ HomeLayout.FLIP)
	Sfx.play(&"wood", -6.0)
	_again()


func _put_back() -> void:
	SaveManager.profile.home.put_back(_where(), _key)
	Sfx.play(&"wood", -6.0)
	_again()


## Tras guardar un cambio la casa se vuelve a montar: se sigue con la misma cosa.
func _again() -> void:
	var key := _key
	_ground.sync()
	_pick(key if _ground.movable().has(key) else "")


func _drop() -> void:
	_dragging = false
	var at := HomeLayout.snap(_ground.spot_of(_key))
	if at == HomeLayout.snap(_from):
		_ground.show_at(_key, _from)
		return
	var why := _ground.problem(_key, at)
	if why != "":
		_ground.show_at(_key, _from)
		_checked = Vector2.INF
		_say(why)
		Sfx.play(&"lock", -6.0)
		return
	SaveManager.profile.home.move(_where(), _key, at, _flags(_key))
	Sfx.play(&"wood", -3.0)
	_again()


# --- Dedo, ratón y teclas -----------------------------------------------------------------------------

func _world(at: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * at


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(_world(event.position))
		elif _dragging:
			_drop()
		else:
			_panning = false
		accept_event()
	elif event is InputEventMouseMotion:
		if _dragging:
			_ground.show_at(_key, HomeLayout.snap(_ground.local(_world(event.position)) + _grab))
		elif _panning:
			_pan = (_pan - event.relative).clamp(-FAR, FAR)
		accept_event()


func _press(at: Vector2) -> void:
	var best := ""
	var closest := INF
	var things := _ground.movable()
	for key in things:
		var node := things[key]
		var art := WorldProp.art_rect(HomeGround.kind_of(node))
		art.position += node.global_position
		# De lo que se pisa se prefiere lo de delante; una alfombra, solo si no hay nada encima.
		if art.grow(PICK * 0.4).has_point(at):
			var score := absf(at.x - node.global_position.x) * 0.5 - node.global_position.y + (4000.0 if node.z_index < 0 else 0.0) + art.size.y * 0.3
			if score < closest:
				closest = score
				best = key
	if best == "":
		_pick("")
		_panning = true
		return
	_pick(best)
	_grab = _from - _ground.local(at)
	_dragging = true
	Sfx.play(&"pick", -8.0)


func _unhandled_key_input(event: InputEvent) -> void:
	if not _on or ui._window != null or not event.is_pressed():
		return
	var key := (event as InputEventKey).keycode
	var step: Vector2 = { KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN }.get(key, Vector2.ZERO)
	if key == KEY_TAB:
		var keys := _ground.movable().keys()
		if not keys.is_empty():
			_pick(keys[posmod(keys.find(_key) + (-1 if (event as InputEventKey).shift_pressed else 1), keys.size())])
			_look_at(_key)
	elif key in [KEY_ENTER, KEY_KP_ENTER]:
		stop()
	elif _key == "":
		return
	elif step != Vector2.ZERO:
		_from = _ground.spot_of(_key)
		_ground.show_at(_key, _from + step * HomeLayout.STEP)
		_drop()
	elif key == KEY_R:
		_flip()
	elif key == KEY_DELETE and _can_store():
		_store()
	else:
		return
	get_viewport().set_input_as_handled()


func _look_at(key: String) -> void:
	if key != "" and not _ground.is_inside():
		_pan = (_ground.movable()[key].global_position - ui.player.global_position).clamp(-FAR, FAR)


func _process(delta: float) -> void:
	if not _on:
		return
	if not is_instance_valid(_ground) or not is_instance_valid(ui.player):
		stop()
		return
	_time += delta
	visible = ui._window == null
	ui.player.camera.lookout = _pan
	if _key != "" and not _ground.movable().has(_key):
		_pick("")
	if _dragging:
		var at := _ground.spot_of(_key)
		if at != _checked:
			_checked = at
			_why = "" if at == _from else _ground.problem(_key, at)
			_say(_why)
	queue_redraw()


# --- Lo que se pinta ----------------------------------------------------------------------------------

func _draw() -> void:
	if not _on or not is_instance_valid(_ground):
		return
	var canvas := get_viewport().get_canvas_transform()
	var view := get_viewport_rect().grow(40.0)
	var things := _ground.movable()
	for key in things:
		var node := things[key]
		if not view.has_point(canvas * node.global_position):
			continue
		var on := key == _key
		if not on and node.z_index < 0:
			continue
		var base := HomeLayout.foot(HomeGround.kind_of(node), node.global_position)
		var box := Rect2(canvas * base.position, base.size * canvas.get_scale())
		if on:
			var tone := BAD if _why != "" else GOOD
			draw_rect(box.grow(2.0), Color(tone, 0.32))
			draw_rect(box.grow(2.0), tone, false, 1.0)
			_draw_arrows(box, tone)
		else:
			draw_rect(box.grow(1.0), Color(1, 1, 1, 0.22), false, 1.0)


func _draw_arrows(box: Rect2, tone: Color) -> void:
	var out := 7.0 + sin(_time * 5.0) * 1.5
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var tip := box.get_center() + way * (box.size * 0.5 + Vector2(out, out))
		var side := way.orthogonal() * 4.0
		draw_colored_polygon([tip + way * 2.0, tip - way * 4.0 + side * 1.4, tip - way * 4.0 - side * 1.4], UiKit.INK)
		draw_colored_polygon([tip, tip - way * 3.0 + side, tip - way * 3.0 - side], tone)
