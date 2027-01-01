extends Node
## Las pruebas de los monolitos (MonolithTrial): cada una empieza, se entiende a dónde ir, se completa jugando y no deja restos.
##   godot --headless --fixed-fps 60 --path . res://tests/trial_smoke.tscn -- --no-save

var fails: int = 0
var me: PlayerController


func _ready() -> void:
	get_tree().create_timer(200.0).timeout.connect(func() -> void:
		check(false, "tiempo agotado")
		get_tree().quit(1))
	var main: Main = preload("res://main.tscn").instantiate()
	add_child(main)
	await wait(0.2)
	main._host(&"grove")
	await wait(1.5)
	me = PlayerController.local(self)
	var run := main.arena.run
	_deal(run)
	# Que no se cuelen ni los grupos ni la tierra: aquí solo se mira la prueba.
	for i in run.camps.size():
		run._woken[i] = true
	main.arena.find_children("*", "MapEvents", true, false)[0].set_physics_process(false)
	for foe in get_tree().get_nodes_in_group(&"enemies"):
		print("  ya estaba: ", foe.name, " a ", foe.global_position.distance_to(me.global_position))
		foe.queue_free()
	var id: StringName = run.biome.monoliths.keys()[0]
	var at: Vector2 = run.biome.monoliths[id].at
	for kind: StringName in [&"sparks", &"flame", &"hunt"]:
		run.purified.clear()
		run.trials[id] = kind
		me.server_teleport(at + Vector2(0, 50))
		await wait(0.3)
		run._request_purify.rpc_id(1, id)
		await wait(0.5)
		check(run.channeling == id and run.trial.kind == kind and run.objective() == run.trial.objective() and run.objective() != "", "%s: empieza y se explica («%s»)" % [kind, run.objective()])
		if kind == &"flame":
			# La luz nace al azar, a veces sobre quien la enciende: lejos, lo ganado baja.
			var won := run.trial.progress
			me.server_teleport(Vector2.ZERO)
			await wait(1.0)
			check(run.trial.progress == 0.0 or run.trial.progress < won, "flame: desde lejos no cuenta")
		var left := 60.0
		while id not in run.purified and left > 0.0:
			me.health = me.max_health()
			var goal := run.next_spot(me.global_position)
			if kind == &"hunt":
				for thief: Enemy in run.trial._thieves():
					if thief.state != Enemy.State.APPEAR:
						thief._die(Vector2.ZERO)
						break
			elif goal != Vector2.INF:
				me.server_teleport(goal)
			await wait(0.3)
			left -= 0.3
		check(id in run.purified, "%s: se completa (%.0f s)" % [kind, 60.0 - left])
		await wait(0.2)
		check(run.trial.kind == &"" and run.trial.spots.is_empty() and run.channeling == &"", "%s: y lo deja todo recogido" % kind)
		await wait(1.0)
		var around := get_tree().get_nodes_in_group(&"enemies").filter(func(foe: Node) -> bool: return foe is Enemy and (foe as Enemy).is_alive())
		check(around.is_empty(), "%s: nadie se queda peleando %s" % [kind, around.map(func(foe: Node) -> String: return foe.name)])
	get_tree().quit(1 if fails > 0 else 0)


func _deal(run: RunDirector) -> void:
	var ids: Array = run.biome.monoliths.keys()
	var seen := {}
	for i in 60:
		var dealt := MonolithTrial.deal(ids, false)
		seen[dealt[ids[0]]] = true
		if dealt[ids[0]] == dealt[ids[1]]:
			check(false, "los dos monolitos piden lo mismo")
			return
	check(seen.size() == MonolithTrial.ALL.size(), "los dos monolitos piden cosas distintas, y salen todas")
	check(&"hunt" not in MonolithTrial.deal(ids, true).values() and &"flame" not in MonolithTrial.deal(ids, true).values(), "la primera vez, las más claras")
	var before := run.biome.camps.map(func(camp: Array) -> String: return str(camp[1])) as Array
	var moved := false
	for i in 10:
		var now := run._shuffle_camps()
		moved = moved or str(now[0][1]) != before[0]
		var sorted := now.map(func(camp: Array) -> String: return str(camp[1]))
		sorted.sort()
		var same := before.duplicate()
		same.sort()
		if sorted != same or str(now[-1][1]) != before[-1]:
			check(false, "al barajar se pierde o se cambia un grupo")
			return
	check(moved, "los grupos cambian de sitio y el de la escalinata no")
	for id in Biomes.ALL:
		run.biome = Biomes.ALL[id]
		var far := run.in_lair(Vector2(9000, -710), 20.0)
		if not is_equal_approx(far.x, run.biome.lair_width - 20.0) or run.in_lair(RunDirector.LAIR) != RunDirector.LAIR:
			check(false, "%s: la sala del jefe no mide lo que dice" % id)
	run.biome = Biomes.ALL[&"grove"]


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["OK   " if ok else "FALLA", what])
	fails += 0 if ok else 1
