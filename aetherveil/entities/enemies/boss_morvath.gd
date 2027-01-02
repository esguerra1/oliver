class_name BossMorvath
extends Boss
## Morvath, el carcelero que no dejó salir a nadie. Primera fase: un gigante lento con una llave que es un hacha.
## En la segunda gira la llave en su propio pecho y salen los brazos de los que encerró; en la tercera, la celda se cierra.
##   a  Giro de llave: media vuelta. Con seis brazos, seis golpes alrededor, uno tras otro.
##   b  Cerrojo: clava la llave y el suelo se abre en tres. Salto de verdugo.
##   c  Manos de los presos: te agarran de los pies. Cadenas que te arrastran hasta él (fase 2).
##   d  La celda: los barrotes caen a tu alrededor. Primero quédate dentro; luego, sal.
##   e  El recuento: uno, dos, tres. Cerca, lejos, cerca.
## Cargado, la Última Vuelta: la llave barre la sala y solo deja abierta una puerta.

const BLOOD := Color("#ff2438")
const COLD := Color("#8fd8ff")
## En la tercera fase el borde de la sala hiela cada tanto.
const CLOSE_EVERY: float = 7.5

var _close_left: float = 4.0


func _think(delta: float) -> void:
	super(delta)
	if phase < 3 or state in [State.STUN, State.DEAD, State.APPEAR] or target == null:
		return
	_close_left -= delta
	if _close_left <= 0.0:
		_close_left = CLOSE_EVERY
		# Suelto: cortar su ataque no abre la celda.
		AttackRelay.of(self).fire(_params(TelegraphParams.Shape.CIRCLE, 1.9, 26.0, { "inner": 176.0, "radius": 480.0, "position": RunDirector.LAIR, "fx": &"glacier", "element": &"ice",
				"damage_type": HitInfo.DamageType.ELEMENTAL, "color": COLD.lerp(BLOOD, 0.35), "knockback": -180.0 }))


func _moveset() -> Array[BossMove]:
	return [
		BossMove.make(func() -> void:
			if phase == 1:
				_axe()
			else:
				_six(), { "far": 150.0, "cooldown": 4.0, "weight": 1.8 }),
		BossMove.make(_deadbolt, { "near": 50.0, "cooldown": 6.0, "weight": 1.2 }),
		BossMove.make(_hands, { "cooldown": 7.0, "weight": 1.1 }),
		BossMove.make(_cell, { "cooldown": 9.0, "weight": 1.4 }),
		BossMove.make(_count_them, { "cooldown": 9.5, "weight": 1.1 }),
		BossMove.make(_pounce, { "phase": 2, "near": 110.0, "cooldown": 6.5, "weight": 1.6 }),
		BossMove.make(_chains, { "phase": 2, "near": 90.0, "cooldown": 8.0, "weight": 1.4 }),
	]


func gloom() -> float:
	return [0.2, 0.42, 0.6][phase - 1]


func _minion() -> StringName:
	return &"bound_ones"


func _axe() -> void:
	_aim_at_target()
	_begin(&"a", 1.2)
	_recover = 1.25
	_fire(TelegraphParams.Shape.CONE, 1.2, 40.0, { "radius": 150.0, "angle_degrees": 170.0, "rotation": facing.angle(), "knockback": 340.0, "fx": &"claw", "color": BLOOD })


## Seis brazos, seis sectores: caen en orden, así que hay que girar con él.
func _six() -> void:
	_aim_at_target()
	_begin(&"a", 0.95 + 0.26 * 5)
	_recover = 1.3
	var first := facing.angle()
	var way := [-1.0, 1.0].pick_random() as float
	for i in 6 if phase == 2 else 9:
		_later(0.26 * i, _fire.bind(TelegraphParams.Shape.CONE, 0.95, 27.0, { "radius": 158.0, "angle_degrees": 62.0, "rotation": first + way * TAU * i / 6.0, "knockback": 200.0, "fx": &"claw", "color": BLOOD }))


func _deadbolt() -> void:
	_aim_at_target()
	_begin(&"b", 1.25)
	_fire(TelegraphParams.Shape.CIRCLE, 1.25, 38.0, { "radius": 70.0, "position": global_position + facing * 52.0, "knockback": 320.0, "fx": &"quake", "color": BLOOD })
	for turn: float in [-0.42, 0.0, 0.42] if phase < 3 else [-0.84, -0.42, 0.0, 0.42, 0.84]:
		_fire(TelegraphParams.Shape.LINE, 1.55, 24.0, { "length": 340.0, "width": 30.0, "rotation": facing.angle() + turn, "fx": &"fissure", "color": BLOOD })


func _hands() -> void:
	_aim_at_target()
	_begin(&"c", 1.0)
	_recover = 1.2
	for volley in 2 + phase:
		_later(0.55 * volley, func() -> void:
			for player: PlayerController in _living():
				_fire(TelegraphParams.Shape.CIRCLE, 0.95, 18.0, { "radius": 30.0, "position": player.global_position + player.velocity * 0.3, "stun": 0.4, "fx": &"roots", "color": BLOOD })
				_fire(TelegraphParams.Shape.CIRCLE, 1.15, 18.0, { "radius": 26.0, "position": _inside(player.global_position + Vector2.from_angle(randf() * TAU) * 70.0), "stun": 0.4, "fx": &"roots", "color": BLOOD }))


## Los barrotes caen alrededor: fuera mata primero; cuando suenan, hay que salir.
func _cell() -> void:
	_aim_at_target()
	_begin(&"d", 1.3)
	_recover = 1.4
	_note.rpc("¡Dentro… y fuera!", COLD)
	var prey: Array[Node] = _living()
	if phase == 1:
		prey = prey.filter(func(player: Node) -> bool: return player == target)
	for player: PlayerController in prey:
		var at := player.global_position
		_cage.rpc(at, 1.3 * _tempo())
		_fire(TelegraphParams.Shape.CIRCLE, 1.3, 30.0, { "inner": 46.0, "radius": 92.0, "position": at, "fx": &"spike", "color": BLOOD })
		_later(1.05, _fire.bind(TelegraphParams.Shape.CIRCLE, 1.0, 36.0, { "radius": 48.0, "position": at, "fx": &"spike", "stun": 0.5, "color": BLOOD }))


## Cuenta en voz alta: cada número cae en un sitio.
func _count_them() -> void:
	_begin(&"e", 1.3)
	_recover = 1.4
	var near := target.global_position.distance_to(global_position) < 110.0
	for i in 3 + int(phase >= 3):
		_later(1.0 * i, func() -> void:
			var close := (i % 2 == 0) == near
			_number.rpc(i + 1)
			_fire(TelegraphParams.Shape.CIRCLE, 1.25, 30.0, { "inner": 0.0 if close else 104.0, "radius": 112.0 if close else 300.0, "fx": &"quake", "knockback": 140.0 if close else -120.0, "color": BLOOD }))


func _pounce() -> void:
	var at := _inside(target.global_position)
	facing = global_position.direction_to(at)
	_begin(&"b", 1.05)
	_recover = 1.1
	_fire(TelegraphParams.Shape.CIRCLE, 1.05, 38.0, { "radius": 82.0, "position": at, "knockback": 340.0, "fx": &"quake", "color": BLOOD })
	_later(0.6, func() -> void: _dash(at, maxf(0.2, _state_left), true))


## Una cadena por jugador: si te engancha, te trae. Y al final del tirón espera el hacha.
func _chains() -> void:
	_aim_at_target()
	_begin(&"c", 1.0)
	for player: PlayerController in _living():
		var gap := player.global_position - global_position
		_fire(TelegraphParams.Shape.LINE, 1.0, 20.0, { "length": gap.length() + 70.0, "width": 30.0, "rotation": gap.angle(), "knockback": -460.0, "fx": &"jab", "color": BLOOD })
		_chained.rpc(player.global_position, 1.0 * _tempo())
	_later(0.75, _fire.bind(TelegraphParams.Shape.CIRCLE, 1.15, 36.0, { "radius": 112.0, "knockback": 260.0, "fx": &"quake", "color": BLOOD }))


## Ocho puertas: la llave cierra siete.
func _charged_attack() -> void:
	_aim_at_target()
	var windup := _charge(&"d", "Última Vuelta")
	_note.rpc("¡Busca la puerta abierta!", COLD)
	var open := facing.angle() + PI + randf_range(-0.9, 0.9)
	_door.rpc(open, windup * _tempo())
	_fire(TelegraphParams.Shape.CONE, windup, 50.0, { "radius": 480.0, "angle_degrees": 360.0 - 44.0, "rotation": open + PI, "knockback": 260.0, "stun": 0.5, "fx": &"glacier", "element": &"ice", "color": BLOOD })


func reach(player: PlayerController) -> void:
	if phase > 1:
		_chains()
		return
	facing = global_position.direction_to(player.global_position)
	_begin(&"c", 1.0)
	_fire(TelegraphParams.Shape.LINE, 1.0, 22.0, { "length": global_position.distance_to(player.global_position) + 70.0, "width": 30.0, "rotation": facing.angle(), "knockback": -420.0, "fx": &"jab", "color": BLOOD })
	_chained.rpc(player.global_position, 1.0 * _tempo())


@rpc("authority", "call_local", "reliable")
func _cage(at: Vector2, seconds: float) -> void:
	for i in 10:
		var bar := at + Vector2.from_angle(TAU * i / 10.0) * Vector2(46, 34)
		Fx.bolt(self, bar + Vector2(0, -210), bar, seconds * 0.9, COLD, 4.0, 0.0, &"ice")
	Sfx.play(&"anvil_1", -2.0, at, 0.6)


@rpc("authority", "call_local", "reliable")
func _number(which: int) -> void:
	FloatingText.spawn(self, body_center() - Vector2(0, 70), ["Uno", "Dos", "Tres", "Y tú"][which - 1], FloatingText.Style.REACTION, Color("#ffb0a8"))
	Sfx.play(&"monolith", 0.0, global_position, 0.5 + 0.1 * which)


@rpc("authority", "call_local", "reliable")
func _chained(at: Vector2, seconds: float) -> void:
	ThreadTie.spawn(self, self, at, seconds, Color("#8b93a8"), Vector2(60, 6))


@rpc("authority", "call_local", "reliable")
func _door(way: float, seconds: float) -> void:
	for i in 4:
		Fx.pulse(self, PulseFx.Kind.GLYPH, _inside(global_position + Vector2.from_angle(way) * (80.0 + 62.0 * i)), 20.0 + 5.0 * i, COLD, seconds, null, true)


## Las cadenas que lo sujetan se tensan y revientan.
func _entrance() -> void:
	var ties: Array[ThreadTie] = []
	for side: float in [-1.0, 1.0]:
		for i in 2:
			ties.append(ThreadTie.spawn(self, self, global_position + Vector2(side * (210.0 - 60.0 * i), -150.0 + 90.0 * i), reveal_at() + 0.2, Color("#8b93a8"), Vector2(70, 0)))
	_wake_up(0.0)
	for tie in ties:
		if not await _beat(reveal_at() / 4.6):
			break
		if is_instance_valid(tie):
			tie.cut()
		Sfx.play(&"anvil_2", 0.0, global_position, 0.55)
		CameraShake.shake(self, 0.35, global_position, 500.0)
	for tie in ties:
		if is_instance_valid(tie):
			tie.cut()
