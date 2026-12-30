class_name Boss
extends Enemy
## Base de los jefes: tres fases, ataques en cola, gritos, entrada cinematográfica y muerte. Cada jefe solo escribe
## _next_attack(), _on_phase() y, si quiere, su _entrance() (lo que se ve mientras la cámara lo presenta).

signal phase_changed(phase: int)

const FURY_SPEED: float = 0.68
## Duración de la presentación (ver BossCinema): mientras tanto, ni ataca ni recibe golpes.
const INTRO_TIME: float = 5.4
## Momento en que aparece del todo y grita.
const REVEAL_AT: float = 2.3
const PHASES: Array[float] = [0.70, 0.35]

var phase: int = 1:
	set(value):
		if value == phase:
			return
		phase = value
		phase_changed.emit(phase)
		if is_inside_tree() and visual != null:
			_enraged()

var _step: int = 0
var _pause: float = 0.6
var _queue: Array[Dictionary] = []


func _think(delta: float) -> void:
	walking = false
	velocity = velocity.move_toward(Vector2.ZERO, 200.0 * delta)
	_run_queue(delta)
	match state:
		State.APPEAR, State.STUN, State.RECOVER:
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
		State.BURROW:
			_tunnel(delta)
			return
	_pick_target()
	if target == null:
		return
	_check_phase()
	if state != State.CHASE:
		return
	_pause -= delta
	var gap := target.global_position - global_position
	facing = facing.lerp(gap.normalized(), 1.0 - exp(-4.0 * delta)).normalized()
	if _pause > 0.0:
		if gap.length() > 70.0 and data.speed > 0.0:
			_steer(gap.normalized() * data.speed * (1.5 if phase == 3 else 1.0), delta)
		return
	_pause = 1.1 * _tempo()
	_next_attack(gap.length())


func _tempo() -> float:
	return FURY_SPEED if phase == 3 else 1.0


func _check_phase() -> void:
	var ratio := health / max_health
	var wanted := 1 if ratio > PHASES[0] else 2 if ratio > PHASES[1] else 3
	if wanted <= phase:
		return
	phase = wanted
	_step = 0
	state = State.RECOVER
	_state_left = 1.5
	_act.rpc(&"roar", 1.2)
	_shout.rpc()
	_on_phase(wanted)


# --- Lo que escribe cada jefe -----------------------------------------------------------------------

func _next_attack(_distance: float) -> void:
	pass


func _on_phase(_new_phase: int) -> void:
	pass


## Solo con State.BURROW.
func _tunnel(_delta: float) -> void:
	pass


## Entrada, en todos los peers. Debe dejar `visual` a la vista antes de REVEAL_AT.
func _entrance() -> void:
	visual.hide()
	Fx.pulse(self, PulseFx.Kind.CONVERGE, global_position, 150.0, Color("#8df0a0"), 1.6, null, true)
	for i in 8:
		Fx.debris(self, global_position + Vector2.from_angle(TAU * i / 8.0) * 60.0, data.material, 8, Vector2.ZERO, 1.6, 4.0)
		CameraShake.shake(self, 0.22)
		Sfx.play(&"stone_2", -4.0, global_position, 0.5 + i * 0.04)
		if not await _beat(0.2):
			return
	visual.reappear()


# --- Presentación -----------------------------------------------------------------------------------

## Quien entra con el jefe ya en pie no ve la presentación.
func _arrive() -> void:
	add_to_group(&"boss")
	_introduce.call_deferred()


func _introduce() -> void:
	if state != State.APPEAR or not is_inside_tree():
		return
	facing = Vector2.DOWN
	get_tree().call_group(&"boss_cinema", &"present", self)
	_entrance()
	if not await _beat(REVEAL_AT):
		return
	visual.show()
	visual.play(&"roar", 1.4)
	_shout()


## Espera sin riesgo: false si el jefe ya no está.
func _beat(seconds: float) -> bool:
	await get_tree().create_timer(seconds).timeout
	return is_inside_tree() and state != State.DEAD


# --- Ataques ----------------------------------------------------------------------------------------

func _params(shape: TelegraphParams.Shape, windup: float, damage: float, options: Dictionary) -> TelegraphParams:
	var params := EnemyAttack.make(shape, windup * _tempo(), damage * damage_scale, {}).params
	params.position = global_position
	params.source_enemy = name
	for key: String in options:
		params.set(key, options[key])
	return params


func _fire(shape: TelegraphParams.Shape, windup: float, damage: float, options: Dictionary) -> void:
	_tag = AttackRelay.of(self).fire(_params(shape, windup, damage, options))
	_tags.append(_tag)


func _begin(clip: StringName, windup: float) -> void:
	state = State.WINDUP
	_state_left = windup * _tempo()
	_tags.clear()
	_act.rpc(clip, _state_left)


func _living() -> Array[Node]:
	return get_tree().get_nodes_in_group(&"players").filter(
			func(player: PlayerController) -> bool: return player.life_state == PlayerController.LifeState.ALIVE)


## Solo, basta un ayudante; en grupo, dos.
func _helpers() -> int:
	return 1 if get_tree().get_node_count_in_group(&"players") <= 1 else 2


func _summon(kind: StringName, amount: int) -> void:
	var spawner := EnemySpawner.of(self)
	if spawner == null or spawner.alive_count() > 1 + _helpers():
		return
	for i in amount:
		spawner.spawn_enemy(kind, global_position + Vector2.from_angle(PI * i + 0.4) * 78.0)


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


## Todas las zonas del ataque en curso, para cortarlas a la vez.
var _tags: Array[int] = []


func _cancel_attack() -> void:
	var relay := AttackRelay.of(self)
	if relay != null and state == State.WINDUP:
		for tag in _tags:
			relay.cancel(tag)
	_tags.clear()
	super()
	_queue.clear()


func stagger_time() -> float:
	return 4.5


## Un jefe no se cae por un corte: solo pierde el ataque y parte de la guardia.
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
	Fx.debris(self, global_position, data.material, 40, Vector2.ZERO, 3.0, 60.0)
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
		Fx.debris(self, at, [data.material, &"ether"].pick_random(), 14, Vector2.ZERO, 1.8, randf_range(10, 90))
		Fx.light(self, at - Vector2(0, 40), Color("#8ff5e4"), 1.8, 0.3)
