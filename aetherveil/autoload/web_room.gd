class_name WebRoom
extends Node
## Sala con código para jugar desde el navegador (celular incluido).
##
## El servidor público de PeerJS solo presenta a los jugadores: reenvía la oferta y la respuesta de WebRTC.
## Después cada invitado habla directamente con el anfitrión, y Godot retransmite entre invitados como con ENet.

signal failed(reason: String)

const SERVER: String = "wss://0.peerjs.com"
const ROUTE: String = "/peerjs?key=peerjs&version=1.5.4&id=%s&token=%d"
const PREFIX: String = "velo-de-eter-"
const CODE_LENGTH: int = 5
## Sin letras que se confundan al dictarlas (0/O, 1/I...).
const LETTERS: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const ICE: Dictionary = { "iceServers": [{ "urls": ["stun:stun.l.google.com:19302", "stun:stun.cloudflare.com:3478"] }] }
const JOIN_TIMEOUT: float = 20.0
const HEARTBEAT: float = 5.0

var peer: WebRTCMultiplayerPeer
var code: String = ""
var is_ready: bool = false
var has_failed: bool = false
## Identifica a este jugador aunque vuelva con otro número de conexión.
static var _who: String = "%x%x" % [randi(), randi()]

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
static func host(p_peer: WebRTCMultiplayerPeer, wanted: String = "") -> WebRoom:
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
	room.peer = WebRTCMultiplayerPeer.new()
	var id := randi_range(2, 2147483000)
	room.peer.create_client(id)
	room._my_id = "%s%s-%d" % [PREFIX, p_code, id]
	return room


func _ready() -> void:
	_connect_socket()


func _connect_socket() -> void:
	_socket = WebSocketPeer.new()
	_socket.inbound_buffer_size = 1 << 18
	_socket.connect_to_url(_server() + ROUTE % [_my_id, _token])


## Con ?servidor=wss://… en la dirección se usa otro servidor PeerJS (uno propio, o el de las pruebas).
static func _server() -> String:
	if OS.has_feature("web"):
		var custom: Variant = JavaScriptBridge.eval("new URLSearchParams(location.search).get('servidor')", true)
		if custom is String and (custom.begins_with("wss://") or custom.begins_with("ws://localhost")):
			return custom
	return SERVER


func _process(delta: float) -> void:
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
			if _retry > 1.5 and (_hosting or not _sent_offer):
				_retry = 0.0
				_connect_socket()
	if not _hosting and _waiting > 0.0:
		if peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_waiting = -1.0
			return
		_waiting -= delta
		if _waiting <= 0.0:
			_fail("No se pudo entrar en la sala %s. Prueben en la misma WiFi." % code)


func _receive(text: String) -> void:
	var message: Variant = JSON.parse_string(text)
	if not message is Dictionary:
		return
	var from := str(message.get("src", ""))
	var payload: Dictionary = message.payload if message.get("payload") is Dictionary else {}
	match str(message.get("type", "")):
		"OPEN":
			is_ready = true
			if not _hosting and not _sent_offer:
				_sent_offer = true
				var link := _link(PREFIX + code, 1)
				if link != null:
					link.create_offer()
		"OFFER":
			var id := int(payload.get("id", 0))
			var who := str(payload.get("who", from))
			if not _hosting or id <= 1:
				return
			if str(payload.get("v", "")) != version():
				_send("ANSWER", from, { "no": "version", "v": version() })
				return
			if _seats.get(who, 0) not in multiplayer.get_peers() and multiplayer.get_peers().size() >= NetworkManager.MAX_PLAYERS - 1:
				_send("ANSWER", from, { "no": "full" })
				return
			# Vuelve quien se cortó: su asiento viejo se libera antes de sentarlo otra vez.
			if _hosting and _seats.has(who) and _seats[who] in multiplayer.get_peers():
				peer.disconnect_peer(_seats[who], true)
			if _hosting and id > 1 and not _links.has(from) and multiplayer.get_peers().size() < NetworkManager.MAX_PLAYERS - 1 and not id in multiplayer.get_peers():
				_seats[who] = id
				var link := _link(from, id)
				if link != null:
					link.set_remote_description("offer", str(payload.get("sdp", "")))
		"ANSWER":
			if payload.has("no") and not _hosting:
				_fail("La sala %s está llena (%d jugadores)." % [code, NetworkManager.MAX_PLAYERS] if payload.no == "full"
						else "Tu versión (%s) y la de la sala (%s) no coinciden: cierren y vuelvan a abrir el juego." % [version(), payload.get("v", "?")])
			elif _links.has(from):
				_links[from].set_remote_description("answer", str(payload.get("sdp", "")))
		"CANDIDATE":
			if _links.has(from):
				_links[from].add_ice_candidate(str(payload.get("media", "")), int(payload.get("index", 0)), str(payload.get("name", "")))
		"EXPIRE":
			if not _hosting:
				_fail("No existe la sala %s: revisa el código o pide que la abran." % code)


func _fail(reason: String) -> void:
	if not has_failed:
		has_failed = true
		failed.emit(reason)


func _link(other: String, id: int) -> WebRTCPeerConnection:
	var link := WebRTCPeerConnection.new()
	var error := link.initialize(ICE)
	if error != OK:
		return null
	link.session_description_created.connect(func(type: String, sdp: String) -> void:
		link.set_local_description(type, sdp)
		_send(type.to_upper(), other, { "sdp": sdp, "id": peer.get_unique_id(), "who": _who, "v": version() }))
	link.ice_candidate_created.connect(func(media: String, index: int, title: String) -> void:
		_send("CANDIDATE", other, { "media": media, "index": index, "name": title }))
	peer.add_peer(link, id)
	_links[other] = link
	return link


func _send(type: String, to: String, payload: Dictionary) -> void:
	_socket.send_text(JSON.stringify({ "type": type, "dst": to, "payload": payload }))


func _exit_tree() -> void:
	_socket.close()
