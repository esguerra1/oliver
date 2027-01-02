extends Node
## Autoload "Settings": volumen y accesibilidad, en user://settings.cfg.

const PATH: String = "user://settings.cfg"
## Fuerza de la sacudida con «Reducir sacudida de cámara».
const CALM_SHAKE: float = 0.35

var music: float = 0.8
var effects: float = 0.8
## Calidad gráfica. &"auto" (predeterminado) mira el aparato y, si va lento, baja solo un escalón; las otras tres se respetan
## siempre. Cambia cuántas partículas, gotas y restos hay y cada cuánto se repinta el panel; el arte es el mismo en todas.
const QUALITIES: Dictionary[StringName, String] = { &"auto": "Predeterminado", &"low": "Bajo", &"medium": "Medio", &"high": "Alto" }
const LOW: int = 0
const MEDIUM: int = 1
const HIGH: int = 2
var quality: StringName = &"auto"
## Nivel en uso: LOW, MEDIUM o HIGH.
var tier: int = HIGH
var light: bool:
	get:
		return tier == LOW
## Cantidad de partículas, de 0 a 1.
var density: float:
	get:
		return [0.35, 0.7, 1.0][tier]
## Opacidad de los controles táctiles.
var controls: float = 1.0
var haptics: bool = true
## Con cuatro a la vez el jefe tiene que seguir viéndose: cuánto se ven los efectos de los compañeros, de 0 a 1.
const ALLY_FX: Dictionary[StringName, float] = { &"low": 0.15, &"medium": 0.28, &"high": 0.6 }
var ally_fx: StringName = &"medium"
## Retardo y fotogramas bajo el minimapa.
var show_net: bool = false
## Con teclado: mantener una habilidad enseña su alcance y soltarla la lanza.
var hold_to_aim: bool = false

var _slow_time: float = 0.0

## Lo que se aprendió de este aparato en modo automático; -1 = aún nada.
var _learned: int = -1

signal quality_changed(tier: int, by_itself: bool)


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
	_learned = file.get_value("video", "learned", LOW if file.get_value("video", "light", false) else -1)
	set_quality(StringName(str(file.get_value("video", "quality", "auto"))), false)
	controls = clampf(file.get_value("touch", "opacity", 1.0), 0.2, 1.0)
	haptics = file.get_value("touch", "haptics", true)
	hold_to_aim = file.get_value("access", "hold_to_aim", false)
	show_net = file.get_value("video", "net_line", false)
	set_ally_fx(StringName(str(file.get_value("video", "ally_fx", "medium"))), false)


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


func set_show_net(value: bool) -> void:
	show_net = value
	_store(true)


func set_hold_to_aim(value: bool) -> void:
	hold_to_aim = value
	_store(true)


## Vibración breve en celulares. Safari no la tiene: allí no pasa nada.
func buzz(milliseconds: int) -> void:
	if haptics and TouchControls.active:
		Input.vibrate_handheld(milliseconds)


func set_quality(value: StringName, store: bool = true) -> void:
	quality = value if QUALITIES.has(value) else &"auto"
	_set_tier(_guess() if quality == &"auto" else [&"low", &"medium", &"high"].find(quality), false)
	_store(store)


func set_ally_fx(value: StringName, store: bool = true) -> void:
	ally_fx = value if ALLY_FX.has(value) else &"medium"
	_store(store)


func ally_presence() -> float:
	return ALLY_FX[ally_fx]


func _set_tier(value: int, by_itself: bool) -> void:
	if value == tier:
		return
	tier = value
	Flow.thrift = tier == LOW
	quality_changed.emit(tier, by_itself)


## Punto de partida según el aparato: memoria y núcleos en la web, pantalla táctil o no.
func _guess() -> int:
	if _learned >= 0:
		return _learned
	if not DisplayServer.is_touchscreen_available():
		return HIGH
	if OS.has_feature("web"):
		var memory := float(JavaScriptBridge.eval("navigator.deviceMemory || 4", true))
		var cores := float(JavaScriptBridge.eval("navigator.hardwareConcurrency || 4", true))
		return LOW if memory <= 3.0 or cores <= 4.0 and memory < 4.0 else MEDIUM
	return MEDIUM


## La última visita acabó en un cierre inesperado: en automático se empieza con lo más ligero.
func learn_low() -> void:
	_learned = LOW
	if quality == &"auto":
		_set_tier(LOW, true)
	_store(true)


## En automático y en partida: 6 segundos por debajo de 32 fps bastan para bajar un escalón.
func _process(delta: float) -> void:
	if light or quality != &"auto" or get_tree().get_node_count_in_group(&"players") == 0:
		_slow_time = 0.0
		return
	_slow_time = _slow_time + delta if Engine.get_frames_per_second() < 32.0 else maxf(0.0, _slow_time - delta * 2.0)
	if _slow_time > 6.0:
		_slow_time = 0.0
		_learned = tier - 1
		_set_tier(_learned, true)
		_store(true)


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
	file.set_value("video", "quality", String(quality))
	file.set_value("video", "learned", _learned)
	file.set_value("video", "net_line", show_net)
	file.set_value("video", "ally_fx", String(ally_fx))
	file.set_value("touch", "opacity", controls)
	file.set_value("touch", "haptics", haptics)
	file.set_value("access", "hold_to_aim", hold_to_aim)
	file.set_value("access", "shake", CameraShake.strength)
	file.set_value("access", "flashes", CharacterVisual.flashes)
	file.save(PATH)


## Lo que viaja con la cuenta. Los gráficos no: dependen de cada aparato.
func export() -> Dictionary:
	return { "musica": music, "efectos": effects, "temblor": CameraShake.strength, "destellos": CharacterVisual.flashes, "botones": controls, "vibracion": haptics, "mantener": hold_to_aim }


func adopt(raw: Dictionary) -> void:
	if raw.is_empty():
		return
	set_music(clampf(float(raw.get("musica", music)), 0.0, 1.0), false)
	set_effects(clampf(float(raw.get("efectos", effects)), 0.0, 1.0), false)
	set_shake(clampf(float(raw.get("temblor", CameraShake.strength)), 0.0, 1.0), false)
	set_flashes(bool(raw.get("destellos", CharacterVisual.flashes)), false)
	haptics = bool(raw.get("vibracion", haptics))
	hold_to_aim = bool(raw.get("mantener", hold_to_aim))
	set_controls(float(raw.get("botones", controls)))
