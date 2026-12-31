class_name EnemyVisual
extends Node2D
## Dibuja un enemigo: 28 fotogramas por 5 direcciones más todo lo que se hace por código para que parezca vivo:
## salto con gravedad y rebote, aplastar y estirar, destello, sacudida, congelado y tramado al aparecer.

const COLUMNS: int = 28
const GRAVITY: float = 620.0
## clip -> [primera columna, fotogramas, fps, bucle]
const CLIPS: Dictionary[StringName, Array] = {
	&"walk": [0, 8, 11.0, true], &"idle": [8, 4, 5.0, true], &"windup": [12, 3, 8.0, false], &"strike": [15, 3, 13.0, false],
	&"hurt": [18, 1, 6.0, false], &"death": [19, 5, 11.0, false], &"roar": [24, 4, 7.0, false], &"stun": [18, 1, 1.0, true],
}

var facing: Vector2 = Vector2.DOWN
var walk_speed: float = 1.0
var flies: bool = false
## Hoja reducida en memoria normal, para romperse al morir.
var small: Image
## Altura: sube con golpes fuertes y saltos, cae con gravedad y rebota.
var z: float = 0.0
var vz: float = 0.0

var _clip: StringName = &"idle"
var _base: StringName = &"idle"
var _speed: float = 1.0
var _time: float = 0.0
var _hold: float = 0.0
var _flash: float = 0.0
var _shake: float = 0.0
var _squash: Vector2 = Vector2.ONE
var _squash_speed: Vector2 = Vector2.ZERO
var _octant: int = 2
var _appear: float = 0.0
var _shadow: float = 10.0
var _age: float = randf() * 10.0

signal landed(speed: float)

@onready var sprite: Sprite2D = $Sprite


func setup(data: EnemyData, big: float) -> void:
	sprite.texture = load("res://assets/enemies/%s.png" % data.id)
	small = load("res://assets/enemies/shatter/%s.png" % data.id)
	sprite.hframes = COLUMNS
	sprite.vframes = 5
	sprite.offset = Vector2(0, data.cell * 0.5 - data.foot)
	scale = Vector2.ONE * big
	flies = data.flies
	_shadow = data.radius * 1.35
	var shader := ShaderMaterial.new()
	shader.shader = CharacterVisual.FLASH_SHADER
	sprite.material = shader


func reappear() -> void:
	_appear = 0.0
	_squash = Vector2(0.7, 1.35)
	show()


## Clip de fondo (idle, walk, stun): se ve cuando no hay uno de una pasada.
func set_base(clip: StringName) -> void:
	if clip == _base:
		return
	var was_base := _clip == _base
	_base = clip
	if was_base:
		_clip = clip
		_time = 0.0


## `seconds` > 0 ajusta la velocidad para que el clip dure justo eso (el aviso de un ataque).
func play(clip: StringName, seconds: float = 0.0) -> void:
	_clip = clip
	_time = 0.0
	_speed = 1.0 if seconds <= 0.0 else float(CLIPS[clip][1]) / float(CLIPS[clip][2]) / seconds
	if clip == &"strike":
		_squash = Vector2(1.18, 0.86)


func current() -> StringName:
	return _clip


## Un golpe durante otro congelado no lo alarga: encadenarlos dejaría el juego clavado.
func freeze(seconds: float) -> void:
	if _hold <= 0.0:
		_hold = seconds


func flash(seconds: float = 0.08, color: Color = Color("#fffdf0")) -> void:
	_flash = seconds if CharacterVisual.flashes else 0.0
	(sprite.material as ShaderMaterial).set_shader_parameter(&"tint", color)


func shake(seconds: float) -> void:
	_shake = maxf(_shake, seconds)


func squash(amount: Vector2) -> void:
	_squash = amount


func launch(speed: float) -> void:
	vz = maxf(vz, speed)


func _process(delta: float) -> void:
	_age += delta
	_flash -= delta
	_shake -= delta
	_appear = minf(1.0, _appear + delta * 2.6)
	_squash_speed = (_squash_speed + (Vector2.ONE - _squash) * 460.0 * delta) * exp(-17.0 * delta)
	_squash += _squash_speed * delta
	if _hold > 0.0:
		_hold -= delta
	else:
		_time += delta * (walk_speed if _clip == &"walk" else 1.0)
		_fall(delta)
	var step := _advance()
	_turn()
	_show(step)
	var hover := sin(_age * 3.4) * 3.0 if flies and _clip != &"death" else 0.0
	var jitter := Vector2(randf_range(-2.5, 2.5), randf_range(-1.0, 1.0)) if _shake > 0.0 else Vector2.ZERO
	# En pleno aviso tiembla de tensión.
	if _tense(step):
		jitter.x += sin(_age * 70.0)
	sprite.position = (jitter - Vector2(0.0, z + hover)).round()
	sprite.scale = _squash
	var shader := sprite.material as ShaderMaterial
	shader.set_shader_parameter(&"amount", 1.0 if _flash > 0.0 else 0.0)
	shader.set_shader_parameter(&"dither", 1.0 - _appear)
	queue_redraw()


## Dibujo que toca dentro del clip; al acabar uno de una pasada, vuelve al de fondo.
func _advance() -> int:
	var info: Array = CLIPS[_clip]
	var step := int(_time * float(info[2]) * _speed)
	if info[3]:
		return step % int(info[1])
	if step < int(info[1]):
		return step
	if _clip in [&"windup", &"death"]:
		return int(info[1]) - 1
	_clip = _base
	_time = 0.0
	_speed = 1.0
	return 0


func _turn() -> void:
	var sector := facing.angle() / (PI / 4.0)
	if absf(wrapf(sector - _octant, -4.0, 4.0)) > 0.59:
		_octant = posmod(roundi(sector), 8)


func _show(step: int) -> void:
	sprite.frame_coords = Vector2i(int(CLIPS[_clip][0]) + step, CharacterVisual.OCTANT_ROW[_octant])
	sprite.flip_h = mirrored()


func mirrored() -> bool:
	return _octant in [3, 4, 5]


func _tense(step: int) -> bool:
	return _clip == &"windup" and step == 2


## Se rompe en sus propios píxeles: la muerte.
func shatter(field: DebrisField, direction: Vector2, force: float, step: int) -> void:
	var cell := Vector2i(sprite.texture.get_width() / COLUMNS, sprite.texture.get_height() / 5)
	var corner := sprite.frame_coords * Vector2i((Vector2(cell) / DebrisField.SHATTER_STEP).ceil())
	field.shatter(global_position + sprite.position, small, Rect2i(corner, cell), sprite.offset - Vector2(cell) * 0.5, mirrored(), direction, force, step)


func _fall(delta: float) -> void:
	if z <= 0.0 and vz <= 0.0:
		return
	vz -= GRAVITY * delta
	z += vz * delta
	if z <= 0.0:
		z = 0.0
		var hit_speed := -vz
		vz = hit_speed * 0.38 if hit_speed > 110.0 else 0.0
		_squash = Vector2(1.0 + minf(hit_speed / 700.0, 0.35), 1.0 - minf(hit_speed / 700.0, 0.35))
		landed.emit(hit_speed)


func _draw() -> void:
	var half := Vector2(1.0, 0.45) * _shadow * 1.1 * (1.0 - clampf(z / 80.0, 0.0, 0.5)) * _appear
	draw_texture_rect(WorldProp.SHADOW, Rect2(-half, half * 2.0), false, Color(0.0, 0.0, 0.0, 0.3))
