extends "res://tests/net_smoke.gd"
## Isla del Nexo y Grietas entre varios: --host, --join=127.0.0.1 y --join=127.0.0.1 --late.

const MODS: Array[StringName] = [&"thick", &"blood_dash"]


func _ready() -> void:
	is_host = "--host" in OS.get_cmdline_user_args()
	get_tree().create_timer(50.0).timeout.connect(func() -> void: _finish("tiempo agotado"))
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	await until(func() -> bool: return main.arena != null, "conectado", 15.0)
	main.arena.run.spawning = false
	if "--late" in OS.get_cmdline_user_args():
		await _late()
		_finish("")
		return
	await until(func() -> bool: return players().size() == 2, "se ven los 2 jugadores")
	await wait(0.4)
	if is_host:
		await _host()
	else:
		await _client()
	_finish("")


func _host() -> void:
	var arena := main.arena
	var ally := remote().peer_id
	arena.travel(&"grove", 0, { "mods": MODS })
	await until(func() -> bool: return arena.run.is_rift() and arena.run.nodes.size() == 6, "la Grieta coloca 6 recursos")
	check(arena.run.mods == MODS, "con sus dos reglas")
	var foe := arena.enemies.spawn_enemy(&"frost_golem", Vector2(4000, 4000))
	var plain: float = foe.data.health
	check(foe.max_health >= plain * Rifts.THICK * 0.95, "Piel de corteza: más vida (%.0f de %.0f)" % [foe.max_health, plain])
	foe.queue_free()
	var there := remote()
	var full := there.max_health()
	await until(func() -> bool: return there.health < full - 1.0, "la esquiva del cliente cuesta vida")
	arena.island_asked.connect(func(from: int, owner: int) -> void:
		check(from == ally and owner == ally, "llega la petición de ir a su isla")
		arena.sail(owner))
	arena.travel(&"hub")
	await until(func() -> bool: return arena.home.owner_peer == ally, "el grupo zarpa a la isla del cliente", 14.0)
	await until(func() -> bool: return arena.home.view.get("levels", {}).get("cabin", 0) == 1, "se ve su cabaña")
	check(arena.home.view.beds[0] == ["wheat", 0, 0, 0], "y lo que tiene plantado")
	check(not arena.home.is_mine() and SaveManager.profile.home.levels[&"cabin"] == 0, "la isla del anfitrión no se toca")
	await until(func() -> bool: return players().size() == 3, "entra un tercero", 15.0)
	await until(func() -> bool: return arena.home.owner_peer == 0 and arena.in_hub(), "si se va el dueño, todos a la plaza", 20.0)
	await wait(1.0)


func _client() -> void:
	var arena := main.arena
	var home := SaveManager.profile.home
	home.build(&"cabin")
	home.build(&"farm")
	home.plant(0, &"wheat")
	await until(func() -> bool: return arena.run.is_rift() and arena.run.nodes.size() == 6, "los recursos llegan al cliente")
	check(arena.run.mods == MODS and SaveManager.profile.trial.has(&"dash") == Rifts.stats(MODS).has(&"dash"), "y las reglas también")
	check(get_tree().root.find_children("*", "HarvestNode", true, false).size() == 6, "se ven los 6")
	await wait(1.5)
	Input.action_press(&"dash"); await wait(0.1); Input.action_release(&"dash")
	await until(func() -> bool: return arena.in_hub(), "vuelta a la plaza")
	await wait(1.6)
	arena.sail(local().peer_id)
	await until(func() -> bool: return arena.home.is_mine() and arena.map.map_id == &"island", "estoy en mi isla", 14.0)
	await until(func() -> bool: return players().size() == 3, "llega otra visita", 15.0)
	await wait(4.0)


func _late() -> void:
	var arena := main.arena
	await until(func() -> bool: return arena.map.map_id == &"island" and arena.home.view.get("levels", {}).get("cabin", 0) == 1, "quien llega tarde ve la isla como está", 15.0)
	check(arena.home.view.levels.farm == 1 and not arena.home.is_mine(), "con su huerta, y sin poder tocarla")
	await until(func() -> bool: return arena.home.owner_peer == 0 and arena.in_hub(), "y vuelve a la plaza", 20.0)
