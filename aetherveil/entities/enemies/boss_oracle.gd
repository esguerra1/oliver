class_name BossOracle
extends Boss
## Oráculo de Cristal. No se mueve de su estrado, al norte: todo lo suyo cae hacia el sur y hay que leer el suelo entero.
##   a  Abanico de prismas: dos tandas, la segunda por los huecos de la primera.
##   b  Rayos: columnas por carriles o un barrido de lado a lado.
##   c  Cristales: brotan bajo los pies y alrededor.
##   d  Orbes del cénit: corona de orbes lentos. Con furia, Juicio del Cénit: estalla todo menos un refugio que se mueve.
##   e  Repulsión: aparta a quien se pega. Con furia, además, anillos que bajan por la arena.
## No salta ni corre: está anclado. Tras cada tanda cierra el ojo un momento, y ahí es cuando se le golpea.

const DANGER := Color("#ff2448")
const MAGMA := Color("#ff5a1f")
const REFUGE := Color("#8ff5e4")
## La arena, vista desde su estrado.
const FLOOR := Vector2(0, -704)
const FLOOR_RADIUS: float = 206.0
const LANES: int = 11
const LANE_WIDTH: float = 52.0
## Distancia a la que se considera que alguien está pegado al estrado.
const HUGGED: float = 82.0

## Anclado: ni camina ni lo empujan los muros de su propio estrado.
func _move(_delta: float) -> void:
	velocity = Vector2.ZERO
	_impulse = Vector2.ZERO


func _moveset() -> Array[BossMove]:
	return [
		BossMove.make(func() -> void: _fans(5 if phase == 1 else 6), { "near": 40.0, "cooldown": 6.0, "weight": 1.2 }),
		BossMove.make(func() -> void:
			if phase == 1 or randf() < 0.4:
				_pillars([1, 4, 7] if randf() < 0.5 else [0, 3, 5, 8])
			else:
				_sweep(), { "cooldown": 6.0, "weight": 1.2 }),
		BossMove.make(func() -> void: _shards(2 + phase), { "cooldown": 6.5 }),
		BossMove.make(_halo, { "near": 40.0, "cooldown": 7.0 }),
		BossMove.make(_judgement.bind(3), { "phase": 2, "cooldown": 18.0, "weight": 2.0 }),
		BossMove.make(_repel, { "far": HUGGED, "cooldown": 5.0, "weight": 2.5 }),
		BossMove.make(_rings, { "phase": 2, "cooldown": 10.0 }),
	]


func _on_phase() -> void:
	WeatherManager.change_weather(WeatherManager.WeatherType.PRISM_RAIN, 90.0)


func _minion() -> StringName:
	return [&"sun_beetle", &"glass_wasp"].pick_random()


## En la arena, nunca encima del estrado.
func _help_spot(i: int, amount: int) -> Vector2:
	return FLOOR + Vector2((i - (amount - 1) * 0.5) * 150.0, 40.0)


## Corona de orbes que baja despacio y se abre.
func _halo() -> void:
	_look()
	_begin(&"d", 1.0)
	for volley in 2:
		_later(1.0 + 0.7 * volley, func() -> void:
			_drift(fan(PI * 0.5 + 0.1 * volley, 7 - volley, 118.0), 70.0, 16.0, { "look": &"quartz", "color": Color("#ff4a86"), "life": 5.0, "radius": 7.0, "turn": 0.12 * (1.0 if volley == 0 else -1.0) }))


## Cargado: tres columnas de luz abren la arena en abanico. Entre ellas no llega.
func _charged_attack() -> void:
	_look()
	var windup := _charge(&"a", "Prisma Mayor")
	var aim := clampf(facing.angle(), PI * 0.3, PI * 0.7)
	for i in 3:
		_fire(TelegraphParams.Shape.LINE, windup, 42.0, { "length": 420.0, "width": 74.0, "rotation": aim + deg_to_rad(34.0) * (i - 1), "knockback": 220.0,
				"fx": &"prism_line", "element": &"prismatic", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": DANGER })


## Desde el estrado, lejos es el fondo de la arena.
func far_limit() -> float:
	return 268.0


## Prismas rápidos, uno tras otro, hacia quien se queda al fondo.
func reach(player: PlayerController) -> void:
	facing = global_position.direction_to(player.global_position)
	_begin(&"a", 0.8)
	for i in 2:
		_later(0.45 * i, func() -> void:
			if is_instance_valid(player):
				_fire(TelegraphParams.Shape.LINE, 0.8, 20.0, { "length": 400.0, "width": 22.0, "rotation": global_position.direction_to(player.global_position).angle(), "knockback": 130.0,
						"fx": &"prism_line", "element": &"prismatic", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": DANGER }))


# --- Ataques ----------------------------------------------------------------------------------------

## Dos abanicos seguidos: el segundo cae justo donde estaban los huecos del primero.
func _fans(amount: int) -> void:
	_look()
	_begin(&"a", 1.25)
	_recover = 1.4
	_volley(amount, 1.25, 0.0)
	_later(0.75, func() -> void: _volley(amount - 1, 1.25, 0.0))


func _volley(amount: int, windup: float, tilt: float) -> void:
	var gap := deg_to_rad(124.0) / maxi(amount, 5)
	for i in amount:
		_fire(TelegraphParams.Shape.LINE, windup, 22.0, { "length": 400.0, "width": 26.0, "rotation": PI / 2.0 + gap * (i - (amount - 1) * 0.5) + tilt, "knockback": 130.0,
				"fx": &"prism_line", "element": &"prismatic", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": DANGER })


## Rayos que bajan en vertical por unos carriles; los demás son seguros.
func _pillars(lanes: Array) -> void:
	facing = Vector2.DOWN
	_begin(&"b", 1.2)
	for lane: int in lanes:
		_lane(lane, 1.2, 1.0)
	# Y otra tanda por los de al lado.
	_later(0.9, func() -> void:
		for lane: int in lanes:
			_lane((lane + 1) % LANES, 1.1, 1.0))


## Barrido: los rayos recorren la arena de un lado al otro. Se cruza la fila esquivando.
func _sweep() -> void:
	facing = Vector2.DOWN
	_begin(&"b", 1.3)
	var flip := randf() < 0.5
	for i in LANES:
		_later(0.2 * i, _lane.bind(LANES - 1 - i if flip else i, 1.1, 1.12))


func _lane(lane: int, windup: float, wide: float) -> void:
	var x := (lane - (LANES - 1) * 0.5) * LANE_WIDTH
	_fire(TelegraphParams.Shape.LINE, windup, 26.0, { "position": Vector2(x, FLOOR.y - FLOOR_RADIUS + 34.0), "length": FLOOR_RADIUS * 2.0 - 16.0, "width": LANE_WIDTH * wide * 0.8, "rotation": PI / 2.0,
			"fx": &"prism_line", "element": &"prismatic", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": DANGER })


## Cristales y magma: uno bajo cada jugador y otros alrededor.
func _shards(amount: int) -> void:
	_look()
	_begin(&"c", 1.1)
	_recover = 1.6
	for volley in 3:
		_later(volley * 0.6, func() -> void: _shards_at(amount))


func _shards_at(amount: int) -> void:
	var players := _living()
	for i in amount + players.size():
		var hot := i % 2 == 1
		var at := FLOOR + Vector2.from_angle(randf() * TAU) * randf_range(20.0, FLOOR_RADIUS - 20.0)
		if i < players.size():
			at = (players[i] as Node2D).global_position
		_fire(TelegraphParams.Shape.CIRCLE, 1.05 + 0.07 * i, 24.0, { "radius": 34.0 if hot else 27.0, "position": at, "knockback": 110.0, "fx": &"magma" if hot else &"shard",
				"element": &"fire" if hot else &"prismatic", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": MAGMA if hot else DANGER })


## Anillos que nacen en el estrado y bajan: se atraviesan hacia él, esquivando.
func _rings() -> void:
	facing = Vector2.DOWN
	_begin(&"e", 1.2)
	for i in 5:
		var outer := 104.0 + 62.0 * i
		_later(0.4 * i, _fire.bind(TelegraphParams.Shape.CIRCLE, 1.1, 24.0, { "radius": outer, "inner": outer - 40.0, "knockback": 150.0, "fx": &"shard",
				"element": &"prismatic", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": DANGER }))


## Aparta a quien se queda pegado.
func _repel() -> void:
	_look()
	_begin(&"e", 0.9)
	_fire(TelegraphParams.Shape.CIRCLE, 0.9, 20.0, { "radius": 112.0, "knockback": 480.0, "fx": &"prism", "color": DANGER })


## Todo estalla menos un refugio; el siguiente está siempre a una carrera de distancia.
func _judgement(times: int) -> void:
	facing = Vector2.DOWN
	var first := 2.6
	var each := 1.9
	_begin(&"d", first + each * (times - 1))
	_judged.rpc()
	var spot := FLOOR + Vector2.from_angle(randf() * TAU) * randf_range(20.0, 120.0)
	for i in times:
		_later((0.0 if i == 0 else first + each * (i - 1)) + 0.01, _condemn.bind(spot, first if i == 0 else each))
		var way := Vector2.from_angle(randf() * TAU) * randf_range(76.0, 104.0)
		if (spot + way - FLOOR).length() > 150.0:
			way = spot.direction_to(FLOOR).rotated(randf_range(-0.7, 0.7)) * way.length()
		spot += way


func _condemn(refuge: Vector2, windup: float) -> void:
	_fire(TelegraphParams.Shape.CIRCLE, windup, 32.0, { "radius": 400.0, "inner": 46.0, "position": refuge, "fx": &"zenith", "element": &"prismatic",
			"damage_type": HitInfo.DamageType.ELEMENTAL, "color": DANGER })
	_shelter.rpc(refuge, windup * _tempo())


func _look() -> void:
	facing = global_position.direction_to(target.global_position)


# --- Lo que se ve -----------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _judged() -> void:
	get_tree().call_group(&"service_listener", &"warn", "¡Juicio del Cénit! Corre al refugio", REFUGE)
	Fx.pulse(self, PulseFx.Kind.CONVERGE, global_position - Vector2(0, 90), 190.0, Color("#ffe07a"), 1.6, self, true)
	Sfx.play(&"crystal_oracle_charge", 3.0)


@rpc("authority", "call_local", "reliable")
func _shelter(at: Vector2, seconds: float) -> void:
	Fx.pulse(self, PulseFx.Kind.GLYPH, at, 42.0, REFUGE, seconds, null, true)
	Fx.pulse(self, PulseFx.Kind.SHIELD, at, 46.0, REFUGE, seconds, null, true)
	Fx.light(self, at, REFUGE, 2.6, seconds)


## Caen siete prismas a su alrededor mientras se le abre el ojo.
func _entrance() -> void:
	_wake_up(0.0)
	var home := global_position
	for i in 7:
		var at := home + Vector2((i - 3) * 46.0, 62.0 - absf(i - 3) * 12.0)
		Fx.bolt(self, at + Vector2(40, -260), at, 0.18, Color("#c9a0ff"), 5.0, 0.0, &"quartz")
		if not await _beat(0.19):
			return
		Fx.impact(self, &"shard", at, 24.0)
		var ray := Fx.pulse(self, PulseFx.Kind.BEAM, at - Vector2(0, 10), 20.0, Color.from_hsv(0.12 + i * 0.1, 0.35, 1.0), 1.3 - i * 0.12)
		if ray != null:
			ray.tip = home - Vector2(0, 80) - at
