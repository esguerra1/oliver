class_name BossDevourer
extends Boss
## Shar-Khet, Devorador de Dunas: un gusano gigante. Bajo tierra no recibe golpes; el montículo dice dónde saldrá.
##   1 (100–70%): mordisco, escupitajo de arena y zambullida que te persigue.
##   2 (70–35%):  mordisco y escupitajo encadenados. Su Ataque Cargado es un remolino: hay que correr en contra o romperlo.
##   3 (<35%):    furia: tormenta de arena, tres salidas seguidas y crías.

const SAND := Color("#ff3a52")
const TUNNEL_SPEED: float = 118.0

var _dives: int = 0


func buried() -> bool:
	return state == State.BURROW


func _on_phase(new_phase: int) -> void:
	_summon(&"sand_worm", _helpers())
	if new_phase == 3:
		WeatherManager.change_weather(WeatherManager.WeatherType.SANDSTORM, 90.0)


func _next_attack(distance: float) -> void:
	_step += 1
	# No camina: si te alejas, va a buscarte por debajo.
	if distance > 175.0:
		_dive(1)
		return
	match phase:
		1:
			match _step % 3:
				1: _bite() if distance < 125.0 else _spit(5)
				2: _spit(5)
				0: _dive(1)
		2:
			match _step % 4:
				1: _spit(7)
				2:
					_bite()
					_later(1.0, func() -> void: _spit_shots(5))
				3: _bite() if distance < 125.0 else _spit(7)
				0: _dive(2)
		3:
			match _step % 3:
				1: _dive(3)
				2:
					_bite()
					_later(1.0, func() -> void: _spit_shots(6))
				0:
					_spit(7)
					_later(1.3, func() -> void:
						if target != null:
							_bite())


## Quien se aleja lo tendrá debajo.
func reach(_player: PlayerController) -> void:
	_dive(1)


func _bite() -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"windup", 0.95)
	_fire(TelegraphParams.Shape.CONE, 0.95, 32.0, { "radius": 138.0, "angle_degrees": 74.0, "rotation": facing.angle(), "knockback": 300.0, "fx": &"sand_burst" })


func _spit(amount: int) -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"roar", 1.1)
	_spit_shots(amount)


func _spit_shots(amount: int) -> void:
	var players := _living()
	for i in amount:
		var focus: Vector2 = (players[i % players.size()] as Node2D).global_position if not players.is_empty() else global_position
		var at := focus + Vector2.from_angle(randf() * TAU) * (0.0 if i < players.size() else randf_range(36.0, 105.0))
		var windup := 1.1 + i * 0.13
		_fire(TelegraphParams.Shape.CIRCLE, windup, 18.0, { "radius": 28.0, "position": at, "fx": &"sand", "color": SAND, "small": true })
		AttackRelay.of(self).bolt(body_center() - Vector2(0, 36), at, windup * _tempo(), SAND, 110.0, &"sand")


## Cargado: arrastra a todos hacia él y cierra las fauces.
func _charged_attack() -> void:
	var windup := _charge(&"roar", "Fauces del Remolino")
	_pull.rpc(_state_left - 0.1)
	_fire(TelegraphParams.Shape.CIRCLE, windup, 40.0, { "radius": 84.0, "knockback": 320.0, "fx": &"sand_burst", "color": Color("#ff4d3d") })


@rpc("authority", "call_local", "reliable")
func _pull(seconds: float) -> void:
	SandWhirl.spawn(self, global_position, 230.0, seconds)


## Se entierra, persigue el montículo al jugador y sale debajo.
func _dive(times: int) -> void:
	_dives = times
	state = State.BURROW
	_state_left = 1.5 * _tempo()


func _tunnel(delta: float) -> void:
	_pick_target()
	if target != null:
		var gap := target.global_position - global_position
		facing = gap.normalized()
		walking = true
		# Nunca sale de su arena.
		var goal := RunDirector.BOSS_AT + (target.global_position - RunDirector.BOSS_AT).limit_length(135.0)
		velocity = global_position.direction_to(goal) * minf(TUNNEL_SPEED * (1.35 if phase == 3 else 1.0), global_position.distance_to(goal) * 6.0)
	if _state_left > 0.0:
		return
	velocity = Vector2.ZERO
	_dives -= 1
	_begin(&"windup", 0.95)
	_fire(TelegraphParams.Shape.CIRCLE, 0.95, 30.0, { "radius": 66.0, "knockback": 330.0, "fx": &"sand_burst", "color": SAND })
	if _dives > 0:
		var left := _dives
		_later(1.7, func() -> void: _dive(left))


func _entrance() -> void:
	# Primero solo el montículo, dando vueltas a la arena; luego sale de golpe.
	visual.hide()
	var home := global_position
	for i in 13:
		var at := home + Vector2.from_angle(TAU * i / 12.0 - PI * 0.5) * Vector2(120.0, 90.0) * (1.0 - i / 13.0)
		Fx.debris(self, at, &"sand", 16, Vector2.ZERO, 1.3, 2.0)
		Fx.debris(self, at, &"dust", 4, Vector2.ZERO, 1.4, 2.0)
		CameraShake.shake(self, 0.16)
		if i % 3 == 0:
			Sfx.play(&"stone", -3.0, at, 0.5)
		if not await _beat(0.14):
			return
	visual.show()
	visual.squash(Vector2(0.6, 1.5))
	Fx.impact(self, &"sand_burst", home, 90.0)
