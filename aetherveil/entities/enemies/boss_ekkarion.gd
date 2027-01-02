class_name BossEkkarion
extends Boss
## Ekkarion, el que sostiene el último mediodía. Flota: se mueve por encima de todo, y su reloj manda.
##   a  Garras: dos zarpazos seguidos; en la tercera fase, tres.
##   b  Puño de la última hora: cae donde estás y la onda sale después. También salta de sombra en sombra.
##   c  Medias lunas lentas, o Las doce: las horas caen una a una, en el orden del reloj.
##   d  Sierpes de ocaso que te persiguen (fase 2) y el Ocaso: media sala y luego la otra media.
##   e  Corona: anillos alternos (fase 3).
## Cargado, el Último Mediodía: su luz lo quema todo menos la sombra de las cuatro columnas.

const SUN := Color("#ff4a2e")
const DUSK := Color("#c04cff")
## Las columnas que dan sombra (build_grove.py, CITY) y los grados que tapa cada una.
const COLUMNS: Array[Vector2] = [Vector2(-150, -760), Vector2(150, -760), Vector2(-150, -620), Vector2(150, -620)]
const SHADE: float = 30.0


func _moveset() -> Array[BossMove]:
	return [
		BossMove.make(_claws, { "far": 140.0, "cooldown": 3.0, "weight": 1.7 }),
		BossMove.make(_fist, { "near": 30.0, "cooldown": 5.5, "weight": 1.2 }),
		BossMove.make(_moons, { "near": 50.0, "cooldown": 6.0 }),
		BossMove.make(_twelve, { "cooldown": 9.0, "weight": 1.1 }),
		BossMove.make(_leap, { "near": 120.0, "cooldown": 6.5, "weight": 1.3 }),
		BossMove.make(_serpents, { "phase": 2, "cooldown": 8.0, "weight": 1.3 }),
		BossMove.make(_sunset, { "phase": 2, "cooldown": 13.0, "weight": 1.3 }),
		BossMove.make(_crown, { "phase": 3, "cooldown": 10.0, "weight": 1.4 }),
	]


func gloom() -> float:
	return 0.62 if phase >= 3 else 0.0


func _minion() -> StringName:
	return &"dusk_hound"


func _light(more: Dictionary) -> Dictionary:
	return { "fx": &"prism_line", "element": &"fire", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": SUN }.merged(more, true)


func _claws() -> void:
	_aim_at_target()
	var blows := 2 if phase < 3 else 3
	_begin(&"a", 0.8 + 0.42 * (blows - 1))
	for i in blows:
		# Cada zarpazo vuelve a apuntar: quedarse detrás de él no basta.
		_later(0.42 * i, func() -> void:
			_aim_at_target()
			_fire(TelegraphParams.Shape.CONE, 0.8, 24.0, { "radius": 124.0, "angle_degrees": 92.0, "rotation": facing.angle(), "knockback": 190.0, "fx": &"claw", "color": SUN }))


func _fist() -> void:
	_aim_at_target()
	var at := _inside(target.global_position)
	_begin(&"b", 1.1)
	_fire(TelegraphParams.Shape.CIRCLE, 1.1, 36.0, { "radius": 62.0, "position": at, "knockback": 300.0, "fx": &"quake", "color": SUN })
	for i in phase:
		_fire(TelegraphParams.Shape.CIRCLE, 1.6 + 0.42 * i, 20.0, { "inner": 74.0 + 52.0 * i, "radius": 112.0 + 52.0 * i, "position": at, "fx": &"fire_ring", "element": &"fire", "color": SUN })


func _moons() -> void:
	_aim_at_target()
	_begin(&"c", 1.0)
	for volley in phase:
		_later(1.0 + 0.55 * volley, func() -> void:
			_aim_at_target()
			_drift(fan(facing.angle(), 6 + volley, 120.0), 78.0, 18.0, { "look": &"sun", "color": Color("#ffb84a"), "life": 4.6, "radius": 7.0, "turn": [0.5, -0.5, 0.0][volley % 3] }))


## Las horas caen en orden, empezando por la que señala a su presa. Se corre con la aguja, o se cruza la que acaba de sonar.
func _twelve() -> void:
	_aim_at_target()
	_begin(&"c", 1.3)
	_recover = 1.5
	var first := facing.angle()
	var way := [-1.0, 1.0].pick_random() as float
	for i in 12:
		_later(0.15 * i, _fire.bind(TelegraphParams.Shape.LINE, 1.25, 24.0, _light({ "length": 330.0, "width": 40.0, "rotation": first + way * TAU * i / 12.0, "knockback": 90.0 })))


func _leap() -> void:
	var at := _inside(target.global_position)
	facing = global_position.direction_to(at)
	_begin(&"b", 1.0)
	_fire(TelegraphParams.Shape.CIRCLE, 1.0, 30.0, { "radius": 70.0, "position": at, "knockback": 320.0, "fx": &"quake", "color": DUSK })
	_later(0.55, func() -> void: _dash(at, maxf(0.2, _state_left), true))


## Dos sierpes que salen de él y buscan a alguien; cada mordisco cae donde vas a estar.
func _serpents() -> void:
	_aim_at_target()
	_begin(&"d", 1.0)
	_recover = 1.3
	var prey := _living()
	for snake in mini(2, maxi(1, prey.size())) + phase - 2:
		var who: PlayerController = prey[snake % prey.size()]
		for i in 7:
			_later(0.3 * i + 0.18 * snake, func() -> void:
				if is_instance_valid(who):
					_fire(TelegraphParams.Shape.CIRCLE, 0.85, 20.0, { "radius": 30.0, "position": _inside(who.global_position + who.velocity * 0.45), "fx": &"spike", "element": &"shadow", "color": DUSK, "knockback": 60.0 }))


## Media sala se apaga; luego, la otra media.
func _sunset() -> void:
	facing = Vector2.DOWN
	_begin(&"d", 1.9)
	_recover = 1.6
	_note.rpc("¡Cambia de lado!", DUSK)
	var side := -1.0 if target.global_position.x < RunDirector.LAIR.x else 1.0
	for i in 2 + int(phase >= 3):
		var half := float(RunDirector.of(self).biome.lair_width)
		_later(1.15 * i, _fire.bind(TelegraphParams.Shape.LINE, 1.9 if i == 0 else 1.15, 34.0, { "position": Vector2(side * half * 0.5, RunDirector.LAIR.y - 250.0), "length": 500.0, "width": half, "rotation": PI * 0.5,
				"fx": &"lava_line", "element": &"shadow", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": DUSK }))
		side = -side


func _crown() -> void:
	_begin(&"e", 1.25)
	var odd := randf() < 0.5
	for step in 3:
		_later(1.0 * step, func() -> void:
			for i in 6:
				if (i + step) % 2 == int(odd):
					_fire(TelegraphParams.Shape.CIRCLE, 1.2, 24.0, { "inner": i * 42.0, "radius": (i + 1) * 42.0, "fx": &"fire_ring", "element": &"fire", "damage_type": HitInfo.DamageType.ELEMENTAL, "color": SUN }))


## Todo arde menos la sombra de cada columna, vista desde él.
func _charged_attack() -> void:
	facing = Vector2.DOWN
	var windup := _charge(&"e", "Último Mediodía")
	_note.rpc("¡Tras una columna!", Color("#ffd76a"))
	var ways: Array = COLUMNS.map(func(at: Vector2) -> float: return fposmod(global_position.angle_to_point(at), TAU))
	ways.sort()
	for i in ways.size():
		var gap: float = (ways[(i + 1) % ways.size()] - ways[i]) + (TAU if i == ways.size() - 1 else 0.0)
		var open := gap - deg_to_rad(SHADE)
		if open > 0.12:
			_fire(TelegraphParams.Shape.CONE, windup, 46.0, { "radius": 480.0, "angle_degrees": rad_to_deg(open), "rotation": ways[i] + gap * 0.5, "knockback": 200.0, "fx": &"zenith", "element": &"fire",
					"damage_type": HitInfo.DamageType.ELEMENTAL, "color": Color("#ffb02e") })


func reach(player: PlayerController) -> void:
	facing = global_position.direction_to(player.global_position)
	_begin(&"c", 0.85)
	for i in 3:
		_later(0.34 * i, func() -> void:
			if is_instance_valid(player):
				_fire(TelegraphParams.Shape.LINE, 0.85, 22.0, _light({ "length": 420.0, "width": 26.0, "rotation": global_position.direction_to(player.global_position + player.velocity * 0.25).angle() })))


## Las doce luces del reloj se apagan una a una; con la última, despierta.
func _entrance() -> void:
	_wake_up(0.0)
	for i in 12:
		var at := global_position + Vector2.from_angle(TAU * i / 12.0 - PI * 0.5) * Vector2(128, 86)
		Fx.light(self, at, Color("#ffb84a"), 1.2, 0.3)
		Fx.debris(self, at, &"gold", 5, Vector2.ZERO, 0.8, 6.0)
		if not await _beat(reveal_at() / 13.0):
			return
