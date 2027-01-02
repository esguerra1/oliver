extends Node
## El camino de un mapa largo, jugado entero: cada paso se abre con su acertijo, fallar no lo rompe, tras caer se vuelve al descanso y el
## jefe sale al final y se puede repetir.
##   godot --headless --fixed-fps 60 --path . res://tests/way_smoke.tscn -- --no-save --biome=mire

var main: Main
var me: PlayerController
var run: RunDirector
var way: RunWay
var biome: StringName = &"eclipse"
var fails: int = 0


func _ready() -> void:
	get_tree().create_timer(240.0).timeout.connect(func() -> void:
		check(false, "tiempo agotado")
		get_tree().quit(1))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--biome="):
			biome = StringName(arg.trim_prefix("--biome="))
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	await wait(0.2)
	main._host(biome)
	await wait(0.8)
	me = PlayerController.local(self)
	run = main.arena.run
	way = run.way
	check(way != null and run.biome_id == biome, "%s tiene su propio camino" % biome)
	check(me.global_position.distance_to(main.arena.map.landmarks[&"camp"]) < 60.0, "se empieza en el campamento %s" % me.global_position)
	check(run.objective() != "" and run.next_spot(me.global_position) != Vector2.INF, "siempre se sabe qué hacer: %s" % run.objective())
	run.camps.clear()
	match biome:
		&"eclipse": await _eclipse()
		&"mire": await _mire()
		&"peaks": await _peaks()
		&"court": await _court()
	await wait(0.3)
	check(run.gate_open, "con todo resuelto se abre la puerta del jefe")
	await _again()
	get_tree().quit(1 if fails > 0 else 0)


func _eclipse() -> void:
	await use(&"needle")
	check(way.is_open(&"west") and not way.is_open(&"east"), "a las nueve se abre poniente")
	await use(&"needle")
	check(way.is_open(&"noon") and way.has_node(^"Noon"), "a mediodía aparece lo que no tiene sombra")
	await use(&"needle")
	check(way.is_open(&"east"), "a las tres, levante")
	check(not way.is_open(&"stairs"), "la escalera espera a las dos horas")
	await stones(1)
	check(not run.gate_open and not way.is_open(&"stairs"), "con una hora no basta")
	await stones(2)
	check(way.is_open(&"stairs") and not run.gate_open, "con las dos se abre la escalera, pero no la puerta")
	var stars: Array[Vector2] = way.get(&"STARS")
	await stand(stars[0])
	await stand(stars[1])
	check(way.num(&"star") == 2, "las estrellas se encienden en orden (%d)" % way.num(&"star"))
	await stand(Vector2(0, 30), 4.6)
	check(way.num(&"star") == 0, "si te paras se apagan")
	for star in stars:
		await stand(star)
	check(way.is_open(&"stars"), "las cinco seguidas abren el puente")


func _mire() -> void:
	await use(&"bell")
	check(way.is_open(&"ford_west") and way.is_open(&"ford_east"), "la campana aparta el agua")
	await stand(Vector2(-430, 940), 15.6)
	check(not way.is_open(&"ford_west"), "y el agua vuelve")
	await use(&"bell")
	await stand(Vector2(0, 640), 0.4)
	check(way.is_open(&"ford"), "quien cruza deja el paso abierto")
	var wrong := (way.call(&"_wanted", 0) as int + 1) % 3
	await use(StringName("tablet%d" % wrong))
	await use(&"tree0")
	check(not way.is_open(&"named0") and way.num(&"held") == -1, "un nombre equivocado no se queda")
	for tree in 3:
		await use(StringName("tablet%d" % way.call(&"_wanted", tree)))
		await use(StringName("tree%d" % tree))
	check(way.is_open(&"west") and way.is_open(&"east"), "con los tres nombres en su árbol se abren las orillas")
	await stones(2)
	check(way.is_open(&"center") and not run.gate_open, "los monolitos abren la calzada")
	for i in 3:
		await use(StringName("look%d" % way.num(&"true")))
	check(way.is_open(&"mirror"), "tres reflejos verdaderos abren el Espejo")


func _peaks() -> void:
	me.health = me.max_health()
	await stand(Vector2(20, 640), 0.1)
	var before := me.health
	await stand(Vector2(130, 690), 7.6)
	check(me.health < before, "la ventisca hiela a quien no se agarra (%.0f de %.0f)" % [me.health, before])
	me.health = me.max_health()
	way.set(&"_gust_left", 0.1)
	await stand((way.get(&"POSTS") as Array[Vector2])[2], 3.6)
	check(me.health >= me.max_health() - 0.5, "y respeta a quien se agarra a un poste")
	await stones(1)
	check(not way.is_open(&"yard"), "el patio sigue cerrado con una piedra")
	await use(&"call")
	await wait(3.4)
	await use(StringName("lamp%d" % ((way.call(&"_pick", 0) as int + 1) % 4)))
	check(not way.vars.has(&"order"), "contar mal borra el recuento")
	await use(&"call")
	for turn in 3:
		await wait(1.2 + 0.62 * (3 + turn))
		for step in 3 + turn:
			await use(StringName("lamp%d" % way.call(&"_pick", step)))
	check(way.is_open(&"count"), "repetir el recuento abre el pabellón")
	await stones(2)
	check(way.is_open(&"yard") and not run.gate_open, "las dos piedras abren el patio")
	await use(&"winch0")
	await wait(11.4)
	check(way.num(&"winch") == 0, "un torno solo se suelta")
	await use(&"winch0")
	await use(&"winch1")
	check(way.is_open(&"reja"), "los dos tornos levantan la reja")


func _court() -> void:
	check(not way.is_open(&"bridge0"), "el primer puente no está tejido")
	for i in 3:
		run._foes[i] = [] as Array[Enemy]
		await wait(0.2)
		check(way.is_open(StringName("bridge%d" % i)), "sin nadie en la isla %d se teje su puente" % (i + 1))
	await use(&"spin0")
	await wait(7.0)
	check(way.num(&"cut") == 0, "un huso solo se vuelve a coser")
	for i in 3:
		await use(StringName("spin%d" % i))
	check(way.is_open(&"west") and way.is_open(&"east"), "los tres a la vez abren los dos lados")
	await stones(2)
	check(way.is_open(&"patch") and not run.gate_open, "los votos abren el pespunte")
	me.health = me.max_health()
	await stand(Vector2(0, 120), 3.4)
	check(me.health < me.max_health(), "el pespunte pincha a quien no se mueve")
	await use(&"refuse")
	check(way.is_open(&"refuse"), "decir que no abre la escalera")


## Cae contra el jefe: vuelve al último descanso, la puerta sigue abierta y el jefe se repite.
func _again() -> void:
	await stand(way._rests[-1], 0.2)
	check(way.rest == way._rests.size() - 1, "la antesala es un descanso")
	me.server_teleport(Vector2(0, -600))
	await wait(0.6)
	check(is_instance_valid(run.boss) and run.boss.data.id == run.biome.boss, "entra %s" % run.biome.boss)
	await wait(1.0)
	me.health = 0.0
	me.life_state = PlayerController.LifeState.DEAD
	await wait(5.5)
	check(me.life_state == PlayerController.LifeState.ALIVE and me.global_position.distance_to(way._rests[-1]) < 60.0, "tras caer se vuelve a la antesala %s" % me.global_position)
	check(run.boss == null and run.gate_open and run.active, "sin perder la incursión")
	await wait(0.5)
	me.server_teleport(Vector2(0, -600))
	await wait(0.6)
	check(is_instance_valid(run.boss), "y el jefe vuelve a salir")


## Purifica hasta tener `count` monolitos.
func stones(count: int) -> void:
	for id: StringName in run.biome.monoliths.keys().slice(0, count):
		if id not in run.purified:
			run.purify(id)
	await wait(0.2)


func use(id: StringName) -> void:
	_sweep()
	var node := way._switches[id]
	me.server_teleport(node.global_position + Vector2(0, 14))
	await wait(0.12)
	check(node.enabled, "%s se puede usar" % id)
	run.request_way(id)
	await wait(0.12)


func stand(at: Vector2, seconds: float = 0.15) -> void:
	_sweep()
	me.server_teleport(at)
	await wait(seconds)


## Lo que trae fallar se aparta: aquí se prueba el camino, no el combate.
func _sweep() -> void:
	EnemySpawner.of(self).clear()
	me.life_state = PlayerController.LifeState.ALIVE
	me.health = maxf(me.health, me.max_health() * 0.9)


func check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["OK   " if ok else "FALLA", what])
	fails += 0 if ok else 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
