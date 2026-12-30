class_name PlayerSpawner
extends MultiplayerSpawner
## Crea un jugador por peer. El cliente pide entrar con su raza; el servidor decide y replica.

signal local_player_spawned(player: PlayerController)

@export var player_scene: PackedScene
@export var spawn_radius: float = 40.0


func _enter_tree() -> void:
	# Debe existir antes de recibir el primer spawn.
	spawn_function = _build_player


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)


## La llama cada peer cuando su partida ya está cargada.
func request_join(race_id: StringName) -> void:
	_server_join.rpc_id(PlayerController.SERVER_ID, race_id)


@rpc("any_peer", "call_local", "reliable")
func _server_join(race_id: StringName) -> void:
	var id := multiplayer.get_remote_sender_id()
	var players := get_node(spawn_path)
	if not multiplayer.is_server() or players.has_node(str(id)):
		return
	var offset := Vector2.from_angle(TAU * players.get_child_count() / NetworkManager.MAX_PLAYERS) * spawn_radius
	spawn({ "id": id, "race": race_id, "position": offset })


func _build_player(data: Dictionary) -> Node:
	var player: PlayerController = player_scene.instantiate()
	player.setup(data.id, data.race, data.position)
	if data.id == multiplayer.get_unique_id():
		player.ready.connect(func() -> void: local_player_spawned.emit(player))
	return player


func _on_peer_disconnected(id: int) -> void:
	if multiplayer.is_server() and get_node(spawn_path).has_node(str(id)):
		get_node(spawn_path).get_node(str(id)).queue_free()
