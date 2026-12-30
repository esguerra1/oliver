class_name Main
extends Node
## Une menú, red, arena y HUD. También admite argumentos para probar sin menú:
##   godot --path . -- --host --race=galid
##   godot --path . -- --join=127.0.0.1 --race=noctalid

const ARENA: PackedScene = preload("res://world/arena.tscn")

var arena: Arena
var race_id: StringName = RaceDB.DEFAULT

@onready var menu: Control = $UI/Menu
@onready var hud: Hud = $UI/Hud
@onready var race_picker: OptionButton = $UI/Menu/Box/Race
@onready var address: LineEdit = $UI/Menu/Box/Address
@onready var status: Label = $UI/Menu/Box/Status


func _ready() -> void:
	for id: StringName in RaceDB.RACES:
		race_picker.add_item(RaceDB.RACES[id].display_name)
		race_picker.set_item_metadata(-1, id)
	$UI/Menu/Box/Host.pressed.connect(_on_host_pressed)
	$UI/Menu/Box/Join.pressed.connect(_on_join_pressed)
	NetworkManager.session_started.connect(_on_session_started)
	NetworkManager.session_ended.connect(_on_session_ended)
	hud.hide()
	_read_arguments()


func _on_host_pressed() -> void:
	race_id = race_picker.get_selected_metadata()
	_report(NetworkManager.host())


func _on_join_pressed() -> void:
	race_id = race_picker.get_selected_metadata()
	status.text = "Conectando…"
	_report(NetworkManager.join(address.text))


func _report(error: Error) -> void:
	if error != OK:
		status.text = "Error de red: %s" % error_string(error)


func _on_session_started() -> void:
	menu.hide()
	arena = ARENA.instantiate()
	add_child(arena)
	arena.spawner.local_player_spawned.connect(_on_local_player_spawned)
	arena.spawner.request_join(race_id)


func _on_local_player_spawned(player: PlayerController) -> void:
	hud.bind(player)
	hud.show()


func _on_session_ended(reason: String) -> void:
	if is_instance_valid(arena):
		arena.queue_free()
	hud.hide()
	menu.show()
	status.text = reason


func _read_arguments() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--race="):
			race_id = StringName(arg.trim_prefix("--race="))
	for arg in args:
		if arg == "--host":
			_report(NetworkManager.host())
		elif arg.begins_with("--join="):
			_report(NetworkManager.join(arg.trim_prefix("--join=")))
