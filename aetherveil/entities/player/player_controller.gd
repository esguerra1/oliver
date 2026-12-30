class_name PlayerController
extends CharacterBody2D
## Jugador: movimiento, dash, cambio de arma, habilidades y estado de vida, listo para ENet.
##
## Reparto de autoridad (co-op PvE, el servidor es uno de los jugadores):
##   - Dueño (peer_id): entrada, movimiento, dash y cooldowns. Replica por OwnerSync.
##   - Servidor (1): vida, estado, reanimación y barra de Ultimate. Replica por ServerSync.
## Así el control responde al instante y nadie puede cambiar su vida desde el cliente sin pasar por el servidor.
##
## La UI no se consulta desde aquí: solo escucha estas señales.

signal health_changed(current: float, maximum: float)
signal life_state_changed(state: LifeState)
signal ultimate_changed(charge: float, maximum: float)
signal weapon_swapped(index: int, weapon: WeaponData)
signal skill_used(slot: WeaponData.Slot, cooldown: float)
signal dash_used(cooldown: float)
signal revive_progress_changed(ratio: float)

enum LifeState { ALIVE, DOWNED, DEAD }

const SERVER_ID: int = 1
const MAX_ULTIMATE: float = 100.0
const ACTIONS: Dictionary[StringName, WeaponData.Slot] = {
	&"attack": WeaponData.Slot.BASIC,
	&"skill_1": WeaponData.Slot.SKILL_1,
	&"skill_2": WeaponData.Slot.SKILL_2,
}

@export_group("Movimiento")
@export var base_speed: float = 120.0
@export var acceleration: float = 1100.0
@export var friction: float = 1400.0

@export_group("Dash")
@export var dash_speed: float = 380.0
@export var dash_time: float = 0.16
@export var dash_cooldown: float = 0.9
## Los i-frames duran un poco más que el dash, para que el final no castigue.
@export var dash_iframes: float = 0.24
@export var ghost_interval: float = 0.03

@export_group("Incapacitación")
@export var bleedout_time: float = 25.0
@export var revive_time: float = 3.0
@export var revive_range: float = 28.0
@export_range(0.05, 1.0, 0.05) var revive_health_ratio: float = 0.4

@export_group("Equipo")
## Exactamente dos armas.
@export var weapons: Array[WeaponData] = []

# --- Lo asigna setup() antes de entrar al árbol, igual en todos los peers.
var peer_id: int = SERVER_ID
var race: RaceData

# --- Replicado por OwnerSync (autoridad: dueño).
var net_position: Vector2 = Vector2.ZERO
var aim_direction: Vector2 = Vector2.RIGHT
var is_dashing: bool = false
var is_moving: bool = false
var is_reviving: bool = false
var weapon_index: int = 0:
	set(value):
		if value == weapon_index:
			return
		weapon_index = value
		weapon_swapped.emit(weapon_index, current_weapon())

# --- Replicado por ServerSync (autoridad: servidor).
var health: float = 100.0:
	set(value):
		health = value
		health_changed.emit(health, max_health())
var life_state: LifeState = LifeState.ALIVE:
	set(value):
		if value == life_state:
			return
		life_state = value
		_on_life_state_changed()
var ultimate_charge: float = 0.0:
	set(value):
		ultimate_charge = value
		ultimate_changed.emit(ultimate_charge, MAX_ULTIMATE)
var bleedout_left: float = 0.0
var revive_progress: float = 0.0:
	set(value):
		revive_progress = value
		revive_progress_changed.emit(revive_progress)

# --- Solo en el dueño.
var _dash_left: float = 0.0
var _dash_cooldown_left: float = 0.0
var _iframes_left: float = 0.0
var _dash_direction: Vector2 = Vector2.RIGHT
var _knockback: Vector2 = Vector2.ZERO
var _lock_left: float = 0.0
## Vector2i(arma, slot) -> segundos. Se enfrían aunque el arma esté guardada.
var _cooldowns: Dictionary[Vector2i, float] = {}
var _reviving: PlayerController

# --- Solo en el servidor: quién está reanimando a este jugador.
var _revivers: Dictionary[int, bool] = {}
var _ghost_left: float = 0.0

@onready var visual: CharacterVisual = $Visual
@onready var camera: Camera2D = $Camera


# ====================================================================================================
# Preparación
# ====================================================================================================

## La llama la spawn_function del MultiplayerSpawner en cada peer, ANTES de entrar al árbol:
## los sincronizadores leen su autoridad al entrar.
func setup(id: int, race_id: StringName, spawn_position: Vector2) -> void:
	peer_id = id
	name = str(id)
	race = RaceDB.get_race(race_id)
	position = spawn_position
	net_position = spawn_position
	health = race.max_health
	set_multiplayer_authority(id) # recursivo: incluye OwnerSync
	$ServerSync.set_multiplayer_authority(SERVER_ID)


func _ready() -> void:
	add_to_group(&"players")
	if race == null:
		race = RaceDB.get_race(RaceDB.DEFAULT)
	visual.set_body_sheet(race.sheet)
	weapon_swapped.connect(_show_weapon)
	_show_weapon(weapon_index, current_weapon())
	camera.enabled = is_local()
	if is_local():
		camera.make_current()


func is_local() -> bool:
	return is_multiplayer_authority()


func max_health() -> float:
	return race.max_health if race != null else 100.0


func current_weapon() -> WeaponData:
	return weapons[weapon_index] if weapon_index < weapons.size() else null


func is_invulnerable() -> bool:
	return _iframes_left > 0.0


# ====================================================================================================
# Bucle
# ====================================================================================================

func _physics_process(delta: float) -> void:
	if is_local():
		_tick_timers(delta)
		_owner_process(delta)
	else:
		_follow_network(delta)
	if multiplayer.is_server():
		_server_process(delta)


func _process(delta: float) -> void:
	_update_visuals(delta)


func _tick_timers(delta: float) -> void:
	_dash_cooldown_left = maxf(0.0, _dash_cooldown_left - delta)
	_iframes_left = maxf(0.0, _iframes_left - delta)
	_lock_left = maxf(0.0, _lock_left - delta)
	for key: Vector2i in _cooldowns:
		_cooldowns[key] = maxf(0.0, _cooldowns[key] - delta)


func _owner_process(delta: float) -> void:
	if life_state != LifeState.ALIVE:
		_stop_reviving()
		is_dashing = false
		is_moving = false
		velocity = Vector2.ZERO
		net_position = global_position
		return
	aim_direction = global_position.direction_to(get_global_mouse_position())
	_handle_revive()
	if _reviving == null:
		_handle_combat_input()
	_move(delta)


## Copias remotas: persiguen la última posición recibida para esconder los saltos entre paquetes.
func _follow_network(delta: float) -> void:
	if global_position.distance_squared_to(net_position) > 96.0 * 96.0:
		global_position = net_position
	else:
		global_position = global_position.lerp(net_position, 1.0 - exp(-22.0 * delta))


# ====================================================================================================
# Movimiento y dash (dueño)
# ====================================================================================================

func _move(delta: float) -> void:
	# get_vector normaliza las diagonales: las 8 direcciones van a la misma velocidad.
	var input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if _reviving != null:
		input = Vector2.ZERO
	if Input.is_action_just_pressed(&"dash"):
		_try_dash(input)

	if _dash_left > 0.0:
		_dash_left -= delta
		velocity = _dash_direction * dash_speed
	else:
		is_dashing = false
		var target := input * base_speed * race.speed_multiplier * WeatherManager.speed_multiplier(race.id)
		velocity = velocity.move_toward(target, (friction if input.is_zero_approx() else acceleration) * delta)

	var own_velocity := velocity
	velocity += _knockback
	move_and_slide()
	# El empuje no se queda en la velocidad propia, salvo que una pared la haya frenado.
	velocity = own_velocity if get_slide_collision_count() == 0 else velocity - _knockback
	_knockback = _knockback.move_toward(Vector2.ZERO, 900.0 * delta)

	is_moving = not input.is_zero_approx()
	net_position = global_position


func _try_dash(input: Vector2) -> void:
	if _dash_cooldown_left > 0.0 or _dash_left > 0.0:
		return
	_dash_direction = aim_direction if input.is_zero_approx() else input.normalized()
	_dash_left = dash_time
	_dash_cooldown_left = dash_cooldown
	_iframes_left = dash_iframes
	is_dashing = true
	dash_used.emit(dash_cooldown)


# ====================================================================================================
# Armas y habilidades
# ====================================================================================================

func _handle_combat_input() -> void:
	if Input.is_action_just_pressed(&"swap_weapon"):
		swap_weapon()
	for action: StringName in ACTIONS:
		# El ataque básico se repite manteniendo; las habilidades, una por pulsación.
		var wants := Input.is_action_pressed(action) if action == &"attack" else Input.is_action_just_pressed(action)
		if wants:
			try_use_skill(ACTIONS[action])
	if Input.is_action_just_pressed(&"ultimate") and ultimate_charge >= MAX_ULTIMATE:
		_server_request_ultimate.rpc_id(SERVER_ID, weapon_index, get_global_mouse_position())


func swap_weapon() -> void:
	if weapons.size() > 1:
		weapon_index = (weapon_index + 1) % weapons.size()


## Devuelve true si la habilidad salió. Solo la llama el dueño.
func try_use_skill(slot: WeaponData.Slot) -> bool:
	var weapon := current_weapon()
	var skill := weapon.get_skill(slot) if weapon != null else null
	var key := Vector2i(weapon_index, slot)
	if skill == null or _lock_left > 0.0 or _cooldowns.get(key, 0.0) > 0.0:
		return false
	_cooldowns[key] = skill.cooldown
	_lock_left = skill.lock_time
	var target := global_position + (get_global_mouse_position() - global_position).limit_length(maxf(skill.cast_range, 1.0))
	_play_skill.rpc(weapon_index, slot, global_position, target)
	skill_used.emit(slot, skill.cooldown)
	return true


## El arma viaja en el RPC: weapon_index se sincroniza aparte y podría llegar después.
@rpc("authority", "call_local", "reliable")
func _play_skill(weapon: int, slot: WeaponData.Slot, origin: Vector2, target: Vector2) -> void:
	_execute_skill(weapon, slot, origin, target)


func _execute_skill(weapon: int, slot: WeaponData.Slot, origin: Vector2, target: Vector2) -> void:
	if weapon < 0 or weapon >= weapons.size():
		return
	var skill := weapons[weapon].get_skill(slot)
	if skill != null:
		visual.play_action(&"attack" if slot == WeaponData.Slot.BASIC else &"cast")
		skill.execute(self, origin, target)


## La Ultimate pasa por el servidor: gasta la barra una sola vez y es donde la Fase 4 detectará
## dos Ultimates en la misma zona en menos de 2 s.
@rpc("any_peer", "call_local", "reliable")
func _server_request_ultimate(weapon: int, target: Vector2) -> void:
	if not _is_server_call_from_owner() or life_state != LifeState.ALIVE or ultimate_charge < MAX_ULTIMATE:
		return
	if weapon < 0 or weapon >= weapons.size() or weapons[weapon].ultimate == null:
		return
	ultimate_charge = 0.0
	var reach := maxf(weapons[weapon].ultimate.cast_range, 1.0)
	_play_ultimate.rpc(weapon, global_position, global_position + (target - global_position).limit_length(reach))


@rpc("any_peer", "call_local", "reliable")
func _play_ultimate(weapon: int, origin: Vector2, target: Vector2) -> void:
	if multiplayer.get_remote_sender_id() == SERVER_ID:
		_execute_skill(weapon, WeaponData.Slot.ULTIMATE, origin, target)


## Servidor: la llaman los enemigos al recibir un golpe de este jugador.
func add_ultimate_charge(amount: float) -> void:
	if multiplayer.is_server():
		ultimate_charge = minf(MAX_ULTIMATE, ultimate_charge + amount)


# ====================================================================================================
# Daño, incapacitación y reanimación
# ====================================================================================================

## La llama TelegraphedAttack, solo en el peer dueño: los i-frames se evalúan donde se ve el dash.
func receive_hit(hit: HitInfo) -> void:
	if life_state != LifeState.ALIVE or is_invulnerable():
		return
	_knockback = hit.knockback_vector(global_position)
	_server_apply_damage.rpc_id(SERVER_ID, hit.damage, hit.type)


@rpc("any_peer", "call_local", "reliable")
func _server_apply_damage(amount: float, type: HitInfo.DamageType) -> void:
	if not _is_server_call_from_owner() or life_state != LifeState.ALIVE:
		return
	health = maxf(0.0, health - maxf(0.0, amount) * race.damage_multiplier(type))
	if health <= 0.0:
		bleedout_left = bleedout_time
		revive_progress = 0.0
		_revivers.clear()
		life_state = LifeState.DOWNED


## Servidor. Cura a un jugador en pie; a uno caído hay que reanimarlo.
func heal(amount: float) -> void:
	if multiplayer.is_server() and life_state == LifeState.ALIVE:
		health = minf(max_health(), health + maxf(0.0, amount) * WeatherManager.healing_multiplier(race.id))


func _server_process(delta: float) -> void:
	if life_state != LifeState.DOWNED:
		return
	var helpers := 0
	for id: int in _revivers:
		if _can_be_revived_by(id):
			helpers += 1
	if helpers > 0:
		# Mientras alguien ayuda, el temporizador se detiene.
		revive_progress = minf(1.0, revive_progress + delta * helpers / revive_time)
		if revive_progress >= 1.0:
			_revivers.clear()
			health = max_health() * revive_health_ratio
			life_state = LifeState.ALIVE
			revive_progress = 0.0
		return
	revive_progress = maxf(0.0, revive_progress - delta / revive_time)
	bleedout_left = maxf(0.0, bleedout_left - delta)
	if bleedout_left <= 0.0:
		life_state = LifeState.DEAD


func _can_be_revived_by(id: int) -> bool:
	var helper := get_parent().get_node_or_null(str(id)) as PlayerController
	return helper != null and helper != self and helper.life_state == LifeState.ALIVE \
			and helper.global_position.distance_to(global_position) <= revive_range * 1.5


## Dueño: con un caído al lado, [E] reanima en vez de lanzar la Skill 1.
func _handle_revive() -> void:
	var target := _find_downed_ally() if Input.is_action_pressed(&"revive") else null
	if target == _reviving:
		return
	_stop_reviving()
	if target != null:
		_reviving = target
		is_reviving = true
		target._server_set_reviver.rpc_id(SERVER_ID, true)


func _stop_reviving() -> void:
	if is_instance_valid(_reviving):
		_reviving._server_set_reviver.rpc_id(SERVER_ID, false)
	_reviving = null
	is_reviving = false


func _find_downed_ally() -> PlayerController:
	for node in get_tree().get_nodes_in_group(&"players"):
		var ally := node as PlayerController
		if ally != self and ally.life_state == LifeState.DOWNED \
				and ally.global_position.distance_to(global_position) <= revive_range:
			return ally
	return null


@rpc("any_peer", "call_local", "reliable")
func _server_set_reviver(active: bool) -> void:
	if not multiplayer.is_server():
		return
	if active:
		_revivers[multiplayer.get_remote_sender_id()] = true
	else:
		_revivers.erase(multiplayer.get_remote_sender_id())


func _on_life_state_changed() -> void:
	# Un caído no recibe golpes ni estorba.
	collision_layer = PhysicsLayers.PLAYERS if life_state == LifeState.ALIVE else 0
	if life_state == LifeState.ALIVE:
		_iframes_left = 1.0
	life_state_changed.emit(life_state)


## Un RPC "any_peer" lo puede enviar cualquiera: aquí se acepta solo al dueño de este personaje.
func _is_server_call_from_owner() -> bool:
	return multiplayer.is_server() and multiplayer.get_remote_sender_id() == peer_id


# ====================================================================================================
# Visuales (todos los peers, a partir del estado replicado)
# ====================================================================================================

func _update_visuals(delta: float) -> void:
	visual.facing = aim_direction
	visual.set_state(_visual_state())
	visual.modulate = Color(0.55, 0.55, 0.65) if life_state == LifeState.DEAD else Color.WHITE
	_ghost_left -= delta
	if is_dashing and _ghost_left <= 0.0:
		_ghost_left = ghost_interval
		var layer := get_tree().get_first_node_in_group(TelegraphedAttack.FX_LAYER_GROUP)
		if layer != null:
			visual.spawn_ghost(layer, Color(0.45, 0.85, 1.0, 0.6), 0.28)


func _visual_state() -> StringName:
	if life_state != LifeState.ALIVE:
		return &"downed" if life_state == LifeState.DOWNED else &"dead"
	if is_dashing:
		return &"dash"
	if is_reviving:
		return &"revive"
	return &"run" if is_moving else &"idle"


func _show_weapon(_index: int, weapon: WeaponData) -> void:
	visual.set_weapon_sheet(weapon.sheet if weapon != null else null)
