class_name Enemy
extends CharacterBody2D
## Enemigo simulado por el servidor. Los demás peers siguen su posición y pintan sus animaciones.
##
## Física: el empuje es un impulso dividido por la masa. Lanzado contra un muro se hace daño y rebota; contra otro
## enemigo, le pasa el impulso. Los golpes fuertes lo levantan del suelo (EnemyVisual.launch).
## Turnos: solo unos pocos atacan a la vez a cada jugador (fichas); los demás lo rodean a la espera.

signal died(enemy: Enemy)

enum State { APPEAR, CHASE, WINDUP, RECOVER, STUN, DEAD, BURROW }

const MELEE_TOKENS: int = 2
const RANGED_TOKENS: int = 1
const SIGHT: float = 330.0
const LEASH: float = 620.0
const POISE_RECOVERY: float = 9.0
## Un grupo acampado no ve más allá de esto y, si lo alejan demasiado, vuelve a su sitio.
const CAMP_SIGHT: float = 135.0
const CAMP_LEASH: float = 330.0
## Tipos de élite: nombre y color.
const AFFIXES: Dictionary[StringName, Array] = {
	&"swift": ["Veloz", Color("#7ff0ff")], &"guarded": ["Acorazado", Color("#ffd45e")], &"volatile": ["Volátil", Color("#ff7a4a")],
}

# --- Lo fija setup() en todos los peers.
var data: EnemyData
var elite: bool = false
var max_health: float = 50.0
var damage_scale: float = 1.0
var enemy_level: int = 1
var echo_level: int = 0
var affix: StringName = &""
## Segundos que tarda en salir del portal; mientras, ni ataca ni recibe golpes.
var appear_time: float = 0.55

# --- Replicado.
var net_position: Vector2 = Vector2.ZERO:
	set(value):
		net_position = value
		_motion.push(value)
var facing: Vector2 = Vector2.DOWN
var state: State = State.APPEAR:
	set(value):
		if state == value:
			return
		state = value
		_on_state_changed()
var walking: bool = false
var health: float = 50.0:
	set(value):
		health = value
		_bar_time = 4.0
var poise: float = 1.0

# --- Solo en el servidor.
var target: PlayerController
## Grupo acampado al que pertenece: si uno ve al jugador, avisa a los demás.
var camped: bool = false
var pack: Array[Enemy] = []
var _back_off: float = 0.0
var _speed_scale: float = 1.0
var _pace: float = 1.0
var _state_left: float = 0.55
var _cooldowns: Array[float] = []
var _attack: EnemyAttack
var _aim: Vector2 = Vector2.ZERO
## Zonas del ataque en curso, para cortarlas todas a la vez.
var _tags: Array[int] = []
var _impulse: Vector2 = Vector2.ZERO
var _lunge_left: float = 0.0
var _lunge_velocity: Vector2 = Vector2.ZERO
## Tramos que le quedan por rodar, y lo que tarda en cada uno.
var _roll: PackedVector2Array = []
var _roll_beat: float = 0.4
var _path: PackedVector2Array = []
var _repath: float = 0.0
var _taunter: PlayerController
var _taunt_left: float = 0.0
var _blind_left: float = 0.0
var _slow_left: float = 0.0
var _slow_amount: float = 1.0
var _hitstop: float = 0.0
var _orbit: float = 1.0
var _wander: Vector2 = Vector2.ZERO
var _home: Vector2 = Vector2.ZERO

var _motion := NetMotion.new(0.05)
var _bar_time: float = 0.0
var _bar_lag: float = 1.0
var _trail_left: float = 0.0

## Efectos propios de su especie; null en los jefes, que tienen los suyos.
var _flair: EnemyFlair
## Su maña; null si no tiene.
var quirk: EnemyQuirk
## Firmado: reparte el daño que recibe hasta que se acabe. Y con prisa: va y ataca más rápido.
var _ward: float = 1.0
var _ward_left: float = 0.0
var _haste: float = 1.0
var _haste_left: float = 0.0
## Zonas que acaba de soltar, para quien repite el golpe (EnemyAttack.again).
var _fired: Array[TelegraphParams] = []
var _tie: ThreadTie

@onready var visual: EnemyVisual = $Visual


func setup(info: Dictionary) -> void:
	data = EnemyData.DB[StringName(info.kind)]
	name = "E%d" % int(info.id)
	position = info.at
	net_position = info.at
	elite = info.elite
	max_health = info.health
	health = max_health
	damage_scale = info.damage
	enemy_level = info.level
	echo_level = info.echo
	affix = StringName(info.get("affix", ""))
	appear_time = info.get("appear", 0.55)
	_state_left = appear_time
	_pace = info.get("rush", 1.0)
	_speed_scale = (1.35 if affix == &"swift" else 1.0) * _pace
	poise = 1.0


func _ready() -> void:
	add_to_group(&"enemies")
	var big := 1.2 if elite else 1.0
	visual.setup(data, big)
	_flair = EnemyFlair.attach(visual, data)
	quirk = EnemyQuirk.attach(self)
	var circle := CircleShape2D.new()
	circle.radius = data.radius * big
	$Shape.shape = circle
	collision_layer = PhysicsLayers.ENEMIES
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.ENEMIES
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	_cooldowns.resize(data.attacks.size())
	for i in _cooldowns.size():
		_cooldowns[i] = randf_range(0.2, 1.2)
	_orbit = [-1.0, 1.0].pick_random()
	_home = position
	visual.landed.connect(_on_landed)
	_bar_time = 0.0
	_on_state_changed()
	_arrive()


## Portal por el que sale. Los jefes tienen su propia entrada.
func _arrive() -> void:
	_open_portal.call_deferred()
	if appear_time > 0.7:
		# Primero se abre el portal; el enemigo sale cuando ya se ha podido ver dónde.
		visual.hide()
		get_tree().create_timer(appear_time - 0.35).timeout.connect(func() -> void:
			if is_instance_valid(visual) and state != State.DEAD:
				visual.reappear())


func _open_portal() -> void:
	Fx.debris(self, global_position, &"shadow", 14, Vector2.ZERO, 1.3)
	Fx.pulse(self, PulseFx.Kind.SWIRL, global_position, data.radius * 3.0, Color("#8d63e8"), maxf(0.5, appear_time), null, true)
	if appear_time > 0.7:
		Fx.pulse(self, PulseFx.Kind.GLYPH, global_position, data.radius * 2.6, Color("#8d63e8"), appear_time, null, true)


func is_alive() -> bool:
	return state != State.DEAD


## Bajo tierra: ni recibe golpes ni estorba.
func buried() -> bool:
	return data.burrows and state == State.CHASE


func body_center() -> Vector2:
	return global_position - Vector2(0, data.bar_height * 0.45)


# ====================================================================================================
# Bucle
# ====================================================================================================

func _physics_process(delta: float) -> void:
	if is_multiplayer_authority():
		if _hitstop > 0.0:
			_hitstop -= delta
			return
		_tick(delta)
		_think(delta)
		_move(delta)
		net_position = global_position
	elif global_position.distance_squared_to(net_position) > 90.0 * 90.0:
		global_position = net_position
	else:
		global_position = _motion.sample()


func _process(delta: float) -> void:
	visual.facing = facing
	if state == State.STUN:
		visual.set_base(&"stun")
	elif data.burrows:
		# Su clip de andar es el montículo.
		visual.set_base(&"walk" if buried() else &"idle")
		if buried() and walking:
			_trail_left -= delta
			if _trail_left <= 0.0:
				_trail_left = 0.11
				Fx.debris(self, global_position, &"sand", 4, -facing, 0.6, 3.0)
	else:
		visual.set_base(&"walk" if walking else &"idle")
	_bar_time -= delta
	_bar_lag = maxf(health / max_health, lerpf(_bar_lag, health / max_health, 1.0 - exp(-4.0 * delta)))
	queue_redraw()


func _tick(delta: float) -> void:
	_state_left -= delta
	_taunt_left -= delta
	_blind_left -= delta
	_slow_left -= delta
	_ward_left -= delta
	_haste_left -= delta
	for i in _cooldowns.size():
		_cooldowns[i] -= delta * (1.4 if affix == &"swift" else 1.0) * _pace * (_haste if _haste_left > 0.0 else 1.0)
	_back_off -= delta
	if state != State.STUN:
		_recover_poise(delta)


func _recover_poise(delta: float) -> void:
	poise = minf(1.0, poise + POISE_RECOVERY * delta / data.poise)


## Decide qué hacer. Boss la sustituye.
func _think(delta: float) -> void:
	walking = false
	if quirk != null and quirk.think(delta):
		return
	match state:
		State.APPEAR, State.RECOVER, State.STUN:
			velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)
			if _state_left <= 0.0:
				if state == State.STUN:
					poise = 1.0
				elif state == State.RECOVER and data.keep_away <= 0.0 and data.mass < 4.0 and randf() < 0.75:
					# Golpea y se aparta: deja respirar y da sitio al siguiente.
					_back_off = randf_range(0.7, 1.3)
				state = State.CHASE
		State.WINDUP:
			velocity = velocity.move_toward(Vector2.ZERO, 700.0 * delta)
			if _state_left <= 0.0:
				_release()
		State.CHASE:
			_pick_target()
			if target == null or _blind_left > 0.0:
				_roam(delta)
			elif not _try_attack():
				_approach(delta)


func _pick_target() -> void:
	if _taunt_left > 0.0 and is_instance_valid(_taunter) and _taunter.life_state == PlayerController.LifeState.ALIVE:
		target = _taunter
		return
	var best: PlayerController = null
	var far := CAMP_LEASH if camped else LEASH
	var closest := (CAMP_SIGHT if camped else SIGHT) if target == null else far
	if camped and target != null and global_position.distance_to(_home) > CAMP_LEASH:
		closest = 0.0
	for node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerController
		if player.life_state != PlayerController.LifeState.ALIVE or NetworkManager.is_away(player.peer_id) or player.is_veiled():
			continue
		# Un poco de lealtad al objetivo actual evita que baile entre dos jugadores.
		var distance := player.global_position.distance_to(global_position) * (0.75 if player == target else 1.0)
		if distance < closest:
			closest = distance
			best = player
	if best != null and target == null:
		_alert.rpc()
		for friend: Variant in pack:
			if is_instance_valid(friend) and friend != self and friend.is_alive() and friend.target == null:
				friend.target = best
	target = best


func _roam(delta: float) -> void:
	if camped and _blind_left <= 0.0 and global_position.distance_to(_home) > 80.0:
		# Perdió el rastro: vuelve al campamento y se repone.
		health = minf(max_health, health + max_health * 0.12 * delta) if health < max_health else health
		_steer(_way_to(_home) * data.speed, delta)
		return
	if _state_left <= 0.0:
		_state_left = randf_range(1.0, 2.6)
		_wander = Vector2.ZERO if randf() < 0.4 else (_home + Vector2.from_angle(randf() * TAU) * 60.0 - global_position).normalized()
	_steer(_wander * data.speed * (0.9 if _blind_left > 0.0 else 0.4), delta)


func _approach(delta: float) -> void:
	var gap := target.global_position - global_position
	var distance := gap.length()
	facing = gap / maxf(distance, 0.01)
	var wish := Vector2.ZERO
	var ring := data.keep_away
	if ring <= 0.0:
		ring = 24.0 if _back_off <= 0.0 and _token_free(false) else 78.0
	if distance > ring + 12.0:
		wish = _way_to(target.global_position)
	elif distance < ring - 16.0:
		wish = -facing
	else:
		# En su sitio, gira alrededor a la espera de su turno.
		wish = facing.orthogonal() * _orbit * 0.6
		if randf() < delta * 0.35:
			_orbit = -_orbit
	_steer((wish + _separation() * 0.9).limit_length(1.0) * data.speed, delta)


func _way_to(goal: Vector2) -> Vector2:
	var nav := NavGrid.of(self)
	if data.flies or nav == null or nav.is_clear(global_position, goal):
		_path = []
		return global_position.direction_to(goal)
	_repath -= get_physics_process_delta_time()
	if _path.is_empty() or _repath <= 0.0:
		_repath = randf_range(0.35, 0.6)
		_path = nav.find_path(global_position, goal)
	while not _path.is_empty() and global_position.distance_to(_path[0]) < 12.0:
		_path.remove_at(0)
	return global_position.direction_to(_path[0]) if not _path.is_empty() else global_position.direction_to(goal)


func _separation() -> Vector2:
	var push := Vector2.ZERO
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as Node2D
		if other == self:
			continue
		var away := global_position - other.global_position
		var reach := data.radius * 2.0 + 16.0
		if away.length_squared() < reach * reach and away != Vector2.ZERO:
			push += away.normalized() * (1.0 - away.length() / reach)
	return push


func _steer(wish: Vector2, delta: float) -> void:
	if _slow_left > 0.0:
		wish *= _slow_amount
	wish *= _speed_scale * (_haste if _haste_left > 0.0 else 1.0)
	velocity = velocity.move_toward(wish, data.speed * 7.0 * delta)
	walking = velocity.length() > 9.0
	if target == null and walking:
		facing = velocity.normalized()


# ====================================================================================================
# Atacar
# ====================================================================================================

## ¿Queda turno para atacar a mi objetivo?
func _token_free(ranged: bool) -> bool:
	var busy := 0
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as Enemy
		if other != null and other != self and other.state == State.WINDUP and other.target == target and other._attack != null and other._attack.ranged == ranged:
			busy += 1
	return busy < (RANGED_TOKENS if ranged else MELEE_TOKENS)


func _try_attack() -> bool:
	if _back_off > 0.0:
		return false
	var distance := target.global_position.distance_to(global_position)
	# Desde fuera de la pantalla no se dispara: no se vería venir.
	var visible_height := absf(target.global_position.y - global_position.y) < 140.0
	for i in range(data.attacks.size() - 1, -1, -1):
		var attack := data.attacks[i]
		if _cooldowns[i] > 0.0 or distance < attack.near or distance > attack.far or not _token_free(attack.ranged) or (attack.ranged and not visible_height):
			continue
		if not data.flies and distance > 60.0:
			var nav := NavGrid.of(self)
			if nav != null and not nav.is_clear(global_position, target.global_position):
				continue
		_cooldowns[i] = attack.cooldown * randf_range(0.9, 1.25)
		begin_attack(attack, target.global_position)
		return true
	return false


func begin_attack(attack: EnemyAttack, at: Vector2) -> void:
	_attack = attack
	_aim = global_position.direction_to(at)
	facing = _aim
	state = State.WINDUP
	_state_left = attack.params.windup
	_act.rpc(attack.clip, attack.params.windup)
	var relay := AttackRelay.of(self)
	_tags.clear()
	_roll.clear()
	_fired.clear()
	if attack.bounces > 0:
		_ricochet(attack, relay)
		return
	for i in attack.count:
		var params: TelegraphParams = attack.params.duplicate()
		var angle := _aim.angle()
		params.damage *= damage_scale
		params.source_enemy = name
		params.position = at if attack.at_target else global_position
		if attack.count > 1:
			if attack.at_target:
				params.position += Vector2.from_angle(TAU * i / attack.count + randf()) * attack.spread * (0.0 if i == 0 else 1.0)
			else:
				# Vuelta completa (cruz): el primero apunta al objetivo. Si no, abanico centrado en él.
				angle += deg_to_rad(attack.spread) * (float(i) if attack.count * attack.spread >= 360.0 else i - (attack.count - 1) * 0.5)
		elif attack.lunge > 0.0 and attack.params.shape == TelegraphParams.Shape.CIRCLE:
			params.position += _aim * minf(attack.lunge, global_position.distance_to(at))
		params.rotation = angle
		_tags.append(relay.fire(params))
		_fired.append(params)
		if attack.arch >= 0.0:
			var landing := params.position
			if params.shape == TelegraphParams.Shape.LINE:
				landing += Vector2.from_angle(params.rotation) * params.length
			relay.bolt(body_center() - Vector2(0, 8), landing, params.windup, params.color, attack.arch, data.material)
	# La embestida sale un poco antes del impacto para llegar justo a tiempo.
	if attack.lunge > 0.0:
		_lunge_left = 0.16
		_lunge_velocity = _aim * attack.lunge / 0.16
	else:
		_lunge_left = 0.0


## Ataque que rebota: un aviso por tramo, y cada uno golpea un poco después que el anterior.
func _ricochet(attack: EnemyAttack, relay: AttackRelay) -> void:
	var from := global_position
	var way := _aim
	var rolls := attack.lunge > 0.0
	for i in attack.bounces + 1:
		var ray := PhysicsRayQueryParameters2D.create(from, from + way * attack.params.length, PhysicsLayers.WORLD)
		var wall := get_world_2d().direct_space_state.intersect_ray(ray)
		var to: Vector2 = from + way * attack.params.length if wall.is_empty() else wall.position - way * (data.radius if rolls else 2.0)
		var params: TelegraphParams = attack.params.duplicate()
		params.damage *= damage_scale
		params.source_enemy = name
		params.position = from
		params.rotation = way.angle()
		params.length = maxf(12.0, from.distance_to(to))
		params.windup += attack.beat * (i + (0.5 if rolls else 0.0))
		_tags.append(relay.fire(params))
		if rolls:
			_roll.append(to)
			_roll_beat = attack.beat
		if wall.is_empty():
			var turn := way.angle_to(target.global_position - to) if target != null else 1.8
			way = way.rotated(clampf(turn, -2.1, 2.1) if absf(turn) > 0.7 else 1.8 * (1.0 if turn >= 0.0 else -1.0))
		else:
			way = way.bounce(wall.normal).normalized()
		from = to


## Rodando: va de tramo en tramo a velocidad constante y suelta polvo en cada rebote.
func _roll_on(delta: float) -> Vector2:
	var gap := _roll[0] - global_position
	var speed := maxf(gap.length() / maxf(_roll_left, delta), 40.0)
	_roll_left -= delta
	if gap.length() < 6.0 or _roll_left <= 0.0:
		_roll.remove_at(0)
		_roll_left = _roll_beat
		_crashed.rpc(-gap.normalized(), true)
	return gap.normalized() * minf(speed, 420.0)

var _roll_left: float = 0.0


func _release() -> void:
	state = State.RECOVER
	_state_left = data.recover + _roll_beat * _roll.size()
	_strike.rpc(data.attacks.find(_attack))
	if quirk != null and quirk.release():
		return
	if _attack != null and _attack.again > 0.0:
		_echo_attack(_attack.again)
	_attack = null
	if not _roll.is_empty():
		_roll_left = _roll_beat
		_act.rpc(&"strike", _roll_beat * _roll.size())


## El mismo golpe otra vez, donde cayó: el hilo que dejó la estocada se tensa, o pega el segundo.
func _echo_attack(wait: float) -> void:
	for params in _fired:
		var second: TelegraphParams = params.duplicate()
		second.windup = wait
		second.damage *= 0.8
		AttackRelay.of(self).fire(second)


func _cancel_attack() -> void:
	var relay := AttackRelay.of(self)
	if quirk != null:
		quirk.cancel()
	if state == State.WINDUP and relay != null:
		for tag in _tags:
			relay.cancel(tag)
	_tags.clear()
	_lunge_left = 0.0
	_roll.clear()
	_attack = null


# ====================================================================================================
# Física
# ====================================================================================================

func _move(delta: float) -> void:
	var own := velocity
	if state == State.WINDUP and _attack != null and _attack.lunge > 0.0 and _state_left <= 0.16 and _lunge_left > 0.0:
		_lunge_left -= delta
		own = _lunge_velocity
	elif state == State.RECOVER and not _roll.is_empty():
		own = _roll_on(delta)
	var ramming := own == _lunge_velocity and _lunge_left > 0.0 and data.rams
	velocity = own + _impulse
	if not data.flies and not data.burrows and data.tier < 3:
		# Las arenas movedizas también tiran de ellos: se les puede llevar a una.
		velocity += GameMap.undertow(self, global_position) * 0.8
	var before := velocity
	var from := global_position
	move_and_slide()
	if Fence.hold(self, from):
		_impulse = Vector2.ZERO
	if ramming and _hits_wall():
		_cancel_attack()
		_crashed.rpc(-own.normalized(), true)
		_stagger(1.6, "¡Contra el muro!")
		return
	if ramming and _lunge_left <= delta and GameMap.hazard_at(self, global_position) == &"crystal":
		# Sobre cristal no frena: sigue patinando.
		_impulse += own * 0.35
	if _impulse.length() > 120.0:
		for i in get_slide_collision_count():
			_crash(get_slide_collision(i), before)
	velocity = own
	_impulse *= exp(-6.0 * delta)
	if _impulse.length_squared() < 60.0:
		_impulse = Vector2.ZERO


func _hits_wall() -> bool:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_collider() is StaticBody2D and hit.get_normal().dot(-_aim) > 0.55:
			return true
	return false


## Choque de alguien lanzado: contra otro enemigo pasa el impulso (bolos); contra un muro duele y rebota.
func _crash(collision: KinematicCollision2D, speed: Vector2) -> void:
	var normal := collision.get_normal()
	var force := -speed.dot(normal)
	if force < 110.0:
		return
	var other := collision.get_collider() as Enemy
	if other != null:
		other.shove(-normal * force * 0.75 * data.mass)
		_impulse *= 0.45
		_crashed.rpc(normal, false)
	else:
		_impulse = _impulse.bounce(normal) * 0.4
		_crashed.rpc(normal, true)
		_take(minf(force * 0.07, max_health * 0.12), false, &"", 0)
		if state != State.DEAD:
			_add_poise_damage(force * 0.08)


func shove(impulse: Vector2) -> void:
	_impulse = (_impulse + impulse / data.mass).limit_length(620.0)


## Otro firma por él: recibe solo esta parte del daño durante un rato.
func ward(share: float, seconds: float) -> void:
	_ward = share
	_ward_left = seconds
	show_quirk.rpc(&"ward", "", seconds)


func warded() -> bool:
	return _ward_left > 0.0


func hasten(pace: float, seconds: float) -> void:
	_haste = pace
	_haste_left = seconds
	show_quirk.rpc(&"haste", "", minf(seconds, 6.0))


func slow(amount: float, seconds: float) -> void:
	_slow_amount = amount
	_slow_left = seconds


func blind(seconds: float) -> void:
	if state == State.DEAD:
		return
	_blind_left = seconds
	_cancel_attack()
	target = null
	if state == State.WINDUP:
		state = State.CHASE
	_status.rpc("Cegado", Color("#e6f2ff"))


func taunt(player: PlayerController, seconds: float) -> void:
	_taunter = player
	_taunt_left = seconds
	_status.rpc("!", Color("#ff7a5c"))


# ====================================================================================================
# Recibir golpes
# ====================================================================================================

## Todos los peers, en el instante del impacto: destello, chispas, sacudida, congelado y vuelo.
func preview_hit(hit: HitInfo) -> void:
	if state == State.DEAD or not visual.visible or buried():
		return
	if blocks(hit):
		visual.shake(0.08)
		Fx.debris(self, body_center() + facing * data.radius, &"spark", 7, facing, 1.0)
		Sfx.play(&"hit_hard", 0.0, global_position, 1.3)
		return
	var away := hit.push_direction(global_position)
	var heavy := absf(hit.knockback) >= 180.0 or hit.stun >= 0.3
	visual.recoil(away * (1.6 if heavy else 0.8))
	visual.flash(0.1 if heavy else 0.07)
	visual.shake(0.16 if heavy else 0.09)
	visual.freeze(0.09 if heavy else 0.05)
	visual.squash(Vector2(0.8, 1.2) if heavy else Vector2(1.12, 0.9))
	if state != State.WINDUP or heavy:
		visual.play(&"hurt")
	if heavy and data.mass < 4.0:
		visual.launch(clampf(absf(hit.knockback) * 0.62 / data.mass, 60.0, 210.0))
	Fx.hit(self, body_center() - away * data.radius * 0.5, away, hit.element, data.material, 1.25 if heavy else 1.0)


## ¿Para el escudo este golpe? Solo de frente, y no mientras ataca ni aturdido.
func blocks(hit: HitInfo) -> bool:
	if not data.shield or state != State.CHASE:
		return false
	return facing.dot(-hit.push_direction(global_position)) > 0.3


## Solo en el servidor.
func receive_hit(hit: HitInfo) -> void:
	if buried():
		return
	if blocks(hit):
		_take(hit.damage * 0.12, false, &"", hit.source_peer)
		if state != State.DEAD:
			# Machacar el escudo también acaba por romper la guardia.
			_add_poise_damage(hit.damage * 0.55 + hit.stun * 40.0)
			if randf() < 0.35:
				_status.rpc("Bloqueado", Color("#ffd45e"))
		return
	if state == State.DEAD or (state == State.APPEAR and appear_time > 0.7) or (quirk != null and quirk.down):
		return
	var result := Damage.resolve(hit, global_position, health / max_health, facing)
	var amount: float = result.amount * (1.0 - data.armor) * _weakness(result.crit)
	if affix == &"guarded" and state != State.STUN:
		amount *= 0.45
	if warded():
		amount *= _ward
	if quirk != null:
		amount *= quirk.armor()
		quirk.hurt(amount)
	var away := hit.push_direction(global_position)
	shove(away * hit.knockback)
	_hitstop = 0.05 if absf(hit.knockback) < 180.0 else 0.08
	var source := PlayerController.find(self, hit.source_peer) if hit.source_peer != 0 else null
	if source != null and target == null:
		target = source
		for friend: Variant in pack:
			if is_instance_valid(friend) and friend.is_alive() and friend.target == null:
				friend.target = source
	_take(amount, result.crit, &"reaction" if hit.reaction else hit.element, hit.source_peer, away * maxf(hit.knockback, 90.0))
	Damage.credit(self, hit, amount, data.ultimate)
	if result.crit and source != null:
		RelicSystem.of(self).critical(source, self, amount)
	if state == State.DEAD:
		return
	if hit.element == &"ice" and hit.stun >= 0.8 and data.tier < 3 and state != State.STUN:
		_cancel_attack()
		_stagger(hit.stun * (0.6 if elite or data.tier > 0 else 1.0), "")
		_frozen.rpc(_state_left)
	if hit.interrupts and state == State.WINDUP:
		_interrupted()
	_wear(hit, amount, result.crit)
	Damage.try_echo(self, hit)


## Daño extra mientras está aturdido.
func _weakness(_crit: bool) -> float:
	return 1.3 if state == State.STUN else 1.0


## Lo que este golpe le quita de guardia.
func _wear(hit: HitInfo, amount: float, crit: bool) -> void:
	_add_poise_damage(amount * (1.1 if affix == &"guarded" else 0.5) + hit.stun * 55.0 + (12.0 if crit else 0.0))


func _interrupted() -> void:
	_cancel_attack()
	_stagger(0.9, "¡Interrumpido!")


func _add_poise_damage(amount: float) -> void:
	if state == State.STUN:
		return
	poise -= amount / data.poise * (0.7 if elite else 1.0)
	if poise <= 0.0:
		poise = 0.0
		_cancel_attack()
		_stagger(stagger_time(), "¡Guardia rota!" if data.tier > 0 or elite else "")


func stagger_time() -> float:
	return 2.6 if data.tier > 0 or elite else 0.8


func _stagger(seconds: float, text: String) -> void:
	state = State.STUN
	_state_left = seconds
	_broken.rpc(text)


func _take(amount: float, crit: bool, element: StringName, source: int, push: Vector2 = Vector2.ZERO) -> void:
	if state == State.DEAD:
		return
	health = maxf(0.0, health - amount)
	_show_damage.rpc(amount, crit, element, source)
	if health <= 0.0 and (quirk == null or not quirk.spares()):
		_die(push)


func _die(push: Vector2) -> void:
	_cancel_attack()
	state = State.DEAD
	died.emit(self)
	RelicSystem.of(self).enemy_fell(self)
	var run := RunDirector.of(self)
	if affix == &"volatile" or data.explodes > 0.0 or (run != null and run.has_mod(&"blast") and data.tier < 3):
		_explode()
	if run != null and run.has_mod(&"thirst"):
		for player: PlayerController in get_tree().get_nodes_in_group(&"players"):
			# La propia Sed recorta las curas a la mitad: se pide el doble.
			player.heal(player.max_health() * Rifts.THIRST_HEAL * 2.0)
	_death.rpc(push)
	get_tree().create_timer(linger()).timeout.connect(queue_free)


## Lo que tarda en irse del todo tras morir.
func linger() -> float:
	return 1.6


## Servidor: se va sin premio ni explosión.
func dissolve() -> void:
	_cancel_attack()
	state = State.DEAD
	_fade.rpc()
	get_tree().create_timer(0.8).timeout.connect(queue_free)


@rpc("authority", "call_local", "reliable")
func _fade() -> void:
	Fx.debris(self, global_position, &"shadow", 14, Vector2.ZERO, 0.8, 10.0)
	create_tween().tween_property(self, ^"modulate:a", 0.0, 0.5)


## Élite volátil o gólem de magma: deja una carga que estalla. Hay que apartarse.
func _explode() -> void:
	var relay := AttackRelay.of(self)
	if relay == null:
		return
	var params: TelegraphParams = EnemyAttack.make(TelegraphParams.Shape.CIRCLE, 0.95, 20.0 * damage_scale, { "radius": maxf(50.0, data.explodes), "knockback": 240.0, "fx": &"magma" if data.explodes > 0.0 else &"quake", "color": Color("#ff7a4a") }).params
	params.position = global_position
	relay.fire(params)


# ====================================================================================================
# Lo que se ve, en todos los peers
# ====================================================================================================

func _on_state_changed() -> void:
	if state == State.DEAD:
		collision_layer = 0
		collision_mask = PhysicsLayers.WORLD
		return
	collision_layer = 0 if buried() else PhysicsLayers.ENEMIES
	if data.burrows and is_inside_tree() and visual != null and visual.visible:
		Fx.debris(self, global_position, &"sand", 18, Vector2.ZERO, 1.4, 3.0)
		visual.squash(Vector2(1.35, 0.6) if buried() else Vector2(0.7, 1.4))


@rpc("authority", "call_local", "reliable")
func _act(clip: StringName, seconds: float) -> void:
	visual.play(clip, seconds)
	if _flair != null and visual.readying():
		_flair.charge(seconds)
	if data.tier > 0 or clip == &"roar":
		Sfx.play(data.cry, -5.0, global_position, 0.85)


@rpc("authority", "call_local", "reliable")
func _strike(which: int) -> void:
	var attack := data.attacks[which] if which >= 0 and which < data.attacks.size() else null
	visual.play(attack.release if attack != null else &"strike")
	if _flair != null:
		_flair.release(attack)
	Sfx.play(&"swing_heavy", -6.0, global_position)


## Lo que se ve de su maña, en todos los peers.
@rpc("authority", "call_local", "reliable")
func show_quirk(what: StringName, other: String, seconds: float) -> void:
	match what:
		&"tie":
			var friend := get_parent().get_node_or_null(NodePath(other)) as Enemy
			if friend != null:
				_tie = ThreadTie.spawn(self, self, friend, seconds, Color("#ff5a48"), Vector2(data.bar_height, friend.data.bar_height) * 0.55)
		&"cut":
			if is_instance_valid(_tie):
				_tie.cut()
		&"down":
			visual.play(&"death")
			Fx.pulse(self, PulseFx.Kind.CONVERGE, global_position, 46.0, Color("#ff5a48"), seconds, null, true)
		&"up":
			visual.play(&"roar", seconds)
			visual.reappear()
			Fx.pulse(self, PulseFx.Kind.BUFF, global_position, 44.0, Color("#ff5a48"), 0.5, null, true)
			Sfx.play(data.cry, -3.0, global_position, 0.8)
		&"ward":
			Fx.pulse(self, PulseFx.Kind.SHIELD, global_position, data.radius * 2.6, Color("#ffd45e"), seconds, self, true)
		&"haste":
			Fx.pulse(self, PulseFx.Kind.BUFF, global_position, data.radius * 2.6, Color("#ffb35c"), 0.6, self, true)
		&"bell":
			Fx.pulse(self, PulseFx.Kind.RING, global_position, 190.0, Color("#ffb35c"), 0.6, null, true)
			CameraShake.shake(self, 0.2, global_position, 300.0)
			Sfx.play(&"guard_break", -2.0, global_position, 0.5)


@rpc("authority", "call_local", "unreliable")
func _alert() -> void:
	FloatingText.spawn(self, global_position - Vector2(0, data.bar_height + 6.0), "!", FloatingText.Style.CRIT, Color("#ff7a5c"))
	visual.squash(Vector2(0.8, 1.25))
	Sfx.play(data.cry, -9.0, global_position, 1.1)


@rpc("authority", "call_local", "unreliable")
func _status(text: String, color: Color) -> void:
	FloatingText.spawn(self, global_position - Vector2(0, data.bar_height + 4.0), text, FloatingText.Style.INFO, color)


@rpc("authority", "call_local", "unreliable")
func _show_damage(amount: float, crit: bool, element: StringName, source: int) -> void:
	DamageNumbers.show_on(self, data.bar_height + 2.0, amount, crit, element, source)
	if crit:
		visual.freeze(0.05)
		visual.flash(0.1, Color("#ffe27a"))
		Fx.critical(self, body_center())


@rpc("authority", "call_local", "reliable")
func _broken(text: String) -> void:
	visual.shake(0.3)
	visual.squash(Vector2(1.3, 0.72))
	if text == "":
		return
	FloatingText.spawn(self, global_position - Vector2(0, data.bar_height + 12.0), text, FloatingText.Style.REACTION if data.tier > 0 or elite else FloatingText.Style.INFO, Color("#ffb35c"))
	Fx.pulse(self, PulseFx.Kind.DOTTED_RING, body_center(), 46.0, Color("#ffb35c"), 0.4)
	Fx.debris(self, global_position, data.material, 16, Vector2.ZERO, 1.6, data.bar_height * 0.5)
	Fx.light(self, body_center(), Color("#ffb35c"), 1.6, 0.4)
	CameraShake.shake(self, 0.35, global_position, 360.0)
	Sfx.play(&"guard_break", 0.0, global_position)


## Bloque de hielo: azul y quieto hasta que se rompe.
@rpc("authority", "call_local", "reliable")
func _frozen(seconds: float) -> void:
	visual.modulate = Color(0.55, 0.9, 1.6)
	Fx.debris(self, global_position, &"ice", 12, Vector2.ZERO, 0.9, 10.0)
	get_tree().create_timer(seconds).timeout.connect(func() -> void:
		if is_inside_tree():
			visual.modulate = Color.WHITE
			Fx.debris(self, global_position, &"ice", 18, Vector2.ZERO, 1.3, 14.0)
			Sfx.play(&"freeze_break", 0.0, global_position))


@rpc("authority", "call_local", "unreliable")
func _crashed(normal: Vector2, wall: bool) -> void:
	visual.squash(Vector2(0.75, 1.25))
	visual.shake(0.12)
	Fx.debris(self, global_position, &"dust", 8, normal, 1.8, 6.0)
	Fx.debris(self, global_position, data.material, 5, normal, 1.1)
	Fx.pulse(self, PulseFx.Kind.IMPACT_STAR, body_center() - normal * data.radius, 14.0, Color.WHITE, 0.14)
	Sfx.play(&"wall_hit", 0.0, global_position)


func _on_landed(speed: float) -> void:
	Fx.debris(self, global_position, &"dust", clampi(int(speed / 28.0), 2, 9), Vector2.ZERO, 1.2, 1.0)


@rpc("authority", "call_local", "reliable")
func _death(push: Vector2) -> void:
	visual.play(&"death")
	visual.flash(0.12)
	visual.freeze(0.08)
	visual.launch(clampf(push.length() * 0.5 / data.mass, 60.0, 190.0))
	Fx.light(self, body_center(), Color.WHITE, 1.1, 0.25)
	Sfx.play(&"die", -5.0, global_position, 1.0 if data.mass < 2.0 else 0.7)
	RunRewards.enemy_defeated(self)
	await get_tree().create_timer(0.46).timeout
	if not is_inside_tree():
		return
	var field := DebrisField.of(self)
	if field != null:
		visual.shatter(field, push.normalized(), clampf(push.length() / 260.0, 0.5, 1.3), 4 if data.cell > 100 else 3)
	Fx.debris(self, global_position, data.material, 14, push.normalized(), 1.2)
	Fx.debris(self, global_position, &"ether", 6, Vector2.ZERO, 1.0)
	Fx.pulse(self, PulseFx.Kind.RING, global_position, data.radius * 4.0, Color("#d9ccff"), 0.3, null, true)
	if _flair != null:
		_flair.farewell(push)
	visual.hide()


func _draw() -> void:
	if state == State.DEAD or not visual.visible or buried():
		return
	if elite:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5))
		var pulse := 0.5 + 0.3 * sin(Time.get_ticks_msec() * 0.006)
		draw_arc(Vector2.ZERO, data.radius * 1.9, 0, TAU, 28, Color(AFFIXES[affix][1] if AFFIXES.has(affix) else Color("#ffbf4d"), pulse), 2.0)
		draw_set_transform(Vector2.ZERO)
	if data.tier >= 3 or (_bar_time <= 0.0 and not elite):
		return
	var wide := 30.0 if elite or data.tier > 0 else 22.0
	var at := Vector2(-wide * 0.5, -data.bar_height * (1.2 if elite else 1.0) - 4.0).round()
	if AFFIXES.has(affix):
		var text: String = AFFIXES[affix][0]
		var width := CrispText.width(text)
		var from := Vector2(-roundf(width * 0.5), at.y - 3.0)
		CrispText.draw(self, from, text, AFFIXES[affix][1])
	draw_rect(Rect2(at - Vector2.ONE, Vector2(wide + 2.0, 5.0)), Color("#17101f"))
	draw_rect(Rect2(at, Vector2(roundf(wide * _bar_lag), 3.0)), Color("#fff2c8"))
	draw_rect(Rect2(at, Vector2(roundf(wide * health / max_health), 3.0)), Color("#ffb347") if elite else Color("#ff4d5e"))
	if elite or data.tier > 0:
		draw_rect(Rect2(at + Vector2(0, 4), Vector2(wide * poise, 1.0)), Color("#ffd45e"))
	if state == State.STUN:
		for i in 3:
			var angle := Time.get_ticks_msec() * 0.006 + TAU * i / 3.0
			draw_rect(Rect2((at + Vector2(wide * 0.5 + cos(angle) * 11.0, -6.0 + sin(angle) * 3.0)).round(), Vector2(3, 3)), Color("#ffe27a"))
