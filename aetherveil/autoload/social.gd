extends Node
## Autoload "Social": Player Tag, amigos, solicitudes, invitaciones y chat. No dibuja nada: avisa con señales.
##
## Dos caminos:
##  - Dentro de la sala, por la red del juego: chat del hub y del escuadrón, y solicitudes entre quienes juegan juntos.
##  - Fuera, por dos relevos MQTT públicos a la vez (si uno cae queda el otro): presencia, solicitudes, susurros e
##    invitaciones. Cada amistad tiene un secreto propio que da su canal y su clave; solo ellos dos leen y escriben ahí.
## No hay servidor que guarde nada: lo que se manda a quien no está se reenvía cuando los dos coinciden.

signal changed
## channel: &"local", &"party" o el tag del amigo.
signal chatted(channel: StringName, author: String, text: String, peer: int)
## kind: &"invite", &"request", &"whisper", &"friend", &"info"
signal alerted(kind: StringName, tag: String, text: String, extra: String)
signal room_wanted(code: String)

const RELAYS: Array[String] = ["wss://broker.emqx.io:8084/mqtt", "wss://broker.hivemq.com:8884/mqtt"]
const MAX_REQUESTS: int = 20
const COOLDOWN: float = 1.0
const PRESENCE_EVERY: float = 40.0
## Sin noticias durante este tiempo, desconectado.
const GONE_AFTER: float = 95.0
const QUICK: Array[String] = ["¡Listos!", "¡Aquí!", "¡Ayuda!", "Vamos a otra"]
const STATES: Dictionary[StringName, String] = { &"menu": "En el menú", &"hub": "En el Hub", &"run": "En Mazmorra", &"off": "Desconectado" }

## Estado en vivo de cada amigo: tag -> { at, state, room, count }.
var live: Dictionary[String, Dictionary] = {}
## Lo dicho en esta sala, por canal.
var logs: Dictionary[StringName, Array] = { &"local": [], &"party": [] }
var state: StringName = &"menu"
var cooldown: float = 0.0

var _links: Array[Node] = []
var _listening: String = ""
var _seen: Dictionary[String, bool] = {}
var _here_left: float = 0.0
var _resend_left: float = 5.0
var _told: Dictionary[int, float] = {}
var _last_here: String = ""


func _ready() -> void:
	NetworkManager.session_ended.connect(func(_reason: String) -> void:
		logs = { &"local": [], &"party": [] }
		set_state(&"menu"))
	NetworkManager.session_started.connect(func() -> void: set_state(&"hub"))
	introduce.call_deferred()
	SaveManager.profile_loaded.connect(_change_person.call_deferred)


func _process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if _links.is_empty():
		return
	_here_left -= delta
	if _here_left <= 0.0:
		_here_left = PRESENCE_EVERY
		_say_here()
		for friend: String in live.keys():
			if state_of(friend) == &"off":
				live.erase(friend)
				changed.emit()
	_resend_left -= delta
	if _resend_left <= 0.0:
		_resend_left = 25.0
		for other: String in book("sent"):
			_post_request(other)


# --- Quién soy --------------------------------------------------------------------------------------

func _profile() -> PlayerProfile:
	return SaveManager.profile


func tag() -> String:
	return str(_profile().social.get("tag", ""))


## Lista o diccionario guardado: "friends", "requests", "sent", "chats", "unread" (dict) y "recent", "refused" (array).
func book(shelf: String) -> Variant:
	return _profile().social[shelf]


## El tag nace la primera vez que se juega con nombre y ya no cambia, aunque cambie el nombre.
func introduce() -> void:
	if tag() == "" and _profile().player_name != "":
		_profile().social.tag = "%s#%04d" % [_profile().player_name.replace("#", ""), randi_range(1, 9999)]
		_keep()
	if tag() == "" or not _links.is_empty() or not SaveManager.enabled and _relays() == RELAYS:
		return
	# El buzón del servidor PeerJS va por el puerto 443, que ninguna red cierra; los MQTT son el respaldo.
	_listening = tag()
	var ways: Array[Node] = [MailLink.new(tag())]
	for url in _relays():
		ways.append(MqttLink.new(url))
	for link in ways:
		add_child(link)
		_links.append(link)
		link.received.connect(_on_relay)
		link.opened.connect(func() -> void:
			_here_left = 0.0
			_resend_left = 1.0)
	_listen("tag:" + tag().to_lower())
	for friend: String in book("friends"):
		_listen(book("friends")[friend].link)
	for asked: String in book("sent"):
		_listen(book("sent")[asked].link)


## Otra partida (se entró o salió de una cuenta): los buzones del tag anterior se cierran.
func _change_person() -> void:
	if not _links.is_empty() and _listening != tag():
		for link in _links:
			link.queue_free()
		_links.clear()
		live.clear()
	introduce()
	changed.emit()


static func _relays() -> Array[String]:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--relay="):
			return [arg.trim_prefix("--relay=")]
	if OS.has_feature("web"):
		var custom: Variant = JavaScriptBridge.eval("new URLSearchParams(location.search).get('relevo')", true)
		if custom is String and custom.begins_with("ws://localhost"):
			return [custom]
	return RELAYS


func is_online() -> bool:
	return _links.any(func(link: Node) -> bool: return link.online)


## Mi tarjeta: lo que ven los amigos.
func card() -> Dictionary:
	var profile := _profile()
	return { "n": profile.player_name, "r": String(profile.race), "l": profile.level, "p": String(profile.pet), "pl": profile.pet_level(profile.pet),
			"w": [String(profile.gear[&"weapon_1"].data().weapon_id), String(profile.gear[&"weapon_2"].data().weapon_id)],
			"a": Appearance.pack(profile.appearance()), "k": PlayerProfile.plain(profile.look), "g": profile.rift_best.get(0, 0.0) }


# --- Presencia --------------------------------------------------------------------------------------

func set_state(value: StringName) -> void:
	state = value
	introduce()
	announce()


## Cuenta el estado nuevo enseguida (agrupa cambios seguidos).
func announce() -> void:
	_here_left = minf(_here_left, 0.6)


func _room() -> String:
	return NetworkManager.room_code() if state != &"menu" else ""


func _count() -> int:
	return multiplayer.get_peers().size() + 1 if state != &"menu" else 0


func _here() -> Dictionary:
	return { "k": "here", "s": String(state), "room": _room(), "c": _count(), "card": card() }


func _say_here() -> void:
	for friend: String in book("friends"):
		_send(friend, book("friends")[friend].link, _here())


func state_of(friend: String) -> StringName:
	var now: Dictionary = live.get(friend, {})
	return now.state if not now.is_empty() and _now() - now.at < GONE_AFTER else &"off"


## Código de la sala del amigo si hay sitio y no es la mía.
func open_room(friend: String) -> String:
	if state_of(friend) == &"off":
		return ""
	var now := live[friend]
	return now.room if WebRoom.is_code(now.room) and now.count < NetworkManager.MAX_PLAYERS and now.room != _room() else ""


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


# --- Amigos -----------------------------------------------------------------------------------------

func is_friend(other: String) -> bool:
	return book("friends").has(other)


## Devuelve "" si se mandó, o por qué no.
func ask(other: String) -> String:
	other = SocialBook.tidy_tag(other)
	if not SocialBook.is_tag(other):
		return "Un tag es así: Nombre#0000"
	if tag() == "":
		return "Primero crea o entra en una partida con tu nombre."
	if other.to_lower() == tag().to_lower():
		return "Ese eres tú."
	for known: String in book("friends"):
		if known.to_lower() == other.to_lower():
			return "Ya sois amigos."
	for waiting: String in book("requests"):
		if waiting.to_lower() == other.to_lower():
			accept(waiting)
			return ""
	if book("friends").size() + book("sent").size() >= SocialBook.MAX_FRIENDS:
		return "Tu lista está llena."
	book("refused").erase(other)
	if not book("sent").has(other):
		book("sent")[other] = { "link": Envelope.secret() }
		_listen(book("sent")[other].link)
	_post_request(other)
	_keep()
	return ""


func _post_request(other: String) -> void:
	var letter := { "k": "ask", "link": book("sent")[other].link, "card": card() }
	_send(other, "tag:" + other.to_lower(), letter)
	# Si está en esta sala no hace falta el relevo.
	for node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerController
		if player.tag.to_lower() == other.to_lower() and not player.is_local():
			_hand.rpc_id(player.peer_id, _stamp(letter))


@rpc("any_peer", "call_remote", "reliable")
func _hand(letter: Dictionary) -> void:
	if str(letter.get("k", "")) == "ask" and JSON.stringify(letter).length() < Envelope.LIMIT:
		_open_letter("tag:" + tag().to_lower(), letter)


func accept(other: String) -> void:
	if not book("requests").has(other):
		return
	var request: Dictionary = book("requests")[other]
	book("requests").erase(other)
	_befriend(other, request.link, request.card)
	_send(other, request.link, { "k": "yes", "card": card() })
	_here_left = minf(_here_left, 1.0)


func reject(other: String) -> void:
	if not book("requests").has(other):
		return
	_send(other, book("requests")[other].link, { "k": "no" })
	book("requests").erase(other)
	book("refused").append(other)
	if book("refused").size() > 60:
		book("refused").pop_front()
	_keep()


func forget(other: String) -> void:
	if not is_friend(other):
		return
	_send(other, book("friends")[other].link, { "k": "bye" })
	_drop(other)


func _drop(other: String) -> void:
	var topic := Envelope.topic(book("friends")[other].link)
	for link in _links:
		link.unsubscribe(topic)
	for shelf: String in ["friends", "chats", "unread"]:
		book(shelf).erase(other)
	live.erase(other)
	_keep()


func _befriend(other: String, link: String, their_card: Dictionary) -> void:
	book("sent").erase(other)
	book("requests").erase(other)
	book("friends")[other] = { "link": link, "card": SocialBook.read_card(their_card) }
	_listen(link)
	_keep()


## Quien comparte sala contigo queda en Recientes.
func meet(player: PlayerController) -> void:
	if player.is_local() or not SocialBook.is_tag(player.tag):
		return
	var recent: Array = book("recent")
	for i in recent.size():
		if recent[i].tag == player.tag:
			recent.remove_at(i)
			break
	recent.push_front({ "tag": player.tag, "card": SocialBook.card_of(player) })
	if recent.size() > SocialBook.MAX_RECENT:
		recent.resize(SocialBook.MAX_RECENT)
	announce()
	_keep()


# --- Invitar ----------------------------------------------------------------------------------------

## Devuelve "" si salió, o por qué no.
func invite(friend: String) -> String:
	if _room() == "":
		return "Crea una partida primero: aún no tienes sala." if NetworkManager.uses_rooms() else "Las invitaciones necesitan sala con código (versión web)."
	if _count() >= NetworkManager.MAX_PLAYERS:
		return "Tu sala está llena."
	if not is_friend(friend) or state_of(friend) == &"off":
		return "Ahora no está conectado."
	return "" if _send(friend, book("friends")[friend].link, { "k": "come", "room": _room() }) else "Sin conexión con el relevo; prueba en un momento."


# --- Chat -------------------------------------------------------------------------------------------

func unread(friend: String = "") -> int:
	if friend != "":
		return int(book("unread").get(friend, 0))
	var total := 0
	for each: String in book("unread"):
		total += int(book("unread")[each])
	return total


func read(friend: String) -> void:
	if unread(friend) > 0:
		book("unread").erase(friend)
		_keep()


func history(channel: StringName) -> Array:
	return logs[channel] if logs.has(channel) else book("chats").get(String(channel), [])


## Devuelve "" si salió, o por qué no.
func say(channel: StringName, raw: String) -> String:
	var text := SocialBook.clean(raw)
	if text == "":
		return ""
	if cooldown > 0.0:
		return "Espera un segundo."
	if logs.has(channel):
		if state == &"menu":
			return "Entra en una partida para hablar aquí."
		if channel == &"local" and state != &"hub":
			return "El canal del Hub solo se oye en el Hub: usa Escuadrón."
		cooldown = COOLDOWN
		_say.rpc(channel, text)
		return ""
	if not is_friend(channel):
		return "Solo se susurra a los amigos."
	cooldown = COOLDOWN
	var line := { "me": true, "t": text, "id": Envelope.secret().left(12), "ok": false }
	_note(String(channel), line)
	_send(String(channel), book("friends")[String(channel)].link, { "k": "dm", "t": text, "id": line.id })
	chatted.emit(channel, _profile().player_name, text, 0)
	return ""


@rpc("any_peer", "call_local", "reliable")
func _say(channel: StringName, raw: String) -> void:
	var peer := multiplayer.get_remote_sender_id()
	var player := PlayerController.find(self, peer)
	var text := SocialBook.clean(raw)
	if player == null or text == "" or not logs.has(channel):
		return
	# El límite de ritmo también lo vigila quien escucha.
	if not player.is_local() and _now() - _told.get(peer, -9.0) < COOLDOWN * 0.6:
		return
	_told[peer] = _now()
	var author := player.display_name if player.display_name != "" else "Aliado"
	logs[channel].append({ "who": author, "t": text, "me": player.is_local() })
	if logs[channel].size() > SocialBook.HISTORY:
		logs[channel].pop_front()
	SpeechBubble.say(player, text, channel)
	chatted.emit(channel, author, text, peer)


func _note(friend: String, line: Dictionary) -> void:
	var chats: Dictionary = book("chats")
	if not chats.has(friend):
		chats[friend] = []
	chats[friend].append(line)
	if chats[friend].size() > SocialBook.HISTORY:
		chats[friend].pop_front()
	_keep()


# --- Relevo -----------------------------------------------------------------------------------------

func _listen(secret: String) -> void:
	for link in _links:
		link.subscribe(Envelope.topic(secret))


func _stamp(letter: Dictionary) -> Dictionary:
	return letter.merged({ "f": tag(), "i": letter.get("id", "%x%x" % [randi(), randi()]) + "/" + letter.k })


func _send(to: String, secret: String, letter: Dictionary) -> bool:
	var raw := Envelope.seal(secret, _stamp(letter))
	var sent := false
	for link in _links:
		sent = link.publish(Envelope.topic(secret), raw, to) or sent
	return sent


func _on_relay(topic: String, body: PackedByteArray) -> void:
	var secrets: Array[String] = ["tag:" + tag().to_lower()]
	for shelf: String in ["friends", "sent"]:
		for other: String in book(shelf):
			secrets.append(book(shelf)[other].link)
	for secret in secrets:
		if Envelope.topic(secret) == topic:
			var letter := Envelope.open(secret, body)
			if not letter.is_empty():
				_open_letter(secret, letter)
			return


func _open_letter(secret: String, letter: Dictionary) -> void:
	var from := str(letter.get("f", "")).left(24)
	var id := str(letter.get("i", "")).left(48)
	if from == tag() or not SocialBook.is_tag(from) or PlayerProfile.clean_name(from.get_slice("#", 0)) != from.get_slice("#", 0) or (_seen.has(id) and letter.get("k") != "dm"):
		return
	# Los mensajes llegan por dos relevos: el segundo se descarta.
	_seen[id] = true
	if _seen.size() > 300:
		_seen.erase(_seen.keys()[0])
	var kind := str(letter.get("k", ""))
	var their_card: Dictionary = SocialBook.read_card(letter.get("card") if letter.get("card") is Dictionary else {})
	if secret.begins_with("tag:"):
		if kind == "ask":
			_on_asked(from, str(letter.get("link", "")), their_card)
		return
	if book("sent").has(from) and book("sent")[from].link == secret:
		if kind == "yes" or kind == "here":
			_befriend(from, secret, their_card)
			alerted.emit(&"friend", from, "%s aceptó tu amistad" % from, "")
			_here_left = minf(_here_left, 0.5)
		elif kind == "no":
			book("sent").erase(from)
			_keep()
			return
	if not is_friend(from) or book("friends")[from].link != secret:
		return
	match kind:
		"here", "yes":
			_on_here(from, letter, their_card)
		"bye":
			_drop(from)
		"come":
			var code := str(letter.get("room", ""))
			if WebRoom.is_code(code) and code != _room():
				alerted.emit(&"invite", from, "%s te invita a su sala" % name_of(from), code)
		"dm":
			_send(from, secret, { "k": "ok", "id": str(letter.get("id", "")).left(12) })
			var text := SocialBook.clean(letter.get("t", ""))
			if text != "" and not history(from).any(func(line: Dictionary) -> bool: return line.id == letter.id):
				_note(from, { "me": false, "t": text, "id": str(letter.get("id", "")).left(12), "ok": true })
				book("unread")[from] = unread(from) + 1
				chatted.emit(StringName(from), name_of(from), text, 0)
				alerted.emit(&"whisper", from, "%s: %s" % [name_of(from), text], "")
		"ok":
			for line: Dictionary in history(from):
				if line.id == str(letter.get("id", "")):
					line.ok = true
			changed.emit()


func _on_asked(from: String, link: String, their_card: Dictionary) -> void:
	if link.length() != 32 or not link.is_valid_hex_number() or from in book("refused"):
		return
	if is_friend(from):
		# Perdió su lista o su aceptación no llegó: se rehace con el enlace nuevo.
		if book("friends")[from].link == link:
			_send(from, link, { "k": "yes", "card": card() })
			return
	if book("sent").has(from):
		# Se han pedido amistad a la vez: los dos eligen el mismo enlace, el menor.
		var mine: String = book("sent")[from].link
		_befriend(from, mine if mine < link else link, their_card)
		_send(from, book("friends")[from].link, { "k": "yes", "card": card() })
		alerted.emit(&"friend", from, "%s y tú ya sois amigos" % name_of(from), "")
		return
	var fresh: bool = not book("requests").has(from)
	if fresh and book("requests").size() >= MAX_REQUESTS:
		return
	book("requests")[from] = { "link": link, "card": their_card }
	_keep()
	if fresh:
		alerted.emit(&"request", from, "%s quiere ser tu amigo" % from, "")


func _on_here(from: String, letter: Dictionary, their_card: Dictionary) -> void:
	var was := state_of(from)
	if letter.has("s"):
		var now := StringName(str(letter.s))
		live[from] = { "at": _now(), "state": now if STATES.has(now) else &"menu", "room": str(letter.get("room", "")).left(5), "count": clampi(int(letter.get("c", 0)), 0, 9) }
	if str(book("friends")[from].card) != str(their_card):
		book("friends")[from].card = their_card
		_profile().changed.emit.call_deferred()
	if was == &"off" and letter.has("s"):
		# Acaba de llegar: que me vea también, y lo que no pudo recibir.
		_send(from, book("friends")[from].link, _here())
		for line: Dictionary in history(from):
			if line.me and not line.ok:
				_send(from, book("friends")[from].link, { "k": "dm", "t": line.t, "id": line.id })
	changed.emit()


func name_of(friend: String) -> String:
	if is_friend(friend) and str(book("friends")[friend].card.n) != "":
		return book("friends")[friend].card.n
	return friend.get_slice("#", 0)


func _keep() -> void:
	SaveManager.mark_dirty()
	changed.emit()
