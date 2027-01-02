class_name RunDirector
extends Node2D
## Dirige una incursión: grupos de enemigos, dos monolitos, puerta del Santuario, jefe y Eco de Éter. Qué hay en cada una lo
## dice Biomes; la dificultad la elige el líder en el Portal.
## El servidor decide; los clientes reciben el estado en _sync y solo lo pintan.

signal changed
signal echo_changed(value: float, level: int)
signal finished(victory: bool)
## Este jugador puede elegir una bendición.
signal boon_offered

const GROUP: StringName = &"run_director"
const GATE_AT := Vector2(0, -446)
const RESPAWN_TIME: float = 10.0
## Los grupos se colocan antes de que entren en pantalla: esperan acampados, no aparecen de la nada.
const WAKE_DISTANCE: float = 330.0
## Enemigos a la vez en una oleada: 4 a solas y 1 más por aliado. El resto espera su turno en el portal.
const CROWD: int = 4
const WAVE_REST: float = 3.0
const ECHO_PER_SECOND: float = 0.13
const ECHO_NAMES: Array[String] = ["En calma", "Murmullo", "Resonancia", "Clamor", "Cataclismo"]
## El Santuario está en el mismo sitio en todos los mapas.
const BOSS_AT := Vector2(0, -740)
## Su centro, y medio alto. El medio ancho de cada uno está en Biomes («lair_width»).
const LAIR := Vector2(0, -710)
const LAIR_TALL: float = 240.0

# --- Estado compartido.
var active: bool = false
## La incursión en curso (Biomes.ALL) y su dificultad (Biomes.DIFFICULTIES).
var biome: Dictionary = Biomes.ALL[&"grove"]
var biome_id: StringName = &"grove"
var difficulty: int = 0
var echo: float = 0.0
var purified: Array[StringName] = []
## Monolito en plena defensa; vacío si ninguno.
var channeling: StringName = &""
var wave: int = 0
## Qué pide cada monolito esta vez (MonolithTrial.ALL).
var trials: Dictionary = {}
## Los grupos de esta incursión, ya barajados: [dónde, quiénes]. Solo en el servidor.
var camps: Array = []
var trial: MonolithTrial
## El camino propio de los mapas largos (RunWay); null en los demás.
var way: RunWay
var gate_open: bool = false
## Veces que el jefe ha tumbado a todo el grupo en esta incursión.
var tries: int = 0
var boss: Boss
var won: bool = false
## Reglas rotas de la Grieta en curso (Rifts.MODS); vacío en una incursión normal.
var mods: Array[StringName] = []
## Lo que se puede recoger: [x, y, tipo]. Lo coloca el servidor.
var nodes: Array = []

## El guion de la primera noche: mientras dura, decide él qué sale y cuándo.
var night: FirstNight

## Las pruebas lo apagan para que nada ataque.
var spawning: bool = true

var _woken: Dictionary[int, bool] = {}
## Quién salió de cada grupo, para saber si queda alguien.
var _foes: Dictionary[int, Array] = {}
var _wave_enemies: Array[Enemy] = []
var _wave_left: float = 0.0
## Los de esta oleada que aún no han salido.
var _wave_queue: Array = []
var _spawn_left: float = 0.0
var _dead_time: Dictionary[int, float] = {}
var _sync_left: float = 0.0
var _wipe_left: float = -1.0
## Este jugador ya ha dejado su rastro en esta caída.
var _spilled: bool = false
var _gate: StaticBody2D
var _plaque: GatePlaque
var _monolith_nodes: Array[Interactable] = []
var _exit: Interactable
var _nodes_built: bool = false


static func of(context: Node) -> RunDirector:
	return context.get_tree().get_first_node_in_group(GROUP) as RunDirector


@onready var _ritual: RitualArena = get_node(^"../Ritual")


func _ready() -> void:
	add_to_group(GROUP)
	add_sibling.call_deferred(BattleMusic.new(self))
	trial = MonolithTrial.new(self)
	add_sibling.call_deferred(trial)


## Todos los peers, al cargar un mapa.
func setup(map: GameMap, p_difficulty: int = 0, p_mods: Array[StringName] = []) -> void:
	active = not map.peaceful
	mods = p_mods if active else ([] as Array[StringName])
	nodes = []
	_nodes_built = false
	difficulty = clampi(p_difficulty, 0, Biomes.DIFFICULTIES.size() - 1) if active else 0
	if active:
		biome_id = map.map_id
		biome = Biomes.ALL[biome_id]
	WeatherManager.set_pool(biome.weather if active else {})
	echo = Rifts.ECHO_START if has_mod(&"echo") else 0.0
	purified = []
	channeling = &""
	trial.clear()
	trials = MonolithTrial.deal(biome.monoliths.keys(), SaveManager.profile.cleared.is_empty())
	if dreaming():
		WeatherManager.set_pool({ 0: 1.0 })
		trials[FirstNight.MONOLITH] = &"waves"
	camps = _shuffle_camps()
	wave = 0
	gate_open = false
	tries = 0
	_spilled = false
	won = false
	boss = null
	_woken.clear()
	_foes.clear()
	_wave_enemies.clear()
	_wave_queue.clear()
	_dead_time.clear()
	SaveManager.profile.boons.clear()
	SaveManager.profile.trial = Rifts.stats(mods)
	SaveManager.profile.changed.emit()
	if active:
		RunTally.reset()
	_wipe_left = -1.0
	for node in get_children():
		node.queue_free()
	_monolith_nodes.clear()
	_gate = null
	way = null
	if active:
		_build_gate()
		way = RunWay.of_map(self, biome_id)
		if way != null:
			add_child(way)
		for id: StringName in biome.monoliths:
			var node := Interactable.new()
			node.position = biome.monoliths[id].at + Vector2(0, 14)
			node.prompt = "Purificar"
			node.hold_time = 1.5
			node.reach = 46.0
			node.service = id
			node.used.connect(func(_player: PlayerController) -> void: _request_purify.rpc_id(1, id))
			add_child(node)
			_monolith_nodes.append(node)
		for at: Vector2 in biome.chests if not dreaming() else []:
			add_child(RunChest.create(at))
		for at: Vector2 in biome.get("fishing", []) if not dreaming() else []:
			add_child(FishingSpot.create(at, biome_id))
		Remnant.place(self)
	changed.emit()


## Los mismos sitios con otra gente. El que guarda la escalinata no se mueve: es el más duro.
func _shuffle_camps() -> Array:
	var groups: Array = biome.camps.map(func(camp: Array) -> Array: return camp[1].duplicate())
	var last: Array = groups.pop_back()
	groups.shuffle()
	groups.append(last)
	var out: Array = []
	for i in groups.size():
		out.append([biome.camps[i][0], groups[i]])
	return out


## El punto del Santuario más cercano a `at` que queda a `margin` de su borde.
func in_lair(at: Vector2, margin: float = 0.0) -> Vector2:
	var half := Vector2(biome.lair_width, LAIR_TALL) - Vector2(margin, margin)
	return LAIR + ((at - LAIR) / half).limit_length(1.0) * half


func dreaming() -> bool:
	return night != null and night.on


func is_rift() -> bool:
	return not mods.is_empty()


func in_ritual() -> bool:
	return _ritual.busy()


func has_mod(id: StringName) -> bool:
	return id in mods


## Cuánto botín da esta dificultad.
func loot_scale() -> float:
	return Biomes.DIFFICULTIES[difficulty].loot if active else 1.0


func echo_level() -> int:
	return clampi(int(echo / 25.0), 0, 4)


func objective() -> String:
	if not active:
		return "Tu hogar en el Velo" if (get_parent() as Arena).map.map_id == &"island" else "Entra al Portal del Velo"
	if won:
		return "¡%s ha caído! Vuelve por el portal" % biome.boss_name.get_slice(",", 0)
	if is_instance_valid(boss) and boss.is_alive():
		if boss.goal() != "":
			return boss.goal()
		return ("Derrota a %s" % biome.boss_name.get_slice(",", 0)).replace("a Coloso", "al Coloso").replace("a Leviatán", "al Leviatán").replace("a Oráculo", "al Oráculo")
	if channeling != &"" and trial.kind != &"waves":
		return trial.objective()
	if channeling != &"":
		var goal: String = MonolithTrial.ALL[&"waves"].goal
		return (goal.replace("de 3", "de %d" % FirstNight.WAVES.size()) if dreaming() else goal) % [biome.monoliths[channeling].name, wave]
	if dreaming():
		return night.objective()
	if _ritual.busy():
		return "Resiste dentro del círculo: %d s" % ceili(_ritual.left)
	if _ritual.charge > 0.0:
		return "Quédate en el círculo rúnico"
	if way != null and way.objective() != "":
		return way.objective()
	if gate_open:
		return "Sube la escalinata: %s" % biome.lair
	return "Purifica los 2 monolitos" if purified.is_empty() else "Purifica el último monolito"


## A dónde ir ahora, para el minimapa. Vector2.INF si no hay nada que señalar.
func next_spot(from: Vector2) -> Vector2:
	if won:
		return _exit.global_position if is_instance_valid(_exit) else Vector2.INF
	if is_instance_valid(boss) and boss.is_alive():
		return boss.global_position
	if channeling != &"":
		var spot := trial.next_spot(from)
		return spot if spot != Vector2.INF else biome.monoliths[channeling].at as Vector2
	if dreaming():
		return night.next_spot()
	if _ritual.busy() or _ritual.charge > 0.0:
		return _ritual.global_position
	if way != null and way.next_spot(from) != Vector2.INF:
		return way.next_spot(from)
	if gate_open:
		return BOSS_AT + Vector2(0, 60)
	var best := Vector2.INF
	for id: StringName in biome.monoliths:
		var at: Vector2 = biome.monoliths[id].at + Vector2(0, 14)
		if id not in purified and (best == Vector2.INF or at.distance_squared_to(from) < best.distance_squared_to(from)):
			best = at
	return best


# ====================================================================================================
# Servidor
# ====================================================================================================

func _physics_process(delta: float) -> void:
	if not active or not multiplayer.is_server():
		return
	var players := get_tree().get_nodes_in_group(&"players")
	if players.is_empty():
		return
	if dreaming():
		_run_waves(delta)
		return
	_check_fallen(players, delta)
	if nodes.is_empty() and NavGrid.of(self).is_ready():
		_place_nodes()
	if won or not spawning:
		return
	var rate := WeatherManager.ether_echo_rate() * (2.0 if has_mod(&"echo") else 1.0) * (2.0 if is_instance_valid(boss) and boss.phase >= 2 else 1.0)
	echo = minf(100.0, echo + ECHO_PER_SECOND * rate * delta)
	EnemySpawner.of(self).echo_level = echo_level()
	EnemySpawner.of(self).difficulty = difficulty
	_wake_camps(players)
	if way != null and boss == null:
		way.serve(delta, _standing(players))
	_run_waves(delta)
	if gate_open and boss == null and not _ritual.busy():
		for player: PlayerController in players:
			if player.life_state == PlayerController.LifeState.ALIVE and player.global_position.y < -560.0:
				_start_boss()
				break
	_sync_left -= delta
	if _sync_left <= 0.0:
		_send()


## Cerca de los grupos y de los cofres, nunca en mitad del camino.
func _place_nodes() -> void:
	var nav := NavGrid.of(self)
	# La escalinata se deja libre.
	var spots: Array = biome.camps.slice(0, -1).map(func(camp: Array) -> Vector2: return camp[0])
	spots.append_array(biome.chests)
	spots.shuffle()
	var kinds: Array = [biome.gather, biome.gather, biome.gather, &"wood", &"ore", &"fiber"]
	for i in kinds.size():
		var center: Vector2 = spots[i % spots.size()]
		var best := nav.random_open(center, 40.0, 110.0)
		for tries in 60:
			var at := nav.random_open(center, 40.0, 110.0)
			if GameMap.hazard_at(self, at) == &"" and nav.by_wall(at) and nodes.all(func(other: Array) -> bool: return at.distance_to(Vector2(other[0], other[1])) > 60.0):
				best = at
				break
		nodes.append([best.x, best.y, String(kinds[i])])
	_send()


func _build_nodes() -> void:
	if _nodes_built or nodes.is_empty():
		return
	_nodes_built = true
	for entry: Array in nodes:
		add_child(HarvestNode.create(StringName(entry[2]), Vector2(entry[0], entry[1])))
	_build_memories()


## Los recuerdos que le faltan a este jugador, cerca de los cofres y de los grupos. Cada pantalla coloca los suyos.
func _build_memories() -> void:
	var nav := NavGrid.of(self)
	while not nav.is_ready():
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	var spots: Array = biome.chests + biome.camps.map(func(camp: Array) -> Vector2: return camp[0])
	var waiting := Memories.waiting(SaveManager.profile, biome_id)
	for i in waiting.size():
		var at := nav.random_open(spots[i % spots.size()], 50.0, 90.0)
		for tries in 12:
			if GameMap.hazard_at(self, at) == &"" and nodes.all(func(other: Array) -> bool: return at.distance_to(Vector2(other[0], other[1])) > 46.0):
				break
			at = nav.random_open(spots[i % spots.size()], 50.0, 110.0)
		add_child(MemoryEcho.create(biome_id, waiting[i], at))


func _wake_camps(players: Array[Node]) -> void:
	# En plena defensa no se suma nadie de fuera.
	if channeling != &"" or _ritual.busy() or not NavGrid.of(self).is_ready():
		return
	for i: int in camps.size():
		if _woken.has(i):
			continue
		for player: PlayerController in players:
			if player.global_position.distance_to(camps[i][0]) < WAKE_DISTANCE:
				_woken[i] = true
				var group := spawn_group(camps[i][1], camps[i][0], 10.0, 45.0)
				_foes[i] = group
				for enemy in group:
					enemy.camped = true
					enemy.pack = group
				break


func _standing(players: Array[Node]) -> Array[PlayerController]:
	var out: Array[PlayerController] = []
	for player: PlayerController in players:
		if player.life_state == PlayerController.LifeState.ALIVE:
			out.append(player)
	return out


## Ya salieron y no queda ninguno en pie.
func camp_clear(i: int) -> bool:
	return _foes.has(i) and not _foes[i].any(func(enemy: Variant) -> bool: return is_instance_valid(enemy) and (enemy as Enemy).is_alive())


# --- El camino (RunWay): pide y avisa por aquí, que es quien está siempre en el mismo sitio del árbol.

func refresh() -> void:
	_send.call_deferred()


func request_way(id: StringName) -> void:
	_request_way.rpc_id(1, id)


@rpc("any_peer", "call_local", "reliable")
func _request_way(id: StringName) -> void:
	if not multiplayer.is_server() or way == null or channeling != &"" or _ritual.busy() or won or boss != null:
		return
	way.request(id, PlayerController.find(self, multiplayer.get_remote_sender_id()))


func way_event(id: StringName, value: int) -> void:
	_way_event.rpc(id, value)


@rpc("authority", "call_local", "reliable")
func _way_event(id: StringName, value: int) -> void:
	if way != null:
		way.play(id, value)


## Un "!" al final del tipo lo hace élite. Con el Eco alto aparecen más élites.
func spawn_group(kinds: Array, center: Vector2, near: float, far: float, appear: float = 0.55) -> Array[Enemy]:
	var nav := NavGrid.of(self)
	var group: Array[Enemy] = []
	for entry: StringName in kinds:
		var text := String(entry)
		var elite := text.ends_with("!") or randf() < 0.04 * echo_level()
		var at := center
		if nav != null and nav.is_ready():
			at = _clear_spot(nav, center, near, far)
		var enemy := EnemySpawner.of(self).spawn_enemy(StringName(text.trim_suffix("!")), at, elite, appear)
		if enemy != null:
			group.append(enemy)
	return group


## Un hueco que no esté encima de ningún jugador ni de otro enemigo recién llegado.
func _clear_spot(nav: NavGrid, center: Vector2, near: float, far: float) -> Vector2:
	var best := center
	var widest := -1.0
	for i in 10:
		var at := nav.random_open(center, near, far)
		var gap := 90.0
		for player: Node2D in get_tree().get_nodes_in_group(&"players"):
			gap = minf(gap, at.distance_to(player.global_position))
		for enemy: Node2D in get_tree().get_nodes_in_group(&"enemies"):
			gap = minf(gap, at.distance_to(enemy.global_position) * 2.0)
		if gap > widest:
			widest = gap
			best = at
		if gap >= 90.0:
			break
	return best


@rpc("any_peer", "call_local", "reliable")
func _request_purify(id: StringName) -> void:
	if not multiplayer.is_server() or channeling != &"" or _ritual.busy() or id in purified or not biome.monoliths.has(id):
		return
	if dreaming() and (id != FirstNight.MONOLITH or night.beat != FirstNight.Beat.STONE):
		return
	var player := PlayerController.find(self, multiplayer.get_remote_sender_id())
	if player == null or player.global_position.distance_to(biome.monoliths[id].at) > 90.0:
		return
	channeling = id
	wave = 0
	_wave_left = 1.0
	_wave_enemies.clear()
	trial.start(id, trials.get(id, &"waves"))
	_send()
	_channel_fx.rpc(id, 0, trial.kind)


func _run_waves(delta: float) -> void:
	if channeling == &"":
		return
	if trial.kind != &"waves":
		if trial.tick(delta):
			purify(channeling)
		return
	_wave_enemies = _wave_enemies.filter(func(enemy: Variant) -> bool: return is_instance_valid(enemy) and (enemy as Enemy).is_alive())
	if not _wave_queue.is_empty():
		_spawn_left -= delta
		if _spawn_left <= 0.0 and _wave_enemies.size() < CROWD + get_tree().get_node_count_in_group(&"players") - 1:
			_spawn_left = 0.55
			_wave_enemies.append_array(spawn_group([_wave_queue.pop_front()], biome.monoliths[channeling].at + Vector2(0, 60), 55.0, 135.0, 1.1))
		return
	if not _wave_enemies.is_empty():
		return
	_wave_left -= delta
	if _wave_left > 0.0:
		return
	var waves: Array = FirstNight.WAVES if dreaming() else biome.monoliths[channeling].waves
	if wave >= waves.size():
		purify(channeling)
		return
	var kinds: Array = waves[wave].duplicate()
	for extra in maxi(0, get_tree().get_nodes_in_group(&"players").size() - 1):
		kinds.append(kinds[0])
	wave += 1
	_wave_left = WAVE_REST
	_channel_fx.rpc(channeling, wave, &"waves")
	_wave_queue = kinds
	_spawn_left = 0.6
	_send()


func purify(id: StringName) -> void:
	channeling = &""
	trial.dismiss()
	wave = 0
	if id not in purified:
		purified.append(id)
		if not dreaming():
			RelicSystem.of(self).earn(Relics.MONOLITH_XP)
	echo = minf(100.0, echo + 8.0)
	_purified_fx.rpc(id, echo_level())
	if way != null:
		way.purified(id)
	_ready_gate()
	if dreaming():
		night.purified()
	_send()


func _ready_gate() -> void:
	if purified.size() >= biome.monoliths.size() and (way == null or way.ready_for_gate()):
		gate_open = true


func _start_boss() -> void:
	# El duelo es con el jefe: lo que venía persiguiendo al grupo se deshace en la puerta.
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and enemy.is_alive():
			enemy.dissolve()
	boss = EnemySpawner.of(self).spawn_enemy(biome.boss, biome.get("boss_at", BOSS_AT)) as Boss
	boss.died.connect(func(_enemy: Enemy) -> void: _victory())
	_send()


func _victory() -> void:
	won = true
	_send()
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and enemy.is_alive() and enemy != boss:
			enemy._die(Vector2.ZERO)
	for player: PlayerController in get_tree().get_nodes_in_group(&"players"):
		if player.life_state != PlayerController.LifeState.ALIVE:
			player.server_respawn(player.global_position, 0.6)
	_victory_fx.rpc()


## Muerto con aliados en pie: vuelve en el Campamento. Todos fuera de combate: la incursión fracasa.
func _check_fallen(players: Array[Node], delta: float) -> void:
	var standing := players.any(func(player: PlayerController) -> bool: return player.life_state == PlayerController.LifeState.ALIVE and not NetworkManager.is_away(player.peer_id))
	if not standing:
		if _wipe_left < 0.0:
			_wipe_left = 4.5
			_wipe_fx.rpc()
		_wipe_left -= delta
		if _wipe_left <= 0.0:
			_wipe_left = -1.0
			if way != null and way.rest >= 0:
				_retry(players)
			else:
				finished.emit(false)
		return
	_wipe_left = -1.0
	for player: PlayerController in players:
		if player.life_state == PlayerController.LifeState.DEAD:
			_dead_time[player.peer_id] = _dead_time.get(player.peer_id, 0.0) + delta
			if _dead_time[player.peer_id] >= RESPAWN_TIME:
				_dead_time.erase(player.peer_id)
				player.server_respawn(way.respawn() if way != null else Vector2(0, 70))
		else:
			_dead_time.erase(player.peer_id)


## En los mapas largos no se vuelve a la plaza: se vuelve al último descanso. Lo vencido sigue vencido; lo demás se recompone.
func _retry(players: Array[Node]) -> void:
	channeling = &""
	trial.dismiss()
	wave = 0
	_wave_queue.clear()
	_wave_enemies.clear()
	_dead_time.clear()
	for i: int in _foes.keys():
		if not camp_clear(i):
			_foes.erase(i)
			_woken.erase(i)
	boss = null
	EnemySpawner.of(self).clear()
	_retry_fx.rpc()
	for i in players.size():
		(players[i] as PlayerController).server_respawn(way.respawn() + Vector2.from_angle(TAU * i / NetworkManager.MAX_PLAYERS) * 24.0, 1.0)
	_send()


# ====================================================================================================
# Todos los peers
# ====================================================================================================

func _state() -> Dictionary:
	return { "echo": echo, "purified": purified, "channel": channeling, "wave": wave, "gate": gate_open, "won": won, "nodes": nodes, "trial": trial.state(), "way": way.state() if way != null else {},
			"boss": String(boss.name) if is_instance_valid(boss) else "" }


func _send() -> void:
	_sync_left = 1.0
	_ready_gate()
	_sync.rpc(_state())


func send_to(peer: int) -> void:
	_sync.rpc_id(peer, _state())


@rpc("authority", "call_local", "reliable")
func _sync(state: Dictionary) -> void:
	var before := echo_level()
	if not multiplayer.is_server():
		echo = state.echo
		purified.assign(state.purified)
		channeling = state.channel
		wave = state.wave
		trial.read(state.trial)
		won = state.won
		if state.boss != "" and not is_instance_valid(boss):
			for node in get_tree().get_nodes_in_group(&"enemies"):
				if node.name == state.boss:
					boss = node as Boss
	if active and state.get("nodes") is Array and not _nodes_built:
		nodes = state.nodes
		_build_nodes()
	if state.gate:
		open_gate()
	if way != null:
		way.read(state.get("way"))
	for node in _monolith_nodes:
		node.enabled = channeling == &"" and node.service not in purified and not won and (not dreaming() or node.service == FirstNight.MONOLITH and night.beat == FirstNight.Beat.STONE)
	if won and _exit == null:
		_build_exit()
	echo_changed.emit(echo, echo_level())
	if echo_level() > before and PlayerController.local(self) != null:
		Sfx.play(&"echo")
	changed.emit()


func _build_gate() -> void:
	_gate = StaticBody2D.new()
	_gate.position = GATE_AT
	_gate.collision_layer = PhysicsLayers.WORLD
	_gate.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(130, 12)
	shape.shape = box
	_gate.add_child(shape)
	_gate.add_child(VeilGate.new())
	add_child(_gate)
	if not dreaming():
		var plaque := GatePlaque.create(biome_id, difficulty)
		plaque.position = GATE_AT - Vector2(0, 22)
		add_child(plaque)
		_plaque = plaque


## Puertas cerradas por ahora (véase NavGrid.build).
func doors() -> Array[RID]:
	var out: Array[RID] = []
	if is_instance_valid(_gate):
		out.append(_gate.get_rid())
	if way != null:
		out.append_array(way.doors())
	return out


func open_gate() -> void:
	gate_open = true
	if not is_instance_valid(_gate):
		return
	Fx.pulse(self, PulseFx.Kind.RING, GATE_AT, 90.0, Color("#8ff5e4"), 0.8, null, true)
	for i in 6:
		Fx.debris(self, GATE_AT + Vector2(-50 + i * 20, 0), &"ether", 12, Vector2.ZERO, 1.6, 30.0)
	Fx.light(self, GATE_AT - Vector2(0, 30), Color("#8ff5e4"), 3.0, 0.8)
	CameraShake.shake(self, 0.5, GATE_AT, 900.0)
	Sfx.play(&"gate")
	if not won and boss == null:
		get_tree().call_group(&"service_listener", &"warn", BossIntro.of(biome.boss).omen, Color("#c79bff"))
	_gate.queue_free()
	_gate = null


func _build_exit() -> void:
	_exit = Interactable.new()
	# Sale cuando el jefe ya se ha deshecho.
	if is_instance_valid(boss):
		var exit := _exit
		await get_tree().create_timer(BossRules.DEATH_TIME).timeout
		if not is_instance_valid(exit) or exit != _exit:
			return
	_exit.position = Vector2(0, -610)
	_exit.prompt = "Volver a La Raíz Flotante"
	_exit.service = &"return"
	_exit.reach = 40.0
	_exit.add_child(VeilGate.portal())
	add_child(_exit)
	Fx.arrive(_exit, Color("#b9a4ff"))


@rpc("authority", "call_local", "reliable")
func _channel_fx(id: StringName, step: int, kind: StringName) -> void:
	var at: Vector2 = biome.monoliths[id].at
	var color: Color = biome.monoliths[id].color
	Fx.pulse(self, PulseFx.Kind.GLYPH, at + Vector2(0, 20), 70.0, color, 1.2, null, true)
	Fx.pulse(self, PulseFx.Kind.TAUNT, at + Vector2(0, 10), 130.0, color, 1.0)
	Fx.light(self, at - Vector2(0, 40), color, 2.6, 0.8)
	CameraShake.shake(self, 0.4, at, 420.0)
	Sfx.play(&"monolith", 0.0, at)
	if kind != &"waves":
		FloatingText.spawn(self, at - Vector2(0, 100), MonolithTrial.ALL[kind].name, FloatingText.Style.REACTION, color)
	if step > 0:
		FloatingText.spawn(self, at - Vector2(0, 100), "Oleada %d" % step, FloatingText.Style.REACTION, color)


## Alguien ha cogido una chispa.
@rpc("authority", "call_local", "reliable")
func _spark_fx(at: Vector2, color: Color) -> void:
	Fx.pulse(self, PulseFx.Kind.RING, at, 34.0, color, 0.4, null, true)
	Fx.debris(self, at - Vector2(0, 8), &"ether", 10, Vector2.ZERO, 1.2, 12.0)
	Sfx.play(&"orb", 0.0, at, 1.2)


@rpc("authority", "call_local", "reliable")
func _purified_fx(id: StringName, level: int) -> void:
	var at: Vector2 = biome.monoliths[id].at
	var color: Color = biome.monoliths[id].color
	Fx.pulse(self, PulseFx.Kind.LEVEL_UP, at + Vector2(0, 6), 90.0, color, 2.0)
	Fx.pulse(self, PulseFx.Kind.RING, at, 160.0, color, 0.9, null, true)
	Fx.debris(self, at, &"ether", 50, Vector2.ZERO, 2.4, 50.0)
	Fx.light(self, at - Vector2(0, 40), color, 4.0, 1.2)
	CameraShake.shake(self, 0.6, at, 600.0)
	Sfx.play(&"purify")
	FloatingText.spawn(self, at - Vector2(0, 100), "Monolito purificado", FloatingText.Style.REACTION, color)
	var player := PlayerController.local(self)
	if player != null:
		SaveManager.profile.track(&"purify")
		SaveManager.profile.add_run_xp(90)
		RunRewards.drop_loot(self, at + Vector2(0, 34), 2, 45, player.level, level)
		RunRewards.tears(self, at + Vector2(0, 34), 12, level)
		# La primera noche ya trae una carta: una cosa nueva cada vez.
		if not dreaming():
			boon_offered.emit()


@rpc("authority", "call_local", "reliable")
func _victory_fx() -> void:
	# Lo que el jefe dejó a medias se desvanece con él.
	for node in get_tree().get_first_node_in_group(TelegraphedAttack.FX_LAYER_GROUP).get_children():
		var attack := node as TelegraphedAttack
		if attack != null and attack.params.source_peer == 0:
			attack.cancel()
	SaveManager.profile.runs_won += 1
	var first := not SaveManager.profile.cleared.has(biome_id)
	SaveManager.profile.cleared[biome_id] = maxi(SaveManager.profile.cleared.get(biome_id, 0), difficulty + 1)
	# El primer sello de una zona se celebra al volver a la plaza.
	if first:
		Seals.fresh = biome_id
		RunTally.prizes = Seals.grant(SaveManager.profile)
	SaveManager.profile.track(&"boss")
	RunRewards.boss_fallen(self, biome_id)
	RunTally.finish(true)
	if RunTally.rank() == "S":
		SaveManager.profile.track(&"rank_s")
	if RunTally.falls == 0:
		SaveManager.profile.track(&"flawless")
	RunTally.weekly = WeeklyBoss.win(SaveManager.profile, biome_id)
	if is_rift():
		RunTally.record = SaveManager.profile.record_rift(difficulty, RunTally.seconds)
		RunTally.rift = true
		SaveManager.profile.track(&"rift")
	CloudSave.soon()
	finished.emit(true)
	for player: PlayerController in get_tree().get_nodes_in_group(&"players"):
		if player.life_state == PlayerController.LifeState.ALIVE:
			player.visual.play_action(&"cheer")
			Fx.debris(player, player.global_position, &"gold", 24, Vector2.ZERO, 1.6)


## El jugador de esta pantalla ha caído del todo: deja parte de su ámbar donde estaba. Una vez por caída.
func _drop_remnant() -> void:
	var player := PlayerController.local(self)
	if player == null or _spilled or dreaming():
		return
	_spilled = true
	RunTally.spilled = Remnant.leave(self, player.global_position)


func watch_fall(player: PlayerController) -> void:
	player.life_state_changed.connect(func(state: PlayerController.LifeState) -> void:
		if state == PlayerController.LifeState.DEAD and active and not won:
			_drop_remnant()
		elif state == PlayerController.LifeState.ALIVE:
			_spilled = false
			RunTally.spilled = 0)


@rpc("authority", "call_local", "reliable")
func _retry_fx() -> void:
	boss = null
	tries += 1
	for node in get_tree().get_first_node_in_group(TelegraphedAttack.FX_LAYER_GROUP).get_children():
		if node is TelegraphedAttack:
			(node as TelegraphedAttack).cancel()
	var shift := GameMap.of(self).get_node_or_null(^"LairShift")
	if shift != null:
		shift.queue_free()
	changed.emit()


@rpc("authority", "call_local", "reliable")
func _wipe_fx() -> void:
	_drop_remnant()
	if way == null or way.rest < 0:
		RunTally.finish(false)
	CameraShake.shake(self, 0.8)
	Sfx.play(&"wipe")
	var player := PlayerController.local(self)
	if player != null:
		player.notice.emit("El Velo os reclama…")
