class_name PathGuide
extends RefCounted
## A dónde toca ir ahora: lo marca un punto discreto en el minimapa. En el suelo no se pinta nada; el camino lo cuentan los faroles.

const COLOR := Color("#ffe27a")
## Servicio de la plaza al que lleva cada tipo de encargo; los demás se cumplen cruzando el Portal.
const ERRANDS: Dictionary[StringName, StringName] = { &"upgrade": &"forge", &"eat": &"tavern", &"build": &"travel", &"harvest": &"travel" }


## El siguiente punto importante; Vector2.INF si no lo hay.
static func goal(player: PlayerController, arena: Arena) -> Vector2:
	var run := arena.run
	if run.active:
		return run.next_spot(player.global_position)
	if arena.map.map_id == &"island":
		return _service(player, &"home_farm" if Story.current(SaveManager.profile).get("goal", &"") == &"harvest" else &"travel")
	var errand: Array = Awakening.ERRANDS.get(SaveManager.profile.wake, [])
	if not errand.is_empty():
		return _service(player, errand[1])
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
