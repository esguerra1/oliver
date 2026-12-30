class_name FirstSteps
extends Control
## «Primeros pasos»: cuatro consejos con flecha en la plaza. No bloquea nada y se puede omitir.

const STEPS: Array[Dictionary] = [
	{ "title": "Muévete", "touch": "Usa el joystick para moverte", "keys": "Usa WASD para moverte" },
	{ "title": "Ataca y apunta", "touch": "Mantén el botón de ataque para apuntar y suelta", "keys": "Apunta con el ratón y haz clic para atacar" },
	{ "title": "Esquiva", "touch": "Usa el Dash para esquivar ataques", "keys": "Usa Shift para esquivar ataques" },
	{ "title": "Tu primera incursión", "touch": "Entra al portal para elegir tu primera mazmorra", "keys": "Entra al portal para elegir tu primera mazmorra" },
]
const WALK: float = 90.0

var ui: GameUi
var step: int = 0
var _walked: float = 0.0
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
			if step == 2:
				_next())
	_time += delta
	_pop = maxf(0.0, _pop - delta * 3.0)
	var at := ui.player.global_position
	match step:
		0:
			_walked += minf(at.distance_to(_last), 12.0) if _last != Vector2.INF else 0.0
			if _walked > WALK:
				_next()
		1:
			if DamageNumbers.dps() > 0.0:
				_next()
	_last = at
	queue_redraw()


## Abrir el Portal termina el tutorial, se esté en el paso que se esté.
func opened(service: StringName) -> void:
	if service == &"portal" and not SaveManager.profile.tutorial_done:
		finish()


func _next() -> void:
	step += 1
	_pop = 1.0
	Sfx.play(&"gem_2", -6.0)


func finish() -> void:
	SaveManager.profile.tutorial_done = true
	step = 0
	_walked = 0.0
	SaveManager.save_soon()


func _card() -> Rect2:
	return Rect2(roundf(size.x * 0.5) - 122, 56, 244, 26)


func _skip() -> Rect2:
	return Rect2(_card().end - Vector2(40, 21), Vector2(36, 16))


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
		1:
			return ui.arena.map.landmarks.get(&"dummy", Vector2.INF)
		3:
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
	draw_string(UiKit.FONT, card.position + Vector2(7, 10), "%d/4 · %s" % [step + 1, tip.title], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UiKit.GOLD)
	draw_string(UiKit.FONT, card.position + Vector2(7, 21), tip.touch if TouchControls.active else tip.keys, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UiKit.TEXT)
	draw_rect(_skip(), Color("#6b5aa0"))
	draw_rect(_skip().grow(-1), Color("#2b2546"))
	draw_string(UiKit.FONT, _skip().position + Vector2(6, 11), "Omitir", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UiKit.DIM)
	if not is_instance_valid(ui.player):
		return # aún no ha entrado en la sala
	var view := get_viewport().get_canvas_transform()
	var feet := view * ui.player.global_position
	if step == 0:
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
