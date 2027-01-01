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
@onready var splashes: GPUParticles2D = $Emitters/Splashes
@onready var snow: GPUParticles2D = $Emitters/Snow
@onready var sand: GPUParticles2D = $Emitters/Sand
@onready var ash: GPUParticles2D = $Emitters/Ash
@onready var embers: GPUParticles2D = $Emitters/Embers
@onready var shards: GPUParticles2D = $Emitters/Shards
@onready var glints: GPUParticles2D = $Emitters/Glints
@onready var spores: GPUParticles2D = $Emitters/Spores
@onready var sky: ColorRect = $FogLayer/Sky
@onready var rain: ColorRect = $FogLayer/Rain
@onready var flash: ColorRect = $LightningLayer/Flash
@onready var place_audio: AudioStreamPlayer = $Ambience/Place
@onready var rain_audio: AudioStreamPlayer = $Ambience/Rain
@onready var wind_audio: AudioStreamPlayer = $Ambience/Wind

## Dentro de casa, la lluvia y el viento se oyen de lejos.
const INDOORS_VOLUME: float = 0.3

## Cuánto oscurece la sombra de una nube, cuánto suman los rayos y cuánta bruma hay a su hora.
const CLOUD_SHADE: float = 0.22
const BEAM: float = 0.17
const HAZE: float = 0.30

var _drift: Vector2 = Vector2.ZERO
var _place: StringName = &""
var _flash_tween: Tween
var _amounts: Dictionary[GPUParticles2D, int] = {}


func _ready() -> void:
	for emitter: GPUParticles2D in emitters.get_children():
		_amounts[emitter] = emitter.amount
	_fit_quality()
	Settings.quality_changed.connect(func(_tier: int, _by_itself: bool) -> void: _fit_quality())
	flash.color.a = 0.0
	for player: AudioStreamPlayer in [rain_audio, wind_audio]:
		(player.stream as AudioStreamOggVorbis).loop = true


func _process(delta: float) -> void:
	WeatherManager.ambient_tint = DayCycle.over(WeatherManager.tint).lerp(Color(0.30, 0.34, 0.60), DayCycle.gloom * 0.85)
	tint.color = WeatherManager.tint * WeatherManager.ambient_tint
	var view_center := _view_center()
	emitters.global_position = view_center.round()
	emitters.visible = not WeatherManager.indoors
	if WeatherManager.indoors:
		tint.color = INDOORS

	_set_density(splashes, WeatherManager.rain)
	_set_density(snow, WeatherManager.snow)
	_set_density(sand, WeatherManager.sand)
	_set_density(ash, WeatherManager.ash)
	_set_density(embers, WeatherManager.ash)
	_set_density(shards, WeatherManager.prism)
	_set_density(glints, WeatherManager.prism)
	_set_density(spores, WeatherManager.spores)

	_paint_sky(view_center.round(), delta)

	var outside := INDOORS_VOLUME if WeatherManager.indoors else 1.0
	_set_place()
	_set_volume(place_audio, 1.0 - 0.6 * maxf(WeatherManager.rain_volume, WeatherManager.wind_volume) * outside)
	_set_volume(rain_audio, WeatherManager.rain_volume * outside)
	_set_volume(wind_audio, WeatherManager.wind_volume * outside)


## Nubes, rayos de sol, bruma y lluvia: lo que se ve sale del clima, el viento y la hora.
func _paint_sky(at: Vector2, delta: float) -> void:
	sky.visible = not WeatherManager.indoors
	rain.visible = WeatherManager.rain > 0.01 and not WeatherManager.indoors
	_drift += Vector2(10.0 + absf(WeatherManager.wind) * 46.0, 4.0) * Vector2(-1.0 if WeatherManager.wind < 0.0 else 1.0, 1.0) * delta
	if not sky.visible:
		return
	var wet := WeatherManager.rain
	var clear := 1.0 - clampf(wet * 1.3 + WeatherManager.fog_density * 1.5 + DayCycle.gloom, 0.0, 1.0)
	var material := sky.material as ShaderMaterial
	material.set_shader_parameter(&"world_offset", at)
	material.set_shader_parameter(&"drift", _drift)
	material.set_shader_parameter(&"cover", lerpf(0.34, 0.60, wet))
	material.set_shader_parameter(&"shade", lerpf(CLOUD_SHADE, CLOUD_SHADE * 0.6, DayCycle.night()))
	material.set_shader_parameter(&"beams", DayCycle.beams() * clear * BEAM)
	material.set_shader_parameter(&"slope", 0.55 * signf(DayCycle.shadow_lean()) * -1.0)
	material.set_shader_parameter(&"density", WeatherManager.fog_density)
	material.set_shader_parameter(&"fog_color", WeatherManager.fog_color)
	material.set_shader_parameter(&"haze", DayCycle.haze() * HAZE)
	if rain.visible:
		material = rain.material as ShaderMaterial
		material.set_shader_parameter(&"world_offset", at)
		material.set_shader_parameter(&"amount", wet)
		material.set_shader_parameter(&"slant", 0.05 + WeatherManager.wind * 0.75)


## Relámpago en pantalla con trueno y sacudida leve.
func flash_lightning(shake: float = 0.35, at: Vector2 = Vector2.ZERO, reach: float = 0.0) -> void:
	if _flash_tween != null:
		_flash_tween.kill()
	flash.color.a = flash_strength
	_flash_tween = create_tween()
	_flash_tween.tween_interval(flash_time * 0.4)
	_flash_tween.tween_property(flash, ^"color:a", 0.0, flash_time * 0.6)
	Sfx.play(&"thunder")
	CameraShake.shake(self, shake, at, reach)


## Menos partículas de verdad, no solo ocultas: la tarjeta gráfica calcula todas las de `amount`.
func _fit_quality() -> void:
	for emitter in _amounts:
		emitter.amount = maxi(8, int(_amounts[emitter] * Settings.density))
	(rain.material as ShaderMaterial).set_shader_parameter(&"planes", 2 if Settings.light else 3)


func _view_center() -> Vector2:
	var camera := get_viewport().get_camera_2d()
	return camera.get_screen_center_position() if camera != null else Vector2.ZERO


func _set_density(emitter: GPUParticles2D, amount: float) -> void:
	emitter.emitting = amount > 0.01
	emitter.visible = amount > 0.005
	emitter.amount_ratio = clampf(amount, 0.01, 1.0)


## Crossfade: los volúmenes ya vienen interpolados; un sonido inaudible se detiene.
func _set_volume(player: AudioStreamPlayer, volume: float) -> void:
	if volume <= 0.005 or player.stream == null:
		if player.playing:
			player.stop()
		return
	# Solo cuando se nota: tocarlo en cada fotograma puede cerrar el motor de escritorio mientras mezcla.
	if absf(player.volume_linear - volume) > 0.01:
		player.volume_linear = volume
	if not player.playing:
		player.play()


## El fondo del lugar (assets/ambience/<mapa>.ogg): cambia al viajar y al entrar en casa.
func _set_place() -> void:
	var map := GameMap.of(self)
	var place: StringName = &"home" if WeatherManager.indoors else map.map_id if map != null else &""
	if place == _place:
		return
	_place = place
	place_audio.stop()
	var file := "res://assets/ambience/%s.ogg" % place
	place_audio.stream = load(file) if ResourceLoader.exists(file) else null
	if place_audio.stream != null:
		(place_audio.stream as AudioStreamOggVorbis).loop = true
