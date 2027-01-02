extends RunWay
## Cumbres Escarchadas: subir, y no soltarse.
##   El risco      la ventisca avisa y barre: quien no está en un poste de la cuerda roja sale despedido y se hiela.
##   El recuento   los faroles del patio se encienden como se contaba a los presos; hay que repetirlo.
##   Los tornos    dos a la vez levantan la reja. A solas, el torno aguanta un poco.

const POSTS: Array[Vector2] = [Vector2(-380, 866), Vector2(-232, 690), Vector2(16, 724), Vector2(244, 620), Vector2(420, 672), Vector2(250, 448), Vector2(-20, 500), Vector2(-240, 380)]
const SHELTER: float = 40.0
const GUST_EVERY: float = 7.5
const GUST_WARN: float = 1.9
const GUST_TIME: float = 1.2
const GUST_PUSH: float = 620.0
const GUST_HURT: float = 0.16
const LAMPS: Array[Vector2] = [Vector2(-120, 74), Vector2(-50, 138), Vector2(36, 138), Vector2(104, 74)]
const START := Vector2(-8, 92)
## Cuántos faroles tiene cada vuelta del recuento.
const ROUNDS: Array[int] = [3, 4, 5]
const BLINK: float = 0.62
const WINCHES: Array[Vector2] = [Vector2(-120, -150), Vector2(120, -150)]
const HOLD_TOGETHER: float = 3.5
const HOLD_ALONE: float = 11.0

var _gust_left: float = 4.0
var _blow: float = 0.0
var _warn: float = 0.0
var _side: float = 1.0
## Lo que se está enseñando: cuánto lleva, y qué farol va en cada paso (en base 4 dentro de vars.call).
var _showing: float = -1.0
var _shown_lamps: int = 0
var _lamps: Array[WorldProp] = []
var _winch_left: float = 0.0
var _flash: Dictionary[int, float] = {}


func _build() -> void:
	_rests = [Vector2(-40, 1040), Vector2(440, 600), Vector2(-10, 190), Vector2(0, -292)]
	door(&"count", Vector2(232, 62), 124.0, &"bars", PI / 2.0)
	door(&"yard", Vector2(0, -42), 130.0, &"bars")
	door(&"reja", Vector2(0, -246), 130.0, &"bars")
	switch(&"call", START, "Escuchar el recuento", 0.4)
	for i in LAMPS.size():
		_lamps.append(prop(&"cell_lamp", LAMPS[i], i > 1))
		switch(StringName("lamp%d" % i), LAMPS[i] + Vector2(0, 10), "Contar", 0.0, 30.0)
	for i in 2:
		prop(&"winch", WINCHES[i], i == 0)
		switch(StringName("winch%d" % i), WINCHES[i] + Vector2(0, 12), "Girar el torno", 0.9)


func _pick(step: int) -> int:
	return (num(&"order") >> (step * 2)) & 3


func _used(id: StringName, _player: PlayerController) -> void:
	var which := String(id).right(1).to_int()
	if id == &"call":
		var order := 0
		var before := -1
		for i in ROUNDS[-1]:
			var lamp := randi() % 4
			if lamp == before:
				lamp = (lamp + 1) % 4
			before = lamp
			order |= lamp << (i * 2)
		vars[&"order"] = order
		vars[&"step"] = 0
		vars[&"round"] = 0
		run.refresh()
		run.way_event(&"show", ROUNDS[0])
	elif String(id).begins_with("lamp"):
		if not vars.has(&"order") or _showing >= 0.0:
			return
		run.way_event(&"lamp", which)
		if _pick(num(&"step")) != which:
			vars.erase(&"order")
			run.refresh()
			run.way_event(&"wrong", which)
			punish([&"bound_ones", &"bound_ones"], START)
			return
		vars[&"step"] = num(&"step") + 1
		if num(&"step") >= ROUNDS[num(&"round")]:
			vars[&"step"] = 0
			vars[&"round"] = num(&"round") + 1
			if num(&"round") >= ROUNDS.size():
				vars.erase(&"order")
				unlock(&"count")
				run.way_event(&"counted", 0)
				return
			run.refresh()
			run.way_event(&"show", ROUNDS[num(&"round")])
			return
		run.refresh()
	elif String(id).begins_with("winch"):
		run.way_event(&"winch", which)
		if num(&"winch") == 2 - which:                       # ya estaba girado el otro
			vars[&"winch"] = 0
			unlock(&"reja")
			return
		_winch_left = HOLD_ALONE if get_tree().get_node_count_in_group(&"players") < 2 else HOLD_TOGETHER
		put(&"winch", which + 1)


func purified(_id: StringName) -> void:
	if run.purified.size() >= run.biome.monoliths.size():
		unlock(&"yard")


func _on_ridge(player: PlayerController) -> bool:
	return player.global_position.y > 360.0 and player.global_position.y < 850.0


func _sheltered(at: Vector2) -> bool:
	return POSTS.any(func(post: Vector2) -> bool: return post.distance_to(at) < SHELTER)


func _tick(delta: float, players: Array[PlayerController]) -> void:
	if num(&"winch") > 0:
		_winch_left -= delta
		if _winch_left <= 0.0:
			put(&"winch", 0)
			run.way_event(&"slip", 0)
	if not players.any(_on_ridge):
		_gust_left = maxf(_gust_left, 2.5)
		return
	_gust_left -= delta
	if _gust_left <= 0.0:
		_gust_left = GUST_EVERY
		run.way_event(&"gust", randi() % 2)


func ready_for_gate() -> bool:
	return is_open(&"reja")


func objective() -> String:
	if run.purified.is_empty() and not is_open(&"count"):
		return "Sube por el risco: agárrate a los postes cuando sople"
	if not is_open(&"count"):
		return "Repite el recuento: farol %d de %d" % [num(&"step") + 1, ROUNDS[clampi(num(&"round"), 0, 2)]] if vars.has(&"order") else "El patio: escucha el recuento y repítelo"
	if run.purified.size() >= run.biome.monoliths.size() and not run.gate_open:
		return "¡El otro torno, rápido!" if num(&"winch") > 0 else "Gira los dos tornos casi a la vez"
	return ""


func next_spot(_from: Vector2) -> Vector2:
	if run.purified.is_empty():
		return Vector2.INF
	if not is_open(&"count"):
		return START
	if run.purified.size() >= run.biome.monoliths.size() and not run.gate_open:
		return WINCHES[1] if num(&"winch") == 1 else WINCHES[0]
	return Vector2.INF


func _shown() -> void:
	var counted := is_open(&"count")
	enable(&"call", not counted and not vars.has(&"order"))
	for i in LAMPS.size():
		enable(StringName("lamp%d" % i), not counted and vars.has(&"order"))
	for i in 2:
		enable(StringName("winch%d" % i), not is_open(&"reja") and num(&"winch") != i + 1)


func event(id: StringName, value: int) -> void:
	match id:
		&"gust":
			_side = 1.0 if value == 0 else -1.0
			_warn = GUST_WARN
			Sfx.play(&"warn", -4.0)
			get_tree().call_group(&"service_listener", &"warn", "¡Ventisca! Agárrate a un poste", Color("#aadcee"))
		&"show":
			_showing = -0.5
			_shown_lamps = clampi(value, 1, ROUNDS[-1])
		&"lamp":
			_flash[clampi(value, 0, 3)] = 0.45
			Sfx.play(&"orb", 0.0, LAMPS[clampi(value, 0, 3)], 0.7 + 0.2 * value)
		&"wrong":
			say(START - Vector2(0, 60), "Sobra uno", Color("#ff6a52"))
			Sfx.play(&"error")
			CameraShake.shake(self, 0.4, START, 400.0)
		&"counted":
			say(START - Vector2(0, 60), "Están todos", Color("#aadcee"))
			Sfx.play(&"purify", -2.0, START)
		&"winch":
			var at := WINCHES[clampi(value, 0, 1)]
			Fx.debris(self, at, &"stone", 12, Vector2.ZERO, 1.2, 20.0)
			Sfx.play(&"gate", -6.0, at, 1.5)
		&"slip":
			say(Vector2(0, -190), "El torno se suelta", Color("#ff6a52"))
			Sfx.play(&"error")


func _process(delta: float) -> void:
	super(delta)
	for i in LAMPS.size():
		_flash[i] = maxf(0.0, _flash.get(i, 0.0) - delta)
	if _showing > -1.0:
		var before := floori(_showing / BLINK)
		_showing += delta
		var step := floori(_showing / BLINK)
		if step >= _shown_lamps:
			_showing = -1.0
		elif step != before and step >= 0:
			_flash[_pick(step)] = BLINK * 0.7
			Sfx.play(&"orb", 0.0, LAMPS[_pick(step)], 0.7 + 0.2 * _pick(step))
	for i in LAMPS.size():
		_lamps[i].set_lit(1.0 if is_open(&"count") or _flash[i] > 0.0 else 0.12)
	_blow_on(delta)


## Cada pantalla empuja a su propio jugador.
func _blow_on(delta: float) -> void:
	if _warn > 0.0:
		_warn -= delta
		if _warn <= 0.0:
			_blow = GUST_TIME
			CameraShake.shake(self, 0.4)
			Sfx.play(&"rumble", -2.0)
			var me := PlayerController.local(self)
			if me != null and _on_ridge(me) and not _sheltered(me.global_position) and not me.is_invulnerable() and me.life_state == PlayerController.LifeState.ALIVE:
				me._server_apply_damage.rpc_id(1, me.max_health() * GUST_HURT, HitInfo.DamageType.ELEMENTAL, "", me.global_position)
		return
	if _blow <= 0.0:
		return
	_blow -= delta
	var me := PlayerController.local(self)
	if me != null and _on_ridge(me) and not _sheltered(me.global_position) and me.life_state == PlayerController.LifeState.ALIVE:
		me.push(Vector2(_side, 0.12) * GUST_PUSH * delta)


func _paint() -> void:
	var me := PlayerController.local(self)
	if me != null and _on_ridge(me):
		var tense := _warn > 0.0 or _blow > 0.0
		for post in POSTS:
			ring(post, SHELTER - 4.0, Color("#ff9a7a") if tense else Color(0.85, 0.3, 0.28, 0.5), (0.16 + 0.1 * sin(_time * 12.0)) if tense else 0.0)
		if tense:
			var middle := me.global_position
			var power := 1.0 if _blow > 0.0 else 0.35
			for i in 46:
				var u := fposmod(i * 0.377 + _time * (2.6 if _blow > 0.0 else 0.7) * _side, 1.0) - 0.5
				var at := middle + Vector2(u * 560.0, fposmod(i * 71.0, 300.0) - 150.0 + 6.0 * sin(i + _time * 3.0))
				draw_line(at, at + Vector2(_side * (20.0 + 46.0 * power), 4.0), Color(0.92, 0.97, 1.0, 0.25 + 0.5 * power), 1.0)
	if not is_open(&"count"):
		for i in LAMPS.size():
			if _flash.get(i, 0.0) > 0.0:
				ring(LAMPS[i] + Vector2(0, 4), 22.0, Color("#ffd05c"), 0.25)
	if num(&"winch") > 0:
		ring(WINCHES[2 - num(&"winch")] + Vector2(0, 6), 30.0 + 4.0 * sin(_time * 9.0), Color("#ffd05c"), 0.12)
