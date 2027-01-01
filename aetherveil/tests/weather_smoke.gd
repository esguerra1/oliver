extends Node
## Prueba del clima con tres procesos: anfitrión, cliente y uno que entra tarde (--late).
##   godot --headless --path . res://tests/weather_smoke.tscn -- --host --race=cinderforged
##   godot --headless --path . res://tests/weather_smoke.tscn -- --join=127.0.0.1 --race=galid [--late]

const W := WeatherManager.WeatherType

var main: Main
var fails: int = 0
var who: String = "anfitrión"
var changes: Array[int] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var late := "--late" in args
	who = "tardío" if late else "anfitrión" if "--host" in args else "cliente"
	get_tree().create_timer(45.0).timeout.connect(func() -> void: check(false, "tiempo agotado"); _finish())
	WeatherManager.weather_changed.connect(func(w: WeatherManager.WeatherType) -> void: changes.append(w))
	WeatherManager.auto_rotation = false
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	if "--host" in OS.get_cmdline_user_args():
		main.arena.run.spawning = false # sin enemigos de por medio
	await until(func() -> bool: return me() != null, "entra a la partida")
	if late:
		await wait(0.3)
		check(WeatherManager.current == W.SNOW, "quien entra tarde recibe el clima vigente")
		check(is_equal_approx(WeatherManager.snow, 1.0), "y lo ve ya asentado, sin transición")
	elif who == "anfitrión":
		await _host()
	else:
		await _client()
	_finish()


func _host() -> void:
	await until(func() -> bool: return get_tree().get_nodes_in_group(&"players").size() == 2, "entra el cliente")
	await wait(1.0)
	WeatherManager.change_weather(W.RAIN)
	await wait(0.6)
	var galid: PlayerController = get_tree().get_nodes_in_group(&"players").filter(func(p: PlayerController) -> bool: return p != me())[0]
	galid.health = 50.0
	galid.heal(20.0)
	check(is_equal_approx(galid.health, 73.0), "lluvia: +15%% de curación al Gálido (%s)" % galid.health)
	var dummy: TrainingDummy = main.arena.get_node(^"Entities/Dummy")
	var hit := HitInfo.new()
	hit.damage = 100.0
	hit.element = &"prismatic"
	dummy.receive_hit(hit)
	check(is_equal_approx(dummy.health, 185.0), "lluvia: +15%% de daño prismático (%s)" % dummy.health)
	WeatherManager.change_weather(W.SNOW)
	check(WeatherManager.speed_multiplier(&"cinderforged") == 1.0, "nieve: el Cinderforged no se ralentiza")
	await until(func() -> bool: return get_tree().get_nodes_in_group(&"players").size() == 3, "entra el tercero", 12.0)
	await until(func() -> bool: return get_tree().get_nodes_in_group(&"players").size() == 2, "se va el tercero", 12.0)
	# Tormenta: un rayo dirigido y luego la cadencia automática.
	WeatherManager.change_weather(W.STORM)
	var storm: StormLightning = main.arena.get_node(^"WeatherController/StormLightning")
	var bolts := [0]
	main.arena.get_node(^"FxLayer").child_entered_tree.connect(func(n: Node) -> void: if n is TelegraphedAttack: bolts[0] += 1)
	me().global_position = dummy.global_position + Vector2(-20, 0)
	await wait(0.2)
	var life := me().health
	var before := dummy.health
	storm.strike(dummy.global_position)
	await wait(1.7)
	check(dummy.health == before - 35.0, "el rayo daña al enemigo (%s)" % (before - dummy.health))
	check(me().health == life - 35.0, "el rayo daña al jugador (%s)" % (life - me().health))
	check(is_equal_approx(WeatherManager.ether_echo_rate(), 1.25), "tormenta: Eco de Éter +25%")
	await wait(6.6)
	check(bolts[0] == 2, "a los 8 s cae un rayo automático (%d en total)" % bolts[0])
	# Rotación automática.
	WeatherManager.duration_range = Vector2(0.2, 0.2)
	WeatherManager.auto_rotation = true
	WeatherManager.change_weather(W.CLEAR)
	await until(func() -> bool: return WeatherManager.current != W.CLEAR, "la rotación cambia el clima sola")
	await wait(1.0)


func _client() -> void:
	await until(func() -> bool: return WeatherManager.current == W.RAIN, "llega la lluvia del servidor")
	check(WeatherManager.rain < 0.3, "la transición empieza desde cero")
	WeatherManager.change_weather(W.STORM)
	await wait(0.2)
	check(WeatherManager.current != W.STORM, "un cliente no puede cambiar el clima")
	await until(func() -> bool: return WeatherManager.current == W.SNOW, "llega la nieve")
	Input.action_press(&"move_left")
	await wait(0.5)
	check(is_equal_approx(me().velocity.length(), me().base_speed * 0.9), "nieve: 10%% más lento (%s)" % me().velocity.length())
	Input.action_release(&"move_left")
	await until(func() -> bool: return WeatherManager.current == W.STORM, "llega la tormenta", 25.0)
	await until(func() -> bool: return main.arena.get_node(^"FxLayer").get_children().any(func(n: Node) -> bool: return n is TelegraphedAttack), "el aviso del rayo se ve en el cliente")
	await until(func() -> bool: return WeatherManager.current == W.CLEAR, "termina la tormenta", 15.0)


func me() -> PlayerController:
	for node in get_tree().get_nodes_in_group(&"players"):
		if (node as PlayerController).is_local():
			return node
	return null


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func until(condition: Callable, what: String, limit: float = 8.0) -> void:
	var end := Time.get_ticks_msec() + int(limit * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() > end:
			check(false, what)
			return
		await get_tree().process_frame
	check(true, what)


func check(ok: bool, what: String) -> void:
	print("%s [%s] %s" % ["OK   " if ok else "FALLA", who, what])
	if not ok:
		fails += 1


func _finish() -> void:
	get_tree().quit(1 if fails > 0 else 0)
