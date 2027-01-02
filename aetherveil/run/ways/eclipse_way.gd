extends RunWay
## Ruinas del Eclipse: la ciudad donde siempre es la misma hora.
##   La aguja    al girarla pasa la hora: a las nueve se abre poniente; a las tres, levante; a mediodía, lo que no tiene sombra.
##   La escalera la luz baja a franjas: se sube entre una y otra.
##   Las estrellas  cinco estrellas en el estanque, en orden y sin pararse.

const NEEDLE := Vector2(0, 640)
const HOURS: Array[String] = ["las seis", "las nueve", "mediodía", "las tres"]
const STARS: Array[Vector2] = [Vector2(-150, -20), Vector2(-62, -84), Vector2(20, -14), Vector2(92, -88), Vector2(160, -36)]
const STAR_REACH: float = 24.0
const STAR_TIME: float = 4.2
const STEPS := Vector2(66.0, 232.0)
const BEAM_EVERY: float = 3.2

var _star_left: float = 0.0
var _beam_left: float = 2.0
var _beam_side: int = 0


func _build() -> void:
	_rests = [Vector2(0, 745), Vector2(0, 312), Vector2(0, -292)]
	door(&"west", Vector2(-230, 622), 130.0, &"light", PI / 2.0)
	door(&"east", Vector2(230, 626), 130.0, &"light", PI / 2.0)
	door(&"feast", Vector2(-284, 254), 104.0, &"light", PI / 2.0)
	door(&"lens", Vector2(284, 248), 104.0, &"light", PI / 2.0)
	door(&"stairs", Vector2(0, 248), 190.0, &"light")
	door(&"stars", Vector2(0, -205), 110.0, &"light")
	prop(&"sundial", NEEDLE)
	switch(&"needle", NEEDLE + Vector2(0, 20), "Girar la aguja", 0.6, 50.0)


func _used(id: StringName, _player: PlayerController) -> void:
	if id != &"needle":
		return
	var hour := (num(&"hour") + 1) % HOURS.size()
	put(&"hour", hour)
	run.way_event(&"hour", hour)
	match hour:
		1: unlock(&"west")
		3: unlock(&"east")
		2:
			if not is_open(&"noon"):
				unlock(&"noon")
		0: punish([&"dusk_hound", &"dusk_hound"], NEEDLE)


func purified(id: StringName) -> void:
	unlock(id)
	if run.purified.size() >= run.biome.monoliths.size():
		unlock(&"stairs")


func _tick(delta: float, players: Array[PlayerController]) -> void:
	if not is_open(&"stars"):
		_tick_stars(delta, players)
	if players.any(func(player: PlayerController) -> bool: return absf(player.global_position.x) < 110.0 and player.global_position.y > STEPS.x - 14.0 and player.global_position.y < STEPS.y):
		_beam_left -= delta
		if _beam_left <= 0.0:
			_beam_left = BEAM_EVERY
			_beam_side = 1 - _beam_side
			for i in 3:
				(run.get_node(^"../Events") as MapEvents).strike(TelegraphParams.Shape.LINE, Vector2(-100, STEPS.x + 28.0 + 56.0 * i + 28.0 * _beam_side), 1.35, 24.0,
						{ "length": 200.0, "width": 27.0, "rotation": 0.0, "fx": &"prism_line", "element": &"fire", "color": Color("#ff5a3c"), "knockback": 110.0 })


func _tick_stars(delta: float, players: Array[PlayerController]) -> void:
	var step := num(&"star")
	if near(players, STARS[step], STAR_REACH):
		_star_left = STAR_TIME
		if step == STARS.size() - 1:
			run.way_event(&"star", step)
			unlock(&"stars")
			return
		run.way_event(&"star", step)
		put(&"star", step + 1)
	elif step > 0:
		_star_left -= delta
		if _star_left <= 0.0:
			put(&"star", 0)
			run.way_event(&"dim", 0)


func ready_for_gate() -> bool:
	return is_open(&"stars")


func objective() -> String:
	if run.purified.size() >= run.biome.monoliths.size():
		if run.gate_open:
			return ""
		return "Sube y pisa las cinco estrellas, sin pararte"
	if not is_open(&"west") and not is_open(&"east"):
		return "Gira la aguja: poniente abre a las nueve, levante a las tres"
	if not is_open(&"east") and &"feast" in run.purified:
		return "Gira la aguja hasta las tres"
	if not is_open(&"west") and &"lens" in run.purified:
		return "Gira la aguja hasta las nueve"
	return ""


func next_spot(_from: Vector2) -> Vector2:
	if run.purified.size() >= run.biome.monoliths.size() and not run.gate_open:
		return STARS[clampi(num(&"star"), 0, STARS.size() - 1)]
	if objective() != "":
		return NEEDLE
	return Vector2.INF


func _shown() -> void:
	enable(&"needle", true)
	if is_open(&"noon") and not has_node(^"Noon"):
		var chest := RunChest.create(Vector2(0, 560))
		chest.name = "Noon"
		add_child(chest)


func event(id: StringName, value: int) -> void:
	match id:
		&"hour":
			say(NEEDLE - Vector2(0, 110), "Dan %s" % HOURS[clampi(value, 0, 3)], Color("#ffd76a"))
			Fx.pulse(self, PulseFx.Kind.RING, NEEDLE, 130.0, Color("#ffd76a"), 0.9, null, true)
			Sfx.play(&"monolith", 0.0, NEEDLE, 1.2)
			CameraShake.shake(self, 0.3, NEEDLE, 420.0)
		&"star":
			var at := STARS[clampi(value, 0, STARS.size() - 1)]
			Fx.pulse(self, PulseFx.Kind.IMPACT_STAR, at, 34.0, Color("#b8c4ff"), 0.5, null, true)
			Sfx.play(&"orb", 0.0, at, 1.0 + 0.14 * value)
		&"dim":
			Sfx.play(&"error", -4.0)


func _paint() -> void:
	# La sombra de la aguja señala la hora.
	var angle := [PI / 2.0, PI, -PI / 2.0, 0.0][num(&"hour") % 4] as float
	var way := Vector2.from_angle(angle) * Vector2(1.0, 0.6)
	draw_line(NEEDLE, NEEDLE + way * 74.0, Color(0.08, 0.04, 0.12, 0.55), 7.0)
	draw_line(NEEDLE + way * 74.0, NEEDLE + way * 84.0, Color("#ffd76a"), 5.0)
	if run.purified.size() < run.biome.monoliths.size() and not is_open(&"stairs"):
		return
	var step := STARS.size() if is_open(&"stars") else num(&"star")
	for i in STARS.size():
		var lit := i < step
		if i > 0:
			draw_line(STARS[i - 1], STARS[i], Color(0.72, 0.77, 1.0, 0.7 if lit else 0.14), 2.0 if lit else 1.0)
		var beat := 1.0 + 0.2 * sin(_time * 5.0) if i == step else 1.0
		var tone := Color("#fffdf0") if lit else Color("#ffd76a") if i == step else Color(0.55, 0.58, 0.85, 0.7)
		for k in 4:
			var ray := Vector2.from_angle(k * PI / 4.0) * (13.0 if k % 2 == 0 else 6.0) * beat * Vector2(1.0, 0.7)
			draw_line(STARS[i] - ray, STARS[i] + ray, tone, 2.0)
