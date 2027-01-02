class_name BossVisual
extends EnemyVisual
## Dibuja un jefe: hoja propia con los dibujos recortados (BossFrames) y cinco ataques distintos (a–e), cada uno con
## preparación, golpe y recuperación. En la segunda fase cambia de color el núcleo y los ojos.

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

## Segunda fase: rampa de tonos del núcleo y de los ojos -> con qué se encienden (véase la paleta de creature.py).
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
	# El último sol se pone: la brasa pasa a violeta.
	&"ekkarion": [LAVA, ["#7a2a9c", "#c04cff", "#e6a0ff", "#ffffff", "#3c1460"], FLAME, ["#5a3cff", "#9f8cff", "#d4c8ff", "#ffffff", "#2c1a8c"]],
	# La tinta rosa de los nombres se le vuelve agua encendida.
	&"naerun": [["#c83a8c", "#ff6fb4", "#ffb6dc", "#fff2fa", "#6a1a58"], ["#0f9c96", "#3ff0dc", "#a8fff0", "#ffffff", "#0a4a5c"], GLOW, RED],
	# Estos dos no se tiñen: cambian de cuerpo entero.
	&"morvath": [["#b8201c", "#ff4a2c", "#ff9a50", "#fff0c0", "#5c0c12"], ["#d81830", "#ff2c48", "#ff8070", "#ffe8d8", "#6c0818"], GLOW, GLOW],
	&"maitehk": [["#a01c3c", "#e03a4c", "#ff7a5c", "#ffe2b0", "#5a0e2a"], ["#c81840", "#ff3a50", "#ff8a68", "#fff0d0", "#6c0c2c"], GLOW, GLOW],
}

const SHEET := "res://assets/enemies/%s.png"

enum Part { READY, HIT, REST }

var burning: bool = false
## En guardia: recogido y con los brazos por delante (segundo dibujo del cambio de fase).
var guarding: bool = false
var _id: StringName
## Hoja que lleva puesta: la suya o la de su segunda forma.
var _sheet: StringName
var _part: Part = Part.READY
var _seconds: float = 1.0
var _hung: bool = false
var _dangles: BossDangles
var _flow: Flow
## Dibujo que se ve ahora.
var _shown: int = 0
## Resplandor a sus pies cuando arde.
var _aura: Sprite2D


func setup(data: EnemyData, big: float) -> void:
	_id = data.id
	_sheet = _id
	var lot: Array = BossFrames.SIZES.get(_id, [BossFrames.CELL, BossFrames.FOOT])
	_dress(data, big, BossFrames.AT[_id], BossFrames.COUNT, lot[0], lot[1])
	# La segunda forma se va cargando mientras dura su entrada.
	if BossFrames.AT.has(second()):
		ResourceLoader.load_threaded_request(SHEET % second())
	# Su estela va en un nodo aparte: necesita los tonos de su hoja, que solo sabe leer el sombreador.
	_dye(sprite.material, BossFrames.INK[_sheet])
	_lay_trail()
	_dye(_trail.material, BossFrames.INK[_sheet])
	_dangles = BossDangles.hang(self, _id)
	_flow = BossFlow.of(_id)
	add_child(_flow)
	move_child(_flow, 0)
	add_child(_flow.front())
	move_child(_flow.front(), sprite.get_index() + 1)
	landed.connect(func(speed: float) -> void: _sway(Vector2(0, -minf(speed / 90.0, 4.0))))


func _sway(way: Vector2) -> void:
	if _dangles != null:
		_dangles.kick(way)
	_flow.kick(way)


## Un golpe también sacude lo que le cuelga.
func recoil(way: Vector2) -> void:
	super(way)
	_sway(way * 2.2)


func _process(delta: float) -> void:
	super(delta)
	_wave(delta)
	if _aura != null:
		_aura.modulate.a = (0.34 + 0.08 * sin(_age * 4.0)) * (0.0 if _clip == &"death" else 1.0)


func _show(frame: int) -> void:
	super(frame)
	_shown = CharacterVisual.OCTANT_ROW[_octant] * _count + frame


## Crines, velos y tentáculos siguen a la cabeza y a la espalda de cada dibujo. Al deshacerse o aparecer, se apagan.
func _wave(delta: float) -> void:
	var gone := _clip == &"death" and _shown % _count >= int(BossFrames.CLIPS[&"death"][0]) + 6
	var alive := _appear > 0.6 and not gone
	_flow.visible = alive
	_flow.front().visible = alive
	if not alive:
		return
	var marks: PackedInt32Array = BossFrames.MARKS[_sheet]
	var side := -1.0 if sprite.flip_h else 1.0
	var grips := PackedVector2Array()
	for i in 2:
		var at := _shown * 4 + i * 2
		grips.append(Vector2(marks[at] * side, marks[at + 1]) * sprite.scale + sprite.position)
	_flow.ground = 3.0 - z
	_flow.flash = 1.0 if _flash > 0.0 and _flash_power > 0.9 else 0.0
	_flow.flash_tint = Color("#fffdf0")
	_flow.follow(grips, Vector2.from_angle(_octant * PI / 4.0), 0.0 if _hold > 0.0 else delta)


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


## Viste otro Sprite2D con su dibujo de lanzar un ataque, mirando hacia `angle`. Para sus ecos.
func pose(other: Sprite2D, clip: StringName, angle: float) -> void:
	var octant := posmod(roundi(angle / (PI / 4.0)), 8)
	var frame := BossFrames.FIRST + (String(clip).unicode_at(0) - 97) * (BossFrames.READY + BossFrames.HIT + BossFrames.REST) + BossFrames.READY
	var at := (CharacterVisual.OCTANT_ROW[octant] * _count + frame) * 6
	other.texture = sprite.texture
	other.material = ShaderMaterial.new()
	(other.material as ShaderMaterial).shader = CharacterVisual.FLASH_SHADER
	_dye(other.material, BossFrames.INK[_sheet])
	other.centered = false
	other.region_enabled = true
	other.region_rect = Rect2(_table[at], _table[at + 1], _table[at + 2], _table[at + 3])
	other.flip_h = octant in [3, 4, 5]
	other.offset = Vector2(-_table[at + 4] - _table[at + 2] if other.flip_h else _table[at + 4], _table[at + 5])


## En el aire, o lanzado: se queda en el primer dibujo del golpe hasta caer.
func hang() -> void:
	_hung = is_act(_clip)


## Vuelve a estar en pie, listo para otra cosa.
func settle() -> void:
	if is_act(_clip):
		_clip = _base
		_time = 0.0


func readying() -> bool:
	return is_act(_clip) and _part == Part.READY and not _hung


func striking() -> bool:
	return is_act(_clip) and (_hung or _part == Part.HIT)


func second() -> StringName:
	return StringName("%s_2" % _id)


## Quien cambia de cuerpo estrena su segunda hoja; la primera se suelta.
func change(phase: int) -> void:
	if phase < 2 or _sheet == second() or not BossFrames.AT.has(second()):
		return
	_sheet = second()
	_table = BossFrames.AT[_sheet]
	sprite.texture = ResourceLoader.load_threaded_get(SHEET % _sheet) if ResourceLoader.load_threaded_get_status(SHEET % _sheet) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE else load(SHEET % _sheet)
	small = load("res://assets/enemies/shatter/%s.png" % _sheet)
	_ghosts.clear()
	_dye(sprite.material, BossFrames.INK[_sheet])
	_dye(_trail.material, BossFrames.INK[_sheet])


## La furia enciende el núcleo y los ojos: cambia tonos exactos de la hoja por otros.
func burn() -> void:
	if burning:
		return
	var from: PackedVector3Array = []
	var to: PackedVector3Array = []
	for i in 10:
		var pair := i / 5 * 2
		for side in 2:
			var tone := Color(RAGE[_id][pair + side][i % 5])
			(from if side == 0 else to).append(Vector3(tone.r, tone.g, tone.b))
	burning = true
	var old: PackedColorArray = []
	var new: PackedColorArray = []
	for i in from.size():
		old.append(Color(from[i].x, from[i].y, from[i].z))
		new.append(Color(to[i].x, to[i].y, to[i].z))
	_flow.recolor(old, new)
	_sway(Vector2(0, -5))
	_aura = Sprite2D.new()
	_aura.texture = Fx.GLOW
	_aura.material = Fx.GLOW_MATERIAL
	_aura.scale = Vector2(2.4, 1.3)
	_aura.modulate = Color(RAGE[_id][1][1], 0.0)
	add_child(_aura)
	move_child(_aura, 0)
	var shader := sprite.material as ShaderMaterial
	shader.set_shader_parameter(&"dyed", true)
	shader.set_shader_parameter(&"dye_from", from)
	shader.set_shader_parameter(&"dye_to", to)


func _advance() -> int:
	if guarding:
		return int(BossFrames.CLIPS[&"phase"][0]) + 1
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


func _tense() -> bool:
	return readying() and _time > READY_IN
