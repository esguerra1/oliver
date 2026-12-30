extends Node
## Autoload "Settings": volumen y accesibilidad, en user://settings.cfg.

const PATH: String = "user://settings.cfg"

var music: float = 0.8
var effects: float = 0.8
## Menos partículas y menos lluvia: para celulares modestos. Se activa solo si el juego va lento.
var light: bool = false
## Opacidad de los controles táctiles.
var controls: float = 1.0
var haptics: bool = true

var _slow_time: float = 0.0

signal light_changed(on: bool)


func _enter_tree() -> void:
	for bus: StringName in [&"Music", &"Effects"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(-1 + AudioServer.bus_count, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	# Red de seguridad: muchos golpes a la vez no saturan.
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	var file := ConfigFile.new()
	file.load(PATH)
	set_music(file.get_value("audio", "music", music), false)
	set_effects(file.get_value("audio", "effects", effects), false)
	set_shake(file.get_value("access", "shake", 1.0), false)
	set_flashes(file.get_value("access", "flashes", true), false)
	set_light(file.get_value("video", "light", false), false)
	controls = clampf(file.get_value("touch", "opacity", 1.0), 0.2, 1.0)
	haptics = file.get_value("touch", "haptics", true)


func set_music(value: float, store: bool = true) -> void:
	music = value
	_volume(&"Music", value)
	WebShell.music_volume(value * value)
	_store(store)


func set_effects(value: float, store: bool = true) -> void:
	effects = value
	_volume(&"Effects", value)
	_store(store)


func set_shake(value: float, store: bool = true) -> void:
	CameraShake.strength = value
	_store(store)


func set_flashes(value: bool, store: bool = true) -> void:
	CharacterVisual.flashes = value
	_store(store)


func set_controls(value: float) -> void:
	controls = clampf(value, 0.2, 1.0)
	_store(true)


func set_haptics(value: bool) -> void:
	haptics = value
	_store(true)


## Vibración breve en celulares. Safari no la tiene: allí no pasa nada.
func buzz(milliseconds: int) -> void:
	if haptics and TouchControls.active:
		Input.vibrate_handheld(milliseconds)


func set_light(value: bool, store: bool = true) -> void:
	if value != light:
		light = value
		light_changed.emit(value)
	_store(store)


## Solo en partida y con pantalla táctil: 6 segundos por debajo de 32 fps bastan para aligerar.
func _process(delta: float) -> void:
	if light or not TouchControls.active or get_tree().get_node_count_in_group(&"players") == 0:
		_slow_time = 0.0
		return
	_slow_time = _slow_time + delta if Engine.get_frames_per_second() < 32.0 else maxf(0.0, _slow_time - delta * 2.0)
	if _slow_time > 6.0:
		set_light(true)


## El oído es logarítmico: el deslizador va al cuadrado antes de pasar a decibelios.
func _volume(bus: StringName, value: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, value <= 0.01)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value * value, 0.0001)))


func _store(really: bool) -> void:
	if not really:
		return
	var file := ConfigFile.new()
	file.set_value("audio", "music", music)
	file.set_value("audio", "effects", effects)
	file.set_value("video", "light", light)
	file.set_value("touch", "opacity", controls)
	file.set_value("touch", "haptics", haptics)
	file.set_value("access", "shake", CameraShake.strength)
	file.set_value("access", "flashes", CharacterVisual.flashes)
	file.save(PATH)
