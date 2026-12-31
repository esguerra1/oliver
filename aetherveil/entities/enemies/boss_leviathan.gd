class_name BossLeviathan
extends Boss
## Leviatán de Sal, la marea que recuerda. Todo su santuario está inundado menos siete islas de piedra.
##   a  Mordisco: abanico corto.
##   b  Abanico de agua: chorros; los huecos entre ellos son la salida. Con furia, dos tandas.
##   c  Embestida: carga en línea recta. Con furia, dos seguidas.
##   d  Llamada de la marea: columnas donde pisas o marea en anillos. Con furia electrifica el agua: sube a una isla.
##   e  Coletazo: barre a su alrededor y suelta burbujas lentas.

## Rojo coral: sobre tanto azul, el peligro tiene que saltar a la vista.
const TIDE := Color("#ff4f72")
const SHOCK := Color("#ffe14a")
## Segundos de aviso y de descarga del agua.
const WARN: float = 1.9
const LIVE: float = 2.6


func _moveset() -> Array[BossMove]:
	return [
		BossMove.make(_bite, { "far": 112.0, "cooldown": 3.0, "weight": 1.6 }),
		BossMove.make(func() -> void: _fan(5), { "near": 40.0, "cooldown": 6.0 }),
		BossMove.make(func() -> void:
			if phase == 1:
				_rush_on()
			else:
				_double_charge(), { "near": 70.0, "cooldown": 5.0, "weight": 1.5 }),
		BossMove.make(func() -> void: _columns(3 if phase == 1 else 4), { "near": 50.0, "cooldown": 8.0 }),
		BossMove.make(_surge, { "cooldown": 9.0, "weight": 0.8 }),
		BossMove.make(_electrify, { "phase": 2, "cooldown": 15.0, "weight": 2.0 }),
		BossMove.make(_tail, { "far": 105.0, "cooldown": 5.5, "weight": 1.3 }),
	]


func _on_phase() -> void:
	WeatherManager.change_weather(WeatherManager.WeatherType.STORM, 90.0)


func _minion() -> StringName:
	return &"ether_medusa"


## Barrido redondo y, detrás, burbujas que se alejan despacio.
func _tail() -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"e", 1.0)
	_recover = 1.0
	_fire(TelegraphParams.Shape.CIRCLE, 1.0, 28.0, { "radius": 88.0, "knockback": 360.0, "fx": &"splash", "color": TIDE })
	_later(1.05, func() -> void:
		_drift(fan(randf() * TAU, 7 if phase == 1 else 12, 360.0), 58.0, 15.0, { "look": &"water", "color": Color("#ff6f8f"), "life": 3.6, "radius": 7.0 }))


## Dos cargas seguidas, la segunda más rápida.
func _double_charge() -> void:
	_rush_on()
	_later(1.9, func() -> void: _rush_on(0.85))


## Cargado: una pared de agua lo barre todo menos el corro que queda a sus pies. Hay que acercarse.
func _charged_attack() -> void:
	var windup := _charge(&"d", "Gran Marea, acércate")
	_fire(TelegraphParams.Shape.CIRCLE, windup, 42.0, { "radius": 300.0, "inner": 82.0, "knockback": 260.0, "fx": &"splash", "element": &"water", "color": TIDE })


## Columnas rápidas justo donde pisa quien se aleja.
func reach(player: PlayerController) -> void:
	facing = global_position.direction_to(player.global_position)
	_begin(&"d", 0.85)
	for i in 3:
		_later(0.4 * i, func() -> void:
			if is_instance_valid(player):
				_fire(TelegraphParams.Shape.CIRCLE, 0.85, 20.0, { "radius": 29.0, "position": player.global_position, "knockback": 120.0, "fx": &"column", "element": &"water",
						"damage_type": HitInfo.DamageType.ELEMENTAL, "color": TIDE }))


## Carga: la franja marca justo por dónde pasa. Nunca sale de su arena.
func _rush_on(windup: float = 1.05) -> void:
	if target == null:
		return
	facing = global_position.direction_to(target.global_position)
	var goal := _inside(target.global_position + facing * 60.0)
	var way := goal - global_position
	if way.length() < 40.0:
		_bite()
		return
	facing = way.normalized()
	_begin(&"c", windup)
	_fire(TelegraphParams.Shape.LINE, windup, 32.0, { "length": way.length() + 46.0, "width": 54.0, "rotation": facing.angle(), "knockback": 340.0, "fx": &"water_line", "color": TIDE })
	_later(windup - 0.05, func() -> void: _dash(goal, 0.34))


func _bite() -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"a", 0.85)
	_fire(TelegraphParams.Shape.CONE, 0.85, 30.0, { "radius": 122.0, "angle_degrees": 80.0, "rotation": facing.angle(), "knockback": 280.0, "fx": &"claw", "color": TIDE })


## Abanico de chorros: los huecos entre ellos son la salida.
func _fan(amount: int) -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"b", 1.15)
	_fan_shots(amount, 1.15)
	if phase > 1:
		_later(0.95, func() -> void: _fan_shots(amount - 1, 1.0))


func _fan_shots(amount: int, windup: float) -> void:
	if target == null:
		return
	var aim := global_position.direction_to(target.global_position).angle()
	for i in amount:
		_fire(TelegraphParams.Shape.LINE, windup, 20.0, { "length": 250.0, "width": 22.0, "rotation": aim + deg_to_rad(24.0) * (i - (amount - 1) * 0.5), "knockback": 160.0,
				"fx": &"water_line", "element": &"water", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": TIDE })


func _columns(amount: int) -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"d", 1.2)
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
	_begin(&"d", 1.2)
	for i in 4:
		var outer := 62.0 + 46.0 * i
		_fire(TelegraphParams.Shape.CIRCLE, 1.2 + 0.42 * i, 24.0, { "radius": outer, "inner": maxf(0.0, outer - 34.0), "knockback": 200.0, "fx": &"splash", "element": &"water",
				"damage_type": HitInfo.DamageType.ELEMENTAL, "color": TIDE })


## Ultimate: el agua se vuelve un campo eléctrico. La piedra seca salva.
func _electrify() -> void:
	_begin(&"d", WARN)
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
	Sfx.play(&"salt_leviathan_charge", 3.0)
	if await _beat(warn):
		Fx.impact(self, &"volt", global_position, 190.0)
		Sfx.play(&"thunder", 2.0)


@rpc("authority", "call_local", "reliable")
func _touch_down(at: Vector2) -> void:
	super(at)
	Fx.impact(self, &"splash", at, 62.0)


## Una sombra rodea las islas, el agua hierve y revienta en una columna.
func _entrance() -> void:
	_wake_up(0.7)
	var home := global_position
	for i in 6:
		var at := home + Vector2.from_angle(TAU * i / 5.0 + 0.6) * Vector2(150.0, 118.0) * (1.0 - i / 6.5)
		Fx.debris(self, at, &"water", 14, Vector2.ZERO, 1.2, 2.0)
		Fx.pulse(self, PulseFx.Kind.RING, at, 30.0, Color("#bff6ff"), 0.6, null, true)
		if i % 3 == 0:
			Sfx.play(&"splash", -4.0, at, 0.6)
		if not await _beat(0.12):
			return
	Fx.impact(self, &"column", home, 70.0)
