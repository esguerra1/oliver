class_name TouchControls
extends Control
## Controles para celular: joystick flotante a la izquierda y botones a la derecha.
## Todo pasa por las mismas acciones que el teclado. Se apunta solo al enemigo más cercano; arrastrar un botón apunta a mano.

const STICK_ZONE := Rect2(-50, 84, 290, 400)
const STICK_REACH: float = 26.0
const AUTO_AIM: float = 190.0
## Botón: centro, radio y si se lanza al soltar (para poder apuntar arrastrando).
const BUTTONS: Dictionary[StringName, Array] = {
	&"attack": [Vector2(434, 222), 27.0, false], &"dash": [Vector2(384, 242), 17.0, false],
	&"skill_1": [Vector2(378, 201), 17.0, true], &"skill_2": [Vector2(403, 164), 17.0, true],
	&"race_skill": [Vector2(444, 150), 17.0, true], &"ultimate": [Vector2(462, 183), 15.0, true],
	&"swap_weapon": [Vector2(346, 252), 13.0, false], &"use_consumable_1": [Vector2(314, 252), 13.0, false],
	&"use_consumable_2": [Vector2(284, 252), 13.0, false], &"interact": [Vector2(338, 212), 18.0, false],
	&"inventory": [Vector2(18, 70), 12.0, false], &"talents": [Vector2(46, 70), 12.0, false],
	&"emote_wheel": [Vector2(74, 70), 12.0, false], &"pause": [Vector2(102, 70), 12.0, false],
	&"social": [Vector2(130, 70), 12.0, false], &"chat": [Vector2(158, 70), 12.0, false],
	&"ping": [Vector2(254, 252), 11.0, true],
}
const SKILLS: Dictionary[StringName, WeaponData.Slot] = {
	&"attack": WeaponData.Slot.BASIC, &"skill_1": WeaponData.Slot.SKILL_1, &"skill_2": WeaponData.Slot.SKILL_2,
	&"race_skill": WeaponData.Slot.RACE, &"ultimate": WeaponData.Slot.ULTIMATE,
}
## A partir de aquí (px de pantalla) el arrastre cuenta como apuntar a mano.
const AIM_FROM: float = 10.0
## Recorrido del dedo que equivale al alcance máximo de la habilidad.
const AIM_REACH: float = 46.0
## Soltar sobre la X roja, o volver al centro del botón, cancela sin gastar nada.
const CANCEL_AT := Vector2(396, 116)
const CANCEL_RADIUS: float = 15.0
const MENUS: Array[StringName] = [&"inventory", &"talents", &"pause", &"social", &"chat"]

static var active: bool = false

var ui: GameUi

var _stick_finger: int = -1
var _stick_from: Vector2
var _stick: Vector2
## Dedo → { action, at, drag }
var _fingers: Dictionary[int, Dictionary] = {}
## Pulsaciones cortas pendientes de soltar.
var _taps: Dictionary[StringName, float] = {}
## Dirección elegida al arrastrar; se conserva un instante tras soltar para que la habilidad la use.
var _manual: Vector2 = Vector2.ZERO
var _manual_left: float = 0.0
var _last_way: Vector2 = Vector2.DOWN
var _tap_time: int = 0
var _tap_at: Vector2


static func detect() -> void:
	set_active(DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args())


static func set_active(value: bool) -> void:
	active = value
	var window := (Engine.get_main_loop() as SceneTree).root
	# En un celular el múltiplo entero dejaría media pantalla en negro; con tanta densidad no se nota.
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL if value else Window.CONTENT_SCALE_STRETCH_INTEGER
	# Los celulares son más anchos que 16:9: se ve más mapa en vez de franjas negras.
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND if value else Window.CONTENT_SCALE_ASPECT_KEEP


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _exit_tree() -> void:
	_release_all()
	Input.emulate_mouse_from_touch = true


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not active:
		set_active(true)
	elif event is InputEventKey and active and not DisplayServer.is_touchscreen_available() and not "--touch" in OS.get_cmdline_user_args():
		set_active(false)
		_release_all()
	if not active or ui.busy() or ui.dialog_open() or not is_instance_valid(ui.player):
		return
	var touch := event as InputEventScreenTouch
	var drag := event as InputEventScreenDrag
	if touch != null:
		if touch.pressed and (SocialToasts.covers(touch.position) or ui.quick.covers(touch.position)):
			return
		if touch.pressed:
			_press(touch.index, touch.position)
		else:
			_lift(touch.index, touch.canceled)
		get_viewport().set_input_as_handled()
	elif drag != null:
		if drag.index == _stick_finger:
			_stick = (drag.position - _stick_from).limit_length(STICK_REACH) / STICK_REACH
			# El dedo que se aleja arrastra la base: nunca se queda sin recorrido.
			_stick_from = drag.position - _stick * STICK_REACH if (drag.position - _stick_from).length() > STICK_REACH * 1.6 else _stick_from
		elif _fingers.has(drag.index):
			var info := _fingers[drag.index]
			info.drag = drag.position - info.at
			var was: bool = info.cancel
			info.aimed = info.aimed or (info.drag as Vector2).length() > AIM_FROM
			info.cancel = info.aimed and ((info.drag as Vector2).length() <= AIM_FROM or drag.position.distance_to(_cancel_spot()) < CANCEL_RADIUS + 6.0)
			if info.cancel and not was and SKILLS.has(info.action):
				Settings.buzz(12)
		get_viewport().set_input_as_handled()


## Los botones de la derecha siguen al borde de la pantalla.
func _place(id: StringName) -> Vector2:
	var at: Vector2 = BUTTONS[id][0]
	return at + Vector2(size.x - 480.0, 0) if at.x > 240.0 else at


func _press(finger: int, at: Vector2) -> void:
	if ui.wheel.sticky:
		ui.wheel.tap(ui.player, at)
		return
	var best: StringName = &""
	var closest := INF
	for id: StringName in BUTTONS:
		var gap := at.distance_to(_place(id)) - float(BUTTONS[id][1])
		if gap < 7.0 and gap < closest and _shown(id):
			best = id
			closest = gap
	if best == &"" and ui.inspect_at(at):
		return
	if best == &"":
		if _stick_finger < 0 and STICK_ZONE.has_point(at):
			_stick_finger = finger
			_stick_from = at
			_stick = Vector2.ZERO
		# Doble toque en el mundo: marca ese punto para el escuadrón.
		var now := Time.get_ticks_msec()
		if now - _tap_time < 320 and at.distance_to(_tap_at) < 24.0:
			ui.player.ping_at(get_viewport().get_canvas_transform().affine_inverse() * at)
			now = 0
		_tap_time = now
		_tap_at = at
		return
	_fingers[finger] = { "action": best, "at": at, "drag": Vector2.ZERO, "aimed": false, "cancel": false }
	if best in MENUS:
		_fingers.erase(finger)
		ui.toggle(best)
	elif best == &"interact":
		Input.action_press(&"interact")
		Input.action_press(&"revive")
	elif not BUTTONS[best][2]:
		Input.action_press(best)


func _lift(finger: int, cancelled: bool) -> void:
	if finger == _stick_finger:
		_stick_finger = -1
		_stick = Vector2.ZERO
		return
	if not _fingers.has(finger):
		return
	var info := _fingers[finger]
	_fingers.erase(finger)
	if info.action == &"interact":
		Input.action_release(&"revive")
	if BUTTONS[info.action][2]:
		if not cancelled and not info.cancel:
			if info.aimed:
				_manual = _point(info)
				_manual_left = 0.3
			_taps[info.action] = 0.07
			Input.action_press(info.action)
	else:
		Input.action_release(info.action)


func _release_all() -> void:
	_stick_finger = -1
	_stick = Vector2.ZERO
	for finger in _fingers:
		Input.action_release(_fingers[finger].action)
	_fingers.clear()
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"revive"]:
		Input.action_release(action)


func _process(delta: float) -> void:
	visible = active and not ui.busy()
	modulate.a = Settings.controls
	# Dentro de las ventanas el dedo hace de ratón; en combate no, o cada toque atacaría.
	var blocked := ui.busy() or ui.dialog_open()
	Input.emulate_mouse_from_touch = blocked or not active
	if is_instance_valid(ui.player):
		ui.player.aim_at = _aim() if active else Vector2.INF
	if not active:
		return
	_show_aim()
	if blocked and (_stick_finger >= 0 or not _fingers.is_empty()):
		_release_all()
	_manual_left -= delta
	for action: StringName in _taps.keys():
		_taps[action] -= delta
		if _taps[action] <= 0.0:
			_taps.erase(action)
			Input.action_release(action)
	if not blocked:
		var way := _stick if _stick.length() > 0.18 else Vector2.ZERO
		_axis(&"move_left", -way.x)
		_axis(&"move_right", way.x)
		_axis(&"move_up", -way.y)
		_axis(&"move_down", way.y)
	ui.wheel.touch_way = Vector2.INF
	for finger in _fingers:
		if _fingers[finger].action == &"emote_wheel":
			ui.wheel.touch_way = _fingers[finger].drag
	queue_redraw()


func _axis(action: StringName, value: float) -> void:
	if value > 0.0:
		Input.action_press(action, minf(value, 1.0))
	elif Input.is_action_pressed(action):
		Input.action_release(action)


## Punto del mundo al que se apunta.
func _aim() -> Vector2:
	var player := ui.player
	for finger in _fingers:
		var info := _fingers[finger]
		if SKILLS.has(info.action) and info.aimed and not info.cancel:
			_last_way = (info.drag as Vector2).normalized()
			return player.global_position + _point(info)
	for finger in _fingers:
		if _fingers[finger].action == &"ping" and (_fingers[finger].drag as Vector2).length() > 10.0:
			return player.global_position + (_fingers[finger].drag as Vector2) * 3.2
	if _manual_left > 0.0:
		return player.global_position + _manual
	var best := Vector2.INF
	var closest := AUTO_AIM
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var body := node as Node2D
		if body is Enemy and not (body as Enemy).is_alive():
			continue
		# Un muñeco solo atrae si no hay nada vivo más cerca.
		var distance := body.global_position.distance_to(player.global_position) * (1.0 if body is Enemy else 2.2)
		if distance < closest:
			closest = distance
			best = body.global_position
	if best != Vector2.INF:
		return best
	if _stick.length() > 0.2:
		_last_way = _stick.normalized()
	return player.global_position + _last_way * 70.0


## Del arrastre al suelo, respecto del jugador: en el borde del recorrido se llega al alcance máximo.
func _point(info: Dictionary) -> Vector2:
	var drag: Vector2 = info.drag
	if not SKILLS.has(info.action):
		return drag * 3.2
	var player := ui.player
	var skill := player.get_skill(player.current_weapon(), SKILLS[info.action], player.is_focused())
	return drag.normalized() * clampf(drag.length() / AIM_REACH, 0.12, 1.0) * AimSystem.reach_of(skill)


func _cancel_spot() -> Vector2:
	return CANCEL_AT + Vector2(size.x - 480.0, 0)


## La habilidad que se está apuntando a mano, o null.
func _aiming() -> Variant:
	for finger in _fingers:
		if SKILLS.has(_fingers[finger].action) and _fingers[finger].aimed:
			return _fingers[finger]
	return null


func _show_aim() -> void:
	if not is_instance_valid(ui.player):
		return
	var info: Variant = _aiming()
	ui.player.show_aim(AimSystem.shape(ui.player, SKILLS[info.action], ui.player.global_position + _point(info)) if info != null else null, info != null and info.cancel)


func _shown(id: StringName) -> bool:
	if id == &"interact":
		return is_instance_valid(ui.player.interactable) or ui.player.ally_to_revive() != null
	return true


func _draw() -> void:
	if not is_instance_valid(ui.player):
		return
	var base := _stick_from if _stick_finger >= 0 else Vector2(62, 208)
	var strength := 0.55 if _stick_finger >= 0 else 0.28
	draw_circle(base, STICK_REACH + 6.0, Color(UiKit.INK, strength * 0.8))
	draw_arc(base, STICK_REACH + 6.0, 0, TAU, 40, Color("#8d7bd8", strength), 2.0)
	draw_circle(base + _stick * STICK_REACH, 13.0, Color("#d9ccff", strength + 0.15))
	var held: Array = _fingers.values().map(func(info: Dictionary) -> StringName: return info.action)
	for id: StringName in BUTTONS:
		if _shown(id):
			_draw_button(id, id in held)
	for finger in _fingers:
		var info := _fingers[finger]
		if SKILLS.has(info.action) and info.aimed:
			_draw_aim_stick(info)


## Mientras se apunta, el botón es un joystick; arriba aparece la X para arrepentirse.
func _draw_aim_stick(info: Dictionary) -> void:
	var from := _place(info.action)
	var color := UiKit.GOLD if info.action == &"ultimate" else Color("#8ff5e4")
	if info.cancel:
		color = Color("#ff3a52")
	draw_arc(from, AIM_REACH, 0, TAU, 40, Color(color, 0.35), 1.5)
	draw_line(from, from + (info.drag as Vector2).limit_length(AIM_REACH), Color(color, 0.7), 2.0)
	draw_circle(from + (info.drag as Vector2).limit_length(AIM_REACH), 7.0, Color(color, 0.9))
	if not BUTTONS[info.action][2]:
		return
	var at := _cancel_spot()
	var radius := CANCEL_RADIUS + (3.0 if info.cancel else 0.0)
	draw_circle(at, radius + 2.0, Color(UiKit.INK, 0.8))
	draw_circle(at, radius, Color("#ff3a52") if info.cancel else Color("#7a1f33", 0.85))
	draw_arc(at, radius, 0, TAU, 28, Color("#ff8a9a"), 1.5)
	for side: float in [-1.0, 1.0]:
		draw_line(at + Vector2(-5 * side, -5), at + Vector2(5 * side, 5), Color.WHITE, 2.5)


func _draw_button(id: StringName, down: bool) -> void:
	var player := ui.player
	var at := _place(id)
	var radius: float = float(BUTTONS[id][1]) - (2.0 if down else 0.0)
	var edge := Color("#8d7bd8")
	var icon: Texture2D
	var off := false
	var cooling := 0.0
	var text := ""
	var weapon := player.current_weapon()
	if SKILLS.has(id):
		var skill := player.get_skill(weapon, SKILLS[id], player.is_focused())
		icon = ItemDB.icon(skill.icon, true)
		if id == &"ultimate":
			cooling = 1.0 - player.ultimate_charge / PlayerController.MAX_ULTIMATE
			edge = UiKit.GOLD if cooling <= 0.0 else edge
		elif id != &"attack":
			var left := player.cooldown_left(SKILLS[id])
			cooling = left / maxf(skill.cooldown, 0.01)
			text = str(ceili(left)) if left > 0.0 else ""
		else:
			edge = weapon.color
	match id:
		&"dash":
			icon = ItemDB.icon(&"dash", true)
			cooling = 1.0 - player.dash_ratio()
		&"swap_weapon":
			var other := 1 - player.weapon_index
			icon = ItemDB.icon(player.weapons[other].basic_attack.icon, true)
			edge = player.weapons[other].color
			# La habilidad del arma guardada sigue enfriándose: aquí se ve cuándo compensa cambiar.
			var wait := player.weapon_cooldown(other)
			cooling = float(wait.left) / float(wait.total)
			text = str(ceili(wait.left)) if wait.left > 0.0 else ""
		&"ping":
			edge = Color("#8ff5e4")
		&"use_consumable_1", &"use_consumable_2":
			var kind: StringName = &"potion" if id == &"use_consumable_1" else &"ether"
			icon = ItemDB.icon(kind, true)
			var amount: int = SaveManager.profile.consumables.get(kind, 0)
			text = str(amount)
			off = amount == 0
		&"interact":
			icon = EmoteWheel.icon(&"help")
			edge = Color("#8df0a0")
		&"inventory": icon = ItemDB.icon(&"chest", true)
		&"talents": icon = ItemDB.icon(&"book", true)
		&"emote_wheel": icon = EmoteWheel.icon(&"laugh")
		&"social": icon = EmoteWheel.icon(&"friends")
		&"chat": icon = EmoteWheel.icon(&"chat")
		&"pause": text = "II"
	draw_circle(at, radius + 2.0, Color(UiKit.INK, 0.75))
	draw_circle(at, radius, Color("#2b2340", 0.95 if down else 0.7))
	draw_arc(at, radius, 0, TAU, 32, Color(edge, 1.0 if down else 0.8), 1.5)
	if icon != null:
		var span := icon.get_size() if radius > 11.0 else icon.get_size() * 0.8
		draw_texture_rect(icon, Rect2((at - span * 0.5).round(), span), false, Color(1, 1, 1, 0.35 if off or cooling > 0.02 else 1.0))
	if id == &"ping":
		PingMark.draw_icon(self, at, edge, false)
	if cooling > 0.02:
		_shade(at, radius - 1.0, clampf(cooling, 0.0, 1.0))
		draw_arc(at, radius - 1.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - clampf(cooling, 0.0, 1.0)), 28, UiKit.GOLD, 2.0)
	if text != "":
		var width := UiKit.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var from := (at + (Vector2(radius * 0.5, radius * 0.8) if id.begins_with("use") else Vector2(0, 4)) - Vector2(width * 0.5, 0)).round()
		draw_string_outline(UiKit.FONT, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, UiKit.INK)
		draw_string(UiKit.FONT, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UiKit.TEXT)


## Sector oscuro que se va cerrando como un reloj: lo que falta de enfriamiento.
func _shade(at: Vector2, radius: float, ratio: float) -> void:
	var points := PackedVector2Array([at])
	for i in 25:
		points.append(at + Vector2.from_angle(-PI / 2.0 + TAU * (1.0 - ratio) + TAU * ratio * i / 24.0) * radius)
	draw_colored_polygon(points, Color(0.05, 0.03, 0.1, 0.6))
