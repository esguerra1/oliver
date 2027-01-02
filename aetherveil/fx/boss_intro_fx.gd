class_name BossIntroFx
extends Node2D
## Partículas de la entrada de un jefe, en tres tiempos: salta la tierra y las motas acuden al cuerpo; con el rugido, onda
## translúcida y explosión; después flotan alrededor. Un solo nodo las dibuja todas.

const SPREAD := Vector2(60, 170)
const WAVE_TIME: float = 0.75
const WAVE_REACH: float = 230.0
const LINGER: float = 2.2
const SUN := Color("#ffdca0")
const SHAFT: float = 0.15

class Mote:
	var at: Vector2
	var velocity: Vector2
	var size: float
	var color: Color
	var life: float
	var total: float
	var spin: float

var config: BossIntro
## Alto del cuerpo: a dónde acuden.
var core: Vector2
var reveal: float = 1.9
## De dónde entra la luz, respecto a él.
var door: Vector2 = Vector2(0, 190)

var _shaft: Node2D

var _motes: Array[Mote] = []
var _age: float = 0.0
var _rubble: float = 0.0
var _burst: bool = false


static func spawn(boss: Boss, p_config: BossIntro) -> BossIntroFx:
	var fx := BossIntroFx.new()
	fx.config = p_config
	fx.position = boss.global_position
	fx.core = boss.body_center() - boss.global_position
	fx.reveal = boss.reveal_at()
	fx.door = RunDirector.GATE_AT - boss.global_position
	Fx.over(boss).add_child(fx)
	return fx


func _ready() -> void:
	_shaft = Node2D.new()
	_shaft.material = Fx.GLOW_MATERIAL
	_shaft.draw.connect(_draw_shaft)
	add_child(_shaft)


## La luz de fuera entra por la puerta abierta y llega hasta sus pies, con el polvo flotando dentro.
func _draw_shaft() -> void:
	var power := clampf(_age * 1.4, 0.0, 1.0) * clampf((reveal + 0.5 - _age) * 2.0, 0.0, 1.0)
	if power <= 0.0:
		return
	var open := 0.35 + 0.65 * (1.0 - pow(1.0 - clampf(_age * 1.1, 0.0, 1.0), 3.0))
	var feet := Vector2(0, -6)
	for i in 3:
		var near := (20.0 + i * 11.0) * open
		var far := (44.0 + i * 20.0) * open
		var tone := Color(SUN, SHAFT * power * (1.0 - i * 0.22))
		# Entera casi hasta él, y ahí se deshace.
		var mid := door.lerp(feet, 0.72)
		var wide := lerpf(near, far, 0.72)
		_shaft.draw_polygon([door + Vector2(-near, 0), door + Vector2(near, 0), mid + Vector2(wide, 0), mid - Vector2(wide, 0)], [tone, tone, tone, tone])
		_shaft.draw_polygon([mid - Vector2(wide, 0), mid + Vector2(wide, 0), feet + Vector2(far, -34), feet + Vector2(-far, -34)], [tone, tone, Color(tone, 0.0), Color(tone, 0.0)])
	for i in 18:
		var seed := i * 5.13
		var t := fposmod(seed * 0.37 + _age * (0.05 + fposmod(seed, 0.05)), 1.0)
		var at := door.lerp(feet, t) + Vector2(sin(seed + _age * 0.8) * (16.0 + 30.0 * t), 0)
		_shaft.draw_rect(Rect2(at.round(), Vector2.ONE), Color(SUN, power * (0.35 + 0.35 * sin(_age * 2.6 + seed)) * (1.0 - t * 0.6)))


## Saltarla la quita de golpe.
func stop() -> void:
	queue_free()


func _process(delta: float) -> void:
	_age += delta
	_shaft.queue_redraw()
	if _age < reveal - 0.15:
		_gather(delta)
	elif _age >= reveal and not _burst:
		_burst = true
		_explode()
	for i in range(_motes.size() - 1, -1, -1):
		var mote := _motes[i]
		mote.life -= delta
		if mote.life <= 0.0:
			_motes[i] = _motes[-1]
			_motes.pop_back()
			continue
		if _burst:
			mote.velocity *= exp(-2.4 * delta)
			mote.velocity += _drift(mote) * delta
		else:
			# Acuden en espiral, cada vez más deprisa.
			var gap := core - mote.at
			mote.velocity = mote.velocity.lerp((gap.normalized() + gap.orthogonal().normalized() * 0.5) * 120.0, 1.0 - exp(-2.2 * delta))
			if gap.length() < 9.0:
				mote.life = 0.0
		mote.at += mote.velocity * delta
	if _age > reveal + LINGER and _motes.is_empty():
		queue_free()
	queue_redraw()


## Hacia dónde tira cada tipo cuando ya va suelto.
func _drift(mote: Mote) -> Vector2:
	match config.kind:
		&"embers":
			return Vector2(sin(_age * 3.0 + mote.spin) * 20.0, -46.0)
		&"mist":
			return Vector2(26.0, -4.0)
		&"shards":
			return Vector2(0, 30.0)
	return Vector2(sin(_age * 2.0 + mote.spin) * 26.0, -14.0)


func _gather(delta: float) -> void:
	var most := config.amount * lerpf(0.35, 1.0, Settings.density)
	if _motes.size() < most and randf() < delta * most * 1.1:
		var way := Vector2.from_angle(randf() * TAU)
		_add(way * Vector2(1.0, 0.7) * randf_range(SPREAD.x, SPREAD.y), Vector2.ZERO, 2.4)
	_rubble -= delta
	if _rubble <= 0.0:
		_rubble = 0.13
		var at := global_position + Vector2.from_angle(randf() * TAU) * Vector2(1.0, 0.5) * randf_range(20.0, 62.0)
		Fx.debris(self, at, config.rubble, 4, Vector2.ZERO, 0.7, 1.0)
		Fx.debris(self, at, &"dust", 2, Vector2.ZERO, 1.0, 1.0)


func _explode() -> void:
	_motes.clear()
	var total := int(config.amount * lerpf(0.35, 1.0, Settings.density))
	for i in total:
		var way := Vector2.from_angle(TAU * i / total + randf() * 0.2)
		_add(core * 0.7 + way * 14.0, way * Vector2(1.0, 0.75) * randf_range(90.0, 330.0), randf_range(1.0, LINGER))
	for id in config.burst:
		Fx.debris(self, global_position, id, 16, Vector2.ZERO, 2.4, 40.0)
	Fx.light(self, global_position + core, config.glow, 3.6, 0.6)


func _add(at: Vector2, velocity: Vector2, life: float) -> void:
	var mote := Mote.new()
	mote.at = at
	mote.velocity = velocity
	mote.total = life
	mote.life = life
	mote.size = randf_range(8.0, 15.0) if config.kind == &"mist" else float(randi_range(1, 3))
	mote.color = config.colors.pick_random()
	mote.spin = randf() * TAU
	_motes.append(mote)


func _draw() -> void:
	if _burst and _age < reveal + WAVE_TIME:
		var t := (_age - reveal) / WAVE_TIME
		var reach := WAVE_REACH * (1.0 - pow(1.0 - t, 2.5))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.6))
		draw_circle(Vector2.ZERO, reach, Color(config.colors[0], 0.16 * (1.0 - t)))
		draw_arc(Vector2.ZERO, reach, 0, TAU, 44, Color(config.glow, 0.8 * (1.0 - t)), maxf(1.0, 7.0 * (1.0 - t)))
		draw_arc(Vector2.ZERO, reach * 0.8, 0, TAU, 40, Color(1, 1, 1, 0.35 * (1.0 - t)), 1.0)
		draw_set_transform(Vector2.ZERO)
	for mote in _motes:
		var alpha := clampf(minf(mote.life, (mote.total - mote.life) * 4.0) * 1.8, 0.0, 1.0)
		var at := mote.at.round()
		match config.kind:
			&"mist":
				draw_circle(at, mote.size, Color(mote.color, 0.10 * alpha))
				draw_circle(at, mote.size * 0.6, Color(mote.color, 0.12 * alpha))
			&"shards":
				var long := (mote.size + 2.0) * (0.6 + 0.4 * sin(_age * 6.0 + mote.spin))
				draw_colored_polygon([at + Vector2(0, -mote.size - 2.0), at + Vector2(long * 0.5 + 0.6, 0), at + Vector2(0, mote.size + 2.0), at - Vector2(long * 0.5 + 0.6, 0)], Color(mote.color, alpha))
			_:
				draw_rect(Rect2(at - Vector2.ONE, Vector2.ONE * (mote.size + 2.0)), Color(mote.color, 0.25 * alpha))
				draw_rect(Rect2(at, Vector2.ONE * mote.size), Color(mote.color, alpha))
