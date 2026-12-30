extends Node
## Amigos y chat con tres procesos y un relevo local (tests/mqtt_stub.py):
##   --who=ana --hub   |   --who=beto --join=127.0.0.1   |   --who=carla   (en el menú, fuera de la sala)
##   todos con --relay=ws://127.0.0.1:9101/mqtt --no-save

const TAGS: Dictionary[String, String] = { "ana": "Ana#0001", "beto": "Beto#0002", "carla": "Carla#0003" }

var main: Main
var who: String = "ana"
var fails: int = 0
var alerts: Array[Array] = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--who="):
			who = arg.trim_prefix("--who=")
	get_tree().create_timer(75.0).timeout.connect(func() -> void:
		check(false, "tiempo agotado")
		get_tree().quit(1))
	SaveManager.profile.player_name = TAGS[who].get_slice("#", 0)
	SaveManager.profile.social.tag = TAGS[who]
	Social.alerted.connect(func(kind: StringName, tag: String, text: String, extra: String) -> void: alerts.append([kind, tag, text, extra]))
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	await wait(0.5)
	await call(who)
	await wait(2.0)
	get_tree().quit(1 if fails > 0 else 0)


func ana() -> void:
	_offline_checks()
	await until(func() -> bool: return get_tree().get_node_count_in_group(&"players") == 2, "Beto entra", 20.0)
	await until(func() -> bool: return Social.book("recent").size() == 1, "queda en recientes")
	check(Social.book("recent")[0].tag == TAGS.beto, "con su tag")
	# Carla aún no se ha conectado: la solicitud espera.
	check(Social.ask(TAGS.carla) == "" and Social.ask("sin tag") != "" and Social.ask(TAGS.ana) != "", "solo se pide a tags válidos y ajenos")
	check(Social.ask(TAGS.beto) == "", "pide amistad a Beto")
	await until(func() -> bool: return Social.is_friend(TAGS.beto), "Beto acepta")
	await until(func() -> bool: return Social.state_of(TAGS.beto) == &"hub", "y se le ve en el Hub")
	main.ui.open_service(&"chat", null)
	check(Social.say(&"local", "  ¡Hola [b]Beto[/b]!  ") == "" and Social.say(&"local", "otra") != "", "habla en el Hub; un mensaje por segundo")
	await wait(1.2)
	check(Social.say(&"party", "x".repeat(150)) == "", "y en el escuadrón")
	await wait(0.4)
	check(Social.history(&"party")[0].t.length() == 100, "100 letras como mucho")
	check(PlayerController.local(self).get_children().any(func(node: Node) -> bool: return node is SpeechBubble), "con bocadillo encima")
	await wait(0.8)
	Social.say(StringName(TAGS.beto), "un secreto")
	await until(func() -> bool: return Social.history(StringName(TAGS.beto))[0].ok, "el susurro le llega")
	main.ui.close()
	await until(func() -> bool: return Social.is_friend(TAGS.carla), "Carla llega más tarde y acepta", 40.0)
	await until(func() -> bool: return Social.state_of(TAGS.carla) == &"menu", "se la ve en el menú")
	check(Social.invite(TAGS.carla) != "", "sin sala con código no se puede invitar")
	NetworkManager.room = WebRoom.new()
	NetworkManager.room.code = "ABCDE"
	check(Social.invite(TAGS.carla) == "", "con sala, sí")
	Social.announce()
	for id: StringName in [&"social", &"inspect"]:
		InspectWindow.subject = { "tag": TAGS.carla, "card": Social.book("friends")[TAGS.carla].card }
		for page in 3:
			SocialWindow.page = page
			main.ui.open_service(id, null)
			await wait(0.1)
	main.ui.close()
	await until(func() -> bool: return not Social.is_friend(TAGS.carla), "Carla la quita y desaparece de las dos listas", 25.0)
	var copy := PlayerProfile.new()
	copy.load_dict(JSON.parse_string(JSON.stringify(SaveManager.profile.to_dict())))
	check(copy.social.friends.has(TAGS.beto) and copy.social.chats[TAGS.beto].size() == 1 and copy.social.tag == TAGS.ana and copy.social.recent.size() == 1, "tag, amigos, susurros y recientes se guardan")


func beto() -> void:
	await until(func() -> bool: return get_tree().get_node_count_in_group(&"players") == 2, "entra en la sala")
	await until(func() -> bool: return Social.book("requests").has(TAGS.ana), "recibe la solicitud", 10.0)
	check(alerts.any(func(each: Array) -> bool: return each[0] == &"request"), "con su aviso")
	Social.accept(TAGS.ana)
	await until(func() -> bool: return Social.history(&"local").size() == 1, "oye el Hub")
	check(Social.history(&"local")[0].t == "¡Hola [b]Beto[/b]!" and Social.history(&"local")[0].who == "Ana", "tal cual y con su nombre")
	await until(func() -> bool: return Social.unread(TAGS.ana) == 1, "susurro sin leer")
	ChatWindow.channel = StringName(TAGS.ana)
	main.ui.open_service(&"chat", null)
	await wait(0.2)
	check(Social.unread() == 0 and Social.history(StringName(TAGS.ana)).size() == 1, "al abrirlo queda leído, una sola vez")
	main.ui.close()
	check(Social.ask(TAGS.carla) == "", "pide amistad a Carla")
	await until(func() -> bool: return not Social.book("sent").has(TAGS.carla), "que la rechaza", 45.0)
	check(not Social.is_friend(TAGS.carla), "y no queda en la lista")
	await wait(10.0)


func carla() -> void:
	await wait(7.0)
	await until(func() -> bool: return Social.book("requests").size() == 2, "al conectarse le llegan las dos solicitudes", 45.0)
	main.menu.open_window(&"social")
	await wait(0.2)
	Social.reject(TAGS.beto)
	Social.accept(TAGS.ana)
	await until(func() -> bool: return Social.state_of(TAGS.ana) == &"hub", "ve a Ana en el Hub")
	await until(func() -> bool: return alerts.any(func(each: Array) -> bool: return each[0] == &"invite" and each[3] == "ABCDE"), "recibe la invitación con su código")
	await until(func() -> bool: return Social.open_room(TAGS.ana) == "ABCDE", "y puede unirse desde la lista")
	check(alerts.filter(func(each: Array) -> bool: return each[0] == &"invite").size() == 1, "una invitación, un solo aviso")
	await wait(1.0)
	Social.forget(TAGS.ana)
	check(not Social.is_friend(TAGS.ana), "quita a Ana")
	check(not Social.book("requests").has(TAGS.beto), "quien fue rechazado no insiste")


func _offline_checks() -> void:
	var secret := Envelope.secret()
	var raw := Envelope.seal(secret, { "k": "dm", "t": "ñandú" })
	check(secret.length() == 32 and Envelope.open(secret, raw).t == "ñandú", "sobre: se abre con su clave")
	check(Envelope.open(Envelope.secret(), raw).is_empty(), "y con otra no")
	raw[40] ^= 1
	check(Envelope.open(secret, raw).is_empty() and Envelope.open(secret, PackedByteArray([1, 2])).is_empty(), "ni manipulado")
	check(SocialBook.is_tag("Ana#0001") and not SocialBook.is_tag("Ana#01") and not SocialBook.is_tag("#0001") and not SocialBook.is_tag("Ana#-001"), "tags válidos")
	var odd := SocialBook.restore({ "tag": 5, "friends": { "x": 1, "Ana#0002": { "link": "corto" } }, "chats": [], "recent": "no", "unread": { "a": "b" } })
	check(odd.hash() == SocialBook.blank().hash(), "una libreta dañada se limpia")


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func until(condition: Callable, what: String, limit: float = 12.0) -> void:
	var left := limit
	while not condition.call():
		left -= get_process_delta_time()
		if left < 0.0:
			check(false, what)
			return
		await get_tree().process_frame
	check(true, what)


func check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["OK   " if ok else "FALLA", what])
	fails += 0 if ok else 1
