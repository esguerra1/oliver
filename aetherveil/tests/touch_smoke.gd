extends Node
## Ventanas con el dedo, como en un iPhone: allí cada toque lleva un número nuevo, que no se repite nunca.
##   godot --headless --fixed-fps 60 --path . res://tests/touch_smoke.tscn -- --no-save --touch

## Pantallas en puntos de juego: 16:9, iPhone SE, iPhone con las barras de Safari y iPhone a pantalla completa.
const VIEWS: Array[Vector2i] = [Vector2i(480, 270), Vector2i(585, 270), Vector2i(640, 270)]

var main: Main
var ui: GameUi
var fails: int = 0
var _finger: int = 1000


func _ready() -> void:
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	await wait(0.2)
	SaveManager.profile.tutorial_done = true
	for id in Guides.ALL:
		SaveManager.profile.seen_guides[id] = true
	DailyRewards.claim(SaveManager.profile)
	main._host(&"hub")
	await wait(1.0)
	ui = main.ui
	for view in VIEWS:
		get_window().size = view * 2
		await wait(0.1)
		await _everything()
	await _guided()
	await _early_close()
	await _fingers()
	get_tree().quit(1 if fails > 0 else 0)


## Todas las ventanas: se abren, caben, y se cierran con la X y tocando fuera.
func _everything() -> void:
	var screen := ui.get_viewport_rect()
	for service: StringName in GameUi.SERVICES:
		if service in [&"trade", &"inspect"]:
			continue
		for way: String in ["X", "fuera"]:
			ui.open_service(service, null)
			await wait(0.35)
			var window := ui._window
			if window == null:
				check(false, "%s no se abre" % service)
				continue
			var box := window.get_global_rect()
			var close := _cross(window)
			if way == "X":
				if not screen.encloses(box):
					check(false, "%s no cabe en %s: %s" % [service, screen.size, box])
				await tap(close.get_global_rect().get_center())
			elif window.closes_outside():
				await tap(_outside(box, screen))
			else:
				await tap(_outside(box, screen))
				check(ui._window == window, "%s no se cierra sin querer" % service)
				await tap(close.get_global_rect().get_center())
			await wait(0.2)
			if ui._window != null:
				check(false, "%s no se cierra (%s, %s)" % [service, way, screen.size])
				ui.close()
				await wait(0.2)
	check(ui._layer.get_child_count() == 0 and ui._shade.get_child_count() == 0, "a %s no queda ninguna ventana ni velo" % screen.size)


## La primera vez, con la tarjeta de la guía delante.
func _guided() -> void:
	for id: StringName in Guides.ALL:
		if not GameUi.SERVICES.has(id):
			continue
		SaveManager.profile.seen_guides.erase(id)
		ui.open_service(id, null)
		await wait(0.35)
		var card := ui._guide
		check(is_instance_valid(card) and not ui._window.visible, "%s enseña su tarjeta" % id)
		await tap(card.find_children("*", "Button", true, false)[0].get_global_rect().get_center())
		await wait(0.2)
		if not ui._window.visible:
			check(false, "«Entendido» enseña %s" % id)
		await tap(_cross(ui._window).get_global_rect().get_center())
		await wait(0.2)
		check(not ui.busy(), "%s se cierra tras la tarjeta" % id)
		ui.close()


## Una ventana que desaparece con el dedo puesto (viaje, comercio, alejarse) no deja muertas a las siguientes.
func _early_close() -> void:
	ui.open_service(&"inventory", null)
	await wait(0.35)
	_finger += 1
	_touch(ui._window.get_global_rect().get_center(), true)
	await wait(0.05)
	ui.close()
	await wait(0.2)
	_touch(Vector2(200, 100), false)
	await wait(0.1)
	ui.open_service(&"pause", null)
	await wait(0.35)
	await tap(_cross(ui._window).get_global_rect().get_center())
	await wait(0.2)
	check(not ui.busy(), "cerrar con el dedo puesto no bloquea la siguiente")
	# El dedo que nunca avisa de que se levantó (una alerta del teléfono).
	ui.open_service(&"inventory", null)
	await wait(0.35)
	_finger += 1
	_touch(ui._window.get_global_rect().get_center(), true)
	await wait(0.05)
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait(0.1)
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await tap(_cross(ui._window).get_global_rect().get_center())
	await wait(0.2)
	check(not ui.busy(), "un dedo perdido al salir de la app no bloquea las ventanas")
	ui.close()
	await wait(0.2)


## Después de todo, el joystick y los botones siguen respondiendo.
func _fingers() -> void:
	var me := ui.player
	var from := me.global_position
	_finger += 1
	_touch(Vector2(70, 200), true)
	var drag := InputEventScreenDrag.new()
	drag.index = _finger
	drag.position = Vector2(110, 200) * _zoom()
	Input.parse_input_event(drag)
	await wait(0.5)
	_touch(Vector2(110, 200), false)
	await wait(0.2)
	check(me.global_position.distance_to(from) > 15.0, "el joystick mueve tras cerrar ventanas")
	check(not Input.is_action_pressed(&"move_right"), "y se para al soltar")


func _cross(window: GameWindow) -> Button:
	for node in window.find_children("*", "Button", true, false):
		if (node as Button).text == "X":
			return node
	return null


func _outside(box: Rect2, screen: Rect2) -> Vector2:
	for at: Vector2 in [Vector2(box.position.x * 0.5, 135), Vector2(240, box.position.y * 0.5), Vector2(3, 3), Vector2(3, screen.size.y - 3)]:
		if not box.has_point(at) and screen.has_point(at):
			return at
	return Vector2(1, 1)


func _zoom() -> float:
	return get_window().get_final_transform().get_scale().x


func tap(at: Vector2) -> void:
	_finger += 1
	_touch(at, true)
	await wait(0.16)
	_touch(at, false)
	await wait(0.05)


func _touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = _finger
	event.position = get_window().get_final_transform() * at
	event.pressed = pressed
	Input.parse_input_event(event)


func check(ok: bool, text: String) -> void:
	print("OK  " if ok else "FALLA ", text)
	if not ok:
		fails += 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
