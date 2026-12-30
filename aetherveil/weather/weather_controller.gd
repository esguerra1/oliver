class_name WeatherController
extends Node2D
## Pinta y sonoriza el clima. Solo lee WeatherManager: no decide nada ni toca el gameplay.
##
## Los emisores siguen a la cámara en píxeles enteros con local_coords desactivado: el área de emisión
## acompaña al jugador, pero cada gota se queda en su sitio del mundo. Como el proyecto dibuja a
## 480x270 (stretch "viewport"), las partículas caen en la misma cuadrícula que los sprites.

## Pico de opacidad del relámpago. Bájalo como opción de accesibilidad.
@export_range(0.0, 1.0, 0.05) var flash_strength: float = 0.6
@export var flash_time: float = 0.1

## Luz de la cabaña por dentro: tenue y cálida, para que manden la chimenea y las velas.
const INDOORS := Color(0.86, 0.76, 0.74)

@onready var tint: CanvasModulate = $Tint
@onready var emitters: Node2D = $Emitters
@onready var rain: GPUParticles2D = $Emitters/Rain
@onready var splashes: GPUParticles2D = $Emitters/Splashes
@onready var snow: GPUParticles2D = $Emitters/Snow
@onready var sand: GPUParticles2D = $Emitters/Sand
@onready var ash: GPUParticles2D = $Emitters/Ash
@onready var embers: GPUParticles2D = $Emitters/Embers
@onready var shards: GPUParticles2D = $Emitters/Shards
@onready var glints: GPUParticles2D = $Emitters/Glints
@onready var spores: GPUParticles2D = $Emitters/Spores
@onready var fog: ColorRect = $FogLayer/Fog
@onready var flash: ColorRect = $LightningLayer/Flash
@onready var forest_audio: AudioStreamPlayer = $Ambience/Forest
@onready var rain_audio: AudioStreamPlayer = $Ambience/Rain
@onready var wind_audio: AudioStreamPlayer = $Ambience/Wind
@onready var thunder_audio: AudioStreamPlayer = $Ambience/Thunder

var _flash_tween: Tween
var _amounts: Dictionary[GPUParticles2D, int] = {}


func _ready() -> void:
	for emitter: GPUParticles2D in emitters.get_children():
		_amounts[emitter] = emitter.amount
	_fit_quality()
	Settings.quality_changed.connect(func(_tier: int, _by_itself: bool) -> void: _fit_quality())
	flash.color.a = 0.0
	for player: AudioStreamPlayer in [forest_audio, rain_audio, wind_audio]:
		_make_loop(player.stream as AudioStreamWAV)


func _process(_delta: float) -> void:
	WeatherManager.ambient_tint = DayCycle.tint()
	tint.color = WeatherManager.tint * WeatherManager.ambient_tint
	var view_center := _view_center()
	emitters.global_position = view_center.round()
	emitters.visible = not WeatherManager.indoors
	if WeatherManager.indoors:
		tint.color = INDOORS

	_set_density(rain, WeatherManager.rain)
	_set_density(splashes, WeatherManager.rain)
	_set_density(snow, WeatherManager.snow)
	_set_density(sand, WeatherManager.sand)
	_set_density(ash, WeatherManager.ash)
	_set_density(embers, WeatherManager.ash)
	_set_density(shards, WeatherManager.prism)
	_set_density(glints, WeatherManager.prism)
	_set_density(spores, WeatherManager.spores)

	fog.visible = WeatherManager.fog_density > 0.005 and not WeatherManager.indoors
	if fog.visible:
		var material := fog.material as ShaderMaterial
		material.set_shader_parameter(&"density", WeatherManager.fog_density)
		material.set_shader_parameter(&"fog_color", WeatherManager.fog_color)
		material.set_shader_parameter(&"wind", WeatherManager.wind)
		material.set_shader_parameter(&"world_offset", view_center.round())

	_set_volume(forest_audio, WeatherManager.forest_volume)
	_set_volume(rain_audio, WeatherManager.rain_volume)
	_set_volume(wind_audio, WeatherManager.wind_volume)


## Relámpago en pantalla con trueno y sacudida leve.
func flash_lightning(shake: float = 0.35, at: Vector2 = Vector2.ZERO, reach: float = 0.0) -> void:
	if _flash_tween != null:
		_flash_tween.kill()
	flash.color.a = flash_strength
	_flash_tween = create_tween()
	_flash_tween.tween_interval(flash_time * 0.4)
	_flash_tween.tween_property(flash, ^"color:a", 0.0, flash_time * 0.6)
	thunder_audio.pitch_scale = randf_range(0.85, 1.1)
	thunder_audio.play()
	CameraShake.shake(self, shake, at, reach)


## Menos partículas de verdad, no solo ocultas: la tarjeta gráfica calcula todas las de `amount`.
func _fit_quality() -> void:
	for emitter in _amounts:
		emitter.amount = maxi(8, int(_amounts[emitter] * Settings.density))


func _view_center() -> Vector2:
	var camera := get_viewport().get_camera_2d()
	return camera.get_screen_center_position() if camera != null else Vector2.ZERO


func _set_density(emitter: GPUParticles2D, amount: float) -> void:
	emitter.emitting = amount > 0.01
	emitter.visible = amount > 0.005
	emitter.amount_ratio = clampf(amount, 0.01, 1.0)


## Crossfade: los volúmenes ya vienen interpolados; un sonido inaudible se detiene.
func _set_volume(player: AudioStreamPlayer, volume: float) -> void:
	if volume <= 0.005:
		if player.playing:
			player.stop()
		return
	player.volume_db = linear_to_db(volume)
	if not player.playing:
		player.play()


func _make_loop(stream: AudioStreamWAV) -> void:
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
