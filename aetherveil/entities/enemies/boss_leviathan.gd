class_name BossLeviathan
extends Boss
## Leviatán de Sal, la marea que recuerda. Todo su santuario está inundado menos siete islas de piedra.
##   1 (100–70%): cargas en línea recta y abanicos de agua.
##   2 (70–35%):  columnas que brotan donde pisas, marea en anillos y dos Medusas de Éter.
##   3 (<35%):    electrifica el agua: hay que subir a una isla antes de que descargue.

## Rojo coral: sobre tanto azul, el peligro tiene que saltar a la vista.
const TIDE := Color("#ff4f72")
const SHOCK := Color("#ffe14a")
## Segundos de aviso y de descarga del agua.
const WARN: float = 1.9
const LIVE: float = 2.6


func _on_phase(new_phase: int) -> void:
	_summon(&"ether_medusa", 2 if new_phase == 2 else _helpers())
	if new_phase == 3:
		WeatherManager.change_weather(WeatherManager.WeatherType.STORM, 90.0)


func _next_attack(distance: float) -> void:
	_step += 1
	match phase:
		1:
			match _step % 3:
				1: _rush_on()
				2: _fan(5)
				0: _bite() if distance < 105.0 else _rush_on()
		2:
			match _step % 4:
				1: _columns(4)
				2: _double_charge()
				3: _surge()
				0:
					_fan(5)
					_later(1.2, func() -> void: _fan_shots(4, 0.9))
		3:
			match _step % 3:
				1: _electrify()
				2:
					_double_charge()
					_later(2.4, func() -> void: _columns_at(3))
				0:
					_surge()


## Dos cargas seguidas, la segunda más rápida.
func _double_charge() -> void:
	_rush_on()
	_pause = 1.6
	_later(1.75, func() -> void:
		if target != null:
			_rush_on(0.78))


## Cargado: una pared de agua lo barre todo menos el corro que queda a sus pies. Hay que acercarse.
func _charged_attack() -> void:
	var windup := _charge(&"roar", "Gran Marea, acércate")
	_fire(TelegraphParams.Shape.CIRCLE, windup, 42.0, { "radius": 300.0, "inner": 82.0, "knockback": 260.0, "fx": &"splash", "element": &"water", "color": TIDE })


## Columnas rápidas justo donde pisa quien se aleja.
func reach(player: PlayerController) -> void:
	facing = global_position.direction_to(player.global_position)
	_begin(&"roar", 0.85)
	for i in 3:
		_later(0.4 * i, func() -> void:
			if is_instance_valid(player):
				_fire(TelegraphParams.Shape.CIRCLE, 0.85, 20.0, { "radius": 29.0, "position": player.global_position, "knockback": 120.0, "fx": &"column", "element": &"water",
						"damage_type": HitInfo.DamageType.ELEMENTAL, "color": TIDE }))


## Carga: la franja marca justo por dónde pasa. Nunca sale de su arena.
func _rush_on(windup: float = 1.05) -> void:
	facing = global_position.direction_to(target.global_position)
	var goal := _inside(target.global_position + facing * 60.0)
	var way := goal - global_position
	if way.length() < 40.0:
		_bite()
		return
	facing = way.normalized()
	_begin(&"windup", windup)
	_fire(TelegraphParams.Shape.LINE, windup, 32.0, { "length": way.length() + 46.0, "width": 54.0, "rotation": facing.angle(), "knockback": 340.0, "fx": &"water_line", "color": TIDE })
	_later(windup - 0.05, func() -> void: _dash(goal, 0.34))


func _bite() -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"windup", 0.85)
	_fire(TelegraphParams.Shape.CONE, 0.85, 30.0, { "radius": 122.0, "angle_degrees": 80.0, "rotation": facing.angle(), "knockback": 280.0, "fx": &"claw", "color": TIDE })


## Abanico de chorros: los huecos entre ellos son la salida.
func _fan(amount: int) -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"roar", 1.15)
	_fan_shots(amount, 1.15)


func _fan_shots(amount: int, windup: float) -> void:
	if target == null:
		return
	var aim := global_position.direction_to(target.global_position).angle()
	for i in amount:
		_fire(TelegraphParams.Shape.LINE, windup, 20.0, { "length": 250.0, "width": 22.0, "rotation": aim + deg_to_rad(24.0) * (i - (amount - 1) * 0.5), "knockback": 160.0,
				"fx": &"water_line", "element": &"water", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": TIDE })


func _columns(amount: int) -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"roar", 1.2)
	for volley in 3:
		_later(volley * 0.55, func() -> void: _columns_at(amount))


## Una bajo cada jugador y el resto alrededor: quedarse quieto es lo único que no vale.
func _columns_at(amount: int) -> void:
	var players := _living()
	for i in amount + players.size():
		var focus: Vector2 = (players[i % players.size()] as Node2D).global_position if not players.is_empty() else global_position
		var at := focus + Vector2.from_angle(randf() * TAU) * (0.0 if i < players.size() else randf_range(48.0, 120.0))
		_fire(TelegraphParams.Shape.CIRCLE, 1.0 + 0.06 * i, 22.0, { "radius": 27.0, "position": at, "knockback": 120.0, "fx": &"column", "element": &"water",
				"damage_type": HitInfo.DamageType.ELEMENTAL, "color": TIDE })


## Marea en anillos: se cruza por el hueco entre dos olas o esquivando.
func _surge() -> void:
	_begin(&"roar", 1.2)
	for i in 4:
		var outer := 62.0 + 46.0 * i
		_fire(TelegraphParams.Shape.CIRCLE, 1.2 + 0.42 * i, 24.0, { "radius": outer, "inner": maxf(0.0, outer - 34.0), "knockback": 200.0, "fx": &"splash", "element": &"water",
				"damage_type": HitInfo.DamageType.ELEMENTAL, "color": TIDE })


## Ultimate: el agua se vuelve un campo eléctrico. La piedra seca salva.
func _electrify() -> void:
	_begin(&"roar", WARN)
	_charge_water.rpc(WARN, LIVE)
	_later(WARN / _tempo(), func() -> void: _fan_shots(3, 1.3))


@rpc("authority", "call_local", "reliable")
func _charge_water(warn: float, live: float) -> void:
	var map := GameMap.of(self)
	if map == null:
		return
	map.electrify(warn, live)
	get_tree().call_group(&"service_listener", &"warn", "¡El agua se carga! Sube a la piedra", SHOCK)
	Fx.pulse(self, PulseFx.Kind.CONVERGE, global_position, 210.0, SHOCK, warn, self, true)
	Sfx.play(&"warn", 2.0)
	if await _beat(warn):
		Fx.impact(self, &"volt", global_position, 190.0)
		Sfx.play(&"thunder", 5.0, Vector2.INF, 0.8)


@rpc("authority", "call_local", "reliable")
func _touch_down(at: Vector2) -> void:
	super(at)
	Fx.impact(self, &"splash", at, 62.0)


func _entrance() -> void:
	# Una sombra rodea las islas, el agua hierve y revienta en una columna.
	visual.hide()
	var home := global_position
	for i in 13:
		var at := home + Vector2.from_angle(TAU * i / 11.0 + 0.6) * Vector2(150.0, 118.0) * (1.0 - i / 14.0)
		Fx.debris(self, at, &"water", 14, Vector2.ZERO, 1.2, 2.0)
		Fx.pulse(self, PulseFx.Kind.RING, at, 30.0, Color("#bff6ff"), 0.6, null, true)
		if i % 4 == 0:
			Sfx.play(&"splash", -4.0, at, 0.6)
			CameraShake.shake(self, 0.14)
		if not await _beat(0.15):
			return
	visual.show()
	visual.squash(Vector2(0.6, 1.5))
	Fx.impact(self, &"column", home, 80.0)
	for i in 6:
		Fx.impact(self, &"splash", home + Vector2.from_angle(TAU * i / 6.0) * 58.0, 34.0)
