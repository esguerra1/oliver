class_name Boss
extends Enemy
## Base de los jefes: dos fases (o tres: BossWits «marks»), repertorio de ataques con enfriamiento (BossMove), postura, reacciones (BossMind),
## guardia y respuesta (BossWits), frenesí, entrada cinematográfica (BossIntro) y muerte. Cada jefe solo escribe _moveset(), _charged_attack(), _on_phase()
## y, si quiere, cómo alcanza a quien se aleja (reach), a quién llama (_minion) y su _entrance().
## Nunca encadena dos golpes imposibles: no empieza un ataque hasta que el anterior ha caído entero y ha dejado un hueco.

signal phase_changed(phase: int)

const GLOW := Color("#ffd23e")

## Duración de la presentación (ver BossCinema): mientras tanto, ni ataca ni recibe golpes.
const INTRO_TIME: float = 3.8
## Momento en que aparece del todo y grita.
const REVEAL_AT: float = 1.9
## Cuánto se adelanta la cámara hacia él, y lo más que se aparta del jugador.
const LOOK: float = 0.55
const LOOK_MOST := Vector2(54, 98)
## Desde el centro de la pantalla hasta debajo de la barra del jefe: su cabeza no debe pasar de ahí.
const HEADROOM: float = 92.0

var phase: int = 1:
	set(value):
		if value == phase:
			return
		phase = value
		phase_changed.emit(phase)

var _pause: float = 0.6
var _queue: Array[Dictionary] = []

# --- En todos los peers, para el HUD.
## Segundos que le quedan al Ataque Cargado; mientras, se le puede romper la postura.
var charge_left: float = 0.0
var charge_name: String = ""
## Cuenta atrás del Frenesí en sus últimos segundos; INF si aún no toca.
var frenzy_in: float = INF
var frenzied: bool = false
## Segundos que le quedan de guardia; mientras, de frente desvía.
var guard_left: float = 0.0
## Ya ha rugido: desde ahí suena su música.
var announced: bool = false

# --- Solo en el servidor.
var _mind := BossMind.new(self)
var _wits: Dictionary = {}
## Ataques que le quedan en la cadena y los que lleva.
var _links: int = 0
var _linked: int = 0
## Lo que alarga el aviso del ataque que está empezando.
var _drag: float = 1.0
## Golpes que ha parado en esta guardia, y si está respondiendo a uno.
var _stopped: int = 0
var _riposting: bool = false
## Da vueltas a este lado mientras espera.
var _circle: float = 1.0
var _moves: Array[BossMove] = []
var _last: BossMove
var _count: int = 0
## Segundos hasta que caiga lo último que ha lanzado.
var _threat: float = 0.0
var _recover: float = BossRules.RECOVER
var _help_left: float = BossRules.HELP_FIRST
var _fight: float = 0.0
var _unhurt: float = 0.0
var _blind_wait: float = 0.0
var _prey: PlayerController
var _prey_left: float = 0.0
## Salto o embestida en curso.
var _rush_left: float = 0.0
var _rush: Vector2
## Hasta la próxima provocación, y el silencio que guarda tras hablar.
var _taunt_wait: float = 9.0
var _mute_left: float = 0.0
## Golpes acertados, para reírse cada pocos.
var _landed: int = 0
var _said: int = randi() % 6

# --- Aspecto.
var _hurried: bool = false
var _smoke: float = 0.0

@onready var _body: BossVisual = $Visual


func _process(delta: float) -> void:
	super(delta)
	_frame_duel()
	if charge_left > 0.0:
		charge_left = maxf(0.0, charge_left - delta)
		visual.modulate = Color(1.7, 1.45, 0.7).lerp(Color.WHITE, 0.5 + 0.5 * sin(charge_left * 20.0)) if charge_left > 0.0 else Color.WHITE
	frenzy_in -= delta
	if guard_left > 0.0:
		guard_left = maxf(0.0, guard_left - delta)
		if guard_left <= 0.0:
			_lower()
	if phase > 1 and state != State.DEAD and visual.visible and not buried():
		_smoke -= delta
		if _smoke <= 0.0:
			_smoke = 0.18
			Fx.debris(self, global_position + Vector2(randf_range(-0.8, 0.8) * data.radius, 0), &"ember", 1, Vector2.ZERO, 0.5, data.bar_height * randf_range(0.2, 0.8))


## La cámara encuadra el duelo: se adelanta hacia el jefe para que se vean los dos.
func _frame_duel() -> void:
	var player := PlayerController.local(self)
	if player == null or player.camera == null:
		return
	var gap := body_center() - player.global_position
	if state == State.DEAD or gap.length() > 420.0:
		player.camera.lookout = Vector2.ZERO
		return
	var head := global_position.y - data.bar_height - player.global_position.y
	player.camera.lookout = Vector2(gap.x * LOOK, minf(gap.y * LOOK, head + HEADROOM)).clamp(-LOOK_MOST, LOOK_MOST)


## Partes de su vida en que cambia de fase, para la barra y para él.
func marks() -> Array:
	return BossWits.of(data.id).get("marks", [BossRules.RAGE_AT])


## Lo que dura su entrada y cuándo ruge.
func intro_time() -> float:
	return BossWits.of(data.id).get("intro", INTRO_TIME)


func reveal_at() -> float:
	return BossWits.of(data.id).get("reveal", REVEAL_AT)


func change_time() -> float:
	var spawner := EnemySpawner.of(self)
	return BossWits.of(data.id).get("change", BossRules.CHANGE_TIME[spawner.difficulty if spawner != null else 0])


## Del golpe final al último fogonazo, cuando cae el botín.
func fall_time() -> float:
	return BossWits.of(data.id).get("fall", BossRules.LAST_FLASH)


func _leave_duel() -> void:
	var player := PlayerController.local(self)
	if player != null and player.camera != null:
		player.camera.lookout = Vector2.ZERO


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
	_threat -= delta
	for move in _moves:
		move.left -= delta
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
				_riposting = false
				_release()
				# A media cadena no descansa; al acabarla, más cuanto más larga fue.
				_state_left = BossRules.LINK if _links > 0 else _recover * _tempo() + BossRules.WINDED * _linked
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
	var gap := target.global_position - global_position
	facing = facing.lerp(gap.normalized(), 1.0 - exp(-4.0 * delta)).normalized()
	if guard_left > 0.0:
		return
	if _threat <= 0.0 and _queue.is_empty():
		_pause -= delta
		if _links == 0 and _mind.cornered():
			_defend()
			return
		if _links == 0 and _mind.punish():
			_pause = BossRules.BREATH * _tempo()
			return
	if _pause > 0.0:
		if data.speed > 0.0:
			_stalk(gap, delta)
		return
	_recover = BossRules.RECOVER
	if _links > 0:
		_links -= 1
		_linked += 1
		_pause = 0.0 if _links > 0 else BossRules.BREATH * _tempo()
		_next_attack(gap.length())
		return
	_pause = BossRules.BREATH * _tempo()
	_linked = 0
	if _mind.react():
		return
	_reinforce()
	_count += 1
	if _count % BossRules.CHARGE_EVERY[mini(phase, BossRules.CHARGE_EVERY.size()) - 1] == 0:
		_charged_attack()
		return
	for i in int(_wits.chain[mini(phase, _wits.chain.size()) - 1]):
		if randf() < _sharp(_wits.linked):
			_links += 1
	if _links > 0:
		_pause = 0.0
	_next_attack(gap.length())


## Lejos se acerca; de cerca los listos no se quedan quietos: te rodean.
func _stalk(gap: Vector2, delta: float) -> void:
	var speed := data.speed * (BossRules.RAGE_SPEED if phase > 1 else 1.0)
	if gap.length() > 70.0:
		_steer(gap.normalized() * speed, delta)
	elif _wits.circles:
		if randf() < delta * 0.5:
			_circle = -_circle
		_steer(gap.normalized().orthogonal() * _circle * speed * 0.8, delta)


## Probabilidad de una de sus mañas, según la dificultad de la incursión.
func _sharp(chance: float) -> float:
	var spawner := EnemySpawner.of(self)
	return minf(chance * (1.0 + BossRules.SHARPER * (spawner.difficulty if spawner != null else 0)), 0.95)


func _next_attack(distance: float) -> void:
	if _moves.is_empty():
		_moves = _moveset()
	var move := BossMove.pick(_moves, distance, phase, _last, _mind.habit * float(_wits.reads))
	if move == null:
		_links = 0
		return
	_last = move
	move.left = move.cooldown * _tempo()
	# Golpe retrasado: el mismo gesto que ya conoces, pero lo aguanta. El aviso del suelo se llena igual de despacio.
	_drag = BossRules.DRAG if move.used >= BossRules.DRAG_AFTER and randf() < _sharp(_wits.holds) else 1.0
	move.used += 1
	move.action.call()
	_drag = 1.0


## Segunda fase larga: pide ayuda de vez en cuando.
func _reinforce() -> void:
	if phase < 2 or _minion() == &"" or _fight < _help_left:
		return
	_help_left = _fight + BossRules.HELP_EVERY
	_summon(_minion(), BossRules.HELP[0 if get_tree().get_node_count_in_group(&"players") <= 1 else 1])


func _tempo() -> float:
	return float(_wits.get("tempo", 1.0)) * (BossRules.RAGE_TEMPO if phase > 1 else 1.0) * (BossRules.FRENZY_TEMPO if frenzied else 1.0)


## Segundos reales de un aviso: la furia lo acorta, pero nunca hasta que no se pueda ver venir.
func _warned(windup: float) -> float:
	return maxf(minf(windup, BossRules.WINDUP_LEAST), windup * _tempo()) * _drag


## Si el duelo se alarga: aviso medio minuto antes y Frenesí de Éter.
func _age(delta: float) -> void:
	var before := _fight
	_fight += delta
	_mute_left -= delta
	_taunt_wait -= delta
	if _taunt_wait <= 0.0:
		_taunt_wait = randf_range(BossRules.TAUNT_EVERY.x, BossRules.TAUNT_EVERY.y)
		_provoke("low" if target != null and target.health < target.max_health() * 0.3 else "flee" if _mind.runs_away() else "fury" if phase > marks().size() else "taunt")
	if before < BossRules.FRENZY_AT - BossRules.FRENZY_WARN and _fight >= BossRules.FRENZY_AT - BossRules.FRENZY_WARN:
		_frenzy.rpc(BossRules.FRENZY_WARN)
	if before < BossRules.FRENZY_AT and _fight >= BossRules.FRENZY_AT:
		_frenzy.rpc(0.0)
		damage_scale *= BossRules.FRENZY_DAMAGE
		var run := RunDirector.of(self)
		if run != null:
			run.echo = minf(100.0, run.echo + BossRules.FRENZY_ECHO)


func _check_phase() -> void:
	var steps := marks()
	if phase > steps.size() or health / max_health > float(steps[phase - 1]):
		return
	phase += 1
	_help_left = _fight + BossRules.HELP_FIRST
	_rush_left = 0.0
	_links = 0
	if guard_left > 0.0:
		_lower_guard.rpc()
	state = State.RECOVER
	_cancel_attack()
	_state_left = change_time()
	_rage.rpc(_state_left)
	_on_phase()


# --- Guardia y respuesta ----------------------------------------------------------------------------

## Lo están machacando: se defiende a su manera. Por defecto, sube la guardia.
func _defend() -> void:
	_stopped = 0
	_guard.rpc(BossRules.GUARD_TIME)


func guards(hit: HitInfo) -> bool:
	return guard_left > 0.0 and guard_left < BossRules.GUARD_TIME - BossRules.GUARD_RAISE and hit.source_peer != 0 and not hit.reaction \
			and facing.dot(-hit.push_direction(global_position)) > BossRules.GUARD_FRONT


## Golpe contra la guardia: uno fuerte la rompe; uno de cerca se desvía y trae respuesta; los de lejos, a la cuarta.
func _fend(hit: HitInfo) -> void:
	var who := PlayerController.find(self, hit.source_peer)
	if hit.interrupts or hit.stun >= BossRules.GUARD_BREAKER:
		_lower_guard.rpc()
		_lose_posture(BossRules.POSTURE_CUT)
		state = State.RECOVER
		_state_left = BossRules.GUARD_BROKEN
		_broken.rpc("¡Guardia rota!")
		_shatter.rpc()
		return
	_stopped += 1
	_deflect.rpc(hit.push_direction(global_position))
	_take(hit.damage * BossRules.GUARD_LEAK, false, &"", hit.source_peer)
	if state == State.DEAD or who == null:
		return
	var near := who.global_position.distance_to(global_position) < BossRules.GUARD_REACH + data.radius
	if near and _wits.parries:
		_lower_guard.rpc()
		_riposte(who)
	elif not near and _stopped >= BossRules.GUARD_SHOTS:
		_lower_guard.rpc()
		reach(who)


## La respuesta: rápida, hacia quien pegó. Cada jefe tiene la suya en BossWits.
func _riposte(who: PlayerController) -> void:
	var blow: Dictionary = _wits.riposte
	facing = global_position.direction_to(who.global_position)
	_links = 0
	_linked = 0
	_recover = BossRules.RECOVER
	_begin(blow.clip, BossRules.RIPOSTE_WINDUP)
	_riposting = true
	var options: Dictionary = blow.options.duplicate()
	if blow.shape != TelegraphParams.Shape.CIRCLE:
		options.rotation = facing.angle()
	_fire(blow.shape, BossRules.RIPOSTE_WINDUP, blow.damage, options)


## Servidor: `enemy` ha herido a alguien. Lo avisa el propio jugador.
func has_hit(_player: PlayerController, enemy: String) -> void:
	if enemy == String(name):
		_landed += 1
		if _landed % BossRules.MOCK_HITS == 0:
			_provoke("hit")


## Qué hay que hacer ahora, si no basta con pegarle. Vacío, lo de siempre.
func goal() -> String:
	return ""


## Cuánta luz se come, de 0 a 1 (RunRoute).
func gloom() -> float:
	return 0.0


## Alguien esquivó en el momento justo. Si era su respuesta, queda vendido.
func was_dodged(_player: PlayerController, first: bool = true) -> void:
	if not multiplayer.is_server() or state in [State.DEAD, State.STUN, State.APPEAR]:
		return
	if first:
		_lose_posture(BossRules.POSTURE_DODGED)
	if _riposting:
		_riposting = false
		_recover = BossRules.RIPOSTE_OPEN
		_status.rpc("¡Descubierto!", GLOW)


## Alguien bebe a la vista.
func saw_drink(player: PlayerController) -> void:
	if state in [State.DEAD, State.APPEAR, State.STUN] or _wits.is_empty():
		return
	_provoke("drink")
	if player.global_position.distance_to(global_position) < BossRules.PUNISH_RANGE and randf() < _sharp(_wits.punish):
		_mind.tempt(player)


@rpc("authority", "call_local", "reliable")
func _guard(seconds: float) -> void:
	guard_left = seconds
	_body.guarding = true
	visual.squash(Vector2(1.12, 0.9))
	GuardFx.raise(self, seconds)
	Sfx.play(&"shield", 0.0, global_position, 0.75)
	get_tree().call_group(&"service_listener", &"guide", &"guard")


@rpc("authority", "call_local", "reliable")
func _lower_guard() -> void:
	guard_left = 0.0
	_lower()


func _lower() -> void:
	_body.guarding = false


@rpc("authority", "call_local", "reliable")
func _deflect(way: Vector2) -> void:
	var at := body_center() - way * data.radius * 1.1
	visual.squash(Vector2(0.92, 1.1))
	Fx.pulse(self, PulseFx.Kind.IMPACT_STAR, at, 34.0, Color("#fff3c4"), 0.2)
	Fx.debris(self, at, &"spark", 12, -way, 1.8, 14.0)
	Fx.light(self, at, Color("#ffe9a8"), 1.5, 0.15)
	CameraShake.shake(self, 0.3, global_position, 320.0)
	Sfx.play([&"anvil_1", &"anvil_2"].pick_random(), -1.0, global_position, randf_range(1.25, 1.45))


# --- Lo que escribe cada jefe -----------------------------------------------------------------------

func _moveset() -> Array[BossMove]:
	return []


## El Ataque Cargado: debe empezar con _charge().
func _charged_attack() -> void:
	pass


## Alguien lleva un rato lejos. Por defecto, un disparo rápido y otro bajo los pies.
func reach(player: PlayerController) -> void:
	facing = global_position.direction_to(player.global_position)
	_begin(&"c", 0.8)
	_fire(TelegraphParams.Shape.LINE, 0.8, 18.0, { "length": global_position.distance_to(player.global_position) + 40.0, "width": 24.0, "rotation": facing.angle(), "knockback": 120.0 })


## Dos o más pegados: un golpe grande sobre el grupo, con tiempo para abrirse.
func scatter(at: Vector2) -> void:
	facing = global_position.direction_to(at)
	_begin(&"b", 1.35)
	_note.rpc("¡Separaos!", Color("#ff9a3c"))
	_fire(TelegraphParams.Shape.CIRCLE, 1.35, 28.0, { "radius": 74.0, "position": at, "knockback": 300.0, "fx": &"quake", "color": Color("#ff9a3c") })


## Distancia a partir de la cual cuenta como quedarse lejos.
func far_limit() -> float:
	return BossRules.FAR


## Lo que pasa a su alrededor mientras cambia de fase y mientras cae, en todos los peers. Por defecto, nada más.
func _turn_scene(_seconds: float) -> void:
	pass


func _fall_scene(_seconds: float) -> void:
	pass


## Al entrar en la segunda fase.
func _on_phase() -> void:
	pass


## A quién llama si el duelo se alarga.
func _minion() -> StringName:
	return &""


## Solo con State.BURROW.
func _tunnel(_delta: float) -> void:
	pass


## Entrada, en todos los peers: despierta de lo que parecía parte del suelo. Las partículas las pone BossIntroFx.
func _entrance() -> void:
	_wake_up(0.0)


## Tras `wait` segundos escondido, despierta justo a tiempo para rugir en REVEAL_AT.
func _wake_up(wait: float) -> void:
	if wait > 0.0:
		visual.hide()
		if not await _beat(wait):
			return
		visual.squash(Vector2(1.3, 0.7))
		Fx.debris(self, global_position, data.material, 20, Vector2.ZERO, 1.4, 4.0)
	visual.show()
	var total := reveal_at() - wait
	visual.play(&"wake", total)
	# Aquí se le encienden el núcleo y los ojos.
	if not await _beat(total * 0.4):
		return
	Fx.light(self, body_center(), BossIntro.of(data.id).glow, 2.6, 0.7)
	visual.flash(0.05, BossIntro.of(data.id).glow)
	Sfx.play(_sound("charge"), -4.0, global_position, 1.2)
	for i in 3:
		visual.shake(0.12)
		Fx.debris(self, global_position, data.material, 7, Vector2.ZERO, 1.1, data.bar_height * 0.6)
		if not await _beat(total * 0.14):
			return


# --- Presentación -----------------------------------------------------------------------------------

## Quien entra con el jefe ya en pie no ve la presentación.
func _arrive() -> void:
	add_to_group(&"boss")
	_wits = BossWits.of(data.id)
	_body.stepped.connect(_stomp)
	tree_exiting.connect(_leave_duel)
	if phase > 1:
		_body.burn()
		_body.change(phase)
		LairShift.begin(RunDirector.of(self), global_position)
	_introduce.call_deferred()


func _introduce() -> void:
	if state != State.APPEAR or not is_inside_tree():
		announced = true
		return
	facing = Vector2.DOWN
	get_tree().call_group(&"boss_cinema", &"play_boss_intro", BossIntro.of(data.id), self)
	_entrance()
	var waited := await _beat(reveal_at())
	announced = true
	if not waited:
		return
	visual.show()
	visual.play(&"roar", 1.2)
	_shout()
	if await _beat(0.7):
		_speak("intro")


## Se ha saltado la presentación jugando a solas: el jefe tampoco espera.
func hurry() -> void:
	if not multiplayer.get_peers().is_empty() or state != State.APPEAR:
		return
	_hurried = true
	announced = true
	_state_left = minf(_state_left, 0.5)
	visual.show()
	visual.play(&"idle")


## Espera sin riesgo: false si el jefe ya no está o se saltó su entrada.
func _beat(seconds: float) -> bool:
	await get_tree().create_timer(seconds).timeout
	return is_inside_tree() and state != State.DEAD and not (_hurried and state == State.APPEAR)


## Cada pisada pesa.
func _stomp() -> void:
	if data.burrows or buried():
		return
	visual.squash(Vector2(1.05, 0.95))
	Fx.debris(self, global_position + Vector2(randf_range(-10, 10), 2), &"dust", 5, Vector2.ZERO, 1.1, 1.0)
	CameraShake.shake(self, 0.36, global_position, 330.0)


# --- Ataques ----------------------------------------------------------------------------------------

func _params(shape: TelegraphParams.Shape, windup: float, damage: float, options: Dictionary) -> TelegraphParams:
	var params := EnemyAttack.make(shape, _warned(windup), damage * damage_scale * float(_wits.hits), {}).params
	params.position = global_position
	params.source_enemy = name
	for key: String in options:
		params.set(key, options[key])
	return params


func _fire(shape: TelegraphParams.Shape, windup: float, damage: float, options: Dictionary) -> void:
	var params := _params(shape, windup, damage, options)
	_threat = maxf(_threat, params.windup)
	_tags.append(AttackRelay.of(self).fire(params))


## Orbes lentos que flotan por la arena. `ways`: ángulos.
func _drift(ways: Array, speed: float, damage: float, options: Dictionary) -> void:
	var blow := _params(TelegraphParams.Shape.CIRCLE, 0.0, damage, { "damage_type": HitInfo.DamageType.ELEMENTAL, "knockback": 90.0, "small": true })
	var orbs: Array[Dictionary] = []
	for way: float in ways:
		var orb := options.duplicate()
		orb.at = global_position + Vector2.from_angle(way) * data.radius
		orb.velocity = Vector2.from_angle(way) * speed
		orbs.append(orb)
	_release_orbs.rpc(orbs, blow.to_dict())


## Hacia su presa.
func _aim_at_target() -> void:
	if target != null:
		facing = global_position.direction_to(target.global_position)


## Ángulos de un abanico centrado en `aim`, o de una vuelta entera.
static func fan(aim: float, amount: int, degrees: float) -> Array:
	return range(amount).map(func(i: int) -> float:
		return aim + (TAU * i / amount if degrees >= 360.0 else deg_to_rad(degrees) * (i / maxf(amount - 1.0, 1.0) - 0.5)))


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
	_launch.rpc(high)


func _inside(at: Vector2) -> Vector2:
	return RunDirector.of(self).in_lair(at, 62.0)


func _living() -> Array[Node]:
	return get_tree().get_nodes_in_group(&"players").filter(
			func(player: PlayerController) -> bool: return player.life_state == PlayerController.LifeState.ALIVE)


func _summon(kind: StringName, amount: int) -> void:
	var spawner := EnemySpawner.of(self)
	if spawner == null or spawner.alive_count() > 2:
		return
	for i in amount:
		spawner.spawn_enemy(kind, _help_spot(i, amount))


func _help_spot(i: int, amount: int) -> Vector2:
	return global_position + Vector2.from_angle(TAU * i / amount + 0.4) * 78.0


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
	_threat = 0.0
	_links = 0
	_riposting = false
	if guard_left > 0.0:
		_lower_guard.rpc()
	if state == State.WINDUP:
		_cut.rpc()


# --- Postura y control ------------------------------------------------------------------------------

func is_charging() -> bool:
	return charge_left > 0.0 and state == State.WINDUP


func _recover_poise(delta: float) -> void:
	_unhurt += delta
	_blind_wait -= delta
	_prey_left -= delta
	if _unhurt > BossRules.POSTURE_REST and not is_charging():
		poise = minf(1.0, poise + BossRules.POSTURE_REGEN * delta)


## Los golpes no paran su reloj: sus avisos ya están en el suelo y tienen que caer a tiempo.
func receive_hit(hit: HitInfo) -> void:
	if guards(hit):
		_fend(hit)
		return
	super(hit)
	_mind.felt(hit)
	_hitstop = 0.0


## Destello, un par de píxeles de retroceso y sigue con lo suyo.
func preview_hit(hit: HitInfo) -> void:
	if state == State.DEAD or not visual.visible or buried() or guards(hit):
		return
	var away := hit.push_direction(global_position)
	var heavy := absf(hit.knockback) >= 180.0 or hit.stun >= 0.3
	# Es enorme y recibe muchos golpes: en blanco entero taparía el dibujo.
	visual.flash(0.06 if heavy else 0.035, Color("#fffdf0"), 0.6 if heavy else 0.35)
	_body.recoil(away * (1.3 if heavy else 0.7))
	if heavy:
		visual.shake(0.07)
		visual.freeze(0.05)
	Fx.hit(self, body_center() - away * data.radius * 0.5, away, hit.element, data.material, 1.25 if heavy else 1.0)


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
		_reward_break()
		_mute_left = 0.0
		_provoke("broken")


## Servidor: derribarlo es cosa de todos, y a todos les adelanta la Ultimate.
func _reward_break() -> void:
	for player: PlayerController in get_tree().get_nodes_in_group(&"players"):
		player.rush_ultimate(BossRules.BROKEN_RUSH)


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
	_mute_left = maxf(_mute_left, BossRules.TAUNT_GAP)
	var run := RunDirector.of(self)
	if part == "intro" and run != null and run.tries > 0:
		_jeer("retry", 0)
		return
	for id: StringName in Biomes.ALL:
		if Biomes.ALL[id].boss == data.id:
			# Si ya se conocen, no saluda igual.
			var line := StringName("boss_%s_%s" % [id, "again" if part == "intro" and SaveManager.profile.cleared.has(id) else part])
			Sfx.voice(line)
			get_tree().call_group(&"boss_cinema", &"quote", line)


## Provoca: entre golpes, a quien se cura y a quien ya casi cae. Nunca pisa lo que esté diciendo.
func _provoke(part: String) -> void:
	if _mute_left > 0.0 or state in [State.DEAD, State.APPEAR]:
		return
	_mute_left = BossRules.TAUNT_GAP
	_said += 1                                            # en orden: nunca dos veces seguidas la misma
	_jeer.rpc(part, _said)


@rpc("authority", "call_local", "reliable")
func _jeer(part: String, which: int) -> void:
	for id: StringName in Biomes.ALL:
		if Biomes.ALL[id].boss == data.id:
			get_tree().call_group(&"boss_cinema", &"say", BossTaunts.text(id, part, which), true)
			Sfx.play(_sound("cry"), -4.0, global_position, 0.8)


# --- Lo que se ve -----------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _shout() -> void:
	Fx.pulse(self, PulseFx.Kind.RING, global_position, 190.0, Color("#fff0d8"), 0.7, null, true)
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
	SaveManager.profile.track(&"broken")
	charge_left = 0.0
	visual.modulate = Color.WHITE
	DriftOrb.clear(self)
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


func _on_state_changed() -> void:
	super()
	if state in [State.CHASE, State.STUN] and is_node_ready():
		_body.settle()


## Le han cortado el ataque.
@rpc("authority", "call_local", "reliable")
func _cut() -> void:
	_body.settle()


@rpc("authority", "call_local", "reliable")
func _release_orbs(orbs: Array, blow: Dictionary) -> void:
	for orb: Dictionary in orbs:
		DriftOrb.spawn(self, orb, blow)
	Fx.light(self, body_center(), orbs[0].color, 1.6, 0.3)
	Sfx.play(DriftOrb.LOOKS[orbs[0].look][2], -2.0, global_position, 1.1)


## Sale lanzado: por el aire, o a ras de suelo.
@rpc("authority", "call_local", "reliable")
func _launch(high: bool) -> void:
	_body.hang()
	if high:
		visual.launch(210.0)
		visual.squash(Vector2(0.75, 1.3))
	Fx.debris(self, global_position, &"dust", 14, Vector2.ZERO, 1.6, 3.0)


## Llega al sitio tras una embestida o un salto.
@rpc("authority", "call_local", "reliable")
func _touch_down(at: Vector2) -> void:
	visual.squash(Vector2(1.3, 0.75))
	Fx.debris(self, at, &"dust", 18, Vector2.ZERO, 1.8, 3.0)
	CameraShake.shake(self, 0.35, at, 420.0)


## Cambio de fase: se encoge, revienta y se le encienden el núcleo y los ojos.
@rpc("authority", "call_local", "reliable")
func _rage(seconds: float) -> void:
	visual.play(&"phase", seconds)
	Fx.pulse(self, PulseFx.Kind.CONVERGE, body_center(), 120.0, Color("#ff7a5c"), seconds * 0.45, self)
	Sfx.play(_sound("charge"), 0.0, global_position, 1.1)
	_turn_scene(seconds)
	await get_tree().create_timer(seconds * (0.5 if seconds < 2.0 else 0.72)).timeout
	if not is_inside_tree() or state == State.DEAD:
		return
	_body.burn()
	_body.change(phase)
	ImpactFrame.strike(self, body_center())
	LairShift.begin(RunDirector.of(self), global_position)
	visual.flash(0.09)
	visual.squash(Vector2(0.8, 1.25))
	_shout()
	_speak("rage" if phase < 3 else "last")
	Fx.light(self, body_center(), Color("#ff8a5c"), 3.0, 0.6)
	Fx.pulse(self, PulseFx.Kind.IMPACT_STAR, body_center(), 80.0, Color("#ffd0a0"), 0.4)
	Fx.debris(self, body_center(), &"ember", 46, Vector2.ZERO, 2.6, 30.0)


func linger() -> float:
	return fall_time() + BossRules.DEATH_TIME - BossRules.LAST_FLASH


## Se desmorona despacio, un último fogonazo y entonces cae el botín.
@rpc("authority", "call_local", "reliable")
func _death(push: Vector2) -> void:
	charge_left = 0.0
	visual.modulate = Color.WHITE
	DriftOrb.clear(self)
	visual.play(&"death")
	visual.flash(0.12)
	visual.freeze(0.16)
	ImpactFrame.strike(self, body_center())
	Fx.light(self, body_center(), Color.WHITE, 2.0, 0.35)
	CameraShake.shake(self, 1.0, global_position, 900.0)
	Sfx.play(_sound("death"))
	_speak("fall")
	RunRewards.tally(self)
	_fall_scene(fall_time())
	var steps := roundi(14.0 * fall_time() / BossRules.LAST_FLASH)
	for i in steps:
		await get_tree().create_timer(fall_time() / steps).timeout
		if not is_inside_tree():
			return
		var part := float(i) / steps
		var at := global_position + Vector2(randf_range(-1.2, 1.2) * data.radius, randf_range(-12, 12))
		visual.shake(0.08)
		Fx.debris(self, at, data.material, 9, Vector2.ZERO, 1.3, data.bar_height * randf_range(0.2, 0.9) * (1.0 - part * 0.6))
		Fx.debris(self, at, [&"ether", &"shadow"][i % 2], 6 + i, Vector2.ZERO, 1.0 + part, randf_range(10, 60))
		if i % 4 == 0:
			Fx.light(self, body_center(), Color("#8ff5e4"), 1.4 + part, 0.3)
			CameraShake.shake(self, 0.34, global_position, 620.0)
	visual.flash(0.14)
	Fx.light(self, body_center(), Color.WHITE, 3.4, 0.7)
	Fx.pulse(self, PulseFx.Kind.RING, global_position, 170.0, Color("#d9ccff"), 0.8, null, true)
	Fx.pulse(self, PulseFx.Kind.IMPACT_STAR, body_center(), 90.0, Color.WHITE, 0.35)
	CameraShake.shake(self, 0.8, global_position, 900.0)
	Sfx.play(&"die", 0.0, global_position, 0.55)
	var field := DebrisField.of(self)
	if field != null:
		visual.shatter(field, push.normalized() * 0.4, 0.9, 5)
	RunRewards.spoils(self)
