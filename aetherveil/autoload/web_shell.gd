extends Node
## Autoload "WebShell": puente con tools/web/velo.js. Fuera del navegador no hace nada.

signal back_pressed

const REASONS: Dictionary[String, String] = {
	"video": "El celular liberó la memoria de vídeo; el juego se recuperó solo.",
	"motor": "Hubo un fallo y el juego se recuperó solo. Tu progreso está guardado.",
	"sistema": "La última vez el sistema cerró el juego: activé el modo ligero.",
}

## Motivo del último cierre inesperado ("" si no hubo).
var last_closure: String = ""
var _shell: JavaScriptObject
var _callbacks: Array[JavaScriptObject] = []
var _answer: JavaScriptObject


func _ready() -> void:
	if not OS.has_feature("web"):
		return
	_shell = JavaScriptBridge.get_interface("Velo")
	if _shell == null:
		return
	last_closure = str(_shell.last)
	if last_closure in ["sistema", "video"]:
		Settings.learn_low()
	# Hay que retener los callbacks: si se liberan, el navegador llama al vacío.
	_callbacks = [JavaScriptBridge.create_callback(func(_args: Array) -> void: back_pressed.emit()), JavaScriptBridge.create_callback(_on_hidden)]
	_shell.back = _callbacks[0]
	_shell.hide = _callbacks[1]


## El navegador puede no volver nunca de aquí: se guarda ya, sin esperar al siguiente fotograma.
func _on_hidden(_args: Array) -> void:
	SaveManager.save_game()
	JavaScriptBridge.force_fs_sync()


func set_playing(playing: bool, code: String = "", host: bool = false) -> void:
	if _shell != null:
		_shell.setPlaying(playing, code, host)


## Bordes que no se deben usar, como parte de la pantalla: izquierda, arriba, derecha y abajo.
func safe_area() -> Vector4:
	if _shell == null:
		return Vector4.ZERO
	var parts := str(_shell.safe()).split_floats(",")
	return Vector4(parts[0], parts[1], parts[2], parts[3]) if parts.size() == 4 else Vector4.ZERO


## Jefe que se quiere probar desde el enlace ("" si ninguno).
func trial() -> String:
	return str(_shell.trial()) if _shell != null else ""


func available() -> bool:
	return _shell != null


## Devuelve false fuera del navegador: allí la música la toca Godot.
func music(track: StringName) -> bool:
	if _shell == null:
		return false
	_shell.music(String(track))
	return true


func music_volume(value: float) -> void:
	if _shell != null:
		_shell.musicVolume(value)


## 32 cifras hexadecimales del generador seguro del navegador; "" fuera de él.
func random_hex() -> String:
	return str(_shell.random()) if _shell != null else ""


## Pide un texto con un campo de la página, arriba del todo: el teclado del celular no mueve ni tapa el juego.
func ask(title: String, text: String, limit: int, done: Callable, secret: bool = false) -> bool:
	if _shell == null:
		return false
	_answer = JavaScriptBridge.create_callback(func(args: Array) -> void: done.call(str(args[0]) if not args.is_empty() and args[0] != null else null))
	_shell.ask(title, text, limit, secret, _answer)
	return true


func keep_room() -> void:
	if _shell != null:
		_shell.touchRoom()


func invite(code: String) -> void:
	if _shell != null:
		_shell.invite(code)
	else:
		DisplayServer.clipboard_set(code)


## Abre WhatsApp con el código y el enlace ya escritos.
func whatsapp(code: String) -> void:
	if _shell != null:
		_shell.whatsapp(code)


## Copia al portapapeles. En el navegador hay que hacerlo desde la página.
func copy(text: String) -> void:
	if _shell != null:
		_shell.copy(text)
	else:
		DisplayServer.clipboard_set(text)


func room_link(code: String) -> String:
	return str(JavaScriptBridge.eval("location.origin+location.pathname", true)) + "?sala=" + code if _shell != null else code


func fullscreen() -> void:
	if _shell != null:
		_shell.keepWindowed = false
		_shell.fullscreen()


## Sala en la que se estaba hace un momento: { code, host } o vacío.
func recent_room() -> Dictionary:
	if _shell == null:
		return {}
	var room: Variant = JSON.parse_string(str(_shell.room()))
	return room if room is Dictionary and WebRoom.is_code(str(room.get("code", ""))) else {}


## La página se recargó sola tras un fallo: hay que volver a la sala sin preguntar.
func should_resume() -> bool:
	return _shell != null and bool(_shell.resume)


## Código que venía en el enlace de invitación.
func invited_to() -> String:
	if _shell == null:
		return ""
	var code := str(JavaScriptBridge.eval("(new URLSearchParams(location.search).get('sala')||'').toUpperCase().slice(0,5)", true))
	return code if WebRoom.is_code(code) else ""
