class_name Arena
extends Node2D
## Partida en curso: une el mapa, los efectos, los personajes y el clima. Vive toda la sesión; al viajar solo se cambian
## el mapa y sus objetos, así nadie se desconecta ni pierde su estado.

signal map_changed(map: GameMap)
signal travel_started(map_id: StringName)

const MAPS: Dictionary[StringName, Array] = {
	&"hub": [preload("res://world/maps/hub.tscn"), preload("res://world/maps/hub_props.tscn")],
	&"grove": [preload("res://world/maps/whispering_grove.tscn"), preload("res://world/maps/whispering_grove_props.tscn")],
}
const TRAVEL_TIME: float = 2.2

## Mapa inicial del anfitrión. Las pruebas y --host empiezan en la Arboleda; el menú, en el hub.
static var start_map: StringName = &"grove"

var map: GameMap
var props: Node2D
var _traveling: bool = false

@onready var spawner: PlayerSpawner = $PlayerSpawner
@onready var enemies: EnemySpawner = $EnemySpawner
@onready var relay: AttackRelay = $Relay
@onready var run: RunDirector = $Run
@onready var nav: NavGrid = $NavGrid
@onready var trades: TradeManager = $Trades


func _ready() -> void:
	spawner.local_player_spawned.connect(func(player: PlayerController) -> void:
		map.limit_camera(player.camera)
		player.camera.reset_smoothing())
	run.finished.connect(func(victory: bool) -> void:
		if not victory:
			travel(&"hub"))
	_apply_map(start_map)
	if not multiplayer.is_server():
		_request_map.rpc_id(1)


func in_hub() -> bool:
	return map.peaceful


## Servidor: cuenta atrás visible, y todo el grupo cruza a la vez.
func travel(id: StringName) -> void:
	if _traveling or not multiplayer.is_server() or not MAPS.has(id):
		return
	_traveling = true
	_announce.rpc(id)
	await get_tree().create_timer(TRAVEL_TIME).timeout
	if not is_inside_tree():
		return
	enemies.clear()
	_load_map.rpc(id)
	var index := 0
	for player: PlayerController in get_tree().get_nodes_in_group(&"players"):
		var at := spawn_point(index)
		player.server_respawn(at, 1.0)
		index += 1
	_traveling = false


func spawn_point(index: int) -> Vector2:
	return map.landmarks[&"camp"] + Vector2.from_angle(TAU * index / NetworkManager.MAX_PLAYERS) * 32.0


## Solo el líder (el anfitrión) abre el Portal del Velo.
@rpc("any_peer", "call_local", "reliable")
func request_travel(id: StringName) -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == 1:
		travel(id)


@rpc("authority", "call_local", "reliable")
func _announce(id: StringName) -> void:
	travel_started.emit(id)
	for player: PlayerController in get_tree().get_nodes_in_group(&"players"):
		Fx.pulse(player, PulseFx.Kind.GLYPH, player.global_position, 34.0, Color("#b9a4ff"), TRAVEL_TIME, player, true)
		Fx.pulse(player, PulseFx.Kind.SWIRL, player.global_position, 40.0, Color("#8ff5e4"), TRAVEL_TIME, player)
	Sfx.play(&"spell_2", 2.0, Vector2.INF, 0.6)


@rpc("any_peer", "call_remote", "reliable")
func _request_map() -> void:
	if multiplayer.is_server():
		var peer := multiplayer.get_remote_sender_id()
		_load_map.rpc_id(peer, map.map_id)
		run.send_to(peer)


@rpc("authority", "call_local", "reliable")
func _load_map(id: StringName) -> void:
	if MAPS.has(id) and (map == null or map.map_id != id or multiplayer.is_server()):
		_apply_map(id)


func _apply_map(id: StringName) -> void:
	if map != null:
		map.queue_free()
		props.queue_free()
		for node in get_tree().get_nodes_in_group(&"loot_layer") + [$FxLayer]:
			for child in node.get_children():
				child.queue_free()
		# Lo viejo sale del árbol ya: dos mapas a la vez mezclarían sus muros.
		remove_child(map)
		$Entities.remove_child(props)
	map = MAPS[id][0].instantiate()
	map.name = "Map"
	props = MAPS[id][1].instantiate()
	props.name = "Props"
	add_child(map)
	move_child(map, 0)
	$Entities.add_child(props)
	$Entities/Dummy.position = map.landmarks.get(&"dummy", Vector2(120, 6))
	$Entities/Dummy2.position = map.landmarks.get(&"dummy", Vector2(9000, 9000)) + Vector2(-34, 40)
	$Entities/Dummy3.position = map.landmarks.get(&"dummy", Vector2(9000, 9000)) + Vector2(34, 40)
	nav.clear()
	run.setup(map)
	var player := PlayerController.local(self)
	if player != null:
		map.limit_camera(player.camera)
		player.camera.reset_smoothing()
	map_changed.emit(map)
	if multiplayer.is_server():
		await get_tree().physics_frame
		await get_tree().physics_frame
		if is_inside_tree() and map.map_id == id:
			nav.build(map.bounds)
