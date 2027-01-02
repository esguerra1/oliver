class_name BossNaerun
extends Boss
## Naerun, la que guarda los nombres. Empieza de rodillas en el agua; en la segunda fase abre las alas.
##   a  Zarpazo de ida y vuelta.
##   b  Campanada: tres ondas. El Reflejo: primero estalla tu imagen al otro lado del agua; después, tú.
##   c  Los nombres: espirales lentas. Con alas, marea con un hueco que cambia de sitio.
##   d  Picado: sube, avisa y cae con la onda detrás.
##   e  Lamento: te atrae y revienta. En la tercera, «tu nombre»: todo se hunde menos donde está escrito.
## Cargada, la Campana sin Nombre: esta vez lo seguro es pegarse a ella.

const INK := Color("#ff3f7e")
const WATER := Color("#3fd0c9")
const PALE := Color("#c9fff4")


func _moveset() -> Array[BossMove]:
	return [
		BossMove.make(_swipe, { "far": 135.0, "cooldown": 3.0, "weight": 1.6 }),
		BossMove.make(_toll, { "cooldown": 7.5, "weight": 1.1 }),
		BossMove.make(_mirror, { "cooldown": 7.0, "weight": 1.3 }),
		BossMove.make(_names, { "near": 40.0, "cooldown": 6.0, "weight": 1.1 }),
		BossMove.make(_dive, { "near": 100.0, "cooldown": 6.0, "weight": 1.4 }),
		BossMove.make(_tide, { "phase": 2, "cooldown": 11.0, "weight": 1.3 }),
		BossMove.make(_lament, { "phase": 2, "cooldown": 10.0, "weight": 1.2 }),
		BossMove.make(_written, { "phase": 3, "cooldown": 16.0, "weight": 2.0 }),
	]


func _on_phase() -> void:
	WeatherManager.change_weather(WeatherManager.WeatherType.RAIN if phase == 2 else WeatherManager.WeatherType.STORM, 120.0)


func gloom() -> float:
	return [0.0, 0.1, 0.24][phase - 1]


func _minion() -> StringName:
	return &"wax_drowned"


func _swipe() -> void:
	_aim_at_target()
	_begin(&"a", 1.25)
	for i in 2 + int(phase >= 3):
		_later(0.48 * i, func() -> void:
			_aim_at_target()
			_fire(TelegraphParams.Shape.CONE, 0.78, 25.0, { "radius": 118.0 + 14.0 * i, "angle_degrees": 110.0, "rotation": facing.angle(), "knockback": 170.0, "fx": &"claw", "color": INK }))


func _toll() -> void:
	_begin(&"b", 1.1)
	_tolled.rpc()
	for i in 2 + phase:
		_fire(TelegraphParams.Shape.CIRCLE, 1.1 + 0.46 * i, 22.0, { "inner": i * 54.0, "radius": i * 54.0 + 44.0, "knockback": 130.0, "fx": &"splash", "element": &"water", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": INK })


## Tu imagen estalla al otro lado: quien se aparta de su sitio sin mirar, cae en la del compañero.
func _mirror() -> void:
	facing = Vector2.DOWN
	_begin(&"b", 1.2)
	_recover = 1.3
	for volley in phase:
		_later(0.95 * volley, func() -> void:
			for player: Node2D in _living():
				var here := player.global_position
				var there := _inside(RunDirector.LAIR * 2.0 - here)
				_fire(TelegraphParams.Shape.CIRCLE, 1.05, 24.0, { "radius": 58.0, "position": there, "fx": &"splash", "color": WATER.lerp(INK, 0.5), "knockback": 120.0 })
				_fire(TelegraphParams.Shape.CIRCLE, 1.5, 28.0, { "radius": 52.0, "position": here, "fx": &"splash", "color": INK, "knockback": 120.0 })
				_bind.rpc(here, there, 1.05))


func _names() -> void:
	_aim_at_target()
	_begin(&"c", 1.0)
	_recover = 1.2
	for volley in 3:
		_later(1.0 + 0.6 * volley, func() -> void:
			_drift(fan(facing.angle() + 0.22 * volley, 7 + phase, 360.0), 62.0, 17.0, { "look": &"name", "color": PALE.lerp(INK, 0.45), "life": 5.2, "radius": 7.0, "turn": 0.55 * (1.0 if volley % 2 == 0 else -1.0) }))


func _dive() -> void:
	var at := _inside(target.global_position)
	facing = global_position.direction_to(at)
	_begin(&"d", 1.15)
	_recover = 1.1
	_fire(TelegraphParams.Shape.CIRCLE, 1.15, 34.0, { "radius": 66.0, "position": at, "knockback": 320.0, "fx": &"splash", "color": INK })
	for i in phase:
		_fire(TelegraphParams.Shape.CIRCLE, 1.6 + 0.4 * i, 20.0, { "inner": 72.0 + 48.0 * i, "radius": 106.0 + 48.0 * i, "position": at, "fx": &"splash", "element": &"water", "color": INK })
	_later(0.7, func() -> void: _dash(at, maxf(0.2, _state_left), true))


## Olas que cruzan la sala; el hueco se mueve un carril cada vez.
func _tide() -> void:
	facing = Vector2.DOWN
	_begin(&"c", 1.5)
	_recover = 1.6
	var way := [-1.0, 1.0].pick_random() as float
	var half := float(RunDirector.of(self).biome.lair_width)
	var gap := randi_range(1, 6)
	for wave in 2 + phase:
		for lane in 8:
			if lane == gap:
				continue
			_later(1.0 * wave, _fire.bind(TelegraphParams.Shape.LINE, 1.35, 24.0, { "position": Vector2(-half * way, RunDirector.LAIR.y - 210.0 + 60.0 * lane), "length": half * 2.0, "width": 54.0, "rotation": 0.0 if way > 0.0 else PI,
					"fx": &"water_line", "element": &"water", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": INK, "knockback": 150.0 }))
		gap = clampi(gap + ([-1, 1].pick_random() as int), 0, 7)


func _lament() -> void:
	_begin(&"e", 2.0)
	_recover = 1.5
	_pull.rpc(global_position, 1.7)
	_fire(TelegraphParams.Shape.CIRCLE, 2.0, 40.0, { "radius": 132.0, "knockback": 420.0, "fx": &"splash", "element": &"water", "color": INK })


## La sala se hunde tres veces. Se salva quien pisa su nombre; hay uno por cada jugador y sirven para todos.
func _written() -> void:
	facing = Vector2.DOWN
	_begin(&"e", 2.2 + 1.8 * 2)
	_note.rpc("¡Pisa un nombre!", PALE)
	for i in 3:
		_later(0.01 + (0.0 if i == 0 else 2.2 + 1.8 * (i - 1)), func() -> void:
			var spot := _inside(RunDirector.LAIR + Vector2.from_angle(randf() * TAU) * randf_range(60.0, 130.0))
			_fire(TelegraphParams.Shape.CIRCLE, 2.2 if i == 0 else 1.8, 36.0, { "radius": 480.0, "inner": 48.0, "position": spot, "fx": &"splash", "element": &"water", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": INK })
			_refuge.rpc(spot, 2.2 * _tempo()))


## Cargada: la onda arrasa la sala entera menos lo que queda bajo la campana, pegado a ella.
func _charged_attack() -> void:
	var windup := _charge(&"b", "La Campana sin Nombre")
	_note.rpc("¡Pégate a ella!", PALE)
	_fire(TelegraphParams.Shape.CIRCLE, windup, 46.0, { "inner": 78.0, "radius": 520.0, "knockback": 260.0, "fx": &"splash", "element": &"water", "color": INK })


func reach(player: PlayerController) -> void:
	facing = global_position.direction_to(player.global_position)
	_begin(&"c", 0.9)
	for i in 4:
		_later(0.26 * i, func() -> void:
			if is_instance_valid(player):
				_fire(TelegraphParams.Shape.CIRCLE, 0.9, 20.0, { "radius": 32.0, "position": player.global_position + player.velocity * 0.5, "fx": &"splash", "element": &"water", "color": INK }))


@rpc("authority", "call_local", "reliable")
func _tolled() -> void:
	Sfx.play(&"monolith", 2.0, global_position, 0.6)
	Fx.pulse(self, PulseFx.Kind.RING, global_position, 260.0, PALE, 1.4, null, true)


@rpc("authority", "call_local", "reliable")
func _bind(here: Vector2, there: Vector2, seconds: float) -> void:
	ThreadTie.spawn(self, here, there, seconds, WATER, Vector2(2, 2))
	Fx.pulse(self, PulseFx.Kind.GLYPH, there, 46.0, WATER, seconds, null, true)


@rpc("authority", "call_local", "reliable")
func _pull(at: Vector2, seconds: float) -> void:
	SandWhirl.spawn(self, at, 300.0, seconds)


@rpc("authority", "call_local", "reliable")
func _refuge(at: Vector2, seconds: float) -> void:
	Fx.pulse(self, PulseFx.Kind.GLYPH, at, 44.0, PALE, seconds, null, true)
	Fx.pulse(self, PulseFx.Kind.SHIELD, at, 48.0, PALE, seconds, null, true)
	Fx.light(self, at, PALE, 2.6, seconds)


## De rodillas en el agua, las ondas vienen hacia ella en vez de irse.
func _entrance() -> void:
	_wake_up(0.0)
	for i in 5:
		Fx.pulse(self, PulseFx.Kind.CONVERGE, global_position, 190.0 - 24.0 * i, WATER, 0.7, null, true)
		Fx.impact(self, &"splash", global_position + Vector2.from_angle(i * 2.4) * 84.0, 20.0)
		if not await _beat(reveal_at() / 5.6):
			return
