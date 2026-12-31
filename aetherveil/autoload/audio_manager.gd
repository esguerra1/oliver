extends Node
## Autoload "Sfx": sonidos cortos con tono variable y música con fundido. Un nombre es una receta de SoundFx (sonido
## fabricado) o un archivo de assets/sfx.

const VOICES: int = 16
const MUSIC_DB: float = -4.0
## Varias tomas del mismo sonido para que no canse.
const GROUPS: Dictionary[StringName, Array] = {
	&"swing": [&"swing_1", &"swing_2", &"swing_3"], &"hit": [&"hit_1", &"hit_2"], &"coin": [&"coin", &"coin_2"],
	&"slime": [&"slime", &"slime_2"], &"stone": [&"stone", &"stone_2"], &"spell": [&"spell", &"spell_2"],
	&"fire": [&"fire", &"fire_2"], &"forge": [&"forge", &"forge_2"], &"gem": [&"gem", &"gem_2"], &"ui": [&"click"],
}

var _voices: Array[AudioStreamPlayer] = []
var _next: int = 0
var _streams: Dictionary[StringName, AudioStream] = {}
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
		if distance > 420.0:
			return
		volume_db -= distance / 24.0
	# En plena batalla no hay sitio para todo: lo más flojo se calla antes de pisar lo importante.
	if volume_db < -8.0 and _busy_voices() > VOICES - 4:
		return
	var file: StringName = GROUPS[sound].pick_random() if GROUPS.has(sound) else sound
	if not _streams.has(file):
		_streams[file] = SoundFx.stream(file) if SoundFx.has(file) else load("res://assets/sfx/%s.ogg" % file)
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _streams[file]
	voice.volume_db = volume_db - 5.0
	voice.pitch_scale = pitch * randf_range(0.93, 1.07)
	voice.play()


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
