class_name Npc
extends Interactable
## Habitante del hub: respira, mira a quien se acerca y ofrece un servicio.

@export var display_name: String = ""
@export var race_id: StringName = &"mycelid"
## Clip de reposo: &"idle", &"sit"...
@export var pose: StringName = &"idle"

var _greeted: bool = false

@onready var visual: CharacterVisual = $Visual


func _ready() -> void:
	super()
	visual.set_body_sheet(RaceDB.get_race(race_id).sheet)
	visual.set_state(pose)
	prompt = display_name


func _process(_delta: float) -> void:
	var player := PlayerController.local(self)
	var near := player != null and player.global_position.distance_to(global_position) < 80.0
	visual.facing = global_position.direction_to(player.global_position) if near else Vector2.DOWN
	if near and not _greeted:
		visual.play_action(&"wave")
		get_tree().create_timer(1.2).timeout.connect(func() -> void:
			if is_inside_tree() and visual.current_action() == &"wave":
				visual.play_action(&"use"))
	_greeted = near


func use(player: PlayerController) -> void:
	visual.play_action(&"use")
	super(player)
