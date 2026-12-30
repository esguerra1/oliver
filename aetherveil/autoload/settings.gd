extends Node
## Autoload "Settings": volumen y accesibilidad, en user://settings.cfg.

const PATH: String = "user://settings.cfg"

var music: float = 0.8
var effects: float = 0.8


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


func set_music(value: float, store: bool = true) -> void:
	music = value
	_volume(&"Music", value)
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
	file.set_value("access", "shake", CameraShake.strength)
	file.set_value("access", "flashes", CharacterVisual.flashes)
	file.save(PATH)
