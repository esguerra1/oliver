extends Node
## Autoload "SaveManager": guarda y carga el perfil en JSON.
##
## Se guarda solo cuando algo cambia (como mucho una vez cada pocos segundos), al cerrar y al volver al hub.
## Escribe primero un archivo temporal y conserva la copia anterior: un corte de luz no borra la partida.
##   -- --profile=user://otra.json   usa otro archivo
##   -- --no-save                    perfil temporal (las pruebas con --host/--join lo usan siempre)

signal profile_loaded
## Se ha escrito la partida en el aparato.
signal saved

const DEFAULT_PATH: String = "user://save_data.json"
## Copia en el navegador: Safari a veces vacía IndexedDB (donde vive user://) pero conserva localStorage, o al revés.
const MIRROR: String = "velo.partida"
const AUTOSAVE_SECONDS: float = 5.0

var path: String = DEFAULT_PATH
var enabled: bool = true
var profile: PlayerProfile = PlayerProfile.new()

## Hora del último guardado (unix).
var saved_at: float = 0.0

## Partida abierta: "" la del invitado, o el uid de una cuenta.
var _slot: String = ""
var _dirty: bool = false
var _left: float = 0.0


func _ready() -> void:
	var custom := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--profile="):
			path = arg.trim_prefix("--profile=")
			custom = true
		elif arg == "--no-save":
			enabled = false
		elif (arg == "--host" or arg == "--hub" or arg.begins_with("--join=")) and not custom:
			enabled = false
	enabled = enabled or custom
	# Quien no tiene partida empieza por la primera noche. Sin guardar (pruebas), con todo abierto.
	if not load_game() and enabled:
		profile.wake = Awakening.Stage.NEW
	profile.changed.connect(mark_dirty)


func _process(delta: float) -> void:
	_left -= delta
	if _dirty and _left <= 0.0:
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		if _dirty:
			save_game()


func mark_dirty() -> void:
	if not _dirty:
		_dirty = true
		_left = AUTOSAVE_SECONDS


## Cambio importante: al siguiente fotograma, no dentro de unos segundos.
func save_soon() -> void:
	_dirty = true
	_left = 0.0


## La partida tal como se escribe.
func snapshot() -> Dictionary:
	return profile.to_dict().merged({ "saved_at": saved_at })


# --- Una partida por cuenta ---------------------------------------------------------------------------

## Abre la partida de una cuenta ("" = invitado). Devuelve false si aún no hay ninguna.
func use_slot(id: String) -> bool:
	_slot = id if id.is_valid_filename() else id.md5_text()
	_dirty = false
	return load_game()


## Lo que se está jugando pasa a ser de esa cuenta; la del invitado queda libre.
func move_to_slot(id: String) -> void:
	var old := [_file(), _file() + ".bak"]
	_mirror("")
	_slot = id if id.is_valid_filename() else id.md5_text()
	save_game()
	for entry: String in old:
		if enabled and FileAccess.file_exists(entry):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(entry))


## Partida nueva en el hueco abierto.
func start_fresh() -> void:
	var blank := PlayerProfile.new()
	blank.wake = Awakening.Stage.NEW
	profile.load_dict(JSON.parse_string(JSON.stringify(blank.to_dict())))
	saved_at = 0.0
	profile_loaded.emit()


## Sustituye la partida por otra (de la nube) y la escribe. Los chats, que no viajan, se conservan.
func adopt(raw: Dictionary) -> void:
	var talk := profile.social
	var same: bool = raw.get("social", {}).get("tag", "") == talk.tag
	profile.load_dict(raw)
	if same:
		for shelf: String in ["chats", "unread", "recent", "refused"]:
			profile.social[shelf] = talk[shelf]
	save_game()
	profile_loaded.emit()


func _file() -> String:
	return path if _slot == "" else path.get_basename() + "_" + _slot + ".json"


## Notas pequeñas que no son partida (qué cuenta, si ya eligió invitado): en el navegador o en un archivo.
func retain(key: String, text: String) -> void:
	var shell := _storage()
	if shell != null:
		shell.keep(key, text)
	elif enabled:
		var file := FileAccess.open("user://%s.json" % key, FileAccess.WRITE)
		if file != null:
			file.store_string(text)


func recall(key: String) -> String:
	var shell := _storage()
	if shell != null:
		return str(shell.kept(key))
	var stored := "user://%s.json" % key
	return FileAccess.get_file_as_string(stored) if enabled and FileAccess.file_exists(stored) else ""


func save_game() -> Error:
	_dirty = false
	saved_at = Time.get_unix_time_from_system()
	saved.emit.call_deferred()
	if not enabled:
		return OK
	var text := JSON.stringify(snapshot())
	_mirror(text)
	var target := _file()
	var temporary := target + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		push_warning("No se pudo guardar: %s" % error_string(FileAccess.get_open_error()))
		return FileAccess.get_open_error()
	file.store_string(text)
	file.close()
	if FileAccess.file_exists(target):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(target), ProjectSettings.globalize_path(target + ".bak"))
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(target))


## Devuelve false si no había partida (o estaba dañada, también su copia).
func load_game() -> bool:
	if not enabled:
		return false
	var newest := {}
	var copy: Variant = JSON.parse_string(_mirrored())
	if copy is Dictionary:
		newest = copy
	for candidate: String in [_file(), _file() + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(candidate)) == OK and parser.data is Dictionary:
			# Gana la más reciente de las dos.
			if newest.is_empty() or float(parser.data.get("saved_at", 0.0)) >= float(newest.get("saved_at", 0.0)):
				newest = parser.data
			break
		push_warning("Partida dañada: %s" % candidate)
	if newest.is_empty():
		return false
	profile.load_dict(newest)
	saved_at = float(newest.get("saved_at", 0.0))
	_dirty = false
	profile_loaded.emit()
	return true


func _storage() -> JavaScriptObject:
	return JavaScriptBridge.get_interface("Velo") if OS.has_feature("web") else null


func _mirror(text: String) -> void:
	var shell := _storage()
	if shell != null:
		shell.keep(MIRROR + ("." + _slot if _slot != "" else ""), text)


func _mirrored() -> String:
	var shell := _storage()
	return str(shell.kept(MIRROR + ("." + _slot if _slot != "" else ""))) if shell != null else ""
