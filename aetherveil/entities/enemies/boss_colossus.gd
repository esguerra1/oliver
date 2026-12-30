class_name BossColossus
extends Enemy
## Coloso de Musgo. Tres fases; todo lo que hace se anuncia con TelegraphedAttack.
##   1 (100–70%): barrido de raíces en abanico y golpe sísmico.
##   2 (70–35%):  lluvia de esporas que obliga a moverse e invoca 2 Sapro-Bestias.
##   3 (<35%):    furia: ataques más rápidos y encadenados, niebla de esporas y Eco de Éter al doble.

signal phase_changed(phase: int)

const FURY_SPEED: float = 0.68

var phase: int = 1:
	set(value):
		if value == phase:
			return
		phase = value
		phase_changed.emit(phase)
		if is_inside_tree() and visual != null:
			_enraged()

var _step: int = 0
var _pause: float = 1.6
var _queue: Array[Dictionary] = []


func _think(delta: float) -> void:
	walking = false
	velocity = velocity.move_toward(Vector2.ZERO, 200.0 * delta)
	_run_queue(delta)
	match state:
		State.APPEAR:
			if _state_left <= 0.0:
				_act.rpc(&"roar", 1.1)
				_shout.rpc()
				state = State.RECOVER
				_state_left = 1.4
			return
		State.STUN, State.RECOVER:
			if _state_left <= 0.0:
				if state == State.STUN:
					poise = 1.0
				state = State.CHASE
			return
		State.WINDUP:
			if _state_left <= 0.0:
				_release()
				_state_left = 0.7 * _tempo()
			return
	_pick_target()
	if target == null:
		return
	_check_phase()
	_pause -= delta
	var gap := target.global_position - global_position
	facing = facing.lerp(gap.normalized(), 1.0 - exp(-4.0 * delta)).normalized()
	if _pause > 0.0:
		if gap.length() > 70.0:
			_steer(gap.normalized() * data.speed * (1.5 if phase == 3 else 1.0), delta)
		return
	_pause = 1.1 * _tempo()
	_next_attack(gap.length())


func _tempo() -> float:
	return FURY_SPEED if phase == 3 else 1.0


func _check_phase() -> void:
	var ratio := health / max_health
	var wanted := 1 if ratio > 0.70 else 2 if ratio > 0.35 else 3
	if wanted <= phase:
		return
	phase = wanted
	_step = 0
	state = State.RECOVER
	_state_left = 1.5
	_act.rpc(&"roar", 1.2)
	_shout.rpc()
	if wanted == 2:
		_summon(_helpers())
	else:
		WeatherManager.change_weather(WeatherManager.WeatherType.SPORE_FOG, 60.0)


func _next_attack(distance: float) -> void:
	_step += 1
	var close := distance < 105.0
	match phase:
		1:
			_sweep(target.global_position) if _step % 2 == 1 and distance < 170.0 else _slam(close)
		2:
			match _step % 4:
				0: _slam(close)
				1: _spore_rain(9)
				2: _sweep(target.global_position)
				3: _slam(close)
			if _step % 9 == 0:
				_summon(1)
		3:
			match _step % 3:
				0:
					_slam(close)
					_later(0.95, func() -> void: _ring_wave())
				1:
					_sweep(target.global_position)
					_later(0.75, func() -> void:
						if target != null:
							_sweep(target.global_position, false))
				2:
					_spore_rain(13)
					if close:
						_later(0.6, func() -> void: _slam(true, false))


# --- Ataques ----------------------------------------------------------------------------------------

func _params(shape: TelegraphParams.Shape, windup: float, damage: float, options: Dictionary) -> TelegraphParams:
	var params := EnemyAttack.make(shape, windup * _tempo(), damage * damage_scale, {}).params
	params.position = global_position
	params.source_enemy = name
	for key: String in options:
		params.set(key, options[key])
	return params


func _begin(clip: StringName, windup: float) -> void:
	state = State.WINDUP
	_state_left = windup * _tempo()
	_act.rpc(clip, _state_left)


func _sweep(at: Vector2, animate: bool = true) -> void:
	facing = global_position.direction_to(at)
	if animate:
		_begin(&"windup", 1.0)
	_tag = AttackRelay.of(self).fire(_params(TelegraphParams.Shape.CONE, 1.0, 26.0, {
		"radius": 165.0, "angle_degrees": 95.0, "rotation": facing.angle(), "knockback": 260.0, "fx": &"roots", "color": Color("#ff4d3d") }))


func _slam(on_self: bool, animate: bool = true) -> void:
	if animate:
		_begin(&"windup", 1.15)
	var at := global_position + facing * 20.0
	_tag = AttackRelay.of(self).fire(_params(TelegraphParams.Shape.CIRCLE, 1.15, 32.0, {
		"radius": 98.0 if on_self else 62.0, "position": at if on_self else target.global_position, "knockback": 360.0, "fx": &"quake" }))


## Tres anillos de golpes que se abren desde el Coloso: hay que pasar entre ellos.
func _ring_wave() -> void:
	for ring in 2:
		var amount := 7 + ring * 5
		for i in amount:
			AttackRelay.of(self).fire(_params(TelegraphParams.Shape.CIRCLE, 0.9 + ring * 0.45, 18.0, {
				"radius": 24.0, "position": global_position + Vector2.from_angle(TAU * i / amount + ring * 0.3) * (110.0 + ring * 62.0), "fx": &"spore", "color": Color("#ff6fae") }))


## Esporas que caen sobre todos los jugadores y alrededor.
func _spore_rain(amount: int) -> void:
	_begin(&"roar", 1.2)
	var relay := AttackRelay.of(self)
	var players := get_tree().get_nodes_in_group(&"players").filter(
			func(player: PlayerController) -> bool: return player.life_state == PlayerController.LifeState.ALIVE)
	for i in amount:
		var focus: Vector2 = (players[i % players.size()] as Node2D).global_position if not players.is_empty() else global_position
		var at := focus + Vector2.from_angle(randf() * TAU) * (0.0 if i < players.size() else randf_range(34.0, 130.0))
		var windup := 1.15 + i * 0.11
		var params := _params(TelegraphParams.Shape.CIRCLE, windup, 17.0, { "radius": 30.0, "position": at, "fx": &"spore",
				"element": &"spore", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": Color("#ff6fae"), "small": true })
		_tag = relay.fire(params)
		relay.bolt(body_center() - Vector2(0, 40), at, params.windup, Color("#ff9ccb"), 120.0, &"spore")


## Solo, basta una bestia; en grupo, dos.
func _helpers() -> int:
	return 1 if get_tree().get_node_count_in_group(&"players") <= 1 else 2


func _summon(amount: int) -> void:
	var spawner := EnemySpawner.of(self)
	if spawner == null or spawner.alive_count() > 1 + _helpers():
		return
	for i in amount:
		spawner.spawn_enemy(&"sapro_beast", global_position + Vector2.from_angle(PI * i + 0.4) * 78.0)


func _later(seconds: float, action: Callable) -> void:
	_queue.append({ "left": seconds * _tempo(), "action": action })


func _run_queue(delta: float) -> void:
	for i in range(_queue.size() - 1, -1, -1):
		_queue[i].left -= delta
		if _queue[i].left <= 0.0:
			var action: Callable = _queue[i].action
			_queue.remove_at(i)
			if state not in [State.STUN, State.DEAD]:
				action.call()


func _cancel_attack() -> void:
	super()
	_queue.clear()


func stagger_time() -> float:
	return 4.5


## El Coloso no se cae por un corte: solo pierde el ataque y parte de la guardia.
func _interrupted() -> void:
	_cancel_attack()
	poise = maxf(0.05, poise - 0.12)
	state = State.RECOVER
	_state_left = 0.9
	_broken.rpc("¡Interrumpido!")


# --- Lo que se ve -----------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _shout() -> void:
	Fx.pulse(self, PulseFx.Kind.TAUNT, global_position, 190.0, Color("#ff7a5c"), 1.1, self)
	Fx.debris(self, global_position, &"leaf", 40, Vector2.ZERO, 3.0, 60.0)
	Fx.debris(self, global_position, &"dust", 20, Vector2.ZERO, 3.0, 2.0)
	CameraShake.shake(self, 0.9, global_position, 620.0)
	Sfx.play(&"roar", 5.0, global_position, 0.7)


func _enraged() -> void:
	visual.flash(0.3, Color("#ff9a5c"))
	visual.squash(Vector2(0.8, 1.2))


@rpc("authority", "call_local", "reliable")
func _death(push: Vector2) -> void:
	super(push)
	CameraShake.shake(self, 1.0, global_position, 900.0)
	for i in 10:
		await get_tree().create_timer(0.12).timeout
		if not is_inside_tree():
			return
		var at := global_position + Vector2(randf_range(-40, 40), randf_range(-14, 14))
		Fx.debris(self, at, [&"moss", &"bark", &"ether"].pick_random(), 14, Vector2.ZERO, 1.8, randf_range(10, 90))
		Fx.light(self, at - Vector2(0, 40), Color("#8ff5e4"), 1.8, 0.3)
