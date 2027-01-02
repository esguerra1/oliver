class_name Townsfolk
extends Node2D
## Gente de la ciudad: pasea por las calles, se para, charla por gestos y sigue. Solo adorno, propio de cada pantalla: no choca, no se
## envía y no se le puede hablar (quien ofrece algo es Npc). Vive sobre una red de cruces: así nadie atraviesa un edificio.

const COUNT: int = 11
const SPEED := Vector2(20.0, 34.0)
## Cruces de las calles (tools/world/build_hub.py) y con cuáles se comunica cada uno.
const SPOTS: Array[Vector2] = [
	Vector2(-233, -150), Vector2(0, -140), Vector2(233, -150), Vector2(-233, 102), Vector2(-92, 102), Vector2(92, 102), Vector2(233, 102),
	Vector2(-233, 368), Vector2(0, 372), Vector2(233, 368), Vector2(-450, -150), Vector2(450, -150), Vector2(-640, -150), Vector2(640, -150),
	Vector2(-560, 104), Vector2(560, 104), Vector2(-640, 372), Vector2(560, 372), Vector2(-400, 380), Vector2(400, 372), Vector2(0, 104), Vector2(0, 240),
]
const LINKS: Array[Vector2i] = [
	Vector2i(0, 1), Vector2i(1, 2), Vector2i(0, 3), Vector2i(2, 6), Vector2i(3, 4), Vector2i(4, 20), Vector2i(20, 5), Vector2i(5, 6), Vector2i(3, 7), Vector2i(6, 9),
	Vector2i(7, 8), Vector2i(8, 9), Vector2i(0, 10), Vector2i(10, 12), Vector2i(2, 11), Vector2i(11, 13), Vector2i(3, 14), Vector2i(6, 15), Vector2i(7, 18), Vector2i(18, 16),
	Vector2i(9, 19), Vector2i(19, 17), Vector2i(20, 21), Vector2i(21, 8),
]
## Cuánto se aparta cada uno del centro de la calle, para no andar en fila.
const LANE := Vector2(13, 8)
const REST := Vector2(1.5, 6.0)
const GESTURES: Array[StringName] = [&"wave", &"use", &"cheer", &"use", &"drink"]
## A esta distancia dos que descansan se miran y charlan.
const CHAT: float = 46.0
## Y más juntos que esto se pisarían.
const ELBOW: float = 14.0

class Walker:
	var visual: CharacterVisual
	var from: int
	var to: int
	var lane: Vector2
	var pace: float
	var rest: float = 0.0
	var gesture: float = 0.0

var _all: Array[Walker] = []


func _ready() -> void:
	# Todos salen de la misma lista de razas, pero cada uno con su pelo, sus ojos y su color.
	for i in maxi(4, int(COUNT * Settings.density)):
		var one := Walker.new()
		var race: StringName = Appearance.RACE_ORDER[i % Appearance.RACE_ORDER.size()]
		one.visual = CharacterVisual.portrait(race, &"", Appearance.random(race))
		one.from = i * 2 % SPOTS.size()
		one.to = _next(one.from, -1)
		one.lane = Vector2(randf_range(-LANE.x, LANE.x), randf_range(-LANE.y, LANE.y))
		one.pace = randf_range(SPEED.x, SPEED.y)
		one.visual.position = SPOTS[one.from].lerp(SPOTS[one.to], randf()) + one.lane
		one.visual.scale = Vector2.ONE * randf_range(0.88, 1.0)
		add_child(one.visual)
		_all.append(one)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var camera := get_viewport().get_camera_2d()
	var eye := camera.get_screen_center_position() if camera != null else Vector2.ZERO
	for one in _all:
		var seen := absf(one.visual.global_position.x - eye.x) < 330.0 and absf(one.visual.global_position.y - eye.y) < 220.0
		# Fuera de la vista camina igual, sin animarse ni dibujarse.
		one.visual.visible = seen
		one.visual.process_mode = Node.PROCESS_MODE_INHERIT if seen else Node.PROCESS_MODE_DISABLED
		if one.rest > 0.0:
			_linger(one, delta)
		else:
			_stroll(one, delta)


func _stroll(one: Walker, delta: float) -> void:
	var goal := SPOTS[one.to] + one.lane
	var way := one.visual.position.direction_to(goal)
	one.visual.position = one.visual.position.move_toward(goal, one.pace * delta)
	one.visual.facing = way
	one.visual.set_state(&"run")
	if one.visual.position.distance_to(goal) < 1.0:
		var before := one.from
		one.from = one.to
		one.to = _next(one.from, before)
		var near := _beside(one)
		# De dos en dos: si ya hay pareja, o no hay sitio para ponerse al lado, sigue su camino.
		if randf() < 0.45 and (near == null or (_beside(near) == null and near.visual.position.distance_to(one.visual.position) > ELBOW)):
			one.rest = randf_range(REST.x, REST.y)
			# Una charla dura más que una parada. Se decide una vez, al llegar: si cada uno alargase la del otro, no acabaría nunca.
			if near != null:
				one.rest = maxf(one.rest, near.rest)
				near.rest = one.rest
			one.gesture = randf_range(0.4, 1.4)
			one.visual.set_state(&"idle")


func _linger(one: Walker, delta: float) -> void:
	one.rest -= delta
	one.gesture -= delta
	var friend := _beside(one)
	if friend != null:
		one.visual.facing = one.visual.position.direction_to(friend.visual.position)
	if one.gesture <= 0.0:
		one.gesture = randf_range(1.8, 3.6)
		if friend != null or randf() < 0.3:
			one.visual.play_action(GESTURES.pick_random())
			get_tree().create_timer(1.1).timeout.connect(func() -> void:
				if is_instance_valid(one.visual) and one.visual.current_action() in [&"wave", &"cheer"]:
					one.visual.play_action(&"use"))


func _beside(one: Walker) -> Walker:
	for other in _all:
		if other != one and other.rest > 0.0 and other.visual.position.distance_to(one.visual.position) < CHAT:
			return other
	return null


## Otro cruce comunicado con este; volver por donde vino, solo si no hay más salida.
func _next(at: int, before: int) -> int:
	var ways: Array[int] = []
	for link in LINKS:
		if link.x == at and link.y != before:
			ways.append(link.y)
		elif link.y == at and link.x != before:
			ways.append(link.x)
	return ways.pick_random() if not ways.is_empty() else before
