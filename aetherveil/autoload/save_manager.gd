extends Node
## Autoload "SaveManager": guarda y carga el perfil en JSON.
##
## Se guarda solo cuando algo cambia (como mucho una vez cada pocos segundos), al cerrar y al volver al hub.
## Escribe primero un archivo temporal y conserva la copia anterior: un corte de luz no borra la partida.
##   -- --profile=user://otra.json   usa otro archivo
##   -- --no-save                    perfil temporal (las pruebas con --host/--join lo usan siempre)

signal profile_loaded

const DEFAULT_PATH: String = "user://save_data.json"
## Copia en el navegador: Safari a veces vacía IndexedDB (donde vive user://) pero conserva localStorage, o al revés.
const MIRROR: String = "velo.partida"
const AUTOSAVE_SECONDS: float = 5.0

var path: String = DEFAULT_PATH
var enabled: bool = true
var profile: PlayerProfile = PlayerProfile.new()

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
	load_game()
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


func save_game() -> Error:
	_dirty = false
	if not enabled:
		return OK
	var text := JSON.stringify(profile.to_dict().merged({ "saved_at": Time.get_unix_time_from_system() }))
	_mirror(text)
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		push_warning("No se pudo guardar: %s" % error_string(FileAccess.get_open_error()))
		return FileAccess.get_open_error()
	file.store_string(text)
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak"))
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(path))


## Devuelve false si no había partida (o estaba dañada, también su copia).
func load_game() -> bool:
	if not enabled:
		return false
	var newest := {}
	var copy: Variant = JSON.parse_string(_mirrored())
	if copy is Dictionary:
		newest = copy
	for candidate: String in [path, path + ".bak"]:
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
	profile_loaded.emit()
	return true


func _storage() -> JavaScriptObject:
	return JavaScriptBridge.get_interface("Velo") if OS.has_feature("web") else null


func _mirror(text: String) -> void:
	var shell := _storage()
	if shell != null:
		shell.keep(MIRROR, text)


func _mirrored() -> String:
	var shell := _storage()
	return str(shell.kept(MIRROR)) if shell != null else ""
