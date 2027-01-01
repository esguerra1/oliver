class_name RunCoach
extends Node
## Acompaña a quien todavía no ha vencido ninguna mazmorra: le enseña el camino sin que lo pida y le explica cada cosa justo
## cuando la necesita. En cuanto gana una, se calla para siempre.

## Cada cuánto vuelve a salir el camino si no avanza.
const EVERY: float = 9.0
const FIRST: float = 2.0
## Con enemigos más cerca que esto no se molesta con flechas.
const CALM: float = 90.0
const LOW_HEALTH: float = 0.45
## Botones que señala cada tarjeta.
const POINTS: Dictionary[StringName, StringName] = { &"ultimate": &"ultimate", &"potion": &"use_consumable_1" }

var ui: GameUi
var _left: float = FIRST


static func needed(profile: PlayerProfile) -> bool:
	return profile.cleared.is_empty()


func _process(delta: float) -> void:
	var player := ui.player
	if ui.arena == null or not ui.arena.run.active or not is_instance_valid(player) or not needed(SaveManager.profile):
		_left = FIRST
		return
	if ui.busy() or ui.cinema.playing or player.life_state != PlayerController.LifeState.ALIVE:
		return
	if player.health < player.max_health() * LOW_HEALTH and SaveManager.profile.consumables.get(TouchControls.consumable(&"use_consumable_1"), 0) > 0:
		_teach(&"potion")
	else:
		ui.settle_guide(&"potion")
	if player.ultimate_charge >= PlayerController.MAX_ULTIMATE:
		_teach(&"ultimate")
	_left -= delta
	if _left > 0.0:
		return
	if _fighting(player):
		_left = 1.0
		return
	_left = EVERY
	_teach(&"monolith")
	PathGuide.lead(player, ui.arena)


func _teach(id: StringName) -> void:
	if ui.guide(id) and POINTS.has(id):
		ui.touch.point(POINTS[id], 7.0)


func _fighting(player: PlayerController) -> bool:
	return ui.get_tree().get_nodes_in_group(&"enemies").any(func(node: Node) -> bool:
		return node is Enemy and node.is_alive() and node.global_position.distance_to(player.global_position) < CALM)
