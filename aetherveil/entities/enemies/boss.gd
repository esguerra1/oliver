class_name Boss
extends Enemy
## Base de los jefes: tres fases, ataques en cola, postura, reacciones (BossMind), frenesí, entrada cinematográfica y
## muerte. Cada jefe solo escribe _next_attack(), _charged_attack(), _on_phase() y, si quiere, cómo alcanza a quien se
## aleja (reach) y su _entrance() (lo que se ve mientras la cámara lo presenta).

signal phase_changed(phase: int)

const GLOW := Color("#ffd23e")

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

# --- En todos los peers, para el HUD.
## Segundos que le quedan al Ataque Cargado; mientras, se le puede romper la postura.
var charge_left: float = 0.0
var charge_name: String = ""
## Cuenta atrás del Frenesí en sus últimos segundos; INF si aún no toca.
var frenzy_in: float = INF
var frenzied: bool = false

# --- Solo en el servidor.
var _mind := BossMind.new(self)
var _count: int = 0
var _fight: float = 0.0
var _unhurt: float = 0.0
var _blind_wait: float = 0.0
var _prey: PlayerController
var _prey_left: float = 0.0
## Salto o embestida en curso.
var _rush_left: float = 0.0
var _rush: Vector2


func _process(delta: float) -> void:
	super(delta)
	if charge_left > 0.0:
		charge_left = maxf(0.0, charge_left - delta)
		visual.modulate = Color(1.7, 1.45, 0.7).lerp(Color.WHITE, 0.5 + 0.5 * sin(charge_left * 20.0)) if charge_left > 0.0 else Color.WHITE
	frenzy_in -= delta


func _think(delta: float) -> void:
	walking = false
	velocity = velocity.move_toward(Vector2.ZERO, 200.0 * delta)
	_run_queue(delta)
	if _rush_left > 0.0 and state != State.STUN:
		_rush_left -= delta
		velocity = _rush
		walking = true
		if _rush_left <= 0.0:
			velocity = Vector2.ZERO
			_touch_down.rpc(global_position)
		return
	if state != State.APPEAR:
		_mind.watch(delta)
		_age(delta)
	match state:
		State.APPEAR, State.STUN, State.RECOVER:
			if _state_left <= 0.0:
				if state == State.STUN:
					poise = 1.0
				state = State.CHASE
			return
		State.WINDUP:
			if _state_left <= 0.0:
				charge_left = 0.0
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
	if _mind.react():
		return
	_count += 1
	if _count % BossRules.CHARGE_EVERY[phase - 1] == 0:
		_charged_attack()
	else:
		_next_attack(gap.length())


func _tempo() -> float:
	return (FURY_SPEED if phase == 3 else 1.0) * (BossRules.FRENZY_TEMPO if frenzied else 1.0)


## Segundos reales de un aviso: la furia lo acorta, pero nunca hasta que no se pueda ver venir.
func _warned(windup: float) -> float:
	return maxf(minf(windup, BossRules.WINDUP_LEAST), windup * _tempo())


## Si el duelo se alarga: aviso medio minuto antes y Frenesí de Éter.
func _age(delta: float) -> void:
	var before := _fight
	_fight += delta
	if before < BossRules.FRENZY_AT - BossRules.FRENZY_WARN and _fight >= BossRules.FRENZY_AT - BossRules.FRENZY_WARN:
		_frenzy.rpc(BossRules.FRENZY_WARN)
	if before < BossRules.FRENZY_AT and _fight >= BossRules.FRENZY_AT:
		_frenzy.rpc(0.0)
		damage_scale *= BossRules.FRENZY_DAMAGE
		var run := RunDirector.of(self)
		if run != null:
			run.echo = minf(100.0, run.echo + BossRules.FRENZY_ECHO)


func _check_phase() -> void:
	var ratio := health / max_health
	var wanted := 1 if ratio > PHASES[0] else 2 if ratio > PHASES[1] else 3
	if wanted <= phase:
		return
	phase = wanted
	_step = 0
	state = State.RECOVER
	_rush_left = 0.0
	var spawner := EnemySpawner.of(self)
	_state_left = BossRules.CHANGE_TIME[spawner.difficulty if spawner != null else 0]
	_act.rpc(&"roar", minf(1.2, _state_left))
	_shout.rpc()
	if wanted == 3:
		_speak.rpc("rage")
	_on_phase(wanted)


# --- Lo que escribe cada jefe -----------------------------------------------------------------------

func _next_attack(_distance: float) -> void:
	pass


## El Ataque Cargado: debe empezar con _charge().
func _charged_attack() -> void:
	pass


## Alguien lleva un rato lejos. Por defecto, un disparo rápido y otro bajo los pies.
func reach(player: PlayerController) -> void:
	facing = global_position.direction_to(player.global_position)
	_begin(&"windup", 0.8)
	_fire(TelegraphParams.Shape.LINE, 0.8, 18.0, { "length": global_position.distance_to(player.global_position) + 40.0, "width": 24.0, "rotation": facing.angle(), "knockback": 120.0 })


## Dos o más pegados: un golpe grande sobre el grupo, con tiempo para abrirse.
func scatter(at: Vector2) -> void:
	facing = global_position.direction_to(at)
	_begin(&"roar", 1.35)
	_note.rpc("¡Separaos!", Color("#ff9a3c"))
	_fire(TelegraphParams.Shape.CIRCLE, 1.35, 28.0, { "radius": 74.0, "position": at, "knockback": 300.0, "fx": &"quake", "color": Color("#ff9a3c") })


## Distancia a partir de la cual cuenta como quedarse lejos.
func far_limit() -> float:
	return BossRules.FAR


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
		Sfx.play(&"rumble", -4.0, global_position, 0.8 + i * 0.05)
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
	if await _beat(1.3):
		_speak("intro")


## Espera sin riesgo: false si el jefe ya no está.
func _beat(seconds: float) -> bool:
	await get_tree().create_timer(seconds).timeout
	return is_inside_tree() and state != State.DEAD


# --- Ataques ----------------------------------------------------------------------------------------

func _params(shape: TelegraphParams.Shape, windup: float, damage: float, options: Dictionary) -> TelegraphParams:
	var params := EnemyAttack.make(shape, _warned(windup), damage * damage_scale, {}).params
	params.position = global_position
	params.source_enemy = name
	for key: String in options:
		params.set(key, options[key])
	return params


func _fire(shape: TelegraphParams.Shape, windup: float, damage: float, options: Dictionary) -> void:
	_tags.append(AttackRelay.of(self).fire(_params(shape, windup, damage, options)))


func _begin(clip: StringName, windup: float) -> void:
	state = State.WINDUP
	_state_left = _warned(windup)
	_tags.clear()
	_act.rpc(clip, _state_left)


## Empieza un Ataque Cargado: brilla en dorado y durante ese tiempo se le puede romper la postura.
## Devuelve el aviso que hay que dar a sus zonas para que caigan justo al terminar.
func _charge(clip: StringName, title: String) -> float:
	var windup := maxf(BossRules.CHARGE_LEAST / _tempo(), BossRules.CHARGE_WINDUP)
	_begin(clip, windup)
	_glow.rpc(_state_left, title)
	return windup


## Se lanza hasta un punto en un instante, sin salir de su arena; por el aire si salta.
func _dash(to: Vector2, seconds: float, high: bool = false) -> void:
	_rush = (_inside(to) - global_position) / seconds
	_rush_left = seconds
	if high:
		_leap.rpc()


func _inside(at: Vector2) -> Vector2:
	return RunDirector.BOSS_AT + (at - RunDirector.BOSS_AT).limit_length(140.0)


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


func _cancel_attack() -> void:
	super()
	_queue.clear()
	_rush_left = 0.0


# --- Postura y control ------------------------------------------------------------------------------

func is_charging() -> bool:
	return charge_left > 0.0 and state == State.WINDUP


func _recover_poise(delta: float) -> void:
	_unhurt += delta
	_blind_wait -= delta
	_prey_left -= delta
	if _unhurt > BossRules.POSTURE_REST and not is_charging():
		poise = minf(1.0, poise + BossRules.POSTURE_REGEN * delta)


func _wear(hit: HitInfo, amount: float, _crit: bool) -> void:
	_unhurt = 0.0
	var control := BossRules.POSTURE_STUN.x + BossRules.POSTURE_STUN.y * minf(hit.stun, 1.0) if hit.stun >= 0.2 else 0.0
	_lose_posture(amount / (max_health * BossRules.POSTURE) + control)


func _lose_posture(part: float) -> void:
	if state in [State.STUN, State.DEAD, State.APPEAR]:
		return
	if not is_charging():
		poise = maxf(minf(poise, BossRules.POSTURE_FLOOR), poise - part * BossRules.POSTURE_CHIP)
		return
	poise = maxf(0.0, poise - part)
	if poise <= 0.0:
		_cancel_attack()
		_stagger(stagger_time(), "¡Postura rota!")
		_shatter.rpc()


func stagger_time() -> float:
	return BossRules.BROKEN_TIME


func _weakness(crit: bool) -> float:
	return 1.0 if state != State.STUN else BossRules.BROKEN_CRIT if crit else BossRules.BROKEN_HIT


## Un jefe no se cae por un corte: pierde el ataque, salvo el Cargado, que solo se para rompiendo la postura.
func _interrupted() -> void:
	if is_charging():
		_lose_posture(BossRules.POSTURE_CUT)
		return
	_cancel_attack()
	_lose_posture(BossRules.POSTURE_CUT)
	state = State.RECOVER
	_state_left = 0.9
	_broken.rpc("¡Interrumpido!")


## Cegarlo le hace perder el ataque y el rastro un momento; luego tarda en volver a afectarle.
func blind(seconds: float) -> void:
	if state in [State.DEAD, State.APPEAR, State.STUN] or buried():
		return
	if _blind_wait > 0.0:
		_status.rpc("Resiste", Color("#b9b4d6"))
		return
	_blind_wait = BossRules.BLIND_WAIT
	_blind_left = seconds
	_prey_left = 0.0
	_status.rpc("Cegado", Color("#e6f2ff"))
	if is_charging():
		_lose_posture(BossRules.POSTURE_BLIND)
		return
	_cancel_attack()
	state = State.RECOVER
	_state_left = minf(seconds, BossRules.BLIND_LONGEST)


## Provocado o cegado: no se fija en quien levanta a un compañero.
func is_held() -> bool:
	return _taunt_left > 0.0 or _blind_left > 0.0


## Va un momento a por este jugador.
func hunt(player: PlayerController) -> void:
	_prey = player
	_prey_left = BossRules.PREY_TIME
	target = player
	_note.rpc("¡Va a por %s!" % player.display_name, Color("#ff7a5c"))


func _pick_target() -> void:
	if _prey_left > 0.0 and not is_held() and is_instance_valid(_prey) and _prey.life_state == PlayerController.LifeState.ALIVE:
		target = _prey
		return
	super()


## Cada jefe tiene los suyos: <id>_roar, _charge, _cry y _death.
func _sound(part: String) -> StringName:
	return StringName("%s_%s" % [data.id, part])


@rpc("authority", "call_local", "reliable")
func _speak(part: String) -> void:
	for id: StringName in Biomes.ALL:
		if Biomes.ALL[id].boss == data.id:
			var line := StringName("boss_%s_%s" % [id, part])
			Sfx.voice(line)
			get_tree().call_group(&"boss_cinema", &"quote", VoiceLines.text(line))


# --- Lo que se ve -----------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _shout() -> void:
	Fx.pulse(self, PulseFx.Kind.TAUNT, global_position, 190.0, Color("#ff7a5c"), 1.1, self)
	Fx.debris(self, global_position, data.material, 40, Vector2.ZERO, 3.0, 60.0)
	Fx.debris(self, global_position, &"dust", 20, Vector2.ZERO, 3.0, 2.0)
	CameraShake.shake(self, 0.9, global_position, 620.0)
	Sfx.play(_sound("roar"), 0.0, global_position)


@rpc("authority", "call_local", "reliable")
func _note(text: String, color: Color) -> void:
	get_tree().call_group(&"service_listener", &"notice", text, color)


@rpc("authority", "call_local", "reliable")
func _glow(seconds: float, title: String) -> void:
	charge_left = seconds
	charge_name = title
	Fx.pulse(self, PulseFx.Kind.CONVERGE, body_center(), 130.0, GLOW, seconds, self, true)
	Fx.light(self, body_center(), GLOW, 2.4, seconds)
	Sfx.play(_sound("charge"), 0.0, global_position)
	get_tree().call_group(&"service_listener", &"guide", &"posture")


@rpc("authority", "call_local", "reliable")
func _shatter() -> void:
	charge_left = 0.0
	visual.modulate = Color.WHITE
	Fx.pulse(self, PulseFx.Kind.IMPACT_STAR, body_center(), 90.0, GLOW, 0.5, null, true)
	Fx.debris(self, body_center(), &"spark", 36, Vector2.ZERO, 2.4, 30.0)
	Fx.debris(self, body_center(), data.material, 24, Vector2.ZERO, 2.0, 30.0)
	CameraShake.shake(self, 0.8, global_position, 620.0)
	Sfx.play(&"guard_break", 3.0, global_position, 0.8)


## Aviso (seconds > 0) o comienzo del Frenesí de Éter.
@rpc("authority", "call_local", "reliable")
func _frenzy(seconds: float) -> void:
	frenzy_in = seconds
	if seconds > 0.0:
		return
	frenzied = true
	get_tree().call_group(&"service_listener", &"warn", "¡Frenesí de Éter!", Color("#ff5a8a"))
	Fx.pulse(self, PulseFx.Kind.SWIRL, global_position, 120.0, Color("#ff5a8a"), 1.4, self)
	Fx.pulse(self, PulseFx.Kind.RING, global_position, 200.0, Color("#ff5a8a"), 0.9, null, true)
	Sfx.play(_sound("roar"), 0.0, global_position, 1.15)


@rpc("authority", "call_local", "reliable")
func _leap() -> void:
	visual.launch(210.0)
	visual.squash(Vector2(0.75, 1.3))
	Fx.debris(self, global_position, &"dust", 14, Vector2.ZERO, 1.6, 3.0)


## Llega al sitio tras una embestida o un salto.
@rpc("authority", "call_local", "reliable")
func _touch_down(at: Vector2) -> void:
	visual.squash(Vector2(1.3, 0.75))
	Fx.debris(self, at, &"dust", 18, Vector2.ZERO, 1.8, 3.0)
	CameraShake.shake(self, 0.35, at, 420.0)


func _enraged() -> void:
	visual.flash(0.3, Color("#ff9a5c"))
	visual.squash(Vector2(0.8, 1.2))


@rpc("authority", "call_local", "reliable")
func _death(push: Vector2) -> void:
	super(push)
	CameraShake.shake(self, 1.0, global_position, 900.0)
	Sfx.play(_sound("death"))
	_speak("fall")
	for i in 10:
		await get_tree().create_timer(0.12).timeout
		if not is_inside_tree():
			return
		var at := global_position + Vector2(randf_range(-40, 40), randf_range(-14, 14))
		Fx.debris(self, at, [data.material, &"ether"].pick_random(), 14, Vector2.ZERO, 1.8, randf_range(10, 90))
		Fx.light(self, at - Vector2(0, 40), Color("#8ff5e4"), 1.8, 0.3)
