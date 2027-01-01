class_name BossDevourer
extends Boss
## Shar-Khet, Devorador de Dunas: un gusano gigante. Bajo tierra no recibe golpes; el montículo dice dónde saldrá.
##   a  Mordisco: abanico delante. Con furia, muerde dos veces.
##   b  Escupitajo: arena que cae a tu alrededor.
##   c  Remolino: espiral de esquirlas de arena. El Ataque Cargado también la usa: arrastra, y hay que correr en contra.
##   d  Emboscada: se entierra, te persigue y sale debajo. Con furia, hasta tres veces.
##   e  Latigazo de dunas: se estrella a lo largo y levanta tres surcos.
## Con furia trae la tormenta de arena.

const SAND := Color("#ff3a52")
const TUNNEL_SPEED: float = 118.0

var _dives: int = 0


func buried() -> bool:
	return state == State.BURROW


func _moveset() -> Array[BossMove]:
	return [
		BossMove.make(_bite, { "far": 130.0, "cooldown": 3.0, "weight": 1.6 }),
		BossMove.make(func() -> void: _spit(5 if phase == 1 else 8), { "near": 40.0, "far": 190.0, "cooldown": 5.5 }),
		BossMove.make(_whirl, { "far": 190.0, "cooldown": 7.5 }),
		# No camina: si te alejas, va a buscarte por debajo.
		BossMove.make(func() -> void: _dive(1 if phase == 1 else 3), { "near": 80.0, "cooldown": 7.0, "weight": 1.3 }),
		BossMove.make(_lash, { "near": 30.0, "far": 200.0, "cooldown": 5.0, "weight": 1.2 }),
	]


func _on_phase() -> void:
	WeatherManager.change_weather(WeatherManager.WeatherType.SANDSTORM, 90.0)


func _minion() -> StringName:
	return &"sand_worm"


## Quien se aleja lo tendrá debajo.
func reach(_player: PlayerController) -> void:
	_dive(1)


## Bajo la arena no hay quien lo toque: en vez de cubrirse, se hunde y sale por otro lado.
func _defend() -> void:
	_dive(1)


func _bite() -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"a", 0.95)
	_chomp()
	if phase > 1:
		_later(0.7, _chomp)


func _chomp() -> void:
	var way := global_position.direction_to(target.global_position) if target != null else facing
	_fire(TelegraphParams.Shape.CONE, 0.95, 30.0, { "radius": 138.0, "angle_degrees": 74.0, "rotation": way.angle(), "knockback": 300.0, "fx": &"sand_burst" })


## Espiral que se abre: se pasa entre dos brazos.
func _whirl() -> void:
	_begin(&"c", 1.0)
	_recover = 1.1
	var start := randf() * TAU
	for i in 5 if phase == 1 else 8:
		_later(1.0 + 0.22 * i, func() -> void:
			_drift(fan(start + 0.42 * i, 4, 360.0), 78.0, 15.0, { "look": &"sand", "color": Color("#ff6a4a"), "life": 3.0, "radius": 6.0, "turn": 0.35 }))


func _lash() -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"e", 1.1)
	_recover = 1.1
	_fire(TelegraphParams.Shape.LINE, 1.1, 32.0, { "length": 200.0, "width": 46.0, "rotation": facing.angle(), "knockback": 320.0, "fx": &"sand_burst", "color": SAND })
	for i in phase:
		for side: float in [-1.0, 1.0]:
			_fire(TelegraphParams.Shape.LINE, 1.55 + 0.35 * i, 18.0, { "length": 210.0, "width": 26.0, "rotation": facing.angle() + side * (0.42 + 0.42 * i), "knockback": 140.0, "fx": &"sand_burst", "color": SAND })


func _spit(amount: int) -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"b", 1.1)
	_spit_shots(amount)


func _spit_shots(amount: int) -> void:
	var players := _living()
	for i in amount:
		var focus: Vector2 = (players[i % players.size()] as Node2D).global_position if not players.is_empty() else global_position
		var at := focus + Vector2.from_angle(randf() * TAU) * (0.0 if i < players.size() else randf_range(36.0, 105.0))
		var windup := 1.1 + i * 0.13
		_fire(TelegraphParams.Shape.CIRCLE, windup, 18.0, { "radius": 28.0, "position": at, "fx": &"sand", "color": SAND, "small": true })
		AttackRelay.of(self).bolt(body_center() - Vector2(0, 36), at, _warned(windup), SAND, 110.0, &"sand")


## Cargado: arrastra a todos hacia él y cierra las fauces.
func _charged_attack() -> void:
	var windup := _charge(&"c", "Fauces del Remolino")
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
		var goal := _inside(target.global_position)
		velocity = global_position.direction_to(goal) * minf(TUNNEL_SPEED * (1.35 if phase > 1 else 1.0), global_position.distance_to(goal) * 6.0)
	if _state_left > 0.0:
		return
	velocity = Vector2.ZERO
	_dives -= 1
	_begin(&"d", 0.95)
	_fire(TelegraphParams.Shape.CIRCLE, 0.95, 30.0, { "radius": 66.0, "knockback": 330.0, "fx": &"sand_burst", "color": SAND })
	if _dives > 0:
		var left := _dives
		_later(1.7, func() -> void: _dive(left))


## Primero solo el montículo, dando vueltas a la arena; luego sale.
func _entrance() -> void:
	_wake_up(0.75)
	var home := global_position
	for i in 6:
		var at := home + Vector2.from_angle(TAU * i / 6.0 - PI * 0.5) * Vector2(120.0, 90.0) * (1.0 - i / 6.0)
		Fx.debris(self, at, &"sand", 16, Vector2.ZERO, 1.3, 2.0)
		Fx.debris(self, at, &"dust", 4, Vector2.ZERO, 1.4, 2.0)
		if i % 3 == 0:
			Sfx.play(&"rumble", -3.0, at)
		if not await _beat(0.12):
			return
