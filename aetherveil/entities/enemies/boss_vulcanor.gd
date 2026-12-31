class_name BossVulcanor
extends Boss
## Vulcanor, Señor de la Fragua.
##   1 (100–70%): martillazo y anillos de fuego concéntricos: hay que quedarse en el hueco entre dos.
##   2 (70–35%):  olas de lava que cruzan la arena: se atraviesan esquivando.
##   3 (<35%):    furia: además, géiseres que brotan al azar bajo los pies sin parar.

const FIRE := Color("#ff2f55")
const RING_WIDTH: float = 34.0

var _geyser_left: float = 0.0


func _think(delta: float) -> void:
	super(delta)
	if phase < 3 or state in [State.STUN, State.DEAD, State.APPEAR] or target == null:
		return
	_geyser_left -= delta
	if _geyser_left <= 0.0:
		_geyser_left = 2.3
		_geysers()


func _on_phase(new_phase: int) -> void:
	if new_phase == 2:
		_summon(&"ember_salamander", _helpers())
	_geyser_left = 2.0


func _next_attack(distance: float) -> void:
	_step += 1
	match phase:
		1:
			if _step % 2 == 1 and distance < 120.0:
				_hammer()
			else:
				_rings(_step % 4 < 2)
		2:
			match _step % 3:
				1: _waves(target.global_position)
				2: _hammer() if distance < 130.0 else _rings(false)
				0:
					_rings(true)
					_later(1.5, func() -> void: _wave(_toward(), 0.0))
		3:
			match _step % 3:
				1:
					_waves(target.global_position)
				2:
					_hammer()
					_later(1.1, func() -> void: _ring_set(randf() < 0.5, 0.9))
				0:
					_rings(randf() < 0.5)
					_later(1.5, func() -> void: _wave(_toward(), 0.0))


func _toward() -> Vector2:
	return global_position.direction_to(target.global_position) if target != null else facing


## Cargado: ocho grietas de fuego desde el yunque. Hay sitio entre una y otra.
func _charged_attack() -> void:
	var windup := _charge(&"windup", "Fragua Viva")
	var turn := randf() * TAU
	_fire(TelegraphParams.Shape.CIRCLE, windup, 44.0, { "radius": 62.0, "knockback": 380.0, "fx": &"magma", "color": FIRE })
	for i in 8:
		_fire(TelegraphParams.Shape.LINE, windup, 38.0, { "length": 240.0, "width": 34.0, "rotation": turn + TAU * i / 8.0, "knockback": 160.0, "fx": &"lava_line", "element": &"fire", "color": FIRE })


## Grietas que se abren bajo los pies de quien se aleja, una tras otra.
func reach(player: PlayerController) -> void:
	facing = global_position.direction_to(player.global_position)
	_begin(&"roar", 0.9)
	for i in 3:
		_later(0.38 * i, func() -> void:
			if is_instance_valid(player):
				_fire(TelegraphParams.Shape.CIRCLE, 0.9, 20.0, { "radius": 30.0, "position": player.global_position, "knockback": 120.0, "fx": &"geyser",
						"element": &"fire", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": FIRE }))


func _hammer() -> void:
	facing = global_position.direction_to(target.global_position)
	_begin(&"windup", 1.0)
	_fire(TelegraphParams.Shape.CIRCLE, 1.0, 34.0, { "radius": 72.0, "position": global_position + facing * 46.0, "knockback": 340.0, "fx": &"magma", "color": FIRE })
	_fire(TelegraphParams.Shape.LINE, 1.0, 22.0, { "length": 210.0, "width": 26.0, "rotation": facing.angle(), "fx": &"lava_line", "element": &"fire", "color": FIRE })


## Anillos alternos: primero los pares y luego los impares, o al revés. El hueco de uno es el sitio seguro del otro.
func _rings(odd: bool) -> void:
	_begin(&"roar", 1.25)
	_ring_set(odd, 1.25)
	_later(1.35, func() -> void: _ring_set(not odd, 1.0))


func _ring_set(odd: bool, windup: float) -> void:
	for i in 5:
		if (i % 2 == 1) != odd:
			continue
		_fire(TelegraphParams.Shape.CIRCLE, windup, 21.0, { "inner": i * RING_WIDTH, "radius": (i + 1) * RING_WIDTH, "fx": &"fire_ring",
				"element": &"fire", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": FIRE })


## Una franja ancha que avanza hacia el jugador, y otra detrás en la última fase.
func _waves(at: Vector2) -> void:
	facing = global_position.direction_to(at)
	_begin(&"windup", 1.0)
	_wave(facing, 0.0)
	if phase == 3:
		_wave(facing, 0.75)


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
		spots.append(RunDirector.BOSS_AT + Vector2.from_angle(randf() * TAU) * randf_range(20.0, 140.0))
	for at in spots:
		# Se lanzan sueltos: cortar el ataque del jefe no apaga la tierra.
		AttackRelay.of(self).fire(_params(TelegraphParams.Shape.CIRCLE, 1.5, 18.0, { "radius": 25.0, "position": at, "fx": &"geyser",
				"element": &"fire", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": FIRE }))


## Cae del cielo sobre su yunque.
func _entrance() -> void:
	visual.hide()
	for i in 5:
		var at := global_position + Vector2.from_angle(TAU * i / 5.0 - PI * 0.5) * 78.0
		Fx.impact(self, &"geyser", at, 26.0)
		if not await _beat(0.24):
			return
	visual.show()
	visual.z = 230.0
	visual.play(&"windup", 0.7)
	if not await _beat(0.84):
		return
	Fx.impact(self, &"magma", global_position, 110.0)
	CameraShake.shake(self, 1.0)


@rpc("authority", "call_local", "reliable")
func _shout() -> void:
	super()
	Fx.pulse(self, PulseFx.Kind.RING, global_position, 170.0, Color("#ff7a2e"), 0.8, null, true)
	Fx.debris(self, global_position, &"ember", 40, Vector2.ZERO, 3.0, 50.0)
