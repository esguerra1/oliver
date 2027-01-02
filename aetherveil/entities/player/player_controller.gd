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
signal shield_changed(amount: float)
signal loadout_changed
signal hurt(amount: float)
signal perfect_dodged
signal consumable_used(id: StringName)
signal notice(text: String)

enum LifeState { ALIVE, DOWNED, DEAD }

## Agarre y empuje sobre el cristal pulido (Desierto de Cristal).
const CRYSTAL_GRIP: float = 0.16
const CRYSTAL_SPEED: float = 1.22
const SERVER_ID: int = 1
## Entre un consumible y el siguiente.
const CONSUME_WAIT: float = 1.2
const MAX_ULTIMATE: float = 100.0
## La Ultimate se carga con el tiempo (race.ultimate.cooldown). Avanza a pasos para no mandar un dato por la red en cada cuadro.
const ULTIMATE_STEP: float = 0.25
## Segundos que adelanta una Esquiva Perfecta.
const DODGE_RUSH: float = 2.0
const ACTIONS: Dictionary[StringName, WeaponData.Slot] = {
	&"attack": WeaponData.Slot.BASIC,
	&"skill_1": WeaponData.Slot.SKILL_1,
	&"skill_2": WeaponData.Slot.SKILL_2,
	&"race_skill": WeaponData.Slot.RACE,
}
## Una pulsación hecha un poco antes de tiempo no se pierde: sale en cuanto se puede.
const INPUT_BUFFER: float = 0.18
const COMBO_WINDOW: float = 0.75
const PERFECT_DODGE_WINDOW: float = 0.17
const FOCUS_TIME: float = 2.5
const HITSTOP_MAX: float = 0.045
const PING_PAUSE: float = 1.0
const MAX_DAZE: float = 0.7
const EMOTES: Dictionary[StringName, StringName] = {
	&"wave": &"wave", &"heart": &"cheer", &"skull": &"sit", &"help": &"shout", &"laugh": &"cheer", &"star": &"cheer", &"go": &"shout", &"wait": &"sit",
}

@export_group("Movimiento")
@export var base_speed: float = 120.0
@export var acceleration: float = 1100.0
@export var friction: float = 1400.0
## Al cambiar de sentido se acelera más: el personaje obedece en el acto.
@export var turn_boost: float = 1.8
## Atacando se camina, pero más despacio.
@export_range(0.1, 1.0, 0.05) var attack_move: float = 0.5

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
## Exactamente dos armas. Las decide el loadout.
@export var weapons: Array[WeaponData] = []

# --- Lo asigna setup() antes de entrar al árbol, igual en todos los peers.
var peer_id: int = SERVER_ID
var race: RaceData

# --- Replicado por OwnerSync (autoridad: dueño).
var net_position: Vector2 = Vector2.ZERO:
	set(value):
		net_position = value
		_motion.push(value)
## Nombre, nivel, armas, bonificaciones y aspecto (ver PlayerProfile.loadout). Siempre se asigna un diccionario nuevo.
var loadout: Dictionary = {}:
	set(value):
		loadout = value
		_apply_loadout()
var aim_direction: Vector2 = Vector2.RIGHT
var is_dashing: bool = false:
	set(value):
		if value and not is_dashing and is_inside_tree():
			Sfx.play(&"dash", -5.0, global_position)
		is_dashing = value
var is_moving: bool = false
var is_reviving: bool = false
var weapon_index: int = 0:
	set(value):
		if value == weapon_index:
			return
		weapon_index = value
		weapon_swapped.emit(weapon_index, current_weapon())
		if is_inside_tree():
			Sfx.play(&"swap", -8.0, global_position)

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
var _ultimate_tick: float = 0.0
var shield: float = 0.0:
	set(value):
		if value > shield and is_inside_tree():
			_show_shield()
		shield = value
		shield_changed.emit(shield)
var bleedout_left: float = 0.0
var revive_progress: float = 0.0:
	set(value):
		revive_progress = value
		revive_progress_changed.emit(revive_progress)

# --- Derivado del loadout, igual en todos los peers.
var display_name: String = ""
## Título bajo el nombre (Titles); vacío si no lleva.
var title: StringName = &""
var level: int = 1
var stats: Dictionary = {}
var trail_color: Color = Color("#73d9ff")
var pet_id: StringName = &""
var pet_level: int = 1
## Corazones de afinidad de la mascota puesta.
var pet_bond: int = 0
## Player Tag; vacío si aún no tiene.
var tag: String = ""
## Cartas de Reliquia de esta incursión -> nivel.
var relics: Dictionary[StringName, int] = {}
## Aspecto por capas (véase Appearance).
var appearance: Dictionary = {}
## Lo que lleva puesto: tipo -> id de Cosmetics.
var look: Dictionary[StringName, StringName] = {}

var veil_left: float = 0.0
## Hojas de sus armas, retenidas para que cambiar de arma no lea del disco.
var _sheets: Array[Texture2D] = []

## Último tajo dibujado: el hitstop también lo congela.
var last_arc: SlashArc

# --- Solo en el dueño.
## La interfaz lo apaga mientras hay una ventana abierta.
var input_enabled: bool = true
## INF = apuntar con el ratón.
var aim_at: Vector2 = Vector2.INF
## Objeto o NPC con el que [E] interactúa ahora mismo.
var interactable: Interactable
var interact_progress: float = 0.0
var _dash_age: float = 10.0
var _focus_left: float = 0.0
var _buffered: StringName = &""
var _buffer_left: float = 0.0
var _combo_step: int = 0
var _combo_left: float = 0.0
var _slow_left: float = 0.0
var _hitstop_left: float = 0.0
## Movimiento forzado de una habilidad (salto, carga).
var _forced_velocity: Vector2 = Vector2.ZERO
var _forced_left: float = 0.0
var _consume_left: float = 0.0
var _interact_latch: bool = false
var _ping_left: float = 0.0
var _dash_left: float = 0.0
var _dash_cooldown_left: float = 0.0
var _iframes_left: float = 0.0
var _ground: StringName = &""
var _burn_left: float = 0.0
## Vigilancia de los límites del mapa (véase _stay_inside).
var _check_left: float = 0.0
var _safe_at: Vector2 = Vector2.INF
## Aturdido un instante por una descarga: ni camina ni ataca, pero sí puede esquivar.
var _dazed_left: float = 0.0
var _hasten: float = 0.0
var _previewing: StringName = &""
var _indicator: AimIndicator
var _hasten_left: float = 0.0
var _dash_direction: Vector2 = Vector2.RIGHT
var _knockback: Vector2 = Vector2.ZERO
var _lock_left: float = 0.0
## Vector2i(arma, slot) -> segundos. Se enfrían aunque el arma esté guardada.
var _cooldowns: Dictionary[Vector2i, float] = {}
var _reviving: PlayerController

# --- Solo en el servidor: quién está reanimando a este jugador.
var _revivers: Dictionary[int, bool] = {}
## Servidor: cuándo saltó el último escudo de conjunto (SetPowers).
var _ward_at: int = -100000
var _shield_left: float = 0.0
## Segundos en los que el escudo se ve de piedra (Tónico de Escudo).
var _stone_left: float = 0.0
## Mejoras de consumible en marcha: id → segundos.
var _brews: Dictionary[StringName, float] = {}
## Servidor: última bebida o lanzamiento, para no aceptar ráfagas imposibles.
var _consumed_at: int = -10000
var _regen_left: float = 1.0
var _bubble_left: float = PetDB.BUBBLE_EVERY
var _worn_look: Dictionary = {}
var _worn_face: Dictionary = {}
var _leech_pool: float = 0.0
var _shield_fx: PulseFx
var _nexus_glow: Sprite2D
## Mejora de cada arma: solo cambia cómo se ven sus tajos.
var _temper: Array[int] = [0, 0]
var _eyes: Sprite2D
var _pet: Pet
var _motion := NetMotion.new(0.033)
var _ghost_left: float = 0.0
var _was_dashing: bool = false

@onready var visual: CharacterVisual = $Visual
@onready var camera: CameraShake = $Camera


# ====================================================================================================
# Preparación
# ====================================================================================================

## La llama la spawn_function del MultiplayerSpawner en cada peer, ANTES de entrar al árbol:
## los sincronizadores leen su autoridad al entrar.
func setup(id: int, race_id: StringName, spawn_position: Vector2, p_loadout: Dictionary = {}) -> void:
	peer_id = id
	name = str(id)
	race = RaceDB.get_race(race_id)
	position = spawn_position
	net_position = spawn_position
	loadout = p_loadout
	health = max_health()
	set_multiplayer_authority(id) # recursivo: incluye OwnerSync
	$ServerSync.set_multiplayer_authority(SERVER_ID)


func _ready() -> void:
	add_to_group(&"players")
	if race == null:
		race = RaceDB.get_race(RaceDB.DEFAULT)
	visual.stepped.connect(_on_stepped)
	wall_min_slide_angle = 0.0
	weapon_swapped.connect(_show_weapon)
	_show_weapon(weapon_index, current_weapon())
	camera.enabled = is_local()
	if is_local():
		camera.make_current()
		visual.stand_out()
	_apply_loadout()
	Fx.arrive.call_deferred(self, trail_color)


static func find(context: Node, id: int) -> PlayerController:
	for node in context.get_tree().get_nodes_in_group(&"players"):
		if (node as PlayerController).peer_id == id:
			return node
	return null


static func local(context: Node) -> PlayerController:
	for node in context.get_tree().get_nodes_in_group(&"players"):
		if (node as PlayerController).is_local():
			return node
	return null


func _apply_loadout() -> void:
	var before := max_health()
	display_name = PlayerProfile.clean_name(str(loadout.get("name", "")))
	level = clampi(int(loadout.get("level", 1)), 1, PlayerProfile.MAX_LEVEL)
	stats = Stats.sanitized(loadout.get("stats", {}) if loadout.get("stats") is Dictionary else {})
	var ids: Array = loadout.get("weapons", []) if loadout.get("weapons") is Array else []
	if ids.size() == 2 and ItemDB.WEAPONS.has(StringName(str(ids[0]))) and ItemDB.WEAPONS.has(StringName(str(ids[1]))):
		weapons = [ItemDB.WEAPONS[StringName(str(ids[0]))], ItemDB.WEAPONS[StringName(str(ids[1]))]]
	_sheets.assign(weapons.map(func(weapon: WeaponData) -> Texture2D: return weapon.sheet))
	var tempered: Array = loadout.get("temper", []) if loadout.get("temper") is Array else []
	for i in 2:
		_temper[i] = clampi(int(tempered[i]), 0, ItemDB.MAX_UPGRADE) if i < tempered.size() and (tempered[i] is int or tempered[i] is float) else 0
	var sent_tag := str(loadout.get("tag", ""))
	tag = sent_tag if SocialBook.is_tag(sent_tag) else ""
	look.clear()
	var sent: Dictionary = loadout.get("look") if loadout.get("look") is Dictionary else {}
	for kind in Cosmetics.KINDS:
		look[kind] = Cosmetics.valid(kind, sent.get(String(kind), ""))
	look.merge(Suit.read(sent))
	title = StringName(str(loadout.get("title", "")))
	trail_color = Cosmetics.ALL[look[&"trail"]].color
	relics = Relics.read(loadout.get("relics"))
	appearance = Appearance.read(loadout.get("appearance"), race.id if race != null else RaceDB.DEFAULT)
	pet_id = StringName(str(loadout.get("pet", "")))
	pet_level = clampi(int(loadout.get("pet_level", 1)), 1, PetDB.MAX_LEVEL)
	pet_bond = clampi(int(loadout.get("pet_bond", 0)), 0, PetDB.HEARTS)
	# Al cerrar la partida el jugador sale del árbol antes de liberarse: ahí ya no hay red.
	if is_node_ready() and is_inside_tree():
		_show_weapon(weapon_index, current_weapon())
		_show_nexus(int(loadout.get("nexus", -1)))
		_show_pet()
		if look != _worn_look:
			_worn_look = look.duplicate()
			visual.dress(look)
		if appearance != _worn_face:
			_worn_face = appearance
			visual.set_race(race.id, appearance)
		# La vida sube o baja en proporción al cambiar el equipo.
		if multiplayer.is_server() and before > 0.0 and not is_equal_approx(before, max_health()) and life_state == LifeState.ALIVE:
			health = health * max_health() / before
		health_changed.emit(health, max_health())
	if is_inside_tree():
		Social.meet(self)
	loadout_changed.emit()


## Hojas de más que dibuja el arma en mano: una desde +3, dos a +5.
func blade_tier() -> int:
	return 2 if _temper[weapon_index] >= 5 else 1 if _temper[weapon_index] >= 3 else 0


func stat(key: StringName) -> float:
	return stats.get(key, 0.0)


func rune(key: StringName) -> float:
	var effects: Variant = loadout.get("runes")
	return clampf(float(effects.get(String(key), 0.0)), 0.0, 1.0) if effects is Dictionary else 0.0


## Nivel de una reliquia; 0 si no la lleva.
func relic(id: StringName) -> int:
	return relics.get(id, 0)


func is_local() -> bool:
	return is_multiplayer_authority()


func max_health() -> float:
	return roundf((race.max_health if race != null else 100.0) * (1.0 + stat(&"health")))


## Punto del mundo al que se apunta: el ratón, o lo que digan los controles táctiles.
func aim_point() -> Vector2:
	return get_global_mouse_position() if aim_at == Vector2.INF else aim_at


## Aliado caído al alcance, o null.
func ally_to_revive() -> PlayerController:
	return _find_downed_ally()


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
	_focus_left = maxf(0.0, _focus_left - delta)
	_buffer_left = maxf(0.0, _buffer_left - delta)
	_combo_left = maxf(0.0, _combo_left - delta)
	_slow_left = maxf(0.0, _slow_left - delta)
	_consume_left = maxf(0.0, _consume_left - delta)
	_ping_left = maxf(0.0, _ping_left - delta)
	_dazed_left = maxf(0.0, _dazed_left - delta)
	_hasten_left = maxf(0.0, _hasten_left - delta)
	_stone_left = maxf(0.0, _stone_left - delta)
	_tick_brews(delta)
	_dash_age += delta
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
	if _hitstop_left > 0.0:
		_hitstop_left -= delta
		_buffer_input()
		return
	if input_enabled:
		# La puntería apunta al cuerpo (14 px sobre los pies), no a los pies.
		aim_direction = global_position.direction_to(aim_point() + Vector2(0, 8))
	_handle_revive()
	_handle_interact(delta)
	if _reviving == null and input_enabled:
		_handle_combat_input()
	_move(delta)


## Copias remotas: persiguen la última posición recibida para esconder los saltos entre paquetes.
func _follow_network(_delta: float) -> void:
	if global_position.distance_squared_to(net_position) > 96.0 * 96.0:
		global_position = net_position
	else:
		global_position = _motion.sample()


# ====================================================================================================
# Movimiento y dash (dueño)
# ====================================================================================================

func _move(delta: float) -> void:
	# get_vector normaliza las diagonales: las 8 direcciones van a la misma velocidad.
	var input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down") if input_enabled else Vector2.ZERO
	if _reviving != null:
		input = Vector2.ZERO
	if input_enabled and Input.is_action_just_pressed(&"dash"):
		_try_dash(input)

	if _forced_left > 0.0:
		_forced_left -= delta
		velocity = _forced_velocity
		if _forced_left <= 0.0:
			velocity *= 0.25
			is_dashing = false
	elif _dash_left > 0.0:
		_dash_left -= delta
		# Sale disparado y se frena al final: la esquiva pesa.
		velocity = _dash_direction * dash_speed * lerpf(0.55, 1.25, clampf(_dash_left / dash_time, 0.0, 1.0))
		if _dash_left <= 0.0:
			velocity = _dash_direction * base_speed * 1.15
	else:
		is_dashing = false
		var target := input * base_speed * race.speed_multiplier * (1.25 if is_veiled() else 1.0) * (1.0 + stat(&"speed")) * WeatherManager.speed_multiplier(race.id)
		target *= 1.0 + (_hasten if _hasten_left > 0.0 else 0.0)
		if _ground == &"quicksand":
			target *= 0.55
		elif _ground == &"water":
			target *= race.water_speed
		if _dazed_left > 0.0:
			target = Vector2.ZERO
		if not target.is_zero_approx():
			target += WeatherManager.push()
		if _slow_left > 0.0:
			target *= attack_move
		var rate := friction if input.is_zero_approx() else acceleration
		if velocity.dot(input) < 0.0:
			rate *= turn_boost
		if _ground == &"crystal":
			# Cristal pulido: cuesta arrancar, cuesta frenar y se llega más lejos.
			rate *= CRYSTAL_GRIP
			target *= CRYSTAL_SPEED
		velocity = velocity.move_toward(target, rate * delta)
	# Esquivando o saltando se atraviesa a los enemigos, nunca los muros.
	collision_mask = PhysicsLayers.WORLD if _dash_left > 0.0 or _forced_left > 0.0 else PhysicsLayers.WORLD | PhysicsLayers.ENEMIES

	var own_velocity := velocity
	velocity += _knockback
	if _dash_left <= 0.0 and _forced_left <= 0.0:
		velocity += GameMap.undertow(self, global_position)
	var before := global_position
	move_and_slide()
	if Fence.hold(self, before):
		_knockback = Vector2.ZERO
		_forced_left = 0.0
	_stay_inside(delta)
	_feel_ground(delta)
	# El empuje no se queda en la velocidad propia, salvo que una pared la haya frenado.
	velocity = own_velocity if get_slide_collision_count() == 0 or _knockback.is_zero_approx() else velocity - _knockback
	if get_slide_collision_count() > 0 and _knockback.length() > 150.0:
		var normal := get_slide_collision(0).get_normal()
		Fx.debris(self, global_position, &"dust", 8, normal, 1.6, 6.0)
		_knockback = _knockback.bounce(normal) * 0.35
	# Frenado exponencial: el empujón entra fuerte y se apaga suave.
	_knockback *= exp(-7.5 * delta)
	if _knockback.length_squared() < 64.0:
		_knockback = Vector2.ZERO

	is_moving = not input.is_zero_approx()
	net_position = global_position


## Última red: si aun así alguien acaba donde no se puede llegar andando, vuelve al último sitio bueno.
func _stay_inside(delta: float) -> void:
	_check_left -= delta
	var nav := NavGrid.of(self)
	if _check_left > 0.0 or nav == null or not nav.is_ready():
		return
	_check_left = 0.4
	if nav.is_inside(global_position):
		_safe_at = global_position
	elif _safe_at != Vector2.INF:
		global_position = _safe_at
		velocity = Vector2.ZERO
		_knockback = Vector2.ZERO
		_forced_left = 0.0
		camera.settle()
		Fx.arrive(self, trail_color)


func _try_dash(input: Vector2) -> void:
	if _dash_cooldown_left > 0.0 or _dash_left > 0.0 or _forced_left > 0.0:
		return
	_dash_direction = aim_direction if input.is_zero_approx() else input.normalized()
	_dash_left = dash_time
	_dash_cooldown_left = dash_cooldown * (1.0 - stat(&"dash"))
	var run := RunDirector.of(self)
	if run != null and run.has_mod(&"blood_dash"):
		_dash_cooldown_left = dash_time + Rifts.DASH_WAIT
		_server_pay_dash.rpc_id(SERVER_ID)
	_iframes_left = maxf(_iframes_left, dash_iframes)
	_dash_age = 0.0
	# La esquiva corta la recuperación del ataque y el combo sigue vivo.
	_lock_left = 0.0
	_slow_left = 0.0
	is_dashing = true
	RelicSystem.of(self).dashed(self, global_position)
	dash_used.emit(_dash_cooldown_left)


## Grieta «Sangre veloz»: la esquiva se paga con vida, pero nunca mata.
@rpc("any_peer", "call_local", "reliable")
func _server_pay_dash() -> void:
	var run := RunDirector.of(self)
	if _is_server_call_from_owner() and life_state == LifeState.ALIVE and run != null and run.has_mod(&"blood_dash"):
		health = maxf(minf(health, 1.0), health - max_health() * Rifts.DASH_COST)


## Empujón propio: el paso adelante de un golpe.
func push(impulse: Vector2) -> void:
	if is_local() and _dash_left <= 0.0:
		_knockback += impulse


## Todos los peers. El dueño se desplaza; los demás solo ven la altura del salto.
func begin_leap(target: Vector2, seconds: float, height: float) -> void:
	visual.leap(seconds, height)
	Fx.debris(self, global_position, &"dust", 8, Vector2.ZERO, 1.6, 2.0)
	_force_to(target, seconds)


func begin_charge(target: Vector2, seconds: float) -> void:
	if is_local():
		is_dashing = true
	_force_to(target, seconds)


## Suelo peligroso bajo los pies. La lava quema cada poco; saltando o esquivando no se toca.
func _feel_ground(delta: float) -> void:
	_ground = GameMap.hazard_at(self, global_position)
	_burn_left -= delta
	if _ground == &"":
		return
	if _ground == &"lava" and _burn_left <= 0.0 and not is_invulnerable() and life_state == LifeState.ALIVE:
		_burn_left = 0.6
		# El Cinderforged nació en la fragua: apenas le molesta.
		var burn := max_health() * (0.025 if race.id == &"cinderforged" else 0.06)
		_server_apply_damage.rpc_id(SERVER_ID, burn, HitInfo.DamageType.ELEMENTAL, "", global_position)
		Fx.debris(self, global_position, &"ember", 10, Vector2.ZERO, 1.0, 4.0)
		Sfx.play(&"hit_fire", 3.0, global_position)
	elif _ground == &"water" and _burn_left <= 0.0 and GameMap.of(self).is_live() and not is_invulnerable() and life_state == LifeState.ALIVE:
		_burn_left = 0.5
		_server_apply_damage.rpc_id(SERVER_ID, max_health() * 0.07, HitInfo.DamageType.ELEMENTAL, "", global_position)
		Fx.debris(self, global_position, &"spark", 12, Vector2.ZERO, 1.2, 6.0)
		Sfx.play(&"hit_electric", 3.0, global_position)
	elif _ground == &"water" and _burn_left <= 0.0 and is_moving:
		_burn_left = 0.14
		Fx.debris(self, global_position, &"water", 3, -velocity.normalized(), 0.6, 2.0)
	elif _ground == &"crystal" and _burn_left <= 0.0 and velocity.length_squared() > 1600.0:
		_burn_left = 0.12
		Fx.debris(self, global_position, &"spark", 2, -velocity.normalized(), 0.35, 1.0)
	elif _ground == &"quicksand" and _burn_left <= 0.0 and is_moving:
		_burn_left = 0.16
		Fx.debris(self, global_position, &"sand", 3, Vector2.ZERO, 0.6, 2.0)


## Presentación de un jefe: nadie puede hacerle daño mientras mira.
func shelter(seconds: float) -> void:
	_iframes_left = maxf(_iframes_left, seconds)
	velocity = Vector2.ZERO


func _force_to(target: Vector2, seconds: float) -> void:
	if not is_local():
		return
	_forced_velocity = (target - global_position) / seconds
	_forced_left = seconds
	_iframes_left = maxf(_iframes_left, seconds)


## Servidor: mueve a un jugador (portal, reaparición).
func server_teleport(at: Vector2) -> void:
	_teleport.rpc(at)


## El dueño cruza una puerta (la cabaña): se mueve él, y los demás lo ven aparecer allí.
func step_through(at: Vector2) -> void:
	_cross.rpc(at)


@rpc("authority", "call_local", "reliable")
func _cross(at: Vector2) -> void:
	global_position = at
	net_position = at
	velocity = Vector2.ZERO
	_knockback = Vector2.ZERO
	_safe_at = Vector2.INF
	if is_local():
		camera.settle()


@rpc("any_peer", "call_local", "reliable")
func _teleport(at: Vector2) -> void:
	if multiplayer.get_remote_sender_id() != SERVER_ID:
		return
	Fx.arrive(self, trail_color)
	global_position = at
	net_position = at
	velocity = Vector2.ZERO
	_knockback = Vector2.ZERO
	_forced_left = 0.0
	_safe_at = Vector2.INF
	_dazed_left = 0.0
	if is_local():
		camera.settle()
	Fx.arrive(self, trail_color)


# ====================================================================================================
# Armas y habilidades
# ====================================================================================================

func _buffer_input() -> void:
	if not input_enabled:
		_previewing = &""
		return
	for action: StringName in ACTIONS:
		if not Input.is_action_just_pressed(action) or (action == &"skill_1" and _interact_latch):
			continue
		if action != &"attack" and _aims_on_hold():
			_previewing = action
			continue
		_buffered = action
		_buffer_left = INPUT_BUFFER
	_preview()


## Con teclado, y si se elige en Ajustes: mantener la tecla enseña el alcance, soltarla lanza y el clic derecho cancela.
func _aims_on_hold() -> bool:
	return Settings.hold_to_aim and not TouchControls.active


func _preview() -> void:
	if _previewing == &"":
		return
	if Input.is_action_just_pressed(&"dash") or Input.is_action_just_pressed(&"swap_weapon"):
		_previewing = &""
	elif Input.is_action_just_released(_previewing):
		_buffered = _previewing
		_buffer_left = INPUT_BUFFER
		_previewing = &""
	var slot: WeaponData.Slot = ACTIONS.get(_previewing, WeaponData.Slot.BASIC)
	show_aim(AimSystem.shape(self, slot, aim_point()) if _previewing != &"" else null)


## Dueño: dibuja (o esconde, con null) la forma de lo que está apuntando.
func show_aim(shape: AimSystem.Shape, cancelled: bool = false) -> void:
	if shape == null and not is_instance_valid(_indicator):
		return
	if not is_instance_valid(_indicator):
		_indicator = AimIndicator.new()
		Fx.under(self).add_child(_indicator)
	_indicator.aim(shape, cancelled)


func _handle_combat_input() -> void:
	if Input.is_action_just_pressed(&"swap_weapon"):
		swap_weapon()
	_buffer_input()
	if _buffer_left > 0.0 and try_use_skill(ACTIONS[_buffered]):
		_buffer_left = 0.0
	elif Input.is_action_pressed(&"attack"):
		# El ataque básico se repite manteniendo; las habilidades, una por pulsación.
		try_use_skill(WeaponData.Slot.BASIC)
	if Input.is_action_just_pressed(&"ultimate") and ultimate_charge >= MAX_ULTIMATE:
		_server_request_ultimate.rpc_id(SERVER_ID, weapon_index, aim_point())
	if Input.is_action_just_pressed(&"ping"):
		ping_at(aim_point())
	for i in PlayerProfile.QUICK.size():
		if Input.is_action_just_pressed(&"use_consumable_%d" % (i + 1)):
			use_consumable(SaveManager.profile.quick[i])


func swap_weapon() -> void:
	if weapons.size() > 1:
		weapon_index = (weapon_index + 1) % weapons.size()
		_combo_left = 0.0


## El arma pone el ataque básico y la habilidad 1; la raza, todo lo demás.
func get_skill(weapon: WeaponData, slot: WeaponData.Slot, focused: bool = false) -> SkillData:
	match slot:
		WeaponData.Slot.RACE: return race.active_skill
		WeaponData.Slot.SKILL_2: return weapon.skill_2 if weapon != null and weapon.skill_2 != null else race.skill_2
		WeaponData.Slot.ULTIMATE: return race.ultimate
	if weapon == null:
		return null
	if slot == WeaponData.Slot.SKILL_1:
		return weapon.focus_skill if focused else weapon.skill_1
	return weapon.basic_attack


## Lo de la raza se enfría una sola vez; lo del arma, en cada arma.
func _cooldown_key(slot: WeaponData.Slot) -> Vector2i:
	var own := slot in [WeaponData.Slot.BASIC, WeaponData.Slot.SKILL_1] or (slot == WeaponData.Slot.SKILL_2 and current_weapon().skill_2 != null)
	return Vector2i(weapon_index if own else -1, slot)


func cooldown_left(slot: WeaponData.Slot) -> float:
	return _cooldowns.get(_cooldown_key(slot), 0.0)


## Lo que le falta a la habilidad propia de un arma, esté en la mano o guardada: { left, total }.
func weapon_cooldown(index: int) -> Dictionary:
	return { "left": _cooldowns.get(Vector2i(index, WeaponData.Slot.SKILL_1), 0.0), "total": maxf(weapons[index].skill_1.cooldown * (1.0 - stat(&"haste")), 0.01) }


func dash_ratio() -> float:
	return 1.0 - _dash_cooldown_left / maxf(dash_cooldown * (1.0 - stat(&"dash")), 0.01)


func is_focused() -> bool:
	return _focus_left > 0.0


## Devuelve true si la habilidad salió. Solo la llama el dueño.
func try_use_skill(slot: WeaponData.Slot) -> bool:
	var weapon := current_weapon()
	var skill := get_skill(weapon, slot, is_focused())
	var key := _cooldown_key(slot)
	if skill == null or _dazed_left > 0.0 or _lock_left > 0.0 or _dash_left > 0.0 or _forced_left > 0.0 or _cooldowns.get(key, 0.0) > 0.0:
		return false
	var step := 0
	var cooldown := skill.cooldown
	if slot == WeaponData.Slot.BASIC:
		step = _combo_step if _combo_left > 0.0 else 0
		# Atacar justo al salir de la esquiva da el remate directamente.
		if _dash_age < dash_time + 0.14:
			step = skill.steps() - 1
		_combo_step = (step + 1) % skill.steps()
		_combo_left = COMBO_WINDOW + cooldown
		cooldown *= (1.0 - stat(&"haste") * 0.5) * (1.45 if step == skill.steps() - 1 else 1.0)
	else:
		cooldown *= 1.0 - stat(&"haste")
	_cooldowns[key] = cooldown
	_lock_left = skill.lock_time
	_slow_left = maxf(_slow_left, skill.lock_time + 0.16)
	var target := skill.pick_target(self, global_position + (aim_point() - global_position).limit_length(maxf(skill.cast_range, 1.0)))
	var focused := is_focused()
	_focus_left = 0.0
	_play_skill.rpc(weapon_index, slot, global_position, target, step, focused)
	skill_used.emit(slot, cooldown)
	return true


## El arma viaja en el RPC: weapon_index se sincroniza aparte y podría llegar después.
@rpc("authority", "call_local", "reliable")
func _play_skill(weapon: int, slot: WeaponData.Slot, origin: Vector2, target: Vector2, step: int = 0, focused: bool = false) -> void:
	_execute_skill(weapon, slot, origin, target, step, focused)


func _execute_skill(weapon: int, slot: WeaponData.Slot, origin: Vector2, target: Vector2, step: int = 0, focused: bool = false) -> void:
	if weapon < 0 or weapon >= weapons.size():
		return
	var skill := get_skill(weapons[weapon], slot, focused)
	if skill == null:
		return
	var cast := SkillCast.new()
	cast.slot = slot
	cast.weapon = weapons[weapon]
	cast.step = step
	cast.finisher = slot == WeaponData.Slot.BASIC and step == skill.steps() - 1
	cast.focused = focused or is_veiled()
	cast.tint = weapons[weapon].color if slot in [WeaponData.Slot.BASIC, WeaponData.Slot.SKILL_1] else race.color
	# Atacar rompe la invisibilidad.
	veil_left = 0.0
	skill.execute(self, origin, target, cast)


## La Ultimate pasa por el servidor: gasta la barra una sola vez y detecta dos Ultimates juntas (AttackRelay).
@rpc("any_peer", "call_local", "reliable")
func _server_request_ultimate(weapon: int, target: Vector2) -> void:
	if not _is_server_call_from_owner() or life_state != LifeState.ALIVE or ultimate_charge < MAX_ULTIMATE:
		return
	if weapon < 0 or weapon >= weapons.size() or race.ultimate == null:
		return
	ultimate_charge = 0.0
	var reach := maxf(race.ultimate.cast_range, 1.0)
	var at := global_position + (target - global_position).limit_length(reach)
	_play_ultimate.rpc(weapon, global_position, at)
	SetPowers.ultimate(self, at)
	var relay := AttackRelay.of(self)
	if relay != null:
		relay.register_ultimate(peer_id, at)


@rpc("any_peer", "call_local", "reliable")
func _play_ultimate(weapon: int, origin: Vector2, target: Vector2) -> void:
	if multiplayer.get_remote_sender_id() == SERVER_ID:
		Fx.ultimate_cast(self, race.color)
		Sfx.shout(StringName("ult_%s" % race.id), global_position)
		visual.flash(0.12, race.color.lightened(0.5))
		visual.squash(Vector2(0.75, 1.3))
		if is_local():
			_iframes_left = maxf(_iframes_left, 0.7)
		_execute_skill(weapon, WeaponData.Slot.ULTIMATE, origin, target)


## Todos los peers, en el instante del impacto: el golpe que acierta se congela, empuja la cámara y pesa.
func on_attack_landed(targets: Array[Node2D], params: TelegraphParams, cast: SkillCast) -> void:
	if targets.is_empty():
		return
	# Entre 30 y 45 ms: se nota el golpe sin que el juego parezca atascado.
	var heavy := cast.slot != WeaponData.Slot.BASIC or cast.finisher
	var stop := HITSTOP_MAX if cast.slot == WeaponData.Slot.ULTIMATE else 0.038 if heavy else 0.03
	visual.freeze(stop)
	if is_instance_valid(last_arc):
		last_arc.freeze(stop)
	if is_local():
		if _hitstop_left <= 0.0:
			_hitstop_left = stop
		if cast.slot == WeaponData.Slot.ULTIMATE:
			CameraShake.shake(self, 0.55)


## Dueño: un crítico propio pesa más que un golpe normal.
func crit_stop() -> void:
	if _hitstop_left <= 0.0:
		_hitstop_left = HITSTOP_MAX
	visual.freeze(HITSTOP_MAX)
	Settings.buzz(18)


## Servidor: suma puntos de carga (0 a 100).
func add_ultimate_charge(amount: float) -> void:
	if multiplayer.is_server():
		ultimate_charge = minf(MAX_ULTIMATE, ultimate_charge + amount * (1.0 + stat(&"ult")))


## Servidor: premio por jugar bien, en segundos de recarga.
func rush_ultimate(seconds: float) -> void:
	if multiplayer.is_server():
		ultimate_charge = minf(MAX_ULTIMATE, ultimate_charge + MAX_ULTIMATE * seconds / race.ultimate.cooldown)


## Segundos que faltan para la Ultimate.
func ultimate_left() -> float:
	return (1.0 - ultimate_charge / MAX_ULTIMATE) * race.ultimate.cooldown / (1.0 + stat(&"ult"))


func _charge_ultimate(delta: float) -> void:
	if life_state != LifeState.ALIVE or ultimate_charge >= MAX_ULTIMATE:
		return
	_ultimate_tick += delta
	if _ultimate_tick >= ULTIMATE_STEP:
		add_ultimate_charge(MAX_ULTIMATE * _ultimate_tick / race.ultimate.cooldown)
		_ultimate_tick = 0.0


## Servidor: vida robada. Se acumula para no llenar la pantalla de curaciones diminutas.
func leech(amount: float, from: Node2D) -> void:
	if life_state != LifeState.ALIVE:
		return
	_leech_pool += amount
	if _leech_pool >= 2.0 and health < max_health():
		health = minf(max_health(), health + _leech_pool)
		_show_leech.rpc(from.global_position if from != null else global_position)
		_leech_pool = 0.0


@rpc("any_peer", "call_local", "unreliable")
func _show_leech(from: Vector2) -> void:
	var field := DebrisField.of(self)
	if field != null:
		field.gather(self, from, &"blood", 5, 10.0)


# ====================================================================================================
# Daño, incapacitación y reanimación
# ====================================================================================================

## La llama TelegraphedAttack, solo en el peer dueño: los i-frames se evalúan donde se ve el dash.
func receive_hit(hit: HitInfo) -> void:
	if life_state != LifeState.ALIVE:
		return
	if is_invulnerable():
		var on_time := _dash_age <= PERFECT_DODGE_WINDOW + dash_time * 0.5 and hit.source_peer == 0
		if on_time and is_focused():
			_dodge_again.rpc()
		elif on_time:
			_focus_left = FOCUS_TIME
			_dash_cooldown_left = 0.0
			_show_perfect_dodge.rpc()
			RunTally.dodges += 1
			SaveManager.profile.track(&"perfect")
			perfect_dodged.emit()
		return
	# Fluidez (Gálido): corriendo a buen ritmo, los proyectiles pequeños le resbalan.
	if hit.small and race.id == &"galid" and velocity.length() > base_speed * 0.85:
		_show_slip.rpc()
		return
	_knockback = hit.knockback_vector(global_position)
	_iframes_left = 0.35
	if hit.stun > 0.0:
		_dazed_left = minf(hit.stun, MAX_DAZE)
		_iframes_left = maxf(_iframes_left, _dazed_left + 0.15)
		_show_daze.rpc(_dazed_left)
	for node in get_tree().get_nodes_in_group(&"enemies") if hit.source_enemy != "" else []:
		if node is Enemy and node.name == hit.source_enemy:
			RunTally.foe = (node as Enemy).data.id
	_server_apply_damage.rpc_id(SERVER_ID, hit.damage * (1.0 - (stat(&"fire_guard") if hit.element == &"fire" else 0.0)), hit.type, hit.source_enemy, hit.origin)


@rpc("any_peer", "call_local", "reliable")
func _server_apply_damage(amount: float, type: HitInfo.DamageType, enemy: String = "", origin: Vector2 = Vector2.ZERO) -> void:
	if not _is_server_call_from_owner() or life_state != LifeState.ALIVE:
		return
	var final := maxf(0.0, amount) * race.damage_multiplier(type) * (1.0 - stat(&"armor"))
	var run := RunDirector.of(self)
	if run != null and run.has_mod(&"glass"):
		final *= 1.0 + Rifts.GLASS
	if enemy != "" and stat(&"thorns") > 0.0:
		for node in get_tree().get_nodes_in_group(&"enemies"):
			if node.name == enemy:
				var spike := HitInfo.new()
				spike.damage = final * stat(&"thorns")
				spike.origin = global_position
				spike.source_peer = peer_id
				node.call(&"receive_hit", spike)
	var absorbed := minf(shield, final)
	shield -= absorbed
	final -= absorbed
	health = maxf(0.0, health - final)
	_show_hurt.rpc(final, absorbed, origin)
	if enemy != "" and final > 0.0:
		get_tree().call_group(&"boss", &"has_hit", self, enemy)
	var spared := RelicSystem.of(self).spare(self) if health <= 0.0 else 0.0
	if spared > 0.0:
		health = max_health() * spared
		_show_second_wind.rpc(spared)
		if spared == RelicSystem.ALONE:
			_clear_around()
	elif health <= 0.0:
		bleedout_left = bleedout_time
		revive_progress = 0.0
		_revivers.clear()
		life_state = LifeState.DOWNED


@rpc("any_peer", "call_local", "reliable")
func _show_second_wind(ratio: float) -> void:
	if multiplayer.get_remote_sender_id() != SERVER_ID:
		return
	_iframes_left = maxf(_iframes_left, RelicSystem.ALONE_SAFE if ratio == RelicSystem.ALONE else 1.6)
	var phoenix := ratio == RelicSystem.PHOENIX
	if ratio == RelicSystem.ALONE and is_local():
		notice.emit("¡Segundo aliento! No habrá otro")
	Fx.revive(self)
	FloatingText.spawn(self, global_position - Vector2(0, 56), "¡Fénix!" if phoenix else "¡Último Aliento!", FloatingText.Style.REACTION, Color("#ff9a3d") if phoenix else Color("#ffd98a"))
	if phoenix:
		Fx.debris(self, global_position, &"ember", 40, Vector2.ZERO, 1.6)
		Fx.pulse(self, PulseFx.Kind.RING, global_position, 70.0, Color("#ff9a3d"), 0.6, null, true)


# --- Reacciones visibles en todos los peers. Solo las puede ordenar el dueño o el servidor.

@rpc("any_peer", "call_local", "reliable")
func _show_hurt(amount: float, absorbed: float, origin: Vector2) -> void:
	if multiplayer.get_remote_sender_id() != SERVER_ID:
		return
	var away := origin.direction_to(global_position)
	var at := global_position - Vector2(0, 18)
	if absorbed > 0.0:
		Fx.debris(self, global_position, &"ice", 8, away, 1.0, 18.0)
		FloatingText.spawn(self, at - Vector2(0, 20), "-%d" % ceili(absorbed), FloatingText.Style.INFO, Color("#9fd8ff"))
		Sfx.play(&"shield_hit", 0.0, global_position)
	if amount <= 0.0:
		return
	hurt.emit(amount)
	visual.flash(0.1, Color("#ff5a6e"))
	visual.shake(0.16)
	visual.freeze(0.05)
	visual.squash(Vector2(1.2, 0.8))
	if not visual.is_acting():
		visual.play_action(&"hurt")
	Fx.debris(self, global_position, &"blood", clampi(int(amount / 3.0), 4, 14), away, 1.0, 16.0)
	Fx.pulse(self, PulseFx.Kind.IMPACT_STAR, at, 18.0, Color("#ff8a8a"), 0.16)
	Sfx.play(&"hit", -5.0, global_position, 0.8)
	Sfx.play(StringName("hurt_%s" % race.id), 0.0, global_position)
	if is_local():
		RunTally.hurt += amount
		Settings.buzz(clampi(int(amount * 1.5), 25, 70))
		# Solo un golpe de los que duelen (los de jefe) mueve la cámara.
		CameraShake.shake(self, minf(amount / max_health() * 2.0, 0.65))
		FloatingText.spawn(self, at - Vector2(0, 16), "-%d" % ceili(amount), FloatingText.Style.HURT)


## Otra a tiempo con el Foco aún encendido: no da más Foco, pero el jefe que respondía queda igual de vendido.
@rpc("authority", "call_local", "reliable")
func _dodge_again() -> void:
	if multiplayer.is_server():
		get_tree().call_group(&"boss", &"was_dodged", self, false)


@rpc("authority", "call_local", "reliable")
func _show_perfect_dodge() -> void:
	if multiplayer.is_server():
		get_tree().call_group(&"boss", &"was_dodged", self)
	Fx.pulse(self, PulseFx.Kind.RING, global_position, 46.0, Color("#8ff5e4"), 0.35, null, true)
	Fx.pulse(self, PulseFx.Kind.CONVERGE, global_position, 34.0, Color("#ffffff"), 0.3, self)
	Fx.light(self, global_position - Vector2(0, 16), Color("#8ff5e4"), 1.6, 0.35)
	FloatingText.spawn(self, global_position - Vector2(0, 52), "¡Esquiva perfecta!", FloatingText.Style.REACTION)
	Sfx.play(&"perfect", 0.0, global_position)
	if multiplayer.is_server():
		rush_ultimate(DODGE_RUSH)
		_ward_at = SetPowers.dodged(self, _ward_at)


@rpc("authority", "call_local", "unreliable")
func _show_slip() -> void:
	Fx.debris(self, global_position, &"water", 10, Vector2.ZERO, 1.0)
	FloatingText.spawn(self, global_position - Vector2(0, 46), "Fluidez", FloatingText.Style.INFO, Color("#8ff5e4"))


@rpc("authority", "call_local", "unreliable")
func _show_daze(seconds: float) -> void:
	Fx.sheet(self, &"magic", global_position - Vector2(0, 18), 0.7, Color("#fff9b0"), 90.0)
	Fx.debris(self, global_position, &"spark", 10, Vector2.ZERO, 1.0, 18.0)
	FloatingText.spawn(self, global_position - Vector2(0, 50), "¡Aturdido!", FloatingText.Style.INFO, Color("#fff27a"))
	visual.shake(minf(seconds, MAX_DAZE))


## Servidor: marea a favor (conjunto Sal Abisal). Corre más quien recibe la curación.
func server_hasten(amount: float, seconds: float) -> void:
	if multiplayer.is_server():
		_receive_haste.rpc(amount, seconds)


@rpc("any_peer", "call_local", "reliable")
func _receive_haste(amount: float, seconds: float) -> void:
	if multiplayer.get_remote_sender_id() != SERVER_ID:
		return
	_hasten = clampf(amount, 0.0, 0.4)
	_hasten_left = clampf(seconds, 0.0, 8.0)
	Fx.pulse(self, PulseFx.Kind.SWIRL, global_position, 24.0, Color("#7fe6f5"), 0.7, self, true)


## Servidor. Cura a un jugador en pie; a uno caído hay que reanimarlo.
func heal(amount: float, show: bool = true) -> void:
	if not multiplayer.is_server() or life_state != LifeState.ALIVE:
		return
	var before := health
	health = minf(max_health(), health + maxf(0.0, amount) * WeatherManager.healing_multiplier(race.id) * (1.0 + stat(&"healing")))
	if show and health - before >= 1.0:
		_show_heal.rpc(health - before)


@rpc("any_peer", "call_local", "reliable")
func _show_heal(amount: float) -> void:
	if multiplayer.get_remote_sender_id() != SERVER_ID:
		return
	Fx.heal(self, amount)
	visual.flash(0.08, Color("#b8ffc4"))
	FloatingText.spawn(self, global_position - Vector2(0, 40), "+%d" % roundi(amount), FloatingText.Style.HEAL)


## Servidor: absorbe daño antes que la vida. No se acumula, se queda el mayor.
func add_shield(amount: float, seconds: float) -> void:
	if multiplayer.is_server() and life_state == LifeState.ALIVE:
		shield = maxf(shield, amount)
		_shield_left = seconds


func _show_shield() -> void:
	if is_instance_valid(_shield_fx):
		return
	_shield_fx = Fx.pulse(self, PulseFx.Kind.SHIELD, global_position, 24.0, Color("#d8b48a") if _stone_left > 0.0 else Color("#9fd8ff"), 30.0, self)
	Sfx.play(&"shield", 0.0, global_position)


# --- Consumibles ------------------------------------------------------------------------------------

func use_consumable(id: StringName) -> void:
	var profile := SaveManager.profile
	var info := ItemDB.CONSUMABLES[id]
	if _consume_left > 0.0:
		return
	if profile.consumables.get(id, 0) <= 0:
		notice.emit("No te queda: %s" % info.name)
		return
	if (id == &"potion" and health >= max_health()) or (float(info.get("ult", 0.0)) > 0.0 and ultimate_charge >= MAX_ULTIMATE):
		notice.emit("Ahora no lo necesitas")
		return
	profile.consumables[id] -= 1
	if not info.stats.is_empty():
		if id not in profile.brews:
			profile.brews.append(id)
		_brews[id] = info.time
	profile.changed.emit()
	_consume_left = CONSUME_WAIT
	if info.has("throw"):
		_throw.rpc(id, AimSystem.throw_spot(self, id, aim_point()))
	else:
		_slow_left = 0.5
		_consume.rpc(id)
	consumable_used.emit(id)


func _tick_brews(delta: float) -> void:
	for id: StringName in _brews.keys():
		_brews[id] -= delta
		if _brews[id] <= 0.0:
			_brews.erase(id)
			SaveManager.profile.brews.erase(id)
			SaveManager.profile.changed.emit()
			notice.emit("Se acabó: %s" % ItemDB.CONSUMABLES[id].name)


## Segundos que le quedan a una mejora, o 0.
func brew_left(id: StringName) -> float:
	return _brews.get(id, 0.0)


## Servidor: ¿ha pasado lo mínimo desde el consumible anterior?
func _may_consume() -> bool:
	var now := Time.get_ticks_msec()
	if now - _consumed_at < CONSUME_WAIT * 700.0:
		return false
	_consumed_at = now
	return true


## Frasco lanzado en arco: se ve en todos; solo el servidor hiere y ciega al caer.
@rpc("authority", "call_local", "reliable")
func _throw(id: StringName, target: Vector2) -> void:
	if not ItemDB.CONSUMABLES.has(id) or not ItemDB.CONSUMABLES[id].has("throw") or life_state != LifeState.ALIVE:
		return
	var info: Dictionary = ItemDB.CONSUMABLES[id].throw
	var valid: bool = multiplayer.is_server() and target.distance_to(global_position) < info.range + 40.0 and _may_consume()
	visual.play_action(&"drink")
	Sfx.play(&"throw", 0.0, global_position)
	ThrownFlask.spawn(self, ItemDB.CONSUMABLES[id].iconKey, global_position - Vector2(0, 16), target, info.flight, info.radius, func() -> void:
		if valid and is_inside_tree():
			_burst(info, target))


## Servidor.
func _burst(info: Dictionary, at: Vector2) -> void:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or not enemy.is_alive() or enemy.buried() or enemy.global_position.distance_to(at) > info.radius + enemy.data.radius:
			continue
		var hit := HitInfo.new()
		hit.damage = info.damage * (1.0 + stat(&"power"))
		hit.origin = at
		hit.source_peer = peer_id
		enemy.receive_hit(hit)
		enemy.blind(info.blind)


@rpc("authority", "call_local", "reliable")
func _consume(id: StringName) -> void:
	if not ItemDB.CONSUMABLES.has(id) or (multiplayer.is_server() and not _may_consume()):
		return
	var info := ItemDB.CONSUMABLES[id]
	if info.has("shield"):
		_stone_left = info.time
	visual.play_action(&"drink")
	if info.has("heal") and multiplayer.is_server():
		get_tree().call_group(&"boss", &"saw_drink", self)
	Sfx.play(&"drink", 0.0, global_position)
	get_tree().create_timer(0.32).timeout.connect(func() -> void:
		if not is_inside_tree() or life_state != LifeState.ALIVE:
			return
		if info.has("shield"):
			Fx.debris(self, global_position, &"stone", 14, Vector2.ZERO, 0.7)
			Fx.pulse(self, PulseFx.Kind.CRACKS, global_position, 26.0, Color("#d8b48a"), 0.5, null, true)
			Sfx.play(&"shield", 0.0, global_position)
		elif not info.stats.is_empty():
			Fx.buff(self, Color("#ff9a3d"))
			Fx.debris(self, global_position, &"ember", 18, Vector2.ZERO, 0.9)
			Sfx.play(&"elixir", 0.0, global_position)
		elif info.has("ult"):
			Fx.pulse(self, PulseFx.Kind.CONVERGE, global_position, 36.0, Color("#8d9bff"), 0.5, self)
			Fx.buff(self, Color("#8d9bff"))
			Fx.debris(self, global_position, &"ether", 16, Vector2.ZERO, 0.8)
		else:
			Fx.debris(self, global_position, &"heal", 10, Vector2.ZERO, 1.0, 20.0)
		if multiplayer.is_server():
			if info.has("heal"):
				heal(float(info.heal) * max_health())
			if info.has("shield"):
				add_shield(float(info.shield) * max_health(), info.time)
			ultimate_charge = minf(MAX_ULTIMATE, ultimate_charge + float(info.get("ult", 0.0))))


# --- Interacción y gestos ---------------------------------------------------------------------------

## Dueño: el objeto útil más cercano. [E] lo usa antes que la Skill 1; algunos piden mantener.
func _handle_interact(delta: float) -> void:
	interactable = Interactable.nearest(self) if _reviving == null and input_enabled else null
	if not Input.is_action_pressed(&"interact"):
		_interact_latch = false
		interact_progress = 0.0
	if interactable == null:
		interact_progress = 0.0
		return
	if interactable.hold_time <= 0.0:
		if Input.is_action_just_pressed(&"interact"):
			_interact_latch = true
			_play_gesture.rpc(&"use")
			interactable.use(self)
	elif Input.is_action_pressed(&"interact"):
		if not _interact_latch:
			_play_gesture.rpc(&"cast")
		_interact_latch = true
		interact_progress += delta / interactable.hold_time
		if interact_progress >= 1.0:
			interact_progress = 0.0
			interactable.use(self)


# --- Marcas para el escuadrón -----------------------------------------------------------------------

## Dueño: marca un punto; si hay un enemigo debajo del dedo, lo marca a él.
func ping_at(at: Vector2) -> void:
	if _ping_left > 0.0:
		return
	_ping_left = PING_PAUSE
	var on := ""
	var closest := 34.0
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if node is Enemy and node.is_alive():
			var gap: float = node.body_center().distance_to(at) - node.data.radius
			if gap < closest:
				closest = gap
				on = node.name
	_ping.rpc(at, on)


@rpc("authority", "call_local", "reliable")
func _ping(at: Vector2, on: String) -> void:
	var target: Node2D = null
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if on != "" and node.name == on:
			target = node
	PingMark.place(self, peer_id, at, target)


func play_emote(id: StringName) -> void:
	if EMOTES.has(id) and life_state == LifeState.ALIVE:
		_emote.rpc(id)


@rpc("authority", "call_local", "reliable")
func _emote(id: StringName) -> void:
	if not EMOTES.has(id):
		return
	visual.play_action(EMOTES[id])
	EmoteBubble.show_on(self, id)
	Sfx.play(&"pick", -6.0, global_position, 1.2)


@rpc("authority", "call_local", "reliable")
func show_level_up() -> void:
	Fx.level_up(self)


@rpc("authority", "call_local", "reliable")
func show_buff(color: Color) -> void:
	visual.play_action(&"drink")
	Fx.buff(self, color)


## Dueño: un gesto que ven todos (pescar, celebrar).
func play_gesture(clip: StringName) -> void:
	_play_gesture.rpc(clip)


@rpc("authority", "call_local", "unreliable")
func _play_gesture(clip: StringName) -> void:
	visual.play_action(clip)


## Gotita Rúnica: burbuja de vida, en todos los peers.
@rpc("any_peer", "call_local", "reliable")
func _pet_bubble() -> void:
	if multiplayer.get_remote_sender_id() != SERVER_ID:
		return
	if is_instance_valid(_pet):
		_pet.hop()
		Fx.pulse(self, PulseFx.Kind.RING, _pet.global_position - Vector2(0, 10), 16.0, Color("#7fe6f5"), 0.4)
	Fx.pulse(self, PulseFx.Kind.SHIELD, global_position, 20.0, Color("#7fe6f5"), 0.8, self)
	Sfx.play(&"shield", -4.0, global_position, 1.3)


func _server_process(delta: float) -> void:
	_charge_ultimate(delta)
	if shield > 0.0:
		_shield_left -= delta
		if _shield_left <= 0.0:
			shield = 0.0
	if life_state == LifeState.ALIVE:
		_regen_left -= delta
		if _regen_left <= 0.0:
			_regen_left = 1.0
			var regen := stat(&"regen")
			# Simbiosis (Micélido): pisar hierba o barro cura; el doble con niebla de esporas.
			if race.id == &"mycelid" and GameMap.is_living_ground(self, global_position):
				regen += 1.5 * WeatherManager.symbiosis_multiplier()
			if regen > 0.0 and health < max_health():
				heal(regen, false)
			if PetDB.does(pet_id, &"heal"):
				_bubble_left -= 1.0
				if _bubble_left <= 0.0 and health < max_health():
					_bubble_left = PetDB.BUBBLE_EVERY
					heal(PetDB.bubble(pet_level, pet_bond) * max_health())
					_pet_bubble.rpc()
		return
	if life_state != LifeState.DOWNED:
		return
	var helpers := 0
	var speed := 0.0
	for id: int in _revivers:
		if _can_be_revived_by(id):
			helpers += 1
			speed += 1.0 + find(self, id).stat(&"rescue")
	if helpers > 0:
		# Mientras alguien ayuda, el temporizador se detiene.
		revive_progress = minf(1.0, revive_progress + delta * speed / revive_time)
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


## Cualquier peer puede pedirlo a la vez (la habilidad corre en todos); solo el servidor lo aplica.
func server_revive(ratio: float) -> void:
	if multiplayer.is_server() and life_state == LifeState.DOWNED:
		_revivers.clear()
		revive_progress = 0.0
		health = max_health() * ratio
		life_state = LifeState.ALIVE


## El segundo aliento aparta y aturde a quien rodea: sin sitio para huir no serviría de nada.
func _clear_around() -> void:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy # los muñecos de práctica también están en el grupo
		if enemy != null and enemy.is_alive() and enemy.global_position.distance_to(global_position) < RelicSystem.ALONE_REACH:
			var push := HitInfo.new()
			push.damage = 1.0
			push.origin = global_position
			push.knockback = 420.0
			push.stun = 1.5
			push.source_peer = peer_id
			enemy.receive_hit(push)


## Invisible para los enemigos hasta atacar o hasta que se acabe. Corre igual en todos los peers.
func veil(seconds: float) -> void:
	veil_left = seconds
	Fx.debris(self, global_position, &"shadow", 24, Vector2.ZERO, 1.4)
	Fx.pulse(self, PulseFx.Kind.CONVERGE, global_position, 40.0, race.color, 0.35, self)


func is_veiled() -> bool:
	return veil_left > 0.0


## Servidor: vuelve a la partida sin que nadie lo reanime.
func server_respawn(at: Vector2, ratio: float = 0.6) -> void:
	_revivers.clear()
	revive_progress = 0.0
	health = max_health() * ratio
	life_state = LifeState.ALIVE
	server_teleport(at)


## Servidor: quién lo está levantando ahora mismo.
func helper() -> PlayerController:
	for id: int in _revivers:
		if _can_be_revived_by(id):
			return find(self, id)
	return null


func _can_be_revived_by(id: int) -> bool:
	var helper := get_parent().get_node_or_null(str(id)) as PlayerController
	return helper != null and helper != self and helper.life_state == LifeState.ALIVE \
			and helper.global_position.distance_to(global_position) <= revive_range * 1.5


## Dueño: con un caído al lado, [E] reanima en vez de lanzar la Skill 1.
func _handle_revive() -> void:
	var target := _find_downed_ally() if input_enabled and Input.is_action_pressed(&"revive") else null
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
		_iframes_left = 1.5
	if is_inside_tree():
		if life_state == LifeState.ALIVE:
			Fx.revive(self)
		elif life_state == LifeState.DOWNED:
			Fx.downed(self)
			if is_local():
				RunTally.falls += 1
		else:
			Fx.debris(self, global_position, &"ether", 24, Vector2.ZERO, 1.0)
	life_state_changed.emit(life_state)


## Un RPC "any_peer" lo puede enviar cualquiera: aquí se acepta solo al dueño de este personaje.
func _is_server_call_from_owner() -> bool:
	return multiplayer.is_server() and multiplayer.get_remote_sender_id() == peer_id


# ====================================================================================================
# Visuales (todos los peers, a partir del estado replicado)
# ====================================================================================================

func _update_visuals(delta: float) -> void:
	veil_left = maxf(0.0, veil_left - delta)
	visual.facing = aim_direction
	visual.set_state(_visual_state())
	# Bendición del Gigante: crece y mengua poco a poco.
	visual.scale = visual.scale.move_toward(Vector2.ONE * (Relics.GIANT_SIZE if relic(&"giant") > 0 else 1.0), delta * 0.8)
	visual.modulate = Color(0.55, 0.55, 0.65) if life_state == LifeState.DEAD else Color(0.6, 0.5, 1.0, 0.35 if is_local() else 0.15) if is_veiled() else Color.WHITE
	if shield <= 0.0 and is_instance_valid(_shield_fx):
		_shield_fx.queue_free()
		Fx.debris(self, global_position, &"ice", 12, Vector2.ZERO, 1.2, 22.0)
	_show_eyes()
	if is_dashing and not _was_dashing:
		DashStreaks.leave(self, visual.facing if velocity == Vector2.ZERO else velocity, trail_color)
	_was_dashing = is_dashing
	_ghost_left -= delta
	if is_dashing and _ghost_left <= 0.0:
		_ghost_left = ghost_interval
		var layer := get_tree().get_first_node_in_group(TelegraphedAttack.FX_LAYER_GROUP)
		if layer != null:
			visual.spawn_ghost(layer, trail_color, 0.3)
			Fx.debris(self, global_position, &"dust", 1, Vector2.ZERO, 0.6, 1.0)


func _visual_state() -> StringName:
	if life_state != LifeState.ALIVE:
		return &"downed" if life_state == LifeState.DOWNED else &"dead"
	if is_dashing:
		return &"dash"
	if is_reviving:
		return &"revive"
	return &"run" if is_moving else &"idle"


func _show_weapon(_index: int, weapon: WeaponData) -> void:
	var changed: bool = weapon != null and visual.weapon.texture != null and visual.weapon.texture != weapon.sheet
	visual.set_weapon_sheet(weapon.sheet if weapon != null else null)
	if changed:
		visual.play_action(&"swap")
		Fx.debris(self, global_position, &"ether", 8, Vector2.ZERO, 0.8, 20.0)
		Fx.light(self, global_position - Vector2(0, 20), weapon.color, 0.7, 0.25)
		Sfx.play(&"equip_weapon", -2.0, global_position)


func _on_stepped() -> void:
	Fx.debris(self, global_position, &"dust", 2, -velocity.normalized() if is_local() else Vector2.ZERO, 0.6, 1.0)
	Sfx.play(GameMap.of(self).step_sound(_ground) if GameMap.of(self) != null else &"step", 0.0 if is_local() else -5.0, global_position)


## El Nexo del pecho brilla con el color de su rareza.
func _show_nexus(rarity: int) -> void:
	if rarity < 0 or rarity >= ItemDB.RARITY_COLORS.size():
		if is_instance_valid(_nexus_glow):
			_nexus_glow.queue_free()
		return
	if not is_instance_valid(_nexus_glow):
		_nexus_glow = Sprite2D.new()
		_nexus_glow.texture = Fx.GLOW
		_nexus_glow.material = Fx.GLOW_MATERIAL
		_nexus_glow.position = Vector2(0, -26)
		_nexus_glow.scale = Vector2.ONE * 0.3
		add_child(_nexus_glow)
	_nexus_glow.modulate = Color(ItemDB.RARITY_COLORS[rarity], 0.5)


## Los ojos brillan de noche con su color; los del Noctálido, siempre. De espaldas no se ven.
func _show_eyes() -> void:
	var glow := 0.42 * DayCycle.night() + (0.35 if race.id == &"noctalid" else 0.0)
	var on := glow > 0.05 and life_state == LifeState.ALIVE and visual.facing.normalized().y > -0.45
	if on and not is_instance_valid(_eyes):
		_eyes = Sprite2D.new()
		_eyes.texture = Fx.GLOW
		_eyes.material = Fx.GLOW_MATERIAL
		_eyes.scale = Vector2(0.24, 0.13)
		visual.add_child(_eyes)
	if is_instance_valid(_eyes):
		_eyes.visible = on
		_eyes.position = Vector2(visual.facing.normalized().x * 5.0, -40.0 - visual.lift)
		_eyes.modulate = Color(Color(appearance.eyeColor), glow)


func _show_pet() -> void:
	if is_instance_valid(_pet) and _pet.id == pet_id:
		_pet.bond = pet_bond
		if _pet.level != pet_level:
			_pet.grow(pet_level)
			_pet.hop()
		return
	if is_instance_valid(_pet):
		_pet.queue_free()
	if pet_id != &"" and PetDB.ALL.has(pet_id):
		_pet = Pet.create(self, pet_id, pet_level)
		_pet.bond = pet_bond
