extends RunWay
## Pantanos de Éter Negro: el agua guarda los nombres que nadie dice.
##   La campana      al tocarla el agua se aparta unos segundos y se ve la calzada. También la oyen los ahogados.
##   Las tablillas   tres nombres y tres árboles que recuerdan a quien llevaba cada uno.
##   El Espejo       cuatro dolientes; solo uno está de verdad al otro lado del agua.

const BELL := Vector2(-430, 868)
const DRY_TIME: float = 15.0
const TABLETS: Array[Vector2] = [Vector2(-120, 700), Vector2(0, 716), Vector2(120, 700)]
const TREES: Array[Vector2] = [Vector2(-190, 552), Vector2(0, 556), Vector2(190, 552)]
const NAMES: Array[String] = ["Ilo, el barquero", "Sera, la campanera", "Nuño, el de las redes"]
const VOICES: Array[String] = ["«Nunca aprendió a nadar»", "«Se quedó sorda a los treinta»", "«Siempre tenía los dedos cortados»"]
const MOURNERS: Array[Vector2] = [Vector2(-150, -64), Vector2(-58, -112), Vector2(58, -112), Vector2(150, -64)]
const LOOKS: int = 3

var _dry: float = 0.0
## Qué tablilla va a cada árbol: cambia en cada incursión. Solo lo decide el servidor; viaja en vars.
var _ghosts: Array[Sprite2D] = []


func _build() -> void:
	_rests = [Vector2(40, 1052), Vector2(0, 640), Vector2(0, -292)]
	door(&"ford_west", Vector2(-396, 716), 150.0, &"water", 0.25)
	door(&"ford_east", Vector2(396, 726), 150.0, &"water", -0.25)
	door(&"west", Vector2(-318, 524), 170.0, &"water", 1.2)
	door(&"east", Vector2(318, 524), 170.0, &"water", -1.2)
	door(&"center", Vector2(0, 330), 150.0, &"water")
	door(&"mirror", Vector2(0, -214), 150.0, &"water")
	switch(&"bell", BELL, "Tocar la campana", 0.5, 50.0)
	for i in 3:
		prop(&"name_post", TABLETS[i])
		switch(StringName("tablet%d" % i), TABLETS[i] + Vector2(0, 12), "Coger: " + NAMES[i])
		switch(StringName("tree%d" % i), TREES[i] + Vector2(0, 16), "")
	for i in MOURNERS.size():
		prop(&"mirror_mourner", MOURNERS[i], i > 1)
		switch(StringName("look%d" % i), MOURNERS[i] + Vector2(0, 12), "Tocar el agua")
		var ghost := Sprite2D.new()
		ghost.texture = load(WorldProp.FOLDER % "mirror_mourner")
		ghost.flip_v = true
		ghost.flip_h = i > 1
		ghost.position = MOURNERS[i] + Vector2(0, ghost.texture.get_height() / 2.0 - WorldProp.BELOW + 6.0)
		ghost.modulate = Color(0.5, 0.6, 0.8, 0.35)
		add_child(ghost)
		_ghosts.append(ghost)
	if multiplayer.is_server():
		vars[&"deal"] = randi() % 6
		vars[&"held"] = -1
		vars[&"true"] = randi() % MOURNERS.size()


## Qué nombre pide el árbol `tree`.
func _wanted(tree: int) -> int:
	var deal := clampi(num(&"deal"), 0, 5)
	return [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]][deal][tree]


func _used(id: StringName, _player: PlayerController) -> void:
	var text := String(id)
	var which := text.right(1).to_int()
	if id == &"bell":
		if _dry > 0.0:
			return
		_dry = DRY_TIME
		run.way_event(&"bell", 0)
		unlock(&"ford_west")
		unlock(&"ford_east")
		punish([&"wax_drowned", &"wax_drowned"], BELL)
	elif text.begins_with("tablet"):
		vars[&"held"] = which
		run.way_event(&"take", which)
		run.refresh()
	elif text.begins_with("tree") and num(&"held") >= 0:
		if _wanted(which) == num(&"held"):
			run.way_event(&"name", which)
			vars[&"held"] = -1
			unlock(StringName("named%d" % which))
			if range(3).all(func(i: int) -> bool: return is_open(StringName("named%d" % i))):
				unlock(&"west")
				unlock(&"east")
		else:
			vars[&"held"] = -1
			run.way_event(&"wrong", which)
			run.refresh()
			punish([&"reed_heron", &"reed_heron"], TREES[which])
	elif text.begins_with("look"):
		if which != num(&"true"):
			run.way_event(&"cold", which)
			punish([&"wax_drowned", &"wax_drowned"], MOURNERS[which])
		else:
			run.way_event(&"seen", which)
			vars[&"looks"] = num(&"looks") + 1
			if num(&"looks") >= LOOKS:
				unlock(&"mirror")
		var next := randi() % MOURNERS.size()
		vars[&"true"] = next if next != which else (next + 1) % MOURNERS.size()
		run.refresh()


func purified(_id: StringName) -> void:
	if run.purified.size() >= run.biome.monoliths.size():
		unlock(&"center")


func _tick(delta: float, players: Array[PlayerController]) -> void:
	if is_open(&"ford"):
		return
	# Quien cruza deja la calzada abierta para siempre.
	if near(players, Vector2(0, 610), 200.0):
		open.append(&"ford_west")
		open.append(&"ford_east")
		unlock(&"ford")
		return
	if _dry <= 0.0:
		return
	_dry -= delta
	if _dry <= 0.0:
		# Nunca se cierra encima de nadie.
		if near(players, _doors[&"ford_west"].position, 90.0) or near(players, _doors[&"ford_east"].position, 90.0):
			_dry = 1.0
			return
		lock(&"ford_west")
		lock(&"ford_east")


func ready_for_gate() -> bool:
	return is_open(&"mirror")


func objective() -> String:
	if not is_open(&"ford"):
		return "¡La calzada asoma! Cruza antes de que vuelva el agua" if is_open(&"ford_west") else "Toca la campana hundida"
	if not is_open(&"west"):
		return "Cuelga «%s» en su árbol" % NAMES[clampi(num(&"held"), 0, 2)] if num(&"held") >= 0 else "Lleva cada nombre al árbol que lo recuerda"
	if run.purified.size() >= run.biome.monoliths.size() and not run.gate_open:
		return "El Espejo: toca el reflejo que te mira (%d de %d)" % [num(&"looks"), LOOKS]
	return ""


func next_spot(_from: Vector2) -> Vector2:
	if not is_open(&"ford"):
		return Vector2(0, 610) if is_open(&"ford_west") else BELL
	if not is_open(&"west"):
		return TREES[1] if num(&"held") >= 0 else TABLETS[1]
	if run.purified.size() >= run.biome.monoliths.size() and not run.gate_open:
		return Vector2(0, -40)
	return Vector2.INF


func _shown() -> void:
	enable(&"bell", not is_open(&"ford"))
	for i in 3:
		enable(StringName("tablet%d" % i), is_open(&"ford") and num(&"held") != i and not range(3).any(func(tree: int) -> bool: return is_open(StringName("named%d" % tree)) and _wanted(tree) == i))
		var tree := StringName("tree%d" % i)
		_switches[tree].prompt = VOICES[_wanted(i)]
		enable(tree, is_open(&"ford") and not is_open(StringName("named%d" % i)))
	for i in MOURNERS.size():
		enable(StringName("look%d" % i), run.purified.size() >= run.biome.monoliths.size() and not is_open(&"mirror"))
		_ghosts[i].visible = not is_open(&"mirror")


func event(id: StringName, value: int) -> void:
	match id:
		&"bell":
			Fx.pulse(self, PulseFx.Kind.RING, BELL, 260.0, Color("#c8c89a"), 1.4, null, true)
			CameraShake.shake(self, 0.4, BELL, 600.0)
			Sfx.play(&"monolith", 2.0, BELL, 0.7)
			say(BELL - Vector2(0, 120), "El agua se aparta", Color("#8fb8b4"))
		&"take":
			Sfx.play(&"orb", 0.0, TABLETS[clampi(value, 0, 2)], 0.8)
		&"name":
			var at := TREES[clampi(value, 0, 2)]
			Fx.pulse(self, PulseFx.Kind.LEVEL_UP, at, 50.0, Color("#ff9cc4"), 1.2)
			Sfx.play(&"purify", -3.0, at, 1.2)
			say(at - Vector2(0, 90), NAMES[_wanted(clampi(value, 0, 2))], Color("#ff9cc4"))
		&"wrong":
			say(TREES[clampi(value, 0, 2)] - Vector2(0, 90), "No se llamaba así", Color("#8fb8b4"))
			Sfx.play(&"error")
		&"seen", &"cold":
			var at := MOURNERS[clampi(value, 0, MOURNERS.size() - 1)]
			Fx.impact(self, &"splash", at + Vector2(0, 16), 34.0)
			Fx.pulse(self, PulseFx.Kind.RING, at + Vector2(0, 16), 70.0, Color("#ff9cc4") if id == &"seen" else Color("#3c6078"), 0.8, null, true)
			say(at - Vector2(0, 90), "Te ha visto" if id == &"seen" else "Ahí no hay nadie", Color("#ff9cc4") if id == &"seen" else Color("#8fb8b4"))
			Sfx.play(&"orb" if id == &"seen" else &"error", 0.0, at)


func _process(delta: float) -> void:
	super(delta)
	# El de verdad sostiene la vela encendida y respira; los demás solo copian.
	for i in _ghosts.size():
		var real: bool = i == num(&"true") and run.purified.size() >= run.biome.monoliths.size()
		_ghosts[i].modulate = Color(0.5, 0.6, 0.8, 0.35).lerp(Color(1.0, 0.72, 0.86, 0.75), (0.55 + 0.45 * sin(_time * 2.2)) if real else 0.0)
		_ghosts[i].skew = 0.05 * sin(_time * 1.3 + i)


func _paint() -> void:
	if _dry > 0.0 or (is_open(&"ford_west") and not is_open(&"ford")):
		ring(BELL + Vector2(0, 6), 34.0 + 5.0 * sin(_time * 8.0), Color("#c8c89a"))
	for i in 3:
		if is_open(StringName("named%d" % i)):
			ring(TREES[i] + Vector2(0, 8), 26.0, Color("#ff9cc4"), 0.12)
