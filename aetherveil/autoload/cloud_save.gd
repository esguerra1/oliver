extends Node
## Autoload "CloudSave": la cuenta del jugador y cuándo se sube la partida. La red y las contraseñas son cosa de
## tools/web/CloudSaveManager.js; guardar en el aparato, de SaveManager. Sin cuenta (o fuera del navegador) no hace nada.
##
## Cada cuenta tiene su propia partida en el aparato (SaveManager.use_slot). Registrarse convierte la del invitado en la de
## la cuenta. Se sube a los 30 s de un cambio, y enseguida al gastar, mejorar o terminar una incursión.

signal state_changed
## Texto para el jugador: qué partida se ha quedado.
signal notice(text: String)

enum State { GUEST, IDLE, SYNCING, OFFLINE }

const DEBOUNCE: float = 30.0
const SOON: float = 1.5
const RETRY: float = 45.0
const MEMORY: String = "velo.cuenta"

var state: State = State.GUEST:
	set(value):
		if state != value:
			state = value
			state_changed.emit()
var email: String = ""
var uid: String = ""
## Quien pone la red: { available, provider, session(), run(accion, datos, al_acabar) }. Las pruebas ponen el suyo.
var backend: Object

## { uid: { version, mark, created } }, y "guest": ya eligió jugar como invitado.
var _memory: Dictionary = {}
var _left: float = -1.0
var _busy: bool = false


func _ready() -> void:
	backend = WebCloud.new()
	SaveManager.saved.connect(func() -> void:
		if uid != "" and (_left < 0.0 or _left > DEBOUNCE):
			_left = DEBOUNCE)
	begin()


## Recupera la sesión guardada y abre su partida.
func begin() -> void:
	if not backend.available():
		return
	var stored: Variant = JSON.parse_string(SaveManager.recall(MEMORY)) if SaveManager.recall(MEMORY) != "" else {}
	_memory = stored if stored is Dictionary else {}
	var session: Dictionary = backend.session()
	if session.has("uid"):
		_open(session)
		if not SaveManager.use_slot(uid):
			SaveManager.start_fresh()
		_reconcile()


func available() -> bool:
	return backend.available()


func linked() -> bool:
	return uid != ""


## En modo local la cuenta no sale de este navegador: hay que decirlo.
func only_here() -> bool:
	return backend.provider() == "local"


## Hay que enseñar el panel de entrada: ni cuenta ni invitado elegido.
func must_choose() -> bool:
	return available() and not linked() and not _memory.get("guest", false)


func play_as_guest() -> void:
	_memory["guest"] = true
	_remember()


# --- Cuenta -------------------------------------------------------------------------------------------

## done(error: String): "" si ha ido bien.
func register(address: String, password: String, done: Callable) -> void:
	backend.run("register", { "email": address, "password": password }, func(result: Dictionary) -> void:
		if not result.ok:
			done.call(result.message)
			return
		_adopt(result)
		done.call(""))


func login(address: String, password: String, done: Callable) -> void:
	backend.run("login", { "email": address, "password": password }, _entered.bind(done))


func google(done: Callable) -> void:
	backend.run("google", {}, _entered.bind(done))


func reset_password(address: String, done: Callable) -> void:
	backend.run("reset", { "email": address }, func(result: Dictionary) -> void: done.call("" if result.ok else result.message))


## Sube lo pendiente, cierra la sesión y vuelve a la partida del invitado (o a una nueva).
func logout() -> void:
	SaveManager.save_game()
	await sync()
	backend.run("logout", {}, func(_result: Dictionary) -> void: pass)
	uid = ""
	email = ""
	_left = -1.0
	_memory["guest"] = false
	_remember()
	if not SaveManager.use_slot(""):
		SaveManager.start_fresh()
	state = State.GUEST


## La partida del invitado pasa a ser la de la cuenta nueva.
func _adopt(session: Dictionary) -> void:
	_open(session)
	SaveManager.move_to_slot(uid)
	sync()


## Entrar en una cuenta que ya existe: manda su partida; la del invitado se queda guardada por si vuelve.
func _entered(result: Dictionary, done: Callable) -> void:
	if not result.ok:
		done.call(result.message)
		return
	SaveManager.save_game()
	var known: bool = _memory.has(result.uid)
	backend.run("pull", {}, func(cloud: Dictionary) -> void:
		if not cloud.ok and not known:
			# Sin saber qué hay en la nube no se abre una partida vacía encima.
			backend.run("logout", {}, func(_r: Dictionary) -> void: pass)
			done.call(cloud.message)
			return
		if cloud.ok and not cloud.found and not known:
			_adopt(result) # Cuenta recién creada con Google, o que nunca llegó a guardar.
		else:
			_open(result)
			if not SaveManager.use_slot(uid):
				SaveManager.start_fresh()
			_settle(cloud)
		done.call(""))


func _open(session: Dictionary) -> void:
	uid = str(session.uid)
	email = str(session.get("email", ""))
	if not _memory.has(uid):
		_memory[uid] = { "version": "", "mark": "", "created": Time.get_unix_time_from_system() }
	_remember()
	state = State.IDLE


# --- Sincronizar --------------------------------------------------------------------------------------

## Momento importante: se guarda aquí ya y en la nube en un suspiro (varias compras seguidas van juntas).
func soon() -> void:
	SaveManager.save_soon()
	if uid != "":
		_left = SOON if _left < 0.0 else minf(_left, SOON)


func _process(delta: float) -> void:
	if _left < 0.0 or uid == "":
		return
	_left -= delta
	if _left <= 0.0:
		_left = -1.0
		sync()


func _doc() -> Dictionary:
	return CloudDoc.from_save(SaveManager.snapshot(), Settings.export(), float(_memory[uid].get("created", 0.0)))


func sync() -> void:
	if uid == "" or _busy or not SaveManager.enabled:
		return
	var doc := _doc()
	var fresh := CloudDoc.mark(doc)
	if fresh == _memory[uid].mark:
		state = State.IDLE
		return
	var who := uid
	_busy = true
	state = State.SYNCING
	var answer := {}
	backend.run("push", { "doc": doc, "version": _memory[who].version }, func(result: Dictionary) -> void: answer.merge(result))
	while answer.is_empty():
		await get_tree().process_frame
	_busy = false
	if who != uid:
		return
	if answer.ok:
		_memory[who].merge({ "version": str(answer.version), "mark": fresh }, true)
		_remember()
		state = State.IDLE
	elif answer.code == "CONFLICT":
		_reconcile()
	else:
		state = State.OFFLINE
		_left = RETRY
		if answer.code == "SESSION":
			notice.emit(answer.message)


## Mira la nube y se queda con la partida que toca.
func _reconcile() -> void:
	state = State.SYNCING
	var who := uid
	backend.run("pull", {}, func(cloud: Dictionary) -> void:
		if who == uid:
			_settle(cloud))


## Si solo cambió un lado, manda ese. Si cambiaron los dos, el guardado más reciente (updatedAt), y se avisa.
func _settle(cloud: Dictionary) -> void:
	if not cloud.ok:
		state = State.OFFLINE
		_left = RETRY
		notice.emit(cloud.message)
		return
	var book: Dictionary = _memory[uid]
	if not cloud.found:
		book.version = ""
		book.mark = ""
		sync()
		return
	var moved: bool = str(cloud.version) != book.version
	var touched: bool = CloudDoc.mark(_doc()) != book.mark
	var remote: Dictionary = cloud.doc if cloud.doc is Dictionary else {}
	book.version = str(cloud.version)
	if not moved:
		_remember()
		sync()
		return
	if touched and book.mark != "" and float(SaveManager.saved_at) > float(remote.get("updatedAt", 0.0)):
		notice.emit("Había otra partida en la nube: se queda la de este aparato, que es más reciente")
		_remember()
		sync()
		return
	if touched and book.mark != "":
		notice.emit("Partida más reciente cargada desde la nube")
	SaveManager.adopt(CloudDoc.to_save(remote))
	var social: Dictionary = remote.get("social") if remote.get("social") is Dictionary else {}
	Settings.adopt(social.get("config") if social.get("config") is Dictionary else {})
	var profile_part: Dictionary = remote.get("profile") if remote.get("profile") is Dictionary else {}
	book.created = float(profile_part.get("creacion", book.created))
	book.mark = CloudDoc.mark(_doc())
	_remember()
	state = State.IDLE


func _remember() -> void:
	SaveManager.retain(MEMORY, JSON.stringify(_memory))


## Puente con la página.
class WebCloud extends RefCounted:
	var _page: JavaScriptObject
	var _waiting: Array[JavaScriptObject] = []

	func _init() -> void:
		if OS.has_feature("web"):
			_page = JavaScriptBridge.get_interface("CloudSave")

	func available() -> bool:
		return _page != null

	func provider() -> String:
		return str(_page.provider()) if _page != null else ""

	func session() -> Dictionary:
		var stored: Variant = JSON.parse_string(str(_page.session()))
		return stored if stored is Dictionary else {}

	func run(action: String, args: Dictionary, done: Callable) -> void:
		var holder: Array[JavaScriptObject] = []
		var callback := JavaScriptBridge.create_callback(func(answer: Array) -> void:
			var result: Variant = JSON.parse_string(str(answer[0]))
			_waiting.erase(holder[0])
			done.call(result if result is Dictionary else { "ok": false, "code": "OFFLINE", "message": "Sin conexión, cargando guardado local" }))
		holder.append(callback)
		# Hay que retenerlo hasta que conteste.
		_waiting.append(callback)
		_page.run(action, JSON.stringify(args), callback)
