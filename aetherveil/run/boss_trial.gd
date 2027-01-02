class_name BossTrial
extends Node
## Probar un jefe sin recorrer su mazmorra: .../velo/?jefe=coloso (o, sin navegador, --jefe=coloso). Se empieza al pie de su
## escalinata con tu personaje, siempre a solas, y nada de lo que pase se guarda.

const NAMES: Dictionary[String, StringName] = { "coloso": &"grove", "vulcanor": &"cinder", "devorador": &"dunes", "leviatan": &"sunken", "oraculo": &"quartz",
	"ekkarion": &"eclipse", "naerun": &"mire", "morvath": &"peaks", "maitehk": &"court" }
const START := Vector2(0, -520)
## Nivel mínimo con el que se entra: el combate tiene que durar.
const LEVEL: int = 8

static var on: bool = false

var _biome: StringName


## Mazmorra del jefe pedido, o "" si no se ha pedido ninguno.
static func wanted() -> StringName:
	var id := WebShell.trial()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--jefe="):
			id = arg.trim_prefix("--jefe=")
	return NAMES.get(id.to_lower(), &"")


func _init(biome: StringName) -> void:
	_biome = biome


func _ready() -> void:
	on = true
	SaveManager.enabled = false
	var profile := SaveManager.profile
	profile.wake = Awakening.Stage.ALL
	profile.level = maxi(profile.level, LEVEL)
	if profile.player_name == "":
		profile.player_name = "Viajero"
	Arena.start_map = _biome
	NetworkManager.alone.call_deferred()
	var main := get_parent() as Main
	while main.arena == null or main.ui == null or main.ui.player == null or not NavGrid.of(self).is_ready():
		await get_tree().process_frame
	await get_tree().create_timer(0.5).timeout
	var run := main.arena.run
	run.purified.assign(run.biome.monoliths.keys())
	# Nadie más por el camino.
	for i: int in run.biome.camps.size():
		run._woken[i] = true
	run.gate_open = true
	run._send()
	main.ui.player.server_teleport(START)
	main.ui.notice("Modo de prueba: nada se guarda", UiKit.GOLD)
	NetworkManager.session_ended.connect(_over)


## Al salir se vuelve al juego normal, con la partida como estaba.
func _over(_reason: String) -> void:
	on = false
	SaveManager.enabled = true
	if not SaveManager.load_game():
		SaveManager.start_fresh()
	SaveManager._dirty = false
	queue_free()
