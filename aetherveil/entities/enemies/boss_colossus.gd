class_name BossColossus
extends Boss
## Coloso de Musgo. Todo lo que hace se anuncia en el suelo.
##   a  Barrido de raíces: abanico delante. Con furia, vuelve de revés.
##   b  Golpe sísmico: a su alrededor. Con furia, le siguen dos anillos de esporas.
##   c  Orbes de esporas: abanico de orbes lentos. Con furia, además una vuelta entera.
##   d  Raíces: brotan donde pisabas, una tras otra. Con furia, más y con lluvia de esporas.
##   e  Gran salto: cae sobre ti y suelta una onda que se cruza esquivando. Con furia, dos ondas.

const PINK := Color("#ff6fae")
const HURT := Color("#ff4d3d")


func _moveset() -> Array[BossMove]:
	return [
		BossMove.make(_sweep, { "far": 165.0, "cooldown": 3.0, "weight": 1.6 }),
		BossMove.make(_slam, { "far": 112.0, "cooldown": 5.5, "weight": 1.3 }),
		BossMove.make(_spores, { "near": 50.0, "cooldown": 6.5 }),
		BossMove.make(_roots, { "near": 40.0, "cooldown": 7.0 }),
		BossMove.make(func() -> void: _jump(target.global_position), { "near": 95.0, "cooldown": 6.0, "weight": 1.4 }),
	]


func _on_phase() -> void:
	WeatherManager.change_weather(WeatherManager.WeatherType.SPORE_FOG, 60.0)


func _minion() -> StringName:
	return &"sapro_beast"


## Cargado: hunde los brazos y revienta medio claro. Fuera del círculo no llega.
func _charged_attack() -> void:
	var windup := _charge(&"b", "Seísmo")
	_fire(TelegraphParams.Shape.CIRCLE, windup, 46.0, { "radius": 138.0, "knockback": 420.0, "fx": &"quake", "color": HURT })


## No sirve quedarse lejos: salta encima.
func reach(player: PlayerController) -> void:
	_jump(player.global_position)


func _sweep() -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"a", 1.0)
	_swipe(1.0)
	if phase > 1:
		_later(0.55, func() -> void: _swipe(0.95))


func _swipe(windup: float) -> void:
	var way := global_position.direction_to(target.global_position) if target != null else facing
	_fire(TelegraphParams.Shape.CONE, windup, 26.0, { "radius": 165.0, "angle_degrees": 95.0, "rotation": way.angle(), "knockback": 260.0, "fx": &"roots", "color": HURT })


func _slam() -> void:
	_begin(&"b", 1.15)
	_fire(TelegraphParams.Shape.CIRCLE, 1.15, 32.0, { "radius": 98.0, "position": global_position + facing * 14.0, "knockback": 360.0, "fx": &"quake" })
	if phase > 1:
		_later(1.0, _ring_wave)


## Dos coronas de esporas alrededor: hay sitio entre una y otra.
func _ring_wave() -> void:
	for ring in 2:
		var amount := 7 + ring * 5
		for i in amount:
			_fire(TelegraphParams.Shape.CIRCLE, 0.95 + ring * 0.45, 18.0, { "radius": 24.0, "fx": &"spore", "color": PINK,
					"position": global_position + Vector2.from_angle(TAU * i / amount + ring * 0.3) * (110.0 + ring * 62.0) })


func _spores() -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"c", 0.95)
	var look := { "look": &"spore", "color": PINK, "life": 4.2, "radius": 7.0 }
	_later(0.95, func() -> void: _drift(fan(facing.angle(), 5, 76.0), 66.0, 16.0, look))
	if phase > 1:
		_later(1.5, func() -> void: _drift(fan(randf() * TAU, 10, 360.0), 50.0, 16.0, look))


func _roots() -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"d", 1.0)
	_recover = 1.0
	for i in 3 if phase == 1 else 4:
		_later(0.42 * i, func() -> void:
			for player: Node2D in _living():
				_fire(TelegraphParams.Shape.CIRCLE, 1.0, 21.0, { "radius": 31.0, "position": player.global_position, "knockback": 140.0, "fx": &"roots", "color": HURT }))
	if phase > 1:
		_later(0.3, _spore_rain.bind(7))


## Esporas que caen alrededor de todos.
func _spore_rain(amount: int) -> void:
	var players := _living()
	if players.is_empty():
		return
	for i in amount:
		var at := (players[i % players.size()] as Node2D).global_position + Vector2.from_angle(randf() * TAU) * randf_range(48.0, 130.0)
		var windup := 1.2 + i * 0.11
		_fire(TelegraphParams.Shape.CIRCLE, windup, 17.0, { "radius": 28.0, "position": at, "fx": &"spore", "element": &"spore",
				"damage_type": HitInfo.DamageType.ELEMENTAL, "color": PINK, "small": true })
		AttackRelay.of(self).bolt(body_center() - Vector2(0, 40), at, _warned(windup), Color("#ff9ccb"), 120.0, &"spore")


func _jump(to: Vector2) -> void:
	var at := _inside(to)
	facing = global_position.direction_to(at)
	_begin(&"e", 1.05)
	_recover = 1.0
	_fire(TelegraphParams.Shape.CIRCLE, 1.05, 28.0, { "radius": 58.0, "position": at, "knockback": 300.0, "fx": &"quake" })
	for i in phase:
		_fire(TelegraphParams.Shape.CIRCLE, 1.5 + 0.42 * i, 20.0, { "radius": 98.0 + 38.0 * i, "inner": 66.0 + 38.0 * i, "position": at, "knockback": 180.0, "fx": &"dust_ring", "color": HURT })
	_later(0.55, func() -> void: _dash(at, maxf(0.2, _state_left), true))
