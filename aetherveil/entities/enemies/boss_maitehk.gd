class_name BossMaitehk
extends Boss
## Maitehk, la que nunca supo decir que no. La gente la llama diosa del caos. Es el duelo más duro del juego.
##   a  Hilván: estocada rapidísima que deja un hilo; el hilo se tensa después y corta.
##   b  Corte al bies: dos filos que se cierran como una tijera. Dentro queda un hueco.
##   c  Sí a todo: ata a dos jugadores (o a uno y una aguja). Hay que juntarse, o separarse, antes de que tire.
##   d  Mil puntadas: se eleva, silencio, y tres ráfagas que te siguen. El ojo de cada una es ella: se esquiva hacia dentro.
##   e  Flor de hilo: cae en picado y la flor se abre después.
## Cada golpe que acierta la cura. Al cambiar de fase se cose a unos husos: hay que cortarlos todos a la vez.
## Con alas, además, lanza ecos de sí misma antes de venir ella.

const THREAD := Color("#ff3a48")
const SAFE := Color("#8ff5e4")
## Parte de su vida que recupera con cada golpe que acierta, y cada cuánto como mucho.
const LEECH: float = 0.006
const LEECH_EVERY: float = 0.25
## Husos: uno más que jugadores, entre dos y cuatro. Segundos entre el primero y el último (a solas, más), lo que se alarga con
## cada fallo y lo que se cura si fallan.
const SPINDLES := Vector2i(2, 4)
const WINDOW: float = 6.0
const WINDOW_ALONE: float = 10.0
const MERCY: float = 2.0
const MEND: float = 0.04
const UNSTITCHED: float = 5.0
## Sin husos cortados no dura para siempre: tras este tiempo se cansa de coser.
const WEAVE_MOST: float = 55.0

## En todos los peers: husos que quedan y segundos para cortar los demás (0, aún ninguno).
var weaving: bool = false
var _standing: int = 0
var _window: float = 0.0
var _show_dark: float = 0.0
var _storm: PetalStorm

# --- Solo en el servidor.
var _due: bool = false
var _husks: Array[Enemy] = []
var _holes: Array[Vector2] = []
var _misses: int = 0
var _weave_time: float = 0.0
var _echo_left: float = 2.0
var _leech_wait: float = 0.0


func _moveset() -> Array[BossMove]:
	return [
		BossMove.make(_lunge, { "near": 60.0, "cooldown": 3.2, "weight": 1.7 }),
		BossMove.make(_slashes, { "far": 130.0, "cooldown": 2.8, "weight": 1.8 }),
		BossMove.make(_scissors, { "cooldown": 6.5, "weight": 1.3 }),
		BossMove.make(_bind_two, { "cooldown": 12.0, "weight": 1.5 }),
		BossMove.make(_thousand, { "cooldown": 17.0, "weight": 1.5 }),
		BossMove.make(_flower, { "phase": 2, "near": 50.0, "cooldown": 9.0, "weight": 1.5 }),
		BossMove.make(_echoes, { "phase": 2, "cooldown": 11.0, "weight": 1.6 }),
		BossMove.make(_loom, { "phase": 3, "cooldown": 14.0, "weight": 1.8 }),
	]


func gloom() -> float:
	return maxf(_show_dark, [0.0, 0.22, 0.42][phase - 1] if _storm == null or _storm.power > 0.0 else 0.0)


func goal() -> String:
	if not weaving:
		return ""
	return "Corta los hilos a la vez: quedan %d" % _standing if _window <= 0.0 else "¡Todos a la vez! Quedan %d · %d s" % [_standing, ceili(_window)]


func _process(delta: float) -> void:
	super(delta)
	_window = maxf(0.0, _window - delta)


func _think(delta: float) -> void:
	_leech_wait -= delta
	if weaving:
		_run_queue(delta)
		_weave(delta)
		return
	if _due and state == State.CHASE:
		_start_weaving()
		return
	super(delta)


func _on_phase() -> void:
	_due = true


# --- Lo que la hace distinta ------------------------------------------------------------------------

## Cada herida que hace la cose a ella.
func has_hit(player: PlayerController, enemy: String) -> void:
	super(player, enemy)
	if enemy != String(name) or _leech_wait > 0.0 or weaving or state in [State.DEAD, State.STUN]:
		return
	_leech_wait = LEECH_EVERY
	health = minf(health + max_health * LEECH, max_health * _ceiling())
	_drink.rpc(player.global_position)


## Curándose nunca vuelve a la fase anterior.
func _ceiling() -> float:
	return 1.0 if phase == 1 else float(marks()[phase - 2])


func receive_hit(hit: HitInfo) -> void:
	if weaving:
		if randf() < 0.25:
			_status.rpc("Los hilos la cosen", THREAD)
		return
	super(hit)


func preview_hit(hit: HitInfo) -> void:
	if not weaving:
		super(hit)


func _start_weaving() -> void:
	_due = false
	_misses = 0
	_weave_time = 0.0
	_echo_left = 2.4
	_links = 0
	# Se cose desde el centro.
	_dash(RunDirector.LAIR, 0.35, true)
	velocity = _rush
	var players := get_tree().get_node_count_in_group(&"players")
	var amount := clampi(players + 1, SPINDLES.x, SPINDLES.y)
	_holes.clear()
	_husks.clear()
	var turn := [0.0, PI * 0.5, PI / 6.0].pick_random() as float
	var half := Vector2(float(RunDirector.of(self).biome.lair_width), RunDirector.LAIR_TALL) * 0.7
	for i in amount:
		_holes.append(RunDirector.LAIR + Vector2.from_angle(turn + TAU * i / amount) * half)
		_husks.append(null)
		_plant(i)
	_act.rpc(&"c", 99.0)
	_knit.rpc(true, amount, 0.0)


func _plant(i: int) -> void:
	var husk := EnemySpawner.of(self).spawn_enemy(&"thread_spindle", _holes[i])
	_husks[i] = husk
	_sew.rpc.call_deferred(_holes[i])


func _weave(delta: float) -> void:
	_rush_left -= delta
	velocity = _rush if _rush_left > 0.0 else Vector2.ZERO
	if _rush_left <= 0.0 and _rush != Vector2.ZERO:
		_rush = Vector2.ZERO
		_touch_down.rpc(global_position)
	walking = false
	_weave_time += delta
	var up := _husks.filter(func(husk: Variant) -> bool: return is_instance_valid(husk) and (husk as Enemy).is_alive()).size()
	if up == 0:
		_unravel()
		return
	if up != _standing:
		# El primero que cae pone el reloj en marcha.
		var clock := _window if _window > 0.0 else (WINDOW_ALONE if get_tree().get_node_count_in_group(&"players") <= 1 else WINDOW) + MERCY * _misses
		_knit.rpc(true, up, clock)
	elif up < _husks.size() and _window <= 0.0:
		_misses += 1
		health = minf(health + max_health * MEND, max_health * _ceiling())
		_note.rpc("Los hilos se vuelven a coser", THREAD)
		for i in _husks.size():
			if not is_instance_valid(_husks[i]) or not _husks[i].is_alive():
				_plant(i)
		_knit.rpc(true, _husks.size(), 0.0)
	if _weave_time > WEAVE_MOST:
		for husk: Variant in _husks:
			if is_instance_valid(husk) and (husk as Enemy).is_alive():
				(husk as Enemy).dissolve()
		_end_weaving()
		state = State.CHASE
		return
	# Mientras cose, sus ecos no dejan pensar.
	_echo_left -= delta
	if _echo_left <= 0.0:
		_echo_left = 3.4 if phase < 3 else 2.5
		var living := _living()
		if not living.is_empty():
			_echo((living.pick_random() as Node2D).global_position, 1.15)


## Todos cortados: se le deshace la costura y queda vendida un buen rato.
func _unravel() -> void:
	_end_weaving()
	poise = 0.0
	_stagger(UNSTITCHED, "¡Descosida!")
	_reward_break()
	_shatter.rpc()


func _end_weaving() -> void:
	_husks.clear()
	_rush_left = 0.0
	_knit.rpc(false, 0, 0.0)


# --- Ataques ----------------------------------------------------------------------------------------

## Cruza la sala en un parpadeo; el hilo que deja se tensa medio segundo después.
func _lunge() -> void:
	_aim_at_target()
	var to := _inside(target.global_position + facing * 70.0)
	var from := global_position
	_begin(&"a", 0.8)
	_recover = 0.9
	var gap := to - from
	_fire(TelegraphParams.Shape.LINE, 0.8, 30.0, { "length": gap.length() + 40.0, "width": 34.0, "rotation": gap.angle(), "knockback": 160.0, "fx": &"jab", "color": THREAD })
	_later(0.62, func() -> void: _dash(to, maxf(0.14, _state_left)))
	_later(0.8, func() -> void:
		_strand.rpc(from, to, 0.75 * _tempo())
		_fire(TelegraphParams.Shape.LINE, 0.75, 20.0, { "position": from, "length": gap.length(), "width": 22.0, "rotation": gap.angle(), "fx": &"prism_line", "color": THREAD }))


## Tres tajos andando hacia ti; el tercero espera más de lo que parece.
func _slashes() -> void:
	_aim_at_target()
	var beats: Array[float] = [0.0, 0.4, 1.05]
	if phase >= 3:
		beats = [0.0, 0.36, 0.72, 1.35]
	_begin(&"b", 0.66 + beats[-1])
	_recover = 0.8
	for i in beats.size():
		_later(beats[i], func() -> void:
			_aim_at_target()
			var last := i == beats.size() - 1
			if target != null and target.global_position.distance_to(global_position) > 70.0:
				_dash(global_position + facing * 54.0, 0.16)
			_fire(TelegraphParams.Shape.CONE, 0.66, 32.0 if last else 21.0, { "position": global_position, "radius": 148.0 if last else 116.0, "angle_degrees": 128.0 if last else 84.0, "rotation": facing.angle(),
					"knockback": 260.0 if last else 90.0, "fx": &"claw", "color": THREAD }))


## Dos filos largos que se cierran sobre su presa.
func _scissors() -> void:
	_aim_at_target()
	_begin(&"b", 1.0 + 0.3 * 3)
	var aim := facing.angle()
	for step in 4:
		var wide := 0.95 - 0.27 * step
		for side: float in [-1.0, 1.0]:
			_later(0.3 * step, _fire.bind(TelegraphParams.Shape.LINE, 1.0, 26.0, { "length": 390.0, "width": 44.0, "rotation": aim + side * wide, "fx": &"prism_line", "color": THREAD, "knockback": 120.0 }))


## Dice que sí a dos a la vez.
func _bind_two() -> void:
	_aim_at_target()
	_begin(&"c", 1.0)
	_recover = 1.5
	var living := _living()
	living.shuffle()
	var pairs: Array = []
	while living.size() >= 2:
		pairs.append([living.pop_back(), living.pop_back()])
	if not living.is_empty():
		pairs.append([living[0], null])
	var together := randf() < 0.5
	_note.rpc("¡Juntaos!" if together else "¡Separaos!", SAFE)
	for pair: Array in pairs:
		var one := pair[0] as PlayerController
		var two := pair[1] as PlayerController
		# A solas, el otro cabo es una aguja clavada en el suelo.
		var pin := two.global_position if two != null else _inside(one.global_position + Vector2.from_angle(randf() * TAU) * (130.0 if together else 40.0))
		_knot.rpc(one.peer_id, two.peer_id if two != null else 0, pin, 3.0 * _tempo())
		_later(1.5, func() -> void:
			if not is_instance_valid(one):
				return
			var far_end := two.global_position if is_instance_valid(two) else pin
			if together:
				# Lo seguro es el centro del hilo.
				_fire(TelegraphParams.Shape.CIRCLE, 1.5, 38.0, { "position": (one.global_position + far_end) * 0.5, "inner": 50.0, "radius": 250.0, "knockback": -200.0, "fx": &"prism", "color": THREAD })
			else:
				for end: Vector2 in [one.global_position, far_end]:
					_fire(TelegraphParams.Shape.CIRCLE, 1.5, 38.0, { "position": end, "radius": 92.0, "knockback": 200.0, "fx": &"prism", "color": THREAD }))


## Sube y se queda quieta: ese silencio es el aviso. Tres ráfagas; en el ojo de cada una no corta.
func _thousand() -> void:
	_aim_at_target()
	var hover := 1.5
	var each := 0.95
	_begin(&"d", hover + each * 3.0 + 0.6)
	_recover = 2.2
	_hush.rpc((hover - 0.3) * _tempo())
	for i in 3:
		_later(hover - 0.62 + each * i, func() -> void:
			if target == null:
				return
			var to := _inside(target.global_position)
			facing = global_position.direction_to(to)
			_fire(TelegraphParams.Shape.CIRCLE, 0.8, 17.0, { "position": to, "inner": 30.0, "radius": 104.0, "fx": &"claw", "color": THREAD, "knockback": 60.0 })
			_fire(TelegraphParams.Shape.CIRCLE, 1.02, 17.0, { "position": to, "inner": 30.0, "radius": 104.0, "fx": &"claw", "color": THREAD, "knockback": 120.0 })
			_later(0.5, func() -> void: _dash(to, 0.22, true)))
	_later(hover + each * 3.0 - 0.1, func() -> void:
		_aim_at_target()
		_fire(TelegraphParams.Shape.CONE, 0.7, 32.0, { "radius": 170.0, "angle_degrees": 120.0, "rotation": facing.angle(), "knockback": 300.0, "fx": &"claw", "color": THREAD }))


## Cae, y la flor se abre pétalo a pétalo: entre pétalo y pétalo se está a salvo.
func _flower() -> void:
	var at := _inside(target.global_position)
	facing = global_position.direction_to(at)
	_begin(&"e", 1.25)
	_recover = 1.7
	_fire(TelegraphParams.Shape.CIRCLE, 1.25, 36.0, { "radius": 74.0, "position": at, "knockback": 260.0, "fx": &"prism", "color": THREAD })
	_later(0.95, func() -> void: _dash(at, 0.28, true))
	var petals := 6 if phase < 3 else 8
	var turn := randf() * TAU
	for round_ in 2:
		for i in petals:
			_fire(TelegraphParams.Shape.CONE, 2.1 + 0.8 * round_, 26.0, { "position": at, "radius": 210.0, "angle_degrees": 360.0 / petals * 0.56, "rotation": turn + TAU * (i + 0.5 * round_) / petals, "fx": &"prism", "color": THREAD, "knockback": 140.0 })
	_bloom.rpc(at, 3.0 * _tempo())


## Los ecos van uno a uno; la última es ella.
func _echoes() -> void:
	_begin(&"c", 0.8)
	_recover = 1.5
	var amount := 3 + phase
	for i in amount:
		_later(0.5 * i, func() -> void:
			var living := _living()
			if not living.is_empty():
				_echo((living[i % living.size()] as Node2D).global_position, 0.85))
	_later(0.5 * amount + 0.5, func() -> void:
		if target != null and state != State.APPEAR:
			_lunge())


func _echo(at: Vector2, windup: float) -> void:
	var from := _inside(at + Vector2.from_angle(randf() * TAU) * 190.0)
	var to := _inside(at + from.direction_to(at) * 110.0)
	var gap := to - from
	AttackRelay.of(self).fire(_params(TelegraphParams.Shape.LINE, windup, 22.0, { "position": from, "length": gap.length(), "width": 32.0, "rotation": gap.angle(), "fx": &"jab", "color": THREAD, "knockback": 120.0 }))
	_ghostly.rpc(from, to, _warned(windup))


## Tercera fase: teje la sala entera. Una red de hilos que se tensa por tandas; los cuadros que quedan sueltos cambian.
func _loom() -> void:
	facing = Vector2.DOWN
	_begin(&"c", 1.4)
	_recover = 1.8
	var half := float(RunDirector.of(self).biome.lair_width)
	for volley in 3:
		_later(1.05 * volley, func() -> void:
			for i in 7:
				if (i + volley) % 2 == 0:
					if volley % 2 == 0:
						_fire(TelegraphParams.Shape.LINE, 1.35, 26.0, { "position": Vector2((i - 3) * half / 3.3, RunDirector.LAIR.y - 245.0), "length": 490.0, "width": half / 3.9, "rotation": PI * 0.5, "fx": &"prism_line", "color": THREAD })
					else:
						_fire(TelegraphParams.Shape.LINE, 1.35, 26.0, { "position": Vector2(-half, RunDirector.LAIR.y + (i - 3) * 72.0), "length": half * 2.0, "width": 60.0, "rotation": 0.0, "fx": &"prism_line", "color": THREAD }))


## Cargada: corta el Velo de lado a lado. Solo aguanta lo que queda justo detrás de ella.
func _charged_attack() -> void:
	_aim_at_target()
	var windup := _charge(&"e", "El Corte")
	_note.rpc("¡Ponte a su espalda!", SAFE)
	_fire(TelegraphParams.Shape.CONE, windup, 52.0, { "radius": 520.0, "angle_degrees": 290.0, "rotation": facing.angle(), "knockback": 300.0, "stun": 0.4, "fx": &"zenith", "color": THREAD })


func reach(_player: PlayerController) -> void:
	_lunge()


func scatter(at: Vector2) -> void:
	facing = global_position.direction_to(at)
	_flower()


# --- Lo que se ve -----------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _knit(on: bool, standing: int, window: float) -> void:
	if on and not weaving:
		get_tree().call_group(&"service_listener", &"warn", "¡Se está cosiendo! Cortad los hilos a la vez", THREAD)
		Fx.pulse(self, PulseFx.Kind.CONVERGE, body_center(), 220.0, THREAD, 1.4, self, true)
		Sfx.play(_sound("charge"), 0.0, global_position, 1.2)
	elif on and window > 0.0 and standing < _standing:
		Sfx.play(&"orb", 0.0, global_position, 1.5 - 0.15 * standing)
	weaving = on
	_standing = standing
	_window = window
	visual.modulate = Color(1.25, 0.8, 0.85) if on else Color.WHITE
	if not on:
		_body.settle()


## Hilo del huso a ella; se corta solo cuando el huso cae.
@rpc("authority", "call_local", "reliable")
func _sew(at: Vector2) -> void:
	await get_tree().process_frame
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var husk := node as Enemy
		if husk != null and husk.data.id == &"thread_spindle" and husk.is_alive() and husk.global_position.distance_to(at) < 24.0:
			ThreadTie.spawn(self, husk, self, WEAVE_MOST + 5.0, THREAD, Vector2(26, 60))


@rpc("authority", "call_local", "unreliable")
func _drink(from: Vector2) -> void:
	Fx.bolt(self, from - Vector2(0, 16), body_center(), 0.3, THREAD, 2.0, 10.0, &"spark")
	visual.flash(0.05, Color("#ff9a88"), 0.5)


@rpc("authority", "call_local", "reliable")
func _strand(from: Vector2, to: Vector2, seconds: float) -> void:
	ThreadTie.spawn(self, from, to, seconds, THREAD, Vector2(6, 6))


@rpc("authority", "call_local", "reliable")
func _knot(one: int, two: int, pin: Vector2, seconds: float) -> void:
	var a := PlayerController.find(self, one)
	var b := PlayerController.find(self, two) if two != 0 else null
	if a == null:
		return
	ThreadTie.spawn(self, a, b if b != null else pin, seconds, THREAD, Vector2(16, 16 if b != null else 4))
	if b == null:
		Fx.pulse(self, PulseFx.Kind.GLYPH, pin, 20.0, THREAD, seconds, null, true)


## Silencio: se apaga el aire y queda ella, quieta, arriba.
@rpc("authority", "call_local", "reliable")
func _hush(seconds: float) -> void:
	_body.hang()
	visual.launch(150.0)
	Sfx.play(_sound("charge"), 0.0, global_position, 0.8)
	Fx.pulse(self, PulseFx.Kind.CONVERGE, body_center(), 150.0, Color("#fff0e0"), seconds, self)
	Fx.light(self, body_center(), THREAD, 2.6, seconds)
	_show_dark = 0.55
	await get_tree().create_timer(seconds).timeout
	_show_dark = 0.0


@rpc("authority", "call_local", "reliable")
func _bloom(at: Vector2, seconds: float) -> void:
	Fx.pulse(self, PulseFx.Kind.GLYPH, at, 90.0, THREAD, seconds, null, true)
	Fx.pulse(self, PulseFx.Kind.SWIRL, at, 150.0, Color("#ff8a78"), seconds, null, true)


@rpc("authority", "call_local", "reliable")
func _ghostly(from: Vector2, to: Vector2, wait: float) -> void:
	BossPhantom.spawn(_body, from, to, wait, Color("#ff8a80"))
	Sfx.play(_sound("cry"), -8.0, from, 1.4)


## Su entrada: de rodillas, con la hoja clavada y nueve hilos que suben hasta donde no se ve. Uno a uno se cortan y con cada
## uno se va un poco de luz. Con el último, silencio. Entonces levanta la cabeza.
func _entrance() -> void:
	const STRANDS: int = 9
	var ties: Array[ThreadTie] = []
	for i in STRANDS:
		var lean := i - (STRANDS - 1) * 0.5
		ties.append(ThreadTie.spawn(self, self, global_position + Vector2(lean * 44.0, -40.0 - absf(lean) * 6.0), reveal_at() + 1.0, THREAD.lerp(Color("#ffd8c0"), 0.25 * (i % 2)), Vector2(52, 300)))
	visual.show()
	visual.play(&"wake", reveal_at())
	var still := reveal_at() - 1.5
	visual.freeze(still)
	_show_dark = 0.3
	# De fuera adentro; cada corte llega un poco antes que el anterior.
	var order := [0, 8, 1, 7, 2, 6, 3, 5]
	var total := 0.0
	for i in order.size():
		total += 1.0 / (i + 3.0)
	for i in order.size():
		if not await _beat(still * (1.0 / (i + 3.0)) / total):
			_drop(ties)
			return
		if is_instance_valid(ties[order[i]]):
			ties[order[i]].cut()
		_show_dark = 0.3 + 0.07 * i
		Sfx.play(&"orb", -3.0, global_position, 1.7 - 0.12 * i)
		visual.shake(0.07)
		CameraShake.shake(self, 0.12 + 0.03 * i, global_position, 600.0)
	# El silencio, y el hilo del centro.
	if not await _beat(0.55):
		_drop(ties)
		return
	Sfx.play(&"guard_break", 0.0, global_position, 1.3)
	_drop(ties)
	visual.flash(0.06, Color("#ffe0d0"))
	Fx.light(self, body_center(), THREAD, 3.0, 0.9)
	Fx.pulse(self, PulseFx.Kind.CONVERGE, body_center(), 170.0, THREAD, 0.9, self)
	await _beat(0.95)
	_show_dark = 0.0


## Sus cambios de fase. Primero: se le para todo, los hilos de la sala entera acuden a ella y se los bebe; al romperse la
## máscara, la tormenta. Segundo: ya no quedan hilos fuera, así que se los arranca a sí misma.
func _turn_scene(seconds: float) -> void:
	get_tree().call_group(&"boss_cinema", &"scene", self, seconds, 1.34 if phase == 2 else 1.5, true)
	if _storm == null:
		_storm = PetalStorm.over(self)
	_show_dark = 0.82
	visual.freeze(seconds * 0.16)
	Sfx.play(&"guard_break", 0.0, global_position, 0.7)
	if not await _beat(seconds * 0.16):
		_show_dark = 0.0
		return
	var ties: Array[ThreadTie] = []
	var amount := 16
	for i in amount:
		if state == State.DEAD:
			break
		var way := Vector2.from_angle(TAU * (i * 7 % amount) / amount)
		var far := global_position + way * (Vector2(330, 230) if phase == 2 else Vector2(130, 90))
		ties.append(ThreadTie.spawn(self, self, far, seconds, THREAD.lerp(Color("#ffd8c0"), 0.5 * (i % 2)), Vector2(60 + i % 3 * 16, 10)))
		Fx.bolt(self, far, body_center(), 0.32, THREAD, 1.6, 6.0, &"thread")
		Sfx.play(&"orb", -5.0, global_position, 0.8 + 0.06 * i)
		visual.shake(0.05 + 0.01 * i)
		CameraShake.shake(self, 0.06 + 0.02 * i, global_position, 600.0)
		if not await _beat(seconds * 0.46 / amount):
			break
	Fx.pulse(self, PulseFx.Kind.CONVERGE, body_center(), 260.0, Color("#fff0e0"), seconds * 0.1, self)
	await _beat(seconds * 0.1)
	# Aquí revienta: la imagen en negativo y el cambio de cuerpo los pone Boss._rage.
	_show_dark = 0.0
	_drop(ties)
	if state == State.DEAD:
		return
	if _storm != null:
		_storm.power = 1.0 if phase == 2 else 2.0
	for i in 3:
		Fx.pulse(self, PulseFx.Kind.RING, global_position, 130.0 + 110.0 * i, THREAD.lerp(Color.WHITE, 0.3 * i), 0.7 + 0.25 * i, null, true)
	Fx.debris(self, body_center(), &"thread", 90, Vector2.ZERO, 3.2, 50.0)
	_bloom(global_position, 2.0)


## Su caída: se queda de pie. Los hilos que la sostenían se cortan de uno en uno, sin prisa; con el último se arrodilla, para
## el viento y los pétalos, por primera vez, caen rectos.
func _fall_scene(seconds: float) -> void:
	get_tree().call_group(&"boss_cinema", &"scene", self, seconds, 1.42, true)
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if multiplayer.is_server() and node is Enemy and node != self and (node as Enemy).is_alive():
			(node as Enemy).dissolve()
	visual.freeze(seconds * 0.55)
	var ties: Array[ThreadTie] = []
	for i in 7:
		ties.append(ThreadTie.spawn(self, self, global_position + Vector2((i - 3) * 52.0, -40.0), seconds, THREAD.lerp(Color.WHITE, 0.25 * (i % 2)), Vector2(56, 300)))
	for i in [0, 6, 1, 5, 2, 4, 3]:
		await get_tree().create_timer(seconds * 0.075).timeout
		if not is_inside_tree():
			_drop(ties)
			return
		if is_instance_valid(ties[i]):
			ties[i].cut()
		Sfx.play(&"orb", 0.0, global_position, 1.9 - 0.16 * absf(i - 3.0))
		Fx.light(self, body_center(), THREAD, 1.6, 0.35)
	if _storm != null:
		_storm.calm()
	Fx.pulse(self, PulseFx.Kind.SWIRL, global_position, 200.0, Color("#ffe0d0"), seconds * 0.35, null, true)


func _drop(ties: Array[ThreadTie]) -> void:
	_show_dark = 0.0
	for tie in ties:
		if is_instance_valid(tie):
			tie.cut()
