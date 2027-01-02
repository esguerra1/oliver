extends Node
## Autoload "Sfx": efectos con tono variable, voces y música con fundido. Un nombre es un archivo de assets/sfx, o varias tomas
## (nombre_1, nombre_2…) que se alternan para no cansar. Todo lo crea tools/audio/build_audio.py.

const VOICES: int = 16
const MUSIC_DB: float = -4.0
## Lo que baja la música mientras alguien habla.
const DUCK: float = 0.3
## Y lo que bajan los golpes, para que la frase se entienda.
const DUCK_DB: float = -6.0
## Entre una frase de combate de un jugador y la siguiente, sea de quien sea.
const SHOUT_GAP: float = 10.0
const EFFECTS_DB: float = -3.0
const EARSHOT: float = 420.0
const MAX_TAKES: int = 6
## Lo que suena en cualquier pelea: se prepara durante la presentación y así no da tirones.
const COMMON: Array[StringName] = [&"ui", &"open", &"close", &"swing", &"hit", &"hit_hard", &"punch", &"crit", &"dash", &"step", &"step_grass", &"step_sand", &"die", &"coin", &"gem", &"pick", &"heal", &"fx_slam"]

var _voices: Array[AudioStreamPlayer] = []
var _next: int = 0
var _streams: Dictionary[StringName, AudioStream] = {}
var _takes: Dictionary[StringName, Array] = {}
var _pending: Array[StringName] = []
var _speaker: AudioStreamPlayer
var _duck_left: float = 0.0
var _shout_wait: float = 0.0
## Lo que suena es la frase de un jugador: un jefe puede cortarla.
var _shouting: bool = false
## El jefe tiene la palabra, con voz o solo con texto.
var _floor_left: float = 0.0
var _music: AudioStreamPlayer
var _track: StringName = &""
## La que suena de verdad (al cambiar, la nueva entra tras el fundido) y por dónde iba cada una.
var _playing: StringName = &""
var _spots: Dictionary[StringName, float] = {}
var _fade: Tween
var _last_played: Dictionary[StringName, int] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"Effects"
		add_child(voice)
		_voices.append(voice)
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	_music.volume_db = -60.0
	add_child(_music)
	_speaker = AudioStreamPlayer.new()
	_speaker.bus = &"Effects"
	add_child(_speaker)


func _process(delta: float) -> void:
	# De uno en uno: preparar un sonido en la web cuesta unos milisegundos.
	if not _pending.is_empty():
		var file: StringName = _pending.pop_back()
		var stream := _stream(file)
		if OS.has_feature("web") and not AudioServer.is_stream_registered_as_sample(stream):
			AudioServer.register_stream_as_sample(stream)
	_shout_wait = maxf(0.0, _shout_wait - delta)
	_floor_left = maxf(0.0, _floor_left - delta)
	if _duck_left > 0.0:
		_duck_left -= delta
		if _duck_left <= 0.0:
			_duck(1.0)


## `at` atenúa con la distancia a la cámara; sin él suena igual en todas partes.
func play(sound: StringName, volume_db: float = 0.0, at: Vector2 = Vector2.INF, pitch: float = 1.0) -> void:
	# El mismo sonido dos veces en el mismo instante solo sube el volumen: se descarta.
	var now := Time.get_ticks_msec()
	if now - _last_played.get(sound, -1000) < 45:
		return
	_last_played[sound] = now
	if at != Vector2.INF:
		var camera := get_viewport().get_camera_2d()
		var distance := camera.get_screen_center_position().distance_to(at) if camera != null else 0.0
		if distance > EARSHOT:
			return
		volume_db -= distance / 24.0
	# En plena batalla no hay sitio para todo: lo más flojo se calla antes de pisar lo importante.
	if volume_db < -8.0 and _busy_voices() > VOICES - 4:
		return
	var takes := _takes_of(sound)
	if takes.is_empty():
		return
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _stream(takes.pick_random())
	voice.stop()
	voice.volume_db = volume_db + EFFECTS_DB + (DUCK_DB if _duck_left > 0.0 else 0.0)
	voice.pitch_scale = pitch * randf_range(0.93, 1.07)
	voice.play()


## Una frase (assets/voice). Solo habla uno a la vez y la música baja mientras tanto. `at`: quien está lejos no se oye.
func voice(line: StringName, at: Vector2 = Vector2.INF) -> void:
	var path := "res://assets/voice/%s.ogg" % line
	if not ResourceLoader.exists(path):
		return
	if at != Vector2.INF:
		var camera := get_viewport().get_camera_2d()
		if camera != null and camera.get_screen_center_position().distance_to(at) > EARSHOT * 0.7:
			return
	# El rugido que ya sonaba también se aparta: si no, pisa las primeras palabras.
	if _duck_left <= 0.0:
		for other in _voices:
			if other.playing:
				other.volume_db += DUCK_DB
	_shouting = false
	_speaker.stream = load(path)
	_speaker.play()
	_duck_left = _speaker.stream.get_length()
	_duck(DUCK)


## La frase de un jugador en combate: se calla si habla alguien o si otro habló hace poco.
func shout(line: StringName, at: Vector2) -> void:
	if _shout_wait > 0.0 or _floor_left > 0.0 or _duck_left > 0.0:
		return
	voice(line, at)
	if _duck_left > 0.0:
		_shouting = true
		_shout_wait = SHOUT_GAP


## El jefe toma la palabra: corta a los jugadores y nadie más habla hasta que termine.
func give_floor(seconds: float) -> void:
	_floor_left = maxf(_floor_left, seconds)
	if _shouting:
		hush_voice()


## Calla a quien esté hablando.
func hush_voice() -> void:
	_speaker.stop()
	_shouting = false
	_duck_left = minf(_duck_left, 0.01) # en el siguiente cuadro la música vuelve a su sitio


## Deja listos estos sonidos poco a poco, antes de que hagan falta.
func warm(sounds: Array[StringName]) -> void:
	for sound in sounds:
		for take: StringName in _takes_of(sound):
			if not _streams.has(take):
				_pending.append(take)


func _takes_of(sound: StringName) -> Array:
	if not _takes.has(sound):
		var found: Array[StringName] = []
		if ResourceLoader.exists("res://assets/sfx/%s.ogg" % sound):
			found.append(sound)
		else:
			for i in range(1, MAX_TAKES + 1):
				if ResourceLoader.exists("res://assets/sfx/%s_%d.ogg" % [sound, i]):
					found.append(StringName("%s_%d" % [sound, i]))
		if found.is_empty():
			push_warning("Falta el sonido %s" % sound)
		_takes[sound] = found
	return _takes[sound]


func _stream(file: StringName) -> AudioStream:
	if not _streams.has(file):
		_streams[file] = load("res://assets/sfx/%s.ogg" % file)
	return _streams[file]


func _duck(amount: float) -> void:
	if WebShell.available():
		WebShell.music_volume(Settings.music * Settings.music * amount)
	else:
		_music.volume_linear = db_to_linear(MUSIC_DB) * amount


func _busy_voices() -> int:
	var busy := 0
	for voice in _voices:
		if voice.playing:
			busy += 1
	return busy


## Las de exploración y combate siguen por donde iban; las de jefe y victoria empiezan siempre desde el principio.
static func resumes(track: StringName) -> bool:
	return track != &"victory" and not track.begins_with("boss_")


func music(track: StringName) -> void:
	if track == _track:
		return
	if _music.playing and _playing == _track:
		_spots[_track] = _music.get_playback_position()
	_track = track
	if WebShell.music(track):
		WebShell.music_volume(Settings.music * Settings.music)
		return
	if _fade != null:
		_fade.kill()
	var tween := create_tween()
	_fade = tween
	tween.tween_property(_music, ^"volume_db", -60.0, 0.35)
	tween.tween_callback(_start_music)
	tween.tween_property(_music, ^"volume_db", MUSIC_DB, 0.7)


func _start_music() -> void:
	_music.stop()
	if _track == &"":
		return
	var stream := load("res://assets/music/%s.ogg" % _track) as AudioStreamOggVorbis
	stream.loop = true
	_music.stream = stream
	_playing = _track
	_music.play(_spots.get(_track, 0.0) if resumes(_track) else 0.0)
