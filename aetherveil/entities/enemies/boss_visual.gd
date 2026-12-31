class_name BossVisual
extends EnemyVisual
## Dibuja un jefe: hoja propia con los dibujos recortados (BossFrames) y cinco ataques distintos (a–e), cada uno con
## preparación, golpe y recuperación. En la segunda fase cambia de color el núcleo y los ojos.

## Al llegar un pie al suelo (andando).
signal stepped
## Empieza un ataque (a–e).
signal acted(clip: StringName)

## animación -> [fps, se repite]
const PACE: Dictionary[StringName, Array] = {
	&"idle": [6.0, true], &"walk": [9.0, true], &"stun": [5.0, true], &"roar": [6.0, false], &"phase": [5.0, false],
	&"death": [3.3, false], &"wake": [4.5, false],
}
const HIT_FPS: float = 11.0
const REST_FPS: float = 2.6
## Lo más que tardan los dos primeros dibujos de la preparación: el tercero se mantiene temblando hasta el golpe.
const READY_IN: float = 0.36
## El brazo ya baja un instante antes de que caiga el golpe.
const LEAD: float = 0.09
const RECOIL: float = 3.0

## Segunda fase: rampa de tonos del núcleo y de los ojos -> con qué se encienden (véase MATERIALS en build_enemies.py).
const TOXIC := ["#5f7a1c", "#93b52a", "#cbe04a", "#f6ff9c", "#39480f"]
const GLOW := ["#ffb23d", "#ffd05a", "#ffe88a", "#fffbe0", "#c0561c"]
const LAVA := ["#d8361c", "#ff6a24", "#ffb13d", "#fff0a0", "#7d1a1c"]
const FLAME := ["#ff5a24", "#ff9433", "#ffd257", "#fff8c8", "#a82c1e"]
const RED := ["#e0283c", "#ff4d4d", "#ff8a78", "#ffe0d0", "#7a1230"]
const RAGE: Dictionary[StringName, Array] = {
	&"moss_colossus": [TOXIC, LAVA, GLOW, RED],
	# Lo que ya ardía pasa a fuego azul, el más caliente.
	&"vulcanor": [LAVA, ["#5a3cff", "#7f8cff", "#a8d4ff", "#ffffff", "#2c1a8c"], FLAME, ["#2a8cff", "#6fd0ff", "#c8f4ff", "#ffffff", "#1c3fae"]],
	&"dune_devourer": [["#1c8f96", "#35c4c0", "#8ff0dc", "#eafff6", "#125f6c"], RED, GLOW, RED],
	&"salt_leviathan": [["#2aa8e0", "#6fe2ff", "#d0fbff", "#ffffff", "#1a6cae"], ["#c07a1c", "#f4d036", "#fff07a", "#ffffff", "#7a5412"], GLOW, RED],
	&"crystal_oracle": [["#c07a1c", "#f4b436", "#ffe07a", "#fffbe0", "#7a4412"], RED, ["#1f7f9c", "#3fc4d8", "#9ff0f4", "#ffffff", "#125066"], ["#9c1f6a", "#e04a9a", "#ff9fd0", "#ffffff", "#5c1246"]],
}

enum Part { READY, HIT, REST }

var burning: bool = false
var _id: StringName
var _part: Part = Part.READY
var _seconds: float = 1.0
var _hung: bool = false
var _recoil: Vector2 = Vector2.ZERO
var _foot: int = -1


func setup(data: EnemyData, big: float) -> void:
	_id = data.id
	sprite.texture = load("res://assets/enemies/%s.png" % _id)
	small = load("res://assets/enemies/shatter/%s.png" % _id)
	sprite.region_enabled = true
	sprite.centered = false
	scale = Vector2.ONE * big
	_shadow = data.radius * 1.35
	var shader := ShaderMaterial.new()
	shader.shader = CharacterVisual.FLASH_SHADER
	sprite.material = shader


## ¿Es uno de los cinco ataques?
static func is_act(clip: StringName) -> bool:
	return String(clip).length() == 1


## Un ataque empieza por su preparación y dura `seconds`; &"strike" da el golpe del que esté preparando. Recibir un golpe
## no corta nada: para eso están el destello y el retroceso.
func play(clip: StringName, seconds: float = 0.0) -> void:
	if clip == &"hurt":
		return
	if clip == &"strike":
		if is_act(_clip):
			_part = Part.HIT
			_hung = false
			# El primer dibujo ya se vio justo antes del golpe.
			_time = 1.0 / HIT_FPS
			_squash = Vector2(1.14, 0.88)
		return
	_clip = clip
	_time = 0.0
	_part = Part.READY
	_hung = false
	_seconds = maxf(seconds, 0.1)
	if is_act(clip):
		acted.emit(clip)
	_speed = 1.0 if seconds <= 0.0 or is_act(clip) else float(BossFrames.CLIPS[clip][1]) / float(PACE[clip][0]) / seconds


## En el aire, o lanzado: se queda en el primer dibujo del golpe hasta caer.
func hang() -> void:
	_hung = is_act(_clip)


## Vuelve a estar en pie, listo para otra cosa.
func settle() -> void:
	if is_act(_clip):
		_clip = _base
		_time = 0.0


func recoil(way: Vector2) -> void:
	_recoil = way * RECOIL


## La furia enciende el núcleo y los ojos: cambia tonos exactos de la hoja por otros.
func burn() -> void:
	var from: PackedVector3Array = []
	var to: PackedVector3Array = []
	for i in 10:
		var pair := i / 5 * 2
		for side in 2:
			var tone := Color(RAGE[_id][pair + side][i % 5])
			(from if side == 0 else to).append(Vector3(tone.r, tone.g, tone.b))
	burning = true
	var shader := sprite.material as ShaderMaterial
	shader.set_shader_parameter(&"dyed", true)
	shader.set_shader_parameter(&"dye_from", from)
	shader.set_shader_parameter(&"dye_to", to)


func _process(delta: float) -> void:
	_recoil = _recoil.lerp(Vector2.ZERO, 1.0 - exp(-14.0 * delta))
	super(delta)


func _advance() -> int:
	if is_act(_clip):
		return _advance_act()
	var info: Array = BossFrames.CLIPS[_clip]
	var pace: Array = PACE[_clip]
	var step := int(_time * float(pace[0]) * _speed)
	if pace[1]:
		step %= int(info[1])
	elif step >= int(info[1]):
		if _clip == &"death":
			step = int(info[1]) - 1
		else:
			_clip = _base
			_time = 0.0
			_speed = 1.0
			return int(BossFrames.CLIPS[_clip][0])
	if _clip == &"walk" and step != _foot:
		_foot = step
		if step % 4 == 2:
			stepped.emit()
	return int(info[0]) + step


func _advance_act() -> int:
	var first := BossFrames.FIRST + (String(_clip).unicode_at(0) - 97) * (BossFrames.READY + BossFrames.HIT + BossFrames.REST)
	if _hung or (_part == Part.READY and _time > _seconds - LEAD):
		return first + BossFrames.READY
	match _part:
		Part.READY:
			var quick := minf(READY_IN, _seconds * 0.5)
			return first + mini(BossFrames.READY - 1, int(_time / quick * (BossFrames.READY - 1)))
		Part.HIT:
			var step := int(_time * HIT_FPS)
			if step < BossFrames.HIT:
				return first + BossFrames.READY + step
			_part = Part.REST
			_time = 0.0
	return first + BossFrames.READY + BossFrames.HIT + int(_time * REST_FPS) % BossFrames.REST


func _tense(_step: int) -> bool:
	return is_act(_clip) and _part == Part.READY and _time > READY_IN and not _hung


func _show(frame: int) -> void:
	var table: PackedInt32Array = BossFrames.AT[_id]
	var at := (CharacterVisual.OCTANT_ROW[_octant] * BossFrames.COUNT + frame) * 6
	var wide := table[at + 2]
	sprite.region_rect = Rect2(table[at], table[at + 1], wide, table[at + 3])
	var flip := mirrored()
	sprite.flip_h = flip
	sprite.offset = Vector2(-table[at + 4] - wide if flip else table[at + 4], table[at + 5]) + _recoil.round()


func shatter(field: DebrisField, direction: Vector2, force: float, step: int) -> void:
	var side := BossFrames.CELL
	field.shatter(global_position + sprite.position, small, Rect2i(0, CharacterVisual.OCTANT_ROW[_octant] * side / DebrisField.SHATTER_STEP, side, side),
			Vector2(-side * 0.5, -BossFrames.FOOT), mirrored(), direction, force, step)
