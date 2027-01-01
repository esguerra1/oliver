class_name BossVulcanor
extends Boss
## Vulcanor, Señor de la Fragua.
##   a  Martillazo: círculo delante y grieta. Con furia, tres grietas.
##   b  Anillos de fuego: hay que quedarse en el hueco entre dos y cambiarse al otro.
##   c  Ola de lava: cruza la arena y se atraviesa esquivando. Con furia, dos.
##   d  Ascuas: abanico de brasas lentas. Con furia, dos tandas.
##   e  Salto de yunque: cae sobre ti y deja una cruz de fuego.
## Con furia, además, brotan géiseres por toda la fragua.

const FIRE := Color("#ff2f55")
const RING_WIDTH: float = 34.0

var _geyser_left: float = 0.0


func _think(delta: float) -> void:
	super(delta)
	if phase < 2 or state in [State.STUN, State.DEAD, State.APPEAR] or target == null:
		return
	_geyser_left -= delta
	if _geyser_left <= 0.0:
		_geyser_left = 3.4
		_geysers()


func _moveset() -> Array[BossMove]:
	return [
		BossMove.make(_hammer, { "far": 130.0, "cooldown": 3.0, "weight": 1.7 }),
		BossMove.make(func() -> void: _rings(randf() < 0.5), { "far": 180.0, "cooldown": 7.5, "weight": 1.2 }),
		BossMove.make(_waves, { "near": 40.0, "cooldown": 7.0 }),
		BossMove.make(_embers, { "near": 50.0, "cooldown": 6.0 }),
		BossMove.make(func() -> void: _jump(target.global_position), { "near": 95.0, "cooldown": 6.0, "weight": 1.4 }),
	]


func _on_phase() -> void:
	_geyser_left = 3.0


func _minion() -> StringName:
	return &"ember_salamander"


func _toward() -> Vector2:
	return global_position.direction_to(target.global_position) if target != null else facing


## Cargado: ocho grietas de fuego desde el yunque. Hay sitio entre una y otra.
func _charged_attack() -> void:
	var windup := _charge(&"a", "Fragua Viva")
	var turn := randf() * TAU
	_fire(TelegraphParams.Shape.CIRCLE, windup, 44.0, { "radius": 62.0, "knockback": 380.0, "fx": &"magma", "color": FIRE })
	for i in 8:
		_fire(TelegraphParams.Shape.LINE, windup, 38.0, { "length": 240.0, "width": 34.0, "rotation": turn + TAU * i / 8.0, "knockback": 160.0, "fx": &"lava_line", "element": &"fire", "color": FIRE })


## Grietas que se abren bajo los pies de quien se aleja, una tras otra.
func reach(player: PlayerController) -> void:
	facing = global_position.direction_to(player.global_position)
	_begin(&"d", 0.9)
	for i in 3:
		_later(0.38 * i, func() -> void:
			if is_instance_valid(player):
				_fire(TelegraphParams.Shape.CIRCLE, 0.9, 20.0, { "radius": 30.0, "position": player.global_position, "knockback": 120.0, "fx": &"geyser",
						"element": &"fire", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": FIRE }))


func _hammer() -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"a", 1.0)
	_fire(TelegraphParams.Shape.CIRCLE, 1.0, 34.0, { "radius": 72.0, "position": global_position + facing * 46.0, "knockback": 340.0, "fx": &"magma", "color": FIRE })
	for turn: float in [0.0] if phase == 1 else [-0.6, 0.0, 0.6]:
		_fire(TelegraphParams.Shape.LINE, 1.0, 22.0, { "length": 210.0, "width": 26.0, "rotation": facing.angle() + turn, "fx": &"lava_line", "element": &"fire", "color": FIRE })


func _embers() -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"d", 0.95)
	for volley in phase:
		_later(0.95 + 0.6 * volley, func() -> void:
			_drift(fan(_toward().angle(), 6 + volley, 92.0), 74.0, 16.0, { "look": &"ember", "color": Color("#ff5a3c"), "life": 3.8, "radius": 6.5 }))


## Cae sobre ti y la cruz de fuego sale después: se ve venir.
func _jump(to: Vector2) -> void:
	var at := _inside(to)
	facing = global_position.direction_to(at)
	_begin(&"e", 1.05)
	_recover = 1.0
	_fire(TelegraphParams.Shape.CIRCLE, 1.05, 30.0, { "radius": 60.0, "position": at, "knockback": 320.0, "fx": &"magma", "color": FIRE })
	var turn := randf() * TAU
	var arms := 4 if phase == 1 else 6
	for i in arms:
		_fire(TelegraphParams.Shape.LINE, 1.6, 20.0, { "length": 190.0, "width": 24.0, "position": at, "rotation": turn + TAU * i / arms, "fx": &"lava_line", "element": &"fire", "color": FIRE })
	_later(0.55, func() -> void: _dash(at, maxf(0.2, _state_left), true))


## Anillos alternos: primero los pares y luego los impares, o al revés. El hueco de uno es el sitio seguro del otro.
func _rings(odd: bool) -> void:
	_begin(&"b", 1.25)
	_ring_set(odd, 1.25)
	_later(1.35, func() -> void: _ring_set(not odd, 1.0))


func _ring_set(odd: bool, windup: float) -> void:
	for i in 5:
		if (i % 2 == 1) != odd:
			continue
		_fire(TelegraphParams.Shape.CIRCLE, windup, 21.0, { "inner": i * RING_WIDTH, "radius": (i + 1) * RING_WIDTH, "fx": &"fire_ring",
				"element": &"fire", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": FIRE })


## Una franja ancha que avanza hacia el jugador, y otra detrás con furia.
func _waves() -> void:
	facing = _toward()
	_begin(&"c", 1.0)
	for i in phase:
		_wave(facing, 0.8 * i)


func _wave(way: Vector2, delay: float) -> void:
	var side := way.orthogonal()
	for i in 10:
		_fire(TelegraphParams.Shape.LINE, 1.0 + delay + i * 0.15, 20.0, { "length": 250.0, "width": 24.0, "rotation": side.angle(),
				"position": global_position + way * (40.0 + i * 26.0) - side * 125.0, "fx": &"lava_wave", "element": &"fire", "color": FIRE, "knockback": 60.0 })


func _geysers() -> void:
	var spots: Array[Vector2] = []
	for player: Node2D in _living():
		spots.append(player.global_position)
	for i in 3:
		spots.append(_inside(RunDirector.LAIR + Vector2.from_angle(randf() * TAU) * randf_range(20.0, 230.0)))
	for at in spots:
		# Se lanzan sueltos: cortar el ataque del jefe no apaga la tierra.
		AttackRelay.of(self).fire(_params(TelegraphParams.Shape.CIRCLE, 1.5, 18.0, { "radius": 25.0, "position": at, "fx": &"geyser",
				"element": &"fire", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": FIRE }))


## Revientan cinco géiseres a su alrededor y se levanta del yunque.
func _entrance() -> void:
	_wake_up(0.0)
	for i in 5:
		if not await _beat(0.3):
			return
		Fx.impact(self, &"geyser", global_position + Vector2.from_angle(TAU * i / 5.0 - PI * 0.5) * 78.0, 24.0)


@rpc("authority", "call_local", "reliable")
func _shout() -> void:
	super()
	Fx.pulse(self, PulseFx.Kind.RING, global_position, 170.0, Color("#ff7a2e"), 0.8, null, true)
	Fx.debris(self, global_position, &"ember", 40, Vector2.ZERO, 3.0, 50.0)
