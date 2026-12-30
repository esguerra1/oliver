class_name Interactable
extends Node2D
## Algo que se usa con [E]. La interfaz pinta el aviso; quien escucha `used` decide qué ocurre.

signal used(player: PlayerController)

const GROUP: StringName = &"interactables"

@export var service: StringName
@export var prompt: String = "Usar"
@export var reach: float = 34.0
## 0 = una pulsación; más = segundos que hay que mantener.
@export var hold_time: float = 0.0
@export var enabled: bool = true


func _ready() -> void:
	add_to_group(GROUP)


func use(player: PlayerController) -> void:
	used.emit(player)
	get_tree().call_group(&"service_listener", &"open_service", service, self)


static func nearest(player: PlayerController) -> Interactable:
	var best: Interactable = null
	var closest := INF
	for node in player.get_tree().get_nodes_in_group(GROUP):
		var candidate := node as Interactable
		var distance := candidate.global_position.distance_to(player.global_position)
		if candidate.enabled and distance <= candidate.reach and distance < closest:
			closest = distance
			best = candidate
	return best
