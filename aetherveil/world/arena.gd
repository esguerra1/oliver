class_name Arena
extends Node2D
## Partida en curso: une el mapa, los efectos, los personajes y el clima. Vive toda la sesión; al viajar solo se cambian
## el mapa y sus objetos, así nadie se desconecta ni pierde su estado.

signal map_changed(map: GameMap)
signal travel_started(map_id: StringName)

## Escena del mapa; la de sus objetos se llama igual con «_props». Se cargan al viajar: en un celular no caben todos a la vez.
const MAPS: Dictionary[StringName, String] = {
	&"hub": "res://world/maps/hub", &"grove": "res://world/maps/whispering_grove", &"cinder": "res://world/maps/cinder_moor", &"dunes": "res://world/maps/lost_dunes",
	&"sunken": "res://world/maps/sunken_sanctuary",
}
const TRAVEL_TIME: float = 2.2

## Mapa inicial del anfitrión. Las pruebas y --host empiezan en la Arboleda; el menú, en el hub.
static var start_map: StringName = &"grove"

var map: GameMap
## Lo que el líder tiene marcado en el Portal: { map, difficulty }. Lo ve todo el escuadrón.
var choice: Dictionary = { "map": &"grove", "difficulty": 0 }
signal choice_changed
var props: Node2D
var _traveling: bool = false

@onready var spawner: PlayerSpawner = $PlayerSpawner
@onready var enemies: EnemySpawner = $EnemySpawner
@onready var relay: AttackRelay = $Relay
@onready var run: RunDirector = $Run
@onready var nav: NavGrid = $NavGrid
@onready var trades: TradeManager = $Trades
@onready var events: MapEvents = $Events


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
func travel(id: StringName, difficulty: int = 0) -> void:
	if _traveling or not multiplayer.is_server() or not MAPS.has(id):
		return
	_traveling = true
	_announce.rpc(id, difficulty)
	await get_tree().create_timer(TRAVEL_TIME).timeout
	if not is_inside_tree():
		return
	enemies.clear()
	_load_map.rpc(id, difficulty)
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
func request_travel(id: StringName, difficulty: int) -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == 1:
		travel(id, difficulty)


## El líder cambia de incursión o dificultad: todos lo ven en su Portal antes de cruzar.
func choose(id: StringName, difficulty: int) -> void:
	if multiplayer.is_server():
		_show_choice.rpc(id, difficulty)


@rpc("authority", "call_local", "reliable")
func _show_choice(id: StringName, difficulty: int) -> void:
	if Biomes.ALL.has(id):
		choice = { "map": id, "difficulty": clampi(difficulty, 0, Biomes.DIFFICULTIES.size() - 1) }
		choice_changed.emit()


@rpc("authority", "call_local", "reliable")
func _announce(id: StringName, difficulty: int) -> void:
	_show_choice(id, difficulty)
	travel_started.emit(id)
	for player: PlayerController in get_tree().get_nodes_in_group(&"players"):
		Fx.pulse(player, PulseFx.Kind.GLYPH, player.global_position, 34.0, Color("#b9a4ff"), TRAVEL_TIME, player, true)
		Fx.pulse(player, PulseFx.Kind.SWIRL, player.global_position, 40.0, Color("#8ff5e4"), TRAVEL_TIME, player)
	Sfx.play(&"spell_2", 2.0, Vector2.INF, 0.6)


@rpc("any_peer", "call_remote", "reliable")
func _request_map() -> void:
	if multiplayer.is_server():
		var peer := multiplayer.get_remote_sender_id()
		_load_map.rpc_id(peer, map.map_id, run.difficulty)
		_show_choice.rpc_id(peer, choice.map, choice.difficulty)
		run.send_to(peer)


@rpc("authority", "call_local", "reliable")
func _load_map(id: StringName, difficulty: int) -> void:
	if MAPS.has(id) and (map == null or map.map_id != id or multiplayer.is_server()):
		_apply_map(id, difficulty)


func _apply_map(id: StringName, difficulty: int = 0) -> void:
	if map != null:
		map.queue_free()
		props.queue_free()
		for node in get_tree().get_nodes_in_group(&"loot_layer") + [$FxLayer]:
			for child in node.get_children():
				child.queue_free()
		# Lo viejo sale del árbol ya: dos mapas a la vez mezclarían sus muros.
		remove_child(map)
		$Entities.remove_child(props)
	map = (load(MAPS[id] + ".tscn") as PackedScene).instantiate()
	map.name = "Map"
	props = (load(MAPS[id] + "_props.tscn") as PackedScene).instantiate()
	props.name = "Props"
	add_child(map)
	move_child(map, 0)
	$Entities.add_child(props)
	$Entities/Dummy.position = map.landmarks.get(&"dummy", Vector2(120, 6))
	$Entities/Dummy2.position = map.landmarks.get(&"dummy", Vector2(9000, 9000)) + Vector2(-34, 40)
	$Entities/Dummy3.position = map.landmarks.get(&"dummy", Vector2(9000, 9000)) + Vector2(34, 40)
	nav.clear()
	run.setup(map, difficulty)
	events.reset()
	$Critters.setup(id)
	var player := PlayerController.local(self)
	if player != null:
		map.limit_camera(player.camera)
		player.camera.reset_smoothing()
	map_changed.emit(map)
	# En todos los peers: el servidor busca caminos con ella y cada uno vigila con ella que su jugador no se salga.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if is_inside_tree() and map.map_id == id:
		nav.build(map.bounds, map.landmarks.get(&"camp", Vector2.ZERO))
