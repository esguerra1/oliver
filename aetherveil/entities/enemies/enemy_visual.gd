class_name EnemyVisual
extends Node2D
## Dibuja un enemigo: 34 dibujos por lado en una hoja recortada (EnemyFrames), sobre todo poses que se leen, más lo que el
## código pone entre ellas: salto con gravedad y rebote, aplastar y estirar, destello, sacudida, retroceso, congelado y estela.

const GRAVITY: float = 620.0
## animación -> [fps, se repite]
const SPEEDS: Dictionary[StringName, Array] = {
	&"walk": [11.0, true], &"idle": [5.0, true], &"windup": [8.0, false], &"strike": [15.0, false], &"hurt": [9.0, false],
	&"death": [13.0, false], &"roar": [7.0, false], &"cast": [7.0, false], &"stun": [4.0, true],
}
## El aturdido se tambalea con los dibujos del daño.
const SAME: Dictionary[StringName, StringName] = { &"stun": &"hurt" }
const RECOIL: float = 3.0
## Velocidad a la que el clip de andar va como se dibujó. El pesado da pasos más lentos y el ligero, más rápidos.
const STROLL: float = 62.0
## Estela: más rápido que esto deja su silueta cada tanto, y cada una dura un poco.
const DASH: float = 170.0
const GHOST_EVERY: float = 0.03
const GHOST_LIFE: float = 0.2

var facing: Vector2 = Vector2.DOWN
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
## Cuánto blanquea: 1 lo tapa entero.
var _flash_power: float = 1.0
var _shake: float = 0.0
var _squash: Vector2 = Vector2.ONE
var _squash_speed: Vector2 = Vector2.ZERO
var _octant: int = 2
var _recoil: Vector2 = Vector2.ZERO
## Segundos que el golpe se repite en bucle: quien rueda.
var _spin: float = 0.0
var _foot: int = -1
var _gait := Gait.new()
## Lo que corre sin nada que lo frene ni lo acelere.
var _cruise: float = 0.0
## Dónde está cada dibujo (seis enteros por dibujo), cuántos hay por lado, y la celda y los pies con que se hicieron.
var _table: PackedInt32Array
var _count: int = 0
var _cell: int = 0
var _feet: int = 0
## Color de la estela.
var tint: Color = Color("#d9ccff")
var _was: Vector2 = Vector2.ZERO
var _ghosts: Array[Ghost] = []
## Las hojas de un solo canal pintan su estela con el mismo sombreador: va en un nodo aparte.
var _trail: Node2D
var _ghost_left: float = 0.0

class Ghost:
	var at: Vector2
	var region: Rect2
	var offset: Vector2
	var flip: bool
	var left: float = GHOST_LIFE

var _appear: float = 0.0
var _shadow: float = 10.0
var _age: float = randf() * 10.0

signal landed(speed: float)
## Al llegar un pie al suelo (andando).
signal stepped

@onready var sprite: Sprite2D = $Sprite


func setup(data: EnemyData, big: float) -> void:
	flies = data.flies
	_dress(data, big, EnemyFrames.of(data.id), EnemyFrames.COUNT, data.cell, data.foot)


func _dress(data: EnemyData, big: float, table: PackedInt32Array, count: int, cell: int, feet: int) -> void:
	_cruise = data.speed
	_table = table
	_count = count
	_cell = cell
	_feet = feet
	sprite.texture = load("res://assets/enemies/%s.png" % data.id)
	small = load("res://assets/enemies/shatter/%s.png" % data.id)
	sprite.region_enabled = true
	sprite.centered = false
	scale = Vector2.ONE * big
	_shadow = data.radius * 1.35
	var shader := ShaderMaterial.new()
	shader.shader = CharacterVisual.FLASH_SHADER
	sprite.material = shader
	if EnemyFrames.INK.has(data.id):
		_dye(shader, EnemyFrames.INK[data.id])
		_lay_trail()
		_dye(_trail.material, EnemyFrames.INK[data.id])


## Hoja de un solo canal: le dice al sombreador qué color es cada número.
func _dye(shader: ShaderMaterial, tones: String) -> void:
	var strip := Image.create_empty(256, 1, false, Image.FORMAT_RGBA8)
	for i in tones.length() / 6:
		strip.set_pixel(i + 1, 0, Color.html(tones.substr(i * 6, 6)))
	shader.set_shader_parameter(&"ink", ImageTexture.create_from_image(strip))
	shader.set_shader_parameter(&"inked", true)


func _lay_trail() -> void:
	_trail = Node2D.new()
	_trail.material = ShaderMaterial.new()
	(_trail.material as ShaderMaterial).shader = CharacterVisual.FLASH_SHADER
	_trail.draw.connect(func() -> void: _draw_ghosts(_trail))
	add_child(_trail)
	move_child(_trail, 0)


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


## `seconds` > 0 ajusta la velocidad para que el clip dure justo eso (el aviso de un ataque). El golpe, en cambio, se repite
## ese rato: el enemigo rueda.
func play(clip: StringName, seconds: float = 0.0) -> void:
	_clip = clip
	_time = 0.0
	_spin = seconds if clip == &"strike" else 0.0
	_speed = 1.0 if seconds <= 0.0 or clip == &"strike" else float(_span(clip)[1]) / float(SPEEDS[clip][0]) / seconds
	if striking():
		_squash = Vector2(1.18, 0.86)


func current() -> StringName:
	return _clip


## Primer dibujo y cuántos.
func _span(clip: StringName) -> Array:
	return EnemyFrames.CLIPS[SAME.get(clip, clip)]


## ¿Está avisando de un ataque?
func readying() -> bool:
	return _clip in [&"windup", &"roar"]


## ¿Está soltando el golpe?
func striking() -> bool:
	return _clip in [&"strike", &"cast"]


## El golpe lo empuja un par de píxeles, y vuelve.
func recoil(way: Vector2) -> void:
	_recoil = way * RECOIL


## Un golpe durante otro congelado no lo alarga: encadenarlos dejaría el juego clavado.
func freeze(seconds: float) -> void:
	if _hold <= 0.0:
		_hold = seconds


func flash(seconds: float = 0.08, color: Color = Color("#fffdf0"), power: float = 1.0) -> void:
	_flash_power = power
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
	_spin -= delta
	_recoil = _recoil.lerp(Vector2.ZERO, 1.0 - exp(-14.0 * delta))
	_appear = minf(1.0, _appear + delta * 2.6)
	_squash_speed = (_squash_speed + (Vector2.ONE - _squash) * 460.0 * delta) * exp(-17.0 * delta)
	_squash += _squash_speed * delta
	if _hold > 0.0:
		_hold -= delta
	else:
		_gait.track(global_position, delta)
		_time += delta * (walk_pace() if _clip == &"walk" else 1.0)
		_fall(delta)
	var frame := _advance()
	_turn()
	_show(frame)
	var hover := sin(_age * 3.4) * 3.0 if flies and _clip != &"death" else 0.0
	var jitter := Vector2(randf_range(-2.5, 2.5), randf_range(-1.0, 1.0)) if _shake > 0.0 else Vector2.ZERO
	# En pleno aviso tiembla de tensión.
	if _tense():
		jitter.x += sin(_age * 70.0)
	sprite.position = (jitter + _recoil - Vector2(0.0, z + hover)).round()
	sprite.scale = _squash
	_haunt(delta)
	var shader := sprite.material as ShaderMaterial
	shader.set_shader_parameter(&"amount", _flash_power if _flash > 0.0 else 0.0)
	shader.set_shader_parameter(&"dither", 1.0 - _appear)
	queue_redraw()


## Con alas no se baja del ritmo normal: quien flota despacio sigue aleteando.
func walk_pace() -> float:
	var pace := _gait.pace(_cruise)
	return maxf(pace, 1.0) if flies else pace * sqrt(maxf(_cruise, 1.0) / STROLL) if _cruise > 0.0 else 1.0


## Dibujo que toca; al acabar una animación de una pasada, vuelve a la de fondo.
func _advance() -> int:
	var span := _span(_clip)
	var pace: Array = SPEEDS[_clip]
	var step := int(_time * float(pace[0]) * _speed)
	if pace[1] or _spin > 0.0:
		step %= int(span[1])
	elif step >= int(span[1]):
		if readying() or _clip == &"death":
			step = int(span[1]) - 1
		else:
			_clip = _base
			_time = 0.0
			_speed = 1.0
			return int(_span(_clip)[0])
	if _clip == &"walk" and step != _foot:
		_foot = step
		if step % 4 == 2:
			stepped.emit()
	return int(span[0]) + step


func _turn() -> void:
	var sector := facing.angle() / (PI / 4.0)
	if absf(wrapf(sector - _octant, -4.0, 4.0)) > 0.59:
		_octant = posmod(roundi(sector), 8)


func _show(frame: int) -> void:
	var at := (CharacterVisual.OCTANT_ROW[_octant] * _count + frame) * 6
	var wide := _table[at + 2]
	sprite.region_rect = Rect2(_table[at], _table[at + 1], wide, _table[at + 3])
	sprite.flip_h = mirrored()
	sprite.offset = Vector2(-_table[at + 4] - wide if sprite.flip_h else _table[at + 4], _table[at + 5])


func mirrored() -> bool:
	return _octant in [3, 4, 5]


## En pleno aviso, con la pose ya hecha.
func _tense() -> bool:
	return readying() and _time * _speed * float(SPEEDS[_clip][0]) > _span(_clip)[1] * 0.5


## Al lanzarse va dejando su silueta atrás.
func _haunt(delta: float) -> void:
	for ghost in _ghosts:
		ghost.left -= delta
	while not _ghosts.is_empty() and _ghosts[0].left <= 0.0:
		_ghosts.pop_front()
	var here := global_position + sprite.position * scale
	var gone := here.distance_to(_was)
	_was = here
	_ghost_left -= delta
	# Un salto enorme es que la red lo ha recolocado, no una embestida.
	if not striking() or gone < DASH * delta or gone > 60.0 or _ghost_left > 0.0:
		return
	_ghost_left = GHOST_EVERY
	var ghost := Ghost.new()
	ghost.at = here
	ghost.region = sprite.region_rect
	ghost.offset = sprite.offset
	ghost.flip = sprite.flip_h
	_ghosts.append(ghost)


## Se rompe en sus propios píxeles: la muerte.
func shatter(field: DebrisField, direction: Vector2, force: float, step: int) -> void:
	field.shatter(global_position + sprite.position, small, Rect2i(0, CharacterVisual.OCTANT_ROW[_octant] * _cell / DebrisField.SHATTER_STEP, _cell, _cell),
			Vector2(-_cell * 0.5, -_feet), mirrored(), direction, force, step)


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
	if _trail != null:
		_trail.queue_redraw()
	else:
		_draw_ghosts(self)


func _draw_ghosts(on: CanvasItem) -> void:
	for ghost in _ghosts:
		var area := Rect2((ghost.at - global_position) / scale + ghost.offset, ghost.region.size)
		if ghost.flip:
			area.size.x = -area.size.x
		on.draw_texture_rect_region(sprite.texture, area, ghost.region, Color(tint, 0.5 * ghost.left / GHOST_LIFE))
