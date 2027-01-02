class_name Arena
extends Node2D
## Partida en curso: une el mapa, los efectos, los personajes y el clima. Vive toda la sesión; al viajar solo se cambian
## el mapa y sus objetos, así nadie se desconecta ni pierde su estado.

signal map_changed(map: GameMap)
signal travel_started(map_id: StringName)

## Escena del mapa; la de sus objetos se llama igual con «_props». Se cargan al viajar: en un celular no caben todos a la vez.
const MAPS: Dictionary[StringName, String] = {
	&"hub": "res://world/maps/hub", &"grove": "res://world/maps/whispering_grove", &"cinder": "res://world/maps/cinder_moor", &"dunes": "res://world/maps/lost_dunes",
	&"sunken": "res://world/maps/sunken_sanctuary", &"quartz": "res://world/maps/crystal_desert", &"island": "res://world/maps/island",
	&"eclipse": "res://world/maps/eclipse_ruins", &"mire": "res://world/maps/black_mire", &"peaks": "res://world/maps/frost_peaks", &"court": "res://world/maps/chaos_court",
}
const TRAVEL_TIME: float = 2.2

## Mapa inicial del anfitrión. Las pruebas y --host empiezan en la Arboleda; el menú, en el hub.
static var start_map: StringName = &"grove"

var map: GameMap
## Recién llegado a la sala de otro: si el anfitrión está en la plaza, no hay que montarla otra vez.
var _fresh: bool = true
## Número del viaje en curso; el servidor lo sube en cada uno.
var _trip: int = 0
## Quién ha pedido llevarnos a su propia isla.
var _inviting: int = 0
## Lo que el líder tiene marcado en el Portal: { map, difficulty }. Lo ve todo el escuadrón.
var choice: Dictionary = { "map": &"grove", "difficulty": 0, "mods": [] as Array[StringName] }
signal choice_changed
## Alguien del grupo pide ir a una isla: { from, owner }. Solo lo oye el líder.
signal island_asked(from: int, owner: int)
var props: Node2D
var _traveling: bool = false

@onready var spawner: PlayerSpawner = $PlayerSpawner
@onready var enemies: EnemySpawner = $EnemySpawner
@onready var relay: AttackRelay = $Relay
@onready var run: RunDirector = $Run
@onready var nav: NavGrid = $NavGrid
@onready var trades: TradeManager = $Trades
@onready var events: MapEvents = $Events
var route: RunRoute
var night: FirstNight
var plaza: PlazaWake
@onready var home: HomeLink = $Home
@onready var relics: RelicSystem = $Relics
@onready var ritual: RitualArena = $Ritual


func _ready() -> void:
	night = FirstNight.new(self)
	night.name = "FirstNight"
	add_child(night)
	plaza = PlazaWake.new()
	plaza.name = "PlazaWake"
	add_child(plaza)
	route = RunRoute.new(run, events, plaza)
	route.name = "Route"
	add_child(route)
	spawner.local_player_spawned.connect(func(player: PlayerController) -> void:
		map.limit_camera(player.camera)
		player.camera.settle())
	run.finished.connect(func(victory: bool) -> void:
		if not victory:
			travel(&"hub"))
	# Si el dueño de la isla se va de la sala, las visitas vuelven a casa.
	multiplayer.peer_disconnected.connect(func(id: int) -> void:
		if multiplayer.is_server() and id == home.owner_peer:
			travel(&"hub"))
	# Al entrar en la sala de otro se empieza en la plaza, que el menú ya tiene cargada: antes se montaba primero otro mapa
	# entero y luego el bueno, y el celular se quedaba congelado.
	_apply_map(start_map if multiplayer.is_server() else &"hub")
	if not multiplayer.is_server():
		_request_map.rpc_id(1)


func in_hub() -> bool:
	return map.peaceful


## Servidor: cuenta atrás visible, y todo el grupo cruza a la vez.
## extra: { mods } de una Grieta o { owner } de una isla.
func travel(id: StringName, difficulty: int = 0, extra: Dictionary = {}) -> void:
	if _traveling or not multiplayer.is_server() or not MAPS.has(id):
		return
	_traveling = true
	extra = extra.duplicate()
	_announce.rpc(id, difficulty, extra)
	await get_tree().create_timer(TRAVEL_TIME).timeout
	if not is_inside_tree():
		return
	enemies.clear()
	_trip += 1
	extra.trip = _trip
	_load_map.rpc(id, difficulty, extra)
	var index := 0
	for player: PlayerController in get_tree().get_nodes_in_group(&"players"):
		var at := spawn_point(index)
		player.server_respawn(at, 1.0)
		index += 1
	_traveling = false


## Servidor: al otro lado sin cuenta atrás, y todos en ese punto (la caída de la primera noche).
func drop(id: StringName, at: Vector2) -> void:
	if _traveling or not multiplayer.is_server() or not MAPS.has(id):
		return
	enemies.clear()
	_trip += 1
	_load_map.rpc(id, 0, { "trip": _trip })
	for player: PlayerController in get_tree().get_nodes_in_group(&"players"):
		player.server_respawn(at, 1.0)


func spawn_point(index: int) -> Vector2:
	return map.landmarks[&"camp"] + Vector2.from_angle(TAU * index / NetworkManager.MAX_PLAYERS) * 32.0


## Solo el líder (el anfitrión) abre el Portal del Velo.
@rpc("any_peer", "call_local", "reliable")
func request_travel(id: StringName, difficulty: int, mods: Array = []) -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == 1:
		travel(id, difficulty, { "mods": mods } if not mods.is_empty() else {})


## Bram: ir a la isla de alguien del grupo. El líder zarpa; los demás se lo piden. Si es de otro, su partida dice si nos recibe.
func sail(owner: int) -> void:
	if not multiplayer.is_server():
		_ask_island.rpc_id(1, owner)
	elif owner == 1 or owner == _inviting:
		travel(&"island", 0, { "owner": owner })
	else:
		_knock.rpc_id(owner)


@rpc("any_peer", "call_remote", "reliable")
func _ask_island(owner: int) -> void:
	if multiplayer.is_server() and map.peaceful and PlayerController.find(self, owner) != null:
		var from := multiplayer.get_remote_sender_id()
		_inviting = from if from == owner else 0
		island_asked.emit(from, owner)


## En la pantalla del dueño: ¿recibe a este grupo?
@rpc("authority", "call_local", "reliable")
func _knock() -> void:
	var access := SaveManager.profile.home.access
	var friends: Dictionary = Social.book("friends")
	var all_friends := get_tree().get_nodes_in_group(&"players").all(func(player: PlayerController) -> bool: return player.is_local() or friends.has(player.tag))
	_open_door.rpc_id(1, access == &"all" or (access == &"friends" and all_friends))


@rpc("any_peer", "call_local", "reliable")
func _open_door(welcome: bool) -> void:
	var owner := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not map.peaceful or PlayerController.find(self, owner) == null:
		return
	if welcome:
		travel(&"island", 0, { "owner": owner })
	else:
		get_tree().call_group(&"service_listener", &"notice", "%s no recibe visitas ahora" % PlayerController.find(self, owner).display_name)


## El líder cambia de incursión o dificultad: todos lo ven en su Portal antes de cruzar.
func choose(id: StringName, difficulty: int, mods: Array = []) -> void:
	if multiplayer.is_server():
		_show_choice.rpc(id, difficulty, mods)


@rpc("authority", "call_local", "reliable")
func _show_choice(id: StringName, difficulty: int, mods: Array = []) -> void:
	if Biomes.ALL.has(id):
		choice = { "map": id, "difficulty": clampi(difficulty, 0, Biomes.DIFFICULTIES.size() - 1), "mods": Rifts.read_mods(mods) }
		choice_changed.emit()


@rpc("authority", "call_local", "reliable")
func _announce(id: StringName, difficulty: int, extra: Dictionary) -> void:
	_show_choice(id, difficulty, extra.get("mods", []))
	travel_started.emit(id)
	for player: PlayerController in get_tree().get_nodes_in_group(&"players"):
		Fx.pulse(player, PulseFx.Kind.GLYPH, player.global_position, 34.0, Color("#b9a4ff"), TRAVEL_TIME, player, true)
		Fx.pulse(player, PulseFx.Kind.SWIRL, player.global_position, 40.0, Color("#8ff5e4"), TRAVEL_TIME, player)
	Sfx.play(&"travel")


@rpc("any_peer", "call_remote", "reliable")
func _request_map() -> void:
	if multiplayer.is_server():
		var peer := multiplayer.get_remote_sender_id()
		_load_map.rpc_id(peer, map.map_id, run.difficulty, { "mods": run.mods, "owner": home.owner_peer, "trip": _trip })
		_show_choice.rpc_id(peer, choice.map, choice.difficulty, choice.mods)
		home.send_to(peer)
		run.send_to(peer)
		relics.send_to(peer)
		ritual.send_to(peer)


@rpc("authority", "call_local", "reliable")
func _load_map(id: StringName, difficulty: int, extra: Dictionary) -> void:
	# Quien entra justo durante un viaje lo recibe dos veces: solo cuenta la primera.
	var trip := int(extra.get("trip", 0))
	if not multiplayer.is_server() and _fresh and id == &"hub" and map.map_id == id:
		_trip = trip
	_fresh = false
	if MAPS.has(id) and (map == null or map.map_id != id or trip != _trip or multiplayer.is_server()):
		_trip = trip
		_apply_map(id, difficulty, extra)


func _apply_map(id: StringName, difficulty: int = 0, extra: Dictionary = {}) -> void:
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
	DayCycle.place = Biomes.ALL[id].get("hour", -1.0) if Biomes.ALL.has(id) else DayCycle.CITY if id == &"hub" else -1.0
	props = (load(MAPS[id] + "_props.tscn") as PackedScene).instantiate()
	props.name = "Props"
	add_child(map)
	move_child(map, 0)
	$Entities.add_child(props)
	$Entities/Dummy.position = map.landmarks.get(&"dummy", map.landmarks[&"camp"] + Vector2(70, -40) if not map.peaceful else Vector2(9000, 9000))
	$Entities/Dummy2.position = map.landmarks.get(&"dummy", Vector2(9000, 9000)) + Vector2(-34, 40)
	$Entities/Dummy3.position = map.landmarks.get(&"dummy", Vector2(9000, 9000)) + Vector2(34, 40)
	nav.clear()
	relics.reset()
	night.end()
	if night.due(id):
		night.begin(map)
	plaza.setup(map, props)
	run.night = night
	run.setup(map, difficulty, Rifts.read_mods(extra.get("mods", [])))
	home.enter(int(extra.get("owner", 0)) if id == &"island" else 0)
	events.reset()
	route.reset()
	ritual.reset()
	$Critters.setup(id)
	$Breeze.setup(id)
	var player := PlayerController.local(self)
	if player != null:
		map.limit_camera(player.camera)
		player.camera.settle()
	map_changed.emit(map)
	# En todos los peers: el servidor busca caminos con ella y cada uno vigila con ella que su jugador no se salga.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if is_inside_tree() and map.map_id == id:
		nav.build(map.bounds, map.landmarks.get(&"camp", Vector2.ZERO), run.doors())
