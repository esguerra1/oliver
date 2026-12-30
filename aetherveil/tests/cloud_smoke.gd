extends Node
## Cuentas y nube, con una nube de mentira:   godot --headless --path . res://tests/cloud_smoke.tscn -- --profile=user://prueba_nube.json

var fails: int = 0
var notes: Array[String] = []


class FakeCloud extends RefCounted:
	var docs := {}
	var users := {}
	var now := {}
	var online := true
	var serial := 0
	var pushes := 0
	func available() -> bool: return true
	func provider() -> String: return "local"
	func session() -> Dictionary: return now
	func run(action: String, args: Dictionary, done: Callable) -> void:
		var args_copy: Dictionary = JSON.parse_string(JSON.stringify(args)) # como por la red
		_run.call_deferred(action, args_copy, done)
	func _run(action: String, args: Dictionary, done: Callable) -> void:
		if not online and action != "logout":
			done.call({ "ok": false, "code": "OFFLINE", "message": "Sin conexión, cargando guardado local" })
			return
		match action:
			"register":
				if users.has(args.email):
					done.call({ "ok": false, "code": "EMAIL_EXISTS", "message": "Ese correo ya está registrado" })
					return
				users[args.email] = "uid%d" % users.size()
				now = { "uid": users[args.email], "email": args.email }
				done.call({ "ok": true }.merged(now))
			"login":
				now = { "uid": users[args.email], "email": args.email }
				done.call({ "ok": true }.merged(now))
			"logout":
				now = {}
				done.call({ "ok": true })
			"pull":
				done.call({ "ok": true, "found": true }.merged(docs[now.uid].duplicate(true)) if docs.has(now.uid) else { "ok": true, "found": false })
			"push":
				if (docs[now.uid].version if docs.has(now.uid) else "") != args.version:
					done.call({ "ok": false, "code": "CONFLICT", "message": "" })
					return
				serial += 1
				pushes += 1
				docs[now.uid] = { "doc": args.doc, "version": "v%d" % serial }
				done.call({ "ok": true, "version": "v%d" % serial })


func _ready() -> void:
	get_tree().create_timer(40.0).timeout.connect(func() -> void:
		check(false, "tiempo agotado")
		get_tree().quit(1))
	var cloud := FakeCloud.new()
	CloudSave.backend = cloud
	CloudSave.notice.connect(func(text: String) -> void: notes.append(text))
	SaveManager.start_fresh()
	var p := SaveManager.profile
	check(CloudSave.must_choose(), "la primera vez pregunta cómo entrar")
	CloudSave.play_as_guest()
	check(not CloudSave.must_choose(), "invitado: ya no vuelve a preguntar")
	# Una partida de invitado con de todo.
	p.player_name = "Ana"
	p.social.tag = "Ana#1234"
	p.level = 7
	p.currencies[EconomyManager.AMBER] = 777
	p.add_item(ItemInstance.create(&"nexus_prism", ItemDB.Rarity.RARE, 3))
	p.home.build(&"cabin"); p.home.build(&"farm"); p.home.plant(0, &"glow")
	p.home.chest.append(ItemInstance.create(&"axe", ItemDB.Rarity.EPIC, 4))
	p.pets = { &"pet_ember": 4 }
	p.rift_best[1] = 312.5
	p.materials[&"wood"] = 9
	SaveManager.save_game()
	var whole := SaveManager.snapshot()
	var doc := CloudDoc.from_save(whole, Settings.export(), 5.0)
	check(doc.economy.ambar_savia == 777 and doc.island.bancales[0].has("plantedAt") and doc.stats.saveVersion == 2 and doc.profile.tag == "Ana#1234", "el documento tiene la forma pedida")
	var back := PlayerProfile.new()
	back.load_dict(CloudDoc.to_save(JSON.parse_string(JSON.stringify(doc))))
	check(same(back.to_dict(), p.to_dict()), "ida y vuelta por la nube sin perder nada")
	check(CloudDoc.mark(doc) == CloudDoc.mark(CloudDoc.from_save(back.to_dict(), Settings.export(), 5.0)), "misma partida, misma huella")
	# Registrarse conserva todo.
	check(await ask(func(done: Callable) -> void: CloudSave.register("ana@x.es", "secreto", done)) == "", "registro")
	await settled()
	check(CloudSave.linked() and p.level == 7 and cloud.docs.uid0.doc.profile.nombre == "Ana", "el progreso de invitado pasa a la cuenta y a la nube")
	check(await ask(func(done: Callable) -> void: CloudSave.register("ana@x.es", "secreto", done)) == "Ese correo ya está registrado", "error claro")
	var before := cloud.pushes
	await CloudSave.sync()
	check(cloud.pushes == before, "sin cambios no sube nada")
	EconomyManager.spend({ EconomyManager.AMBER: 7 })
	await wait(2.2)
	check(cloud.pushes == before + 1 and cloud.docs.uid0.doc.economy.ambar_savia == 770, "una compra sube enseguida")
	# Otro aparato jugó más tarde: se carga lo suyo.
	cloud.docs.uid0.doc.economy.ambar_savia = 5000
	cloud.docs.uid0.doc.updatedAt = Time.get_unix_time_from_system() + 50
	cloud.docs.uid0.version = "otro"
	EconomyManager.add(EconomyManager.AMBER, 1)
	SaveManager.save_game()
	await CloudSave.sync()
	await settled()
	check(p.currencies[EconomyManager.AMBER] == 5000 and notes.any(func(t: String) -> bool: return t.contains("nube")), "conflicto: gana la más reciente y se avisa")
	# Y al revés.
	cloud.docs.uid0.doc.economy.ambar_savia = 1
	cloud.docs.uid0.doc.updatedAt = 10.0
	cloud.docs.uid0.version = "viejo"
	EconomyManager.add(EconomyManager.AMBER, 1)
	SaveManager.save_game()
	await CloudSave.sync()
	await settled()
	check(p.currencies[EconomyManager.AMBER] == 5001 and cloud.docs.uid0.doc.economy.ambar_savia == 5001, "si lo de aquí es más nuevo, se queda y sube")
	# Sin conexión se sigue jugando.
	cloud.online = false
	EconomyManager.add(EconomyManager.AMBER, 9)
	SaveManager.save_game()
	await CloudSave.sync()
	check(CloudSave.state == CloudSave.State.OFFLINE and p.currencies[EconomyManager.AMBER] == 5010, "sin conexión no se pierde nada")
	await CloudSave.logout()
	check(not CloudSave.linked() and p.level == 1, "al salir queda una partida de invitado limpia")
	p.player_name = "Beto"
	SaveManager.save_game()
	cloud.online = true
	check(await ask(func(done: Callable) -> void: CloudSave.login("ana@x.es", "secreto", done)) == "", "volver a entrar")
	await settled()
	check(p.player_name == "Ana" and p.currencies[EconomyManager.AMBER] == 5010 and cloud.docs.uid0.doc.economy.ambar_savia == 5010, "recupera lo jugado sin conexión y lo sube")
	await CloudSave.logout()
	check(p.player_name == "Beto", "la partida del invitado seguía ahí")
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("prueba_nube") or file == "velo.cuenta.json":
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + file))
	SaveManager.enabled = false
	get_tree().quit(1 if fails > 0 else 0)


func same(a: Dictionary, b: Dictionary) -> bool:
	var one: Dictionary = CloudDoc._flat(JSON.parse_string(JSON.stringify(a)))
	var two: Dictionary = CloudDoc._flat(JSON.parse_string(JSON.stringify(b)))
	for key: String in two:
		if JSON.stringify(one.get(key)) != JSON.stringify(two[key]):
			print("    distinto en ", key, ": ", one.get(key), " / ", two[key])
			return false
	return true


func ask(action: Callable) -> String:
	var out: Array[String] = []
	action.call(func(error: String) -> void: out.append(error))
	while out.is_empty():
		await get_tree().process_frame
	return out[0]


func settled() -> void:
	for i in 20:
		await get_tree().process_frame


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["OK   " if ok else "FALLA", what])
	fails += 0 if ok else 1
