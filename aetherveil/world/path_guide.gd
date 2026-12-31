class_name PathGuide
extends Node2D
## «Guiar objetivo»: durante unos segundos, flechas de luz en el suelo desde el jugador hasta donde toca ir.
## Solo se ve en la pantalla de quien lo pide.

const TIME: float = 4.0
const STEP: float = 25.0
const COLOR := Color("#ffe27a")
## Cuánto camino se enseña por delante.
const AHEAD: float = 300.0
## Servicio de la plaza al que lleva cada tipo de encargo; los demás se cumplen cruzando el Portal.
const ERRANDS: Dictionary[StringName, StringName] = { &"upgrade": &"forge", &"eat": &"tavern", &"build": &"travel", &"harvest": &"travel" }

var _player: PlayerController
var _goal: Vector2
var _path: PackedVector2Array = []
var _age: float = 0.0
var _again: float = 0.0


## Devuelve false si no hay a dónde ir.
static func lead(player: PlayerController, arena: Arena) -> bool:
	var spot := goal(player, arena)
	if spot == Vector2.INF:
		return false
	for old in player.get_tree().get_nodes_in_group(&"path_guide"):
		old.queue_free()
	var guide := PathGuide.new()
	guide._player = player
	guide._goal = spot
	Fx.under(player).add_child(guide)
	Sfx.play(&"guide")
	return true


## El siguiente punto importante; Vector2.INF si no lo hay.
static func goal(player: PlayerController, arena: Arena) -> Vector2:
	var run := arena.run
	if run.active:
		return run.next_spot(player.global_position)
	if arena.map.map_id == &"island":
		return _service(player, &"home_farm" if Story.current(SaveManager.profile).get("goal", &"") == &"harvest" else &"travel")
	var step := Story.current(SaveManager.profile)
	if Story.is_done(SaveManager.profile):
		return _service(player, &"contracts")
	return _service(player, ERRANDS.get(step.get("goal", &""), &"portal"))


static func _service(player: PlayerController, id: StringName) -> Vector2:
	if not player.is_inside_tree():
		return Vector2.INF
	for node: Interactable in player.get_tree().get_nodes_in_group(Interactable.GROUP):
		if node.service == id:
			return node.global_position
	return Vector2.INF


func _ready() -> void:
	add_to_group(&"path_guide")


func _process(delta: float) -> void:
	_age += delta
	if _age >= TIME or not is_instance_valid(_player):
		queue_free()
		return
	_again -= delta
	if _again <= 0.0:
		_again = 0.4
		var nav := NavGrid.of(self)
		_path = nav.find_path(_player.global_position, _goal) if nav != null else PackedVector2Array()
		if _path.size() < 2:
			_path = [_player.global_position, _goal]
	queue_redraw()


func _draw() -> void:
	var fade := minf(1.0, minf(_age * 4.0, (TIME - _age) * 2.0))
	var from := _player.global_position
	var walked := 0.0
	# Las flechas avanzan hacia el destino.
	var next := 16.0 + fmod(_age * 34.0, STEP)
	for i in range(1, _path.size()):
		var way := from.direction_to(_path[i])
		var span := from.distance_to(_path[i])
		while next < walked + span and next < AHEAD:
			_arrow(from + way * (next - walked), way, fade * (1.0 - 0.6 * next / AHEAD))
			next += STEP
		walked += span
		from = _path[i]
	if walked < AHEAD:
		var beat := fmod(_age, 0.8) / 0.8
		draw_arc(_goal, 8.0 + 14.0 * beat, 0.0, TAU, 28, Color(COLOR, fade * (1.0 - beat)), 2.0)


func _arrow(at: Vector2, way: Vector2, power: float) -> void:
	var side := way.orthogonal() * 8.0
	var shape := PackedVector2Array([at + way * 10.0, at + side - way * 5.0, at - way, at - side - way * 5.0])
	draw_circle(at, 15.0, Color(COLOR, 0.10 * power))
	draw_circle(at, 10.0, Color(COLOR, 0.14 * power))
	draw_colored_polygon(shape, Color(COLOR, 0.95 * power))
	draw_polyline(shape + PackedVector2Array([shape[0]]), Color(UiKit.INK, 0.6 * power), 1.0)
