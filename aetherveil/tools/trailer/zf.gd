extends SceneTree
## Tráiler: una partida real de cuatro, cada uno en su proceso, al mismo paso (barrera por cuadro).
## -- <zona> <puesto 0..3> <carpeta>     0 es el anfitrión y el que graba
const RACES := [&"cinderforged", &"galid", &"mycelid", &"noctalid"]
const NAMES := ["Bruno", "Nira", "Hugo", "Sombra"]
const P := {
	&"grove": {"wx": 4, "hour": 0.86, "at": Vector2(470, -20), "foes": [&"sapro_beast", &"sporeling", &"sporeling", &"thorn_shaman", &"sporeling", &"ether_moth"]},
	&"cinder": {"wx": 6, "hour": 0.76, "at": Vector2(-470, -60), "foes": [&"magma_golem", &"ember_salamander", &"ember_salamander", &"bronze_guard", &"ember_salamander"]},
	&"dunes": {"wx": 5, "hour": 0.70, "at": Vector2(20, 70), "foes": [&"sand_djinn", &"dune_scorpion", &"dune_scorpion", &"dune_scorpion", &"sand_djinn"]},
	&"sunken": {"wx": 1, "hour": 0.5, "at": Vector2(290, 55), "foes": [&"coral_sentinel", &"ether_medusa", &"ether_medusa", &"ether_medusa", &"coral_sentinel"]},
	&"quartz": {"wx": 7, "hour": 0.5, "at": Vector2(-10, 20), "foes": [&"prism_golem", &"glass_wasp", &"glass_wasp", &"quartz_scorpion", &"sun_beetle"]},
}
var main: Node; var zone: StringName; var who: int; var dir: String
var n := 0; var me; var bot := "idle"; var solo := false; var keep := true; var busy_ult := 0.0
var side := 1.0; var nextdash := 1.5; var nextskill := 0.0; var turn := 0; var ults := false; var t := 0.0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); zone = StringName(a[1]); who = int(a[2]); dir = a[3]
	root.content_scale_size = Vector2i(480, 480)
	seed(7 + who); _put(0)
	process_frame.connect(_step)
	node_added.connect(func(x): if x.get_script() != null and x.get_script().get_global_name() == &"FloatingText": x.hide())
	_run()
func _put(v: int) -> void:
	var f := FileAccess.open("%s/p%d.tmp" % [dir, who], FileAccess.WRITE); f.store_32(v); f.close()
	DirAccess.rename_absolute("%s/p%d.tmp" % [dir, who], "%s/p%d" % [dir, who])
func _step() -> void:
	n += 1; t += 1.0 / 60.0
	_put(n)
	var tries := 0
	for i in 4:
		if i == who: continue
		while tries < 60000:
			var f := FileAccess.open("%s/p%d" % [dir, i], FileAccess.READ)
			if f != null and f.get_32() >= n - 1: break
			OS.delay_usec(250); tries += 1
	if who == 0 and keep:
		for p in get_nodes_in_group(&"players"):
			if not ults: p.ultimate_charge = 0.0
			if p.life_state == 0 and p.health < p.max_health() * 0.5: p.health = p.max_health()
	_bot()
func mark(name: String) -> void: print("MARCA ", name, " ", Engine.get_process_frames())
func wait(s: float) -> void: await create_timer(s, false).timeout
func hold(a: StringName, on: bool) -> void:
	if on: Input.action_press(a)
	else: Input.action_release(a)
func walk(d: Vector2) -> void:
	hold(&"move_left", d.x < -0.3); hold(&"move_right", d.x > 0.3); hold(&"move_up", d.y < -0.3); hold(&"move_down", d.y > 0.3)
func _bot() -> void:
	me = null
	for p in get_nodes_in_group(&"players"):
		if p.is_local(): me = p
	if me == null: return
	hold(&"interact", false)
	if main.ui.busy(): main.ui.close()
	if bot == "idle" or me.life_state != 0: walk(Vector2.ZERO); return
	# Alguien caído: los demás van.
	for p in get_nodes_in_group(&"players"):
		if p != me and p.life_state == 1 and who > 0:
			var gap: Vector2 = p.global_position + Vector2.from_angle(who * 2.1) * 24.0 - me.global_position
			walk(gap.normalized() if gap.length() > 8.0 else Vector2.ZERO)
			hold(&"revive", p.global_position.distance_to(me.global_position) < 34.0); return
	hold(&"revive", false)
	var best = null
	for e in get_nodes_in_group(&"enemies"):
		if e.has_method(&"dissolve") and e.is_alive() and (best == null or e.global_position.distance_to(me.global_position) < best.global_position.distance_to(me.global_position)): best = e
	if best == null or best.global_position.distance_to(me.global_position) > 420.0: walk(Vector2.ZERO); return
	var big: bool = "announced" in best
	var post: Vector2 = best.global_position + (Vector2([-84, 84, -42, 50][who], [26, 30, 78, 72][who]) if big and not alone() else Vector2(0, 74) if big else Vector2([-30, 30, -26, 28][who], [4, 2, 20, 18][who]))
	post += Vector2(sin(t * 1.1 + who), cos(t * 0.9 + who * 2)) * (14.0 if big else 6.0)
	var d: Vector2 = post - me.global_position
	walk(d.normalized() if d.length() > 9.0 else Vector2.ZERO)
	me.aim_at = best.global_position + Vector2(0, -14)
	me.aim_direction = me.global_position.direction_to(best.global_position)
	if d.length() > 130.0: return
	nextdash -= 1.0 / 60.0
	if nextdash <= 0.0 and d.length() > 26.0: nextdash = randf_range(1.6, 3.2); hold(&"dash", true); return
	hold(&"dash", false)
	if me.ultimate_charge >= 100.0: me._server_request_ultimate.rpc_id(1, me.weapon_index, best.global_position); return
	if n % 6 == who:
		if t > nextskill and me.try_use_skill([1, 3, 2, 1, 3][turn % 5]): turn += 1; nextskill = t + 2.6 + who * 0.35
		else: me.try_use_skill(0)
func gather(at: Vector2, r := 30.0) -> void:
	var i := 0
	for p in get_nodes_in_group(&"players"):
		p.server_teleport(at + Vector2.from_angle(TAU * i / 4.0 + 0.6) * r); i += 1
func tough() -> void:
	for e in get_nodes_in_group(&"enemies"):
		if e.has_method(&"dissolve"): e.max_health *= 3.0; e.health = e.max_health
func alone() -> bool: return who == 0 and not FileAccess.file_exists(dir + "/ven")
func _run() -> void:
	var save = root.get_node("SaveManager"); var prof = save.profile
	prof.adopt_race(RACES[who]); prof.player_name = NAMES[who]; prof.wake = 10
	load("res://world/day_cycle.gd").forced = P[zone].hour
	main = load("res://main.tscn").instantiate(); root.add_child(main)
	for g in load("res://progression/guides.gd").ALL: prof.seen_guides[g] = true
	await wait(0.4)
	if who == 0: main._host(zone)
	else:
		await wait(1.5)
		root.get_node("NetworkManager").join("127.0.0.1")
	while main.arena == null or get_nodes_in_group(&"players").size() < 4:
		await process_frame
		if t > 25.0: print("MARCA no entran ", get_nodes_in_group(&"players").size()); _bye(); return
	main.ui.hide(); main.ui.close()
	for x in main.find_children("*", "", true, false):
		if x.get_script() != null and x.get_script().get_global_name() == &"DamageNumbers": x.hide()
	AudioServer.set_bus_mute(maxi(0, AudioServer.get_bus_index("Music")), AudioServer.get_bus_index("Music") > 0)
	if who > 0:
		while not FileAccess.file_exists(dir + "/ven"): await process_frame
		bot = "fight"
		while t < 400.0 and not FileAccess.file_exists(dir + "/fin"): await process_frame
		_bye(); return
	await _host()
	FileAccess.open(dir + "/fin", FileAccess.WRITE).close()
	await wait(0.3); _bye()
func _bye() -> void:
	_put(99999999); quit()
func _host() -> void:
	var arena = main.arena; var run = arena.run; var W = root.get_node("WeatherManager")
	mark("dentro"); await wait(1.0)
	W.auto_rotation = false; W.change_weather(P[zone].wx, 999.0)
	run.spawning = false
	main.ui.hide(); run.spawning = true; run.open_gate()
	var ps := get_nodes_in_group(&"players")
	await wait(4.0)
	for i in 4: ps[i].server_teleport(Vector2([0, -20, 0, 20][i], [-590, -565, -555, -565][i]))
	while run.boss == null: await process_frame
	var b = run.boss
	while not main.ui.cinema.playing: await process_frame
	while main.ui.cinema.playing: await process_frame
	await wait(0.3); b.health = b.max_health * 0.4
	for i in [1, 2, 3]: ps[i].server_teleport(Vector2([0, -20, 0, 20][i], [0, -455, -436, -455][i]))
	bot = "fight"; mark("solo")
	var s := 0.0
	while s < 7.0:
		await wait(0.1); s += 0.1; b.health = b.max_health * 0.4
		for i in [1, 2, 3]: if ps[i].global_position.y < -470.0: ps[i].server_teleport(Vector2([0, -20, 0, 20][i], [0, -455, -436, -455][i]))
	keep = false; mark("cae")
	ps[0].bleedout_left = 90.0; ps[0].health = 0.0; ps[0].shield = 0.0; ps[0].life_state = 1
	s = 0.0
	while s < 4.0: await wait(0.05); s += 0.05; b._pause = 1.5; b.health = b.max_health * 0.4
	FileAccess.open(dir + "/ven", FileAccess.WRITE).close(); mark("vienen")
	for p in ps: print("MARCA puesto ", p.name, p.global_position, p.life_state)
	while ps[0].life_state == 1 and s < 14.0: await wait(0.05); s += 0.05; b._pause = 1.5; b.health = b.max_health * 0.4
	mark("levanta"); keep = true
	await wait(1.2); ults = true; mark("ultis")
	for p in ps: p.health = p.max_health(); p.add_ultimate_charge(100.0)
	s = 0.0
	while s < 2.6: await wait(0.05); s += 0.05; b.health = b.max_health * 0.3
	mark("muere"); b._die(Vector2.ZERO); ults = false
	await wait(5.0); mark("fin")
