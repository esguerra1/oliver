class_name FirstSteps
extends Control
## «Primeros pasos»: cinco consejos en la plaza. Van arriba, sin tapar nada, y en el celular late el botón del que hablan.
## No bloquea nada y se puede omitir.

const STEPS: Array[Dictionary] = [
	{ "title": "Muévete", "touch": "Arrastra el círculo de la izquierda", "keys": "Usa WASD", "button": &"stick" },
	{ "title": "Pega al muñeco", "touch": "Acércate y toca el botón que brilla", "keys": "Apunta con el ratón y haz clic", "button": &"attack" },
	{ "title": "Tu habilidad", "touch": "Pega más fuerte y luego se recarga", "keys": "Pulsa E, R o C: pega más y se recarga", "button": &"skill_1" },
	{ "title": "Esquiva", "touch": "La bota te saca de un golpe", "keys": "Usa Shift para salir de un golpe", "button": &"dash" },
	{ "title": "Tu primera mazmorra", "touch": "Ve al portal y toca el botón «!»", "keys": "Ve al portal y pulsa E", "button": &"interact" },
]
const WALK: float = 90.0
## Segundos pegando antes de pasar al siguiente: da tiempo a ver los números.
const HITTING: float = 1.2
## Entre la vida y los botones de arriba.
const LEFT: float = 160.0
const RIGHT: float = 98.0
enum { WALKING, HIT, SKILL, DODGE, PORTAL }

var ui: GameUi
var step: int = 0
var _walked: float = 0.0
var _hitting: float = 0.0
var _last: Vector2 = Vector2.INF
var _time: float = 0.0
var _pop: float = 1.0
var _portal: Node2D
var _bound: PlayerController


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	var on: bool = not SaveManager.profile.tutorial_done and ui.arena != null and ui.arena.map.map_id == &"hub" and is_instance_valid(ui.player)
	visible = on and not ui.busy()
	if not on:
		_last = Vector2.INF
		return
	if _bound != ui.player:
		_bound = ui.player
		_bound.dash_used.connect(func(_cooldown: float) -> void:
			if step == DODGE:
				_next())
	_time += delta
	_pop = maxf(0.0, _pop - delta * 3.0)
	var at := ui.player.global_position
	match step:
		WALKING:
			_walked += minf(at.distance_to(_last), 12.0) if _last != Vector2.INF else 0.0
			if _walked > WALK:
				_next()
		HIT:
			_hitting += delta if DamageNumbers.dps() > 0.0 else 0.0
			if _hitting > HITTING:
				_next()
		SKILL:
			if [WeaponData.Slot.SKILL_1, WeaponData.Slot.SKILL_2, WeaponData.Slot.RACE].any(func(slot: WeaponData.Slot) -> bool: return ui.player.cooldown_left(slot) > 0.0):
				_next()
	_last = at
	# En el último paso, el «!» solo brilla si es el del portal.
	if visible and (step != PORTAL or is_instance_valid(ui.player.interactable) and ui.player.interactable.service == &"portal"):
		ui.touch.point(STEPS[step].button)
	queue_redraw()


## Abrir el Portal termina el tutorial, se esté en el paso que se esté.
func opened(service: StringName) -> void:
	if service == &"portal" and not SaveManager.profile.tutorial_done:
		finish()


func _next() -> void:
	step += 1
	_pop = 1.0
	Sfx.play(&"contract", -4.0)


func finish() -> void:
	SaveManager.profile.tutorial_done = true
	step = 0
	_walked = 0.0
	_hitting = 0.0
	SaveManager.save_soon()


func _card() -> Rect2:
	var from := LEFT + SafeArea.left
	var room := size.x - RIGHT - SafeArea.right - from
	var wide := minf(room, 262.0)
	return Rect2(roundf(from + (room - wide) * 0.5), 4, wide, 32)


func _skip() -> Rect2:
	return Rect2(_card().position + Vector2(_card().size.x - 43, 2), Vector2(41, 14))


## ¿Ha tocado «Omitir»?
func tap(at: Vector2) -> bool:
	if not visible or not _skip().grow(4).has_point(at):
		return false
	finish()
	Sfx.play(&"ui", -8.0)
	return true


func _unhandled_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed and not TouchControls.active and tap(press.position):
		get_viewport().set_input_as_handled()


## Adónde señala la flecha, en el mundo.
func _target() -> Vector2:
	match step:
		HIT, SKILL:
			return ui.arena.map.landmarks.get(&"dummy", Vector2.INF)
		PORTAL:
			if not is_instance_valid(_portal):
				for node in ui.arena.props.find_children("*", "Interactable", true, false):
					if (node as Interactable).service == &"portal":
						_portal = node
			return _portal.global_position if is_instance_valid(_portal) else Vector2.INF
	return Vector2.INF


func _draw() -> void:
	var card := _card()
	draw_rect(card, Color(UiKit.INK, 0.9))
	draw_rect(card.grow(-1), UiKit.GOLD.lerp(Color.WHITE, _pop), false, 1.0)
	var tip: Dictionary = STEPS[step]
	CrispText.draw(self, card.position + Vector2(7, 13), "%d/%d · %s" % [step + 1, STEPS.size(), tip.title], UiKit.GOLD)
	CrispText.draw(self, card.position + Vector2(7, 26), tip.touch if TouchControls.active else tip.keys, UiKit.TEXT)
	draw_rect(_skip(), Color("#6b5aa0"))
	draw_rect(_skip().grow(-1), Color("#2b2546"))
	CrispText.draw(self, _skip().position + Vector2(5, 11), "Omitir", UiKit.DIM)
	if not is_instance_valid(ui.player):
		return # aún no ha entrado en la sala
	var view := get_viewport().get_canvas_transform()
	var feet := view * ui.player.global_position
	if step == WALKING:
		_chevrons(feet, Vector2.RIGHT.rotated(sin(_time * 0.8) * 0.5), 4)
		return
	var world := _target()
	if world == Vector2.INF:
		return
	var goal := view * world
	if goal.distance_to(feet) > 60.0:
		_chevrons(feet, feet.direction_to(goal), 4)
	var inside := Rect2(Vector2(26, 92), size - Vector2(52, 130))
	if inside.has_point(goal):
		_arrow(goal - Vector2(0, 54 + sin(_time * 6.0) * 4.0), PI / 2.0)
	else:
		var edge := goal.clamp(inside.position, inside.end)
		_arrow(edge, edge.angle_to_point(goal))


## Flechas en el suelo que avanzan desde los pies.
func _chevrons(feet: Vector2, way: Vector2, count: int) -> void:
	for i in count:
		var along := 24.0 + fposmod(i * 12.0 + _time * 22.0, count * 12.0)
		var alpha := sin((along - 24.0) / (count * 12.0) * PI)
		var tip := feet + way * along * Vector2(1, 0.8)
		var side := way.orthogonal() * 5.0
		draw_polyline([tip - way * 5.0 + side, tip, tip - way * 5.0 - side], Color(UiKit.INK, alpha * 0.7), 4.0)
		draw_polyline([tip - way * 5.0 + side, tip, tip - way * 5.0 - side], Color(1.0, 0.85, 0.45, alpha), 2.0)


func _arrow(at: Vector2, angle: float) -> void:
	draw_set_transform(at.round(), angle)
	draw_circle(Vector2.ZERO, 13.0, Color(1.0, 0.85, 0.4, 0.16 + 0.1 * sin(_time * 6.0)))
	draw_colored_polygon([Vector2(-9, -5), Vector2(0, -5), Vector2(0, -10), Vector2(11, 0), Vector2(0, 10), Vector2(0, 5), Vector2(-9, 5)], UiKit.INK)
	draw_colored_polygon([Vector2(-7, -3), Vector2(2, -3), Vector2(2, -6), Vector2(8, 0), Vector2(2, 6), Vector2(2, 3), Vector2(-7, 3)], UiKit.GOLD)
	draw_set_transform(Vector2.ZERO)
