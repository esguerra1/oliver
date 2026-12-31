class_name WebRoom
extends Node
## Sala con código para jugar desde el navegador (celular incluido).
##
## El servidor público de PeerJS solo presenta a los jugadores: reenvía la oferta y la respuesta de WebRTC (véase PeerTalk).
## Después cada invitado habla directamente con el anfitrión (o por un relevo si sus redes no se ven: véase RoomPeer), y Godot retransmite entre invitados como con ENet.

signal failed(reason: String)
## Aún se busca la sala: qué contarle a quien espera.
signal waiting(text: String)

const SERVER: String = "wss://0.peerjs.com"
const ROUTE: String = "/peerjs?key=peerjs&version=1.5.4&id=%s&token=%d"
const PREFIX: String = "velo-de-eter-"
const CODE_LENGTH: int = 5
## Sin letras que se confundan al dictarlas (0/O, 1/I...).
const LETTERS: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
## STUN para verse directamente. Los TURN públicos que trae PeerJS retransmiten cuando las redes no lo permiten (datos móviles).
const ICE: Dictionary = { "iceServers": [
	{ "urls": ["stun:stun.l.google.com:19302", "stun:stun.cloudflare.com:3478"] },
	{ "urls": ["turn:eu-0.turn.peerjs.com:3478", "turn:us-0.turn.peerjs.com:3478"], "username": "peerjs", "credential": "peerjsp" },
] }
## Quien creó la sala puede estar aún en WhatsApp mandando el código: se le espera un buen rato.
const JOIN_TIMEOUT: float = 90.0
## Al final del aviso de fallo va R1 (este jugador no llegó a ningún relevo) o R2 (llegó, pero el anfitrión no contestó por él).
## Una vez que la sala contestó, lo que puede tardar en abrirse el camino entre los dos teléfonos.
const LINK_TIMEOUT: float = 40.0
## Lo que se le da a la conexión directa antes de ir por el relevo.
const DIRECT_TIME: float = 7.0
const ASK_AGAIN: float = 3.0
const HEARTBEAT: float = 5.0

var peer: RoomPeer
var code: String = ""
var is_ready: bool = false
var has_failed: bool = false
## Qué falló: full, version, silent o link (véase RoomTrouble).
var problem: StringName = &""
## Identifica a este jugador aunque vuelva con otro número de conexión.
static var _who: String = "%x%x" % [randi(), randi()]
## Salas con las que ya se vio que la conexión directa no sale: al volver no se pierde tiempo.
static var _far: Dictionary[String, bool] = {}

var _hosting: bool = false
var _socket := WebSocketPeer.new()
var _my_id: String
## El mismo en cada reintento: con otro, el servidor diría que el código ya está ocupado.
var _token: int = randi()
var _seats: Dictionary[String, int] = {}
var _sent_offer: bool = false
var _links: Dictionary[String, WebRTCPeerConnection] = {}
var _heartbeat: float = HEARTBEAT
var _retry: float = 0.0
var _waiting: float = JOIN_TIMEOUT
## Lo enviado a cada uno, por si hay que repetirlo: el otro no estaba o se cortó el aviso.
var _sent: Dictionary[String, Array] = {}
var _calls: Dictionary[String, String] = {}
var _again: float = -1.0
var _answered: bool = false
var _warned: float = 0.0
var _last_ms: int = 0
var _hub := RelayHub.new()
var _key: String = Envelope.secret()
var _direct_left: float = -1.0


## Deja solo las letras y cifras, en mayúsculas; también entiende un enlace de invitación pegado entero.
static func tidy(text: String) -> String:
	var from := text.to_lower().find("sala=")
	var clean := ""
	for letter in (text.substr(from + 5, CODE_LENGTH) if from >= 0 else text).to_upper():
		if (letter >= "A" and letter <= "Z") or (letter >= "0" and letter <= "9"):
			clean += letter
	return clean.left(CODE_LENGTH)


## Por qué no vale un código, dicho para quien lo escribe; "" si vale.
static func complaint(code: String) -> String:
	if code.length() < CODE_LENGTH:
		return "El código tiene %d letras o números." % CODE_LENGTH
	for letter in code:
		if letter not in LETTERS:
			return "Los códigos no llevan «%s»: revísalo." % letter
	return ""


static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "1"))


static func is_code(text: String) -> bool:
	if text.length() != CODE_LENGTH:
		return false
	for letter in text:
		if letter not in LETTERS:
			return false
	return true


## Con `wanted` se vuelve a abrir la sala de antes, para que los demás la encuentren.
static func host(p_peer: RoomPeer, wanted: String = "") -> WebRoom:
	var room := WebRoom.new()
	room._hosting = true
	room.peer = p_peer
	room.code = wanted if is_code(wanted) else ""
	while room.code.length() < CODE_LENGTH:
		room.code += LETTERS[randi() % LETTERS.length()]
	room._my_id = PREFIX + room.code
	return room


static func guest(p_code: String) -> WebRoom:
	var room := WebRoom.new()
	room.code = p_code
	var id := randi_range(2, 2147483000)
	room.peer = RoomPeer.client(id)
	room._my_id = "%s%s-%d" % [PREFIX, p_code, id]
	return room


func _ready() -> void:
	add_child(_hub)
	_connect_socket()


func _connect_socket() -> void:
	_socket = WebSocketPeer.new()
	_socket.inbound_buffer_size = 1 << 18
	_socket.connect_to_url(server() + ROUTE % [_my_id, _token])


## Con ?servidor=wss://… en la dirección se usa otro servidor PeerJS (uno propio, o el de las pruebas).
static func server() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--servidor="):
			return arg.trim_prefix("--servidor=")
	if OS.has_feature("web"):
		var custom: Variant = JavaScriptBridge.eval("new URLSearchParams(location.search).get('servidor')", true)
		if custom is String and (custom.begins_with("wss://") or custom.begins_with("ws://localhost")):
			return custom
	return SERVER


func _process(delta: float) -> void:
	# Al volver de otra app el servidor puede habernos olvidado sin que la conexión lo note: se entra de nuevo.
	var now := Time.get_ticks_msec()
	if _last_ms > 0 and now - _last_ms > 20000:
		_socket.close()
		_connect_socket()
		_hub.renew()
	_last_ms = now
	_socket.poll()
	match _socket.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			while _socket.get_available_packet_count() > 0:
				_receive(_socket.get_packet().get_string_from_utf8())
			_heartbeat -= delta
			if _heartbeat <= 0.0:
				_heartbeat = HEARTBEAT
				_socket.send_text('{"type":"HEARTBEAT"}')
		WebSocketPeer.STATE_CLOSED:
			# Quien ya está jugando no nota el corte; el anfitrión vuelve a apuntarse para admitir a más gente.
			is_ready = false
			_retry += delta
			if _retry > 1.5 and (_hosting or not _answered):
				_retry = 0.0
				_connect_socket()
	if not _hosting and _waiting > 0.0:
		if peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_waiting = -1.0
			_direct_left = -1.0
			return
		if _direct_left > 0.0:
			_direct_left -= delta
			if _direct_left <= 0.0:
				_go_far()
		_waiting -= delta
		_warned += delta
		if _again > 0.0:
			_again -= delta
			if _again <= 0.0:
				_repeat(PREFIX + code)
		if _warned > 8.0 and not _answered:
			_warned = -9999.0
			waiting.emit("Esperando a la sala %s… Pide a quien la creó que vuelva al juego; entrarás sin hacer nada." % code)
		if _waiting <= 0.0:
			problem = &"link" if _answered else &"silent"
			_fail("La sala %s respondió, pero no se pudo entrar. Revisa tu internet y vuelve a tocar Unirse. (%s)" % [code, "R2" if _hub.is_online() else "R1"] if _answered
					else "Nadie contesta en la sala %s: revisa el código y que quien la creó tenga el juego abierto." % code)


func _receive(text: String) -> void:
	var message := PeerTalk.read(text)
	if message.is_empty():
		return
	var from: String = message.src
	var meta: Dictionary = message.meta
	match message.type:
		"OPEN":
			is_ready = true
			if not _hosting and not _sent_offer:
				_sent_offer = true
				var link := _link(PREFIX + code, 1)
				if link != null:
					link.create_offer()
			elif not _hosting and not _answered:
				_repeat(PREFIX + code)
		"OFFER":
			var id := int(str(meta.get("id", 0)))
			var who := str(meta.get("who", from))
			if meta.has("no") and not _hosting and from == PREFIX + code:
				problem = &"full" if meta.no == "full" else &"version"
				_fail("La sala %s está llena (%d jugadores)." % [code, NetworkManager.MAX_PLAYERS] if meta.no == "full"
						else "Tu versión (%s) y la de la sala (%s) no coinciden: cierren y vuelvan a abrir el juego." % [version(), meta.get("v", "?")])
				return
			if not _hosting or id <= 1:
				return
			# La misma petición otra vez: no le llegó la respuesta.
			if _links.has(from):
				_repeat(from)
				return
			if str(meta.get("v", "")) != version():
				_refuse(from, message, { "no": "version", "v": version() })
				return
			if _seats.get(who, 0) not in multiplayer.get_peers() and multiplayer.get_peers().size() >= NetworkManager.MAX_PLAYERS - 1:
				_refuse(from, message, { "no": "full" })
				return
			# Vuelve quien se cortó: su asiento viejo se libera antes de sentarlo otra vez.
			if _hosting and _seats.has(who) and _seats[who] in multiplayer.get_peers():
				peer.disconnect_peer(_seats[who], true)
			elif _seats.has(who):
				peer.drop(_seats[who])
			if _hosting and id > 1 and not _links.has(from) and multiplayer.get_peers().size() < NetworkManager.MAX_PLAYERS - 1 and not id in multiplayer.get_peers():
				_seats[who] = id
				_calls[from] = message.id
				var link := _link(from, id)
				if link != null:
					link.set_remote_description("offer", message.sdp)
				var key := str(meta.get("key", ""))
				if key.length() == 32 and key.is_valid_hex_number():
					peer.offer_line(_hub.add_line(id, key, true))
		"ANSWER":
			if _links.has(from) and not _answered:
				_answered = true
				_waiting = LINK_TIMEOUT
				_direct_left = 0.01 if _far.has(code) else DIRECT_TIME
				waiting.emit("Sala %s encontrada: conectando…" % code)
				_links[from].set_remote_description("answer", message.sdp)
		"CANDIDATE":
			if _links.has(from) and message.candidate != "":
				_links[from].add_ice_candidate(message.media, message.index, message.candidate)
		"EXPIRE":
			# Ahora mismo no está: código mal escrito, o quien la creó tiene el juego en segundo plano.
			if not _hosting and not _answered and _again <= 0.0:
				_again = ASK_AGAIN
				_warned = -9999.0
				waiting.emit("No encuentro la sala %s. ¿Está bien el código? Sigo buscando: que quien la creó abra el juego." % code)


func _fail(reason: String) -> void:
	if not has_failed:
		has_failed = true
		failed.emit(reason)


## Las dos redes no se ven: se entra por el relevo.
func _go_far() -> void:
	_far[code] = true
	waiting.emit("Sala %s encontrada: entrando por el camino alternativo…" % code)
	peer.use_line(_hub.add_line(1, _key, false))


func _link(other: String, id: int) -> WebRTCPeerConnection:
	var link := WebRTCPeerConnection.new()
	var error := link.initialize(ICE)
	if error != OK:
		return null
	link.session_description_created.connect(func(type: String, sdp: String) -> void:
		link.set_local_description(type, sdp)
		var mine := { "id": str(peer.get_unique_id()), "who": _who, "v": version(), "key": _key }
		_send(type.to_upper(), other, PeerTalk.offer(sdp, _calls[other], mine) if type == "offer" else PeerTalk.answer(sdp, _calls[other])))
	link.ice_candidate_created.connect(func(media: String, index: int, title: String) -> void:
		if title != "":
			_send("CANDIDATE", other, PeerTalk.candidate(media, index, title, _calls[other])))
	if not _calls.has(other):
		_calls[other] = PeerTalk.connection_id()
	peer.rtc.add_peer(link, id)
	_links[other] = link
	return link


func _send(type: String, to: String, payload: Dictionary) -> void:
	var text := PeerTalk.envelope(type, to, payload)
	if not _sent.has(to):
		_sent[to] = []
	_sent[to].append(text)
	if _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_socket.send_text(text)


## No puede entrar: se le dice por qué, en una OFFER nueva (la única que admite datos propios) con su misma descripción.
func _refuse(to: String, message: Dictionary, why: Dictionary) -> void:
	_socket.send_text(PeerTalk.envelope("OFFER", to, PeerTalk.offer(message.sdp, PeerTalk.connection_id(), why)))


func _repeat(to: String) -> void:
	if _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		for text: String in _sent.get(to, []):
			_socket.send_text(text)


func _exit_tree() -> void:
	_socket.close()
