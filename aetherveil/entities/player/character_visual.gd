class_name CharacterVisual
extends Node2D
## Dibuja un personaje a partir de dos hojas, el cuerpo de la raza y el arma, con los dibujos recortados (CharacterFrames), una
## cabeza por capas (Appearance) que sigue a la del cuerpo según HeadAnchors, y lo que le ondea (RaceFlow).
## Filas: S, SE, E, NE, N (el oeste es el espejo). Columnas: CLIPS. Las genera tools/characters/build_characters.py:
## 72 poses por 5 direcciones = 360 dibujos por raza.
## No conoce al jugador: recibe un estado y una dirección, y sirve igual para copias remotas o NPCs.

class Clip:
	var first: int
	var count: int
	var fps: float
	var loop: bool

	func _init(p_first: int, p_count: int, p_fps: float, p_loop: bool = true) -> void:
		first = p_first
		count = p_count
		fps = p_fps
		loop = p_loop

const COLUMNS: int = 72
const ROWS: int = 5
## Octante de Vector2.angle() (0 = este, en sentido horario) -> fila de la hoja.
const OCTANT_ROW: Array[int] = [2, 1, 0, 1, 2, 3, 4, 3]
## Grados que hay que pasarse del límite para girar: evita el parpadeo entre dos direcciones.
const TURN_MARGIN: float = 0.09
## Velocidad a la que el clip de correr va como se dibujó.
const CRUISE: float = 120.0
const FLASH_SHADER: Shader = preload("res://fx/flash.gdshader")

static var CLIPS: Dictionary[StringName, Clip] = {
	&"run": Clip.new(0, 8, 14.0),
	&"idle": Clip.new(32, 4, 4.0),
	&"attack": Clip.new(10, 4, 18.0, false),
	&"attack_b": Clip.new(21, 4, 18.0, false),
	&"attack_c": Clip.new(25, 5, 16.0, false),
	&"cast": Clip.new(14, 3, 9.0, false),
	&"dash": Clip.new(41, 3, 16.0, false),
	&"downed": Clip.new(18, 1, 1.0),
	&"revive": Clip.new(19, 1, 1.0),
	&"dead": Clip.new(20, 1, 1.0),
	&"hurt": Clip.new(30, 2, 12.0, false),
	&"swap": Clip.new(36, 3, 15.0, false),
	&"drink": Clip.new(39, 2, 4.0, false),
	&"fall": Clip.new(44, 3, 10.0, false),
	&"leap": Clip.new(47, 4, 9.0, false),
	&"shout": Clip.new(51, 3, 8.0, false),
	&"cheer": Clip.new(54, 4, 8.0),
	&"wave": Clip.new(58, 2, 5.0),
	&"spin": Clip.new(60, 1, 2.6, false),
	&"use": Clip.new(61, 1, 5.0, false),
	&"pickup": Clip.new(62, 1, 6.0, false),
	&"get_up": Clip.new(63, 3, 7.0, false),
	&"sit": Clip.new(66, 2, 1.6),
	&"thrust": Clip.new(68, 4, 18.0, false),
	# El oficio de un vecino: está donde los demás corren.
	&"work": Clip.new(0, 8, 8.0, false),
}

## Accesibilidad: apaga los destellos.
static var flashes: bool = true

var facing: Vector2 = Vector2.DOWN
## Altura del salto en píxeles: el cuerpo sube y la sombra se queda.
var lift: float = 0.0
var shadow_radius: float = 11.0

var _octant: int = 2
var _state: StringName = &"idle"
## Acción de una sola pasada (attack, cast) por encima del estado; vacía si no hay.
var _action: StringName = &""
var _action_speed: float = 1.0
var _time: float = 0.0
var _hold: float = 0.0
var _flash: float = 0.0
var _shake: float = 0.0
var _spin: float = 0.0
## Aplastar y estirar: vuelve a 1 como un muelle.
var _squash: Vector2 = Vector2.ONE
var _squash_speed: Vector2 = Vector2.ZERO
var _leap_time: float = 0.0
var _leap_total: float = 0.0
var _leap_height: float = 0.0
var _last_step: int = -1
var _gait := Gait.new()
var _cape: Cape
var _aura: Aura
var _race: StringName = &""
var _head: Sprite2D
var _flow: Flow
var _look: Dictionary = {}
## Tamaño respecto a un jugador (los vecinos varían).
var _size: float = 1.0
var _frames: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
## Luz del golpe en los bordes del cuerpo: cuánto queda.
var _lit: float = 0.0
## Cuerpo, cabeza y arma, de abajo arriba.
var _layers: Array[Sprite2D] = []
## Armadura puesta (Suit): una hoja por estilo, entre el cuerpo y la cabeza, con su tabla de recortes.
var _suits: Array[Sprite2D] = []
var _suit_frames: Array[PackedInt32Array] = []
var _worn: Dictionary[StringName, StringName] = {}

signal stepped

@onready var body: Sprite2D = $Body
@onready var weapon: Sprite2D = $Weapon


func _ready() -> void:
	for sprite in _parts():
		var shader := ShaderMaterial.new()
		shader.shader = FLASH_SHADER
		sprite.material = shader


func _parts() -> Array[Sprite2D]:
	if _layers.is_empty():
		_head = Sprite2D.new()
		_head.hframes = 4
		_head.vframes = ROWS
		add_child(_head)
		move_child(_head, get_node(^"Weapon").get_index())
		_layers = [get_node(^"Body"), _head, get_node(^"Weapon")]
		for sprite: Sprite2D in [_layers[0], _layers[2]]:
			sprite.region_enabled = true
			sprite.centered = false
	return _layers


## Dibujo de una hoja recortada, con su esquina contada desde los pies.
static func _show(sprite: Sprite2D, table: PackedInt32Array, at: int, flip: bool) -> void:
	if table.is_empty():
		return
	var i := at * 6
	sprite.region_rect = Rect2(table[i], table[i + 1], table[i + 2], table[i + 3])
	sprite.offset = Vector2(-table[i + 4] - table[i + 2] if flip else table[i + 4], table[i + 5])


static func _table(sheet: Texture2D) -> PackedInt32Array:
	var id := StringName(sheet.resource_path.get_file().get_basename()) if sheet != null else &""
	return CharacterFrames.AT.get(id, PeopleFrames.AT.get(id, PackedInt32Array()))


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta)
	_shake = maxf(0.0, _shake - delta)
	_tick_squash(delta)
	# Hitstop: el fotograma se congela, pero el destello y la sacudida siguen.
	if _hold > 0.0:
		_hold -= delta
	else:
		_gait.track(global_position, delta)
		_time += delta * (_gait.pace(CRUISE) if _state == &"run" and _action == &"" else 1.0)
		_tick_leap(delta)
	if _action != &"" and _time * CLIPS[_action].fps * _action_speed >= CLIPS[_action].count and not CLIPS[_action].loop:
		_action = &""
		_action_speed = 1.0
		_time = 0.0
	var row_octant := _octant
	if _spin > 0.0 and _action != &"":
		row_octant = posmod(_octant + int(_time * _spin), 8)
	else:
		_update_octant()
		row_octant = _octant
	var clip := CLIPS[_state if _action == &"" else _action]
	var step := int(_time * clip.fps * (_action_speed if _action != &"" else 1.0))
	step = step % clip.count if clip.loop else mini(step, clip.count - 1)
	if _state == &"run" and _action == &"" and step != _last_step and step % 4 == 1:
		stepped.emit()
	_last_step = step
	var jitter := Vector2(randf_range(-2.0, 2.0), randf_range(-1.0, 1.0)).round() if _shake > 0.0 else Vector2.ZERO
	var row := OCTANT_ROW[row_octant]
	var at := row * COLUMNS + clip.first + step
	var flip := row_octant in [3, 4, 5]
	_show(body, _frames[0], at, flip)
	_show(weapon, _frames[1], at, flip)
	if _head.visible and _race != &"":
		_head.frame_coords = Vector2i(HeadAnchors.EYES[_race][at], row)
		_head.offset = _spot(HeadAnchors.AT, at, flip) - Vector2(0, 6)
	for i in _suits.size():
		_show(_suits[i], _suit_frames[i], at, flip)
	for sprite: Sprite2D in _layers + _suits:
		sprite.flip_h = flip
		sprite.position = jitter - Vector2(0.0, lift)
		sprite.scale = _squash
		(sprite.material as ShaderMaterial).set_shader_parameter(&"amount", 1.0 if _flash > 0.0 else 0.0)
	if _lit > 0.0:
		_lit = maxf(0.0, _lit - delta)
		if _lit == 0.0:
			(body.material as ShaderMaterial).set_shader_parameter(&"edge", Color.TRANSPARENT)
	if _flow != null:
		var grips := PackedVector2Array([_spot(HeadAnchors.AT, at, flip), _spot(HeadAnchors.BACK, at, flip), _spot(HeadAnchors.HIP, at, flip)])
		for i in grips.size():
			grips[i] = grips[i] * _size * _squash + jitter - Vector2(0.0, lift)
		_flow.ground = 2.0 - lift
		_flow.flash = 1.0 if _flash > 0.0 else 0.0
		_flow.follow(grips, Vector2.from_angle(row_octant * PI / 4.0), 0.0 if _hold > 0.0 else delta)
	queue_redraw()


## Un punto del cuerpo (HeadAnchors) en píxeles desde los pies.
static func _spot(table: PackedByteArray, at: int, flip: bool) -> Vector2:
	var x := table[at * 2] - HeadAnchors.CELL / 2
	return Vector2(-x if flip else x, table[at * 2 + 1] - HeadAnchors.FOOT)


## Pelo, tela y fuego de la raza. Una capa de tienda ocupa el sitio de la suya.
func _grow() -> void:
	if _flow == null:
		_flow = Flow.new()
		add_child(_flow)
		move_child(_flow, 0)
		add_child(_flow.front())
		move_child(_flow.front(), _head.get_index() + 1)
	_flow.locks = RaceFlow.locks(_race, _look, is_instance_valid(_cape) and not _cape.is_queued_for_deletion(), _worn.has(&"helm"))


## El resplandor de tu propio golpe te ilumina los bordes un instante.
func light_up(color: Color, seconds: float = 0.09) -> void:
	if not CharacterVisual.flashes:
		return
	_lit = seconds
	(body.material as ShaderMaterial).set_shader_parameter(&"edge", color)


## Raza y aspecto (véase Appearance). Sin aspecto, el de siempre.
func set_race(race_id: StringName, appearance: Dictionary = {}) -> void:
	_race = RaceDB.get_race(race_id).id
	var look := Appearance.read(appearance, _race)
	_parts()
	_look = look
	_layers[0].texture = RaceDB.get_race(_race).sheet
	_frames[0] = _table(_layers[0].texture)
	_head.texture = Appearance.head_sheet(look, _worn.has(&"helm"))
	if not is_node_ready():
		await ready
	var dye := Appearance.dye(look)
	for sprite: Sprite2D in [body, _head]:
		var shader := sprite.material as ShaderMaterial
		shader.set_shader_parameter(&"dyed", not dye.is_empty())
		if not dye.is_empty():
			shader.set_shader_parameter(&"dye_from", dye.from)
			shader.set_shader_parameter(&"dye_to", dye.to)
	_grow()


## Un vecino del Nexo: un solo dibujo entero, con su cara y su herramienta (tools/characters/build_people.py).
func set_person(id: StringName) -> void:
	_race = id
	_size = PeopleFrames.SIZE[id]
	_look = Appearance.read({}, RaceDB.DEFAULT)
	_parts()
	_head.hide()
	_layers[0].texture = load("res://assets/characters/people/%s.png" % id)
	_frames[0] = _table(_layers[0].texture)
	if not is_node_ready():
		await ready
	_grow()


static func person(id: StringName) -> CharacterVisual:
	var copy := _blank()
	copy.set_person(id)
	return copy


## Tu personaje: contorno claro en el cuerpo y aro bajo los pies.
func stand_out() -> void:
	(body.material as ShaderMaterial).set_shader_parameter(&"rim", Color(0.72, 0.97, 1.0, 0.62))
	FootRing.wear(self)


func set_weapon_sheet(sheet: Texture2D) -> void:
	weapon.texture = sheet
	_frames[1] = _table(sheet)
	weapon.visible = not _frames[1].is_empty()


## Copia suelta para ventanas: mismo dibujo, sin jugador detrás.
static func portrait(race_id: StringName, weapon_id: StringName = &"", appearance: Dictionary = {}) -> CharacterVisual:
	var copy := _blank()
	if weapon_id != &"":
		copy.set_weapon_sheet.call_deferred(ItemDB.WEAPONS[weapon_id].sheet)
	copy.set_race(race_id, appearance)
	return copy


static func _blank() -> CharacterVisual:
	var copy := CharacterVisual.new()
	for id: String in ["Body", "Weapon"]:
		var sprite := Sprite2D.new()
		sprite.name = id
		copy.add_child(sprite)
	return copy


## Las piezas que se ven, cada estilo en su hoja. Con yelmo, la cabeza se queda en los ojos.
func _wear(worn: Dictionary[StringName, StringName]) -> void:
	var helmed := _worn.has(&"helm")
	_worn = worn
	for sprite in _suits:
		sprite.queue_free()
	_suits.clear()
	_suit_frames.clear()
	var inks := Suit.inks(worn)
	for style in inks:
		var sprite := Sprite2D.new()
		sprite.texture = Suit.sheet(style)
		sprite.region_enabled = true
		sprite.centered = false
		var shader := ShaderMaterial.new()
		shader.shader = FLASH_SHADER
		shader.set_shader_parameter(&"inked", true)
		shader.set_shader_parameter(&"ink", inks[style])
		sprite.material = shader
		add_child(sprite)
		move_child(sprite, body.get_index() + 1)
		_suits.append(sprite)
		_suit_frames.append(ArmorFrames.AT[style])
	if helmed != worn.has(&"helm") and RaceDB.RACES.has(_race):
		_head.texture = Appearance.head_sheet(_look, worn.has(&"helm"))


## Pone la armadura, la capa, el aura y el tinte. `look`: tipo -> id de Cosmetics, y las piezas de Suit.SEEN; vacío, sin nada.
func dress(look: Dictionary) -> void:
	if not is_node_ready():
		await ready
	for node: Node in [_cape, _aura]:
		if is_instance_valid(node):
			node.queue_free()
	_cape = null
	_aura = null
	_wear(Suit.read(look))
	# La capa de tienda va por encima de la del equipo.
	var cape := Cosmetics.valid(&"cape", look.get(&"cape", ""))
	var info: Dictionary = Cosmetics.ALL[cape] if cape != &"" else Suit.mantle(_worn)
	if not info.is_empty():
		_cape = EchoWings.new() if info.has("wings") else Cape.new()
		_cape.info = info
		_cape.visual = self
		add_child(_cape)
	if _race != &"":
		_grow()
	var aura := Cosmetics.valid(&"aura", look.get(&"aura", ""))
	if aura != &"":
		_aura = Aura.new()
		_aura.info = Cosmetics.ALL[aura]
		add_child(_aura)
	var skin := Cosmetics.valid(&"skin", look.get(&"skin", ""))
	for sprite: Sprite2D in ([body, _head] as Array[Sprite2D]) + _suits:
		var shader := sprite.material as ShaderMaterial
		shader.set_shader_parameter(&"skin", Cosmetics.ALL[skin].mix if skin != &"" else 0.0)
		if skin != &"":
			var ramp: Array = Cosmetics.ALL[skin].ramp
			shader.set_shader_parameter(&"skin_dark", ramp[0])
			shader.set_shader_parameter(&"skin_mid", ramp[1])
			shader.set_shader_parameter(&"skin_light", ramp[2])


func set_state(state: StringName) -> void:
	if state == _state:
		return
	var before := _state
	_state = state
	# Un ataque sigue mientras se camina; el dash y la caída lo cortan.
	if state not in [&"idle", &"run"]:
		_action = &""
		_spin = 0.0
	if state == &"downed":
		_play(&"fall", 1.0)
	elif before == &"downed" and state in [&"idle", &"run"]:
		_play(&"get_up", 1.0)
	elif _action == &"" or CLIPS[_action].loop:
		_action = &""
		_time = 0.0
	if before == &"dash":
		squash(Vector2(1.14, 0.88))


func play_action(action: StringName, speed: float = 1.0) -> void:
	if _state in [&"downed", &"dead"] or not CLIPS.has(action):
		return
	_play(action, speed)


func _play(action: StringName, speed: float) -> void:
	_action = action
	_action_speed = speed
	_time = 0.0
	_spin = 22.0 if action == &"spin" else 0.0


func is_acting() -> bool:
	return _action != &""


func current_action() -> StringName:
	return _action


# --- Reacciones -------------------------------------------------------------------------------------

## Un golpe durante otro congelado no lo alarga: encadenarlos dejaría el juego clavado.
func freeze(seconds: float) -> void:
	if _hold <= 0.0:
		_hold = seconds


func flash(seconds: float = 0.09, color: Color = Color.WHITE) -> void:
	_flash = seconds if CharacterVisual.flashes else 0.0
	for sprite in _parts() + _suits:
		(sprite.material as ShaderMaterial).set_shader_parameter(&"tint", color)


func shake(seconds: float = 0.12) -> void:
	_shake = seconds


func squash(amount: Vector2) -> void:
	_squash = amount


func leap(seconds: float, height: float) -> void:
	_leap_time = 0.0
	_leap_total = seconds
	_leap_height = height
	_play(&"leap", CLIPS[&"leap"].count / CLIPS[&"leap"].fps / (seconds + 0.14))


func _tick_leap(delta: float) -> void:
	if _leap_total <= 0.0:
		return
	_leap_time += delta
	var t := _leap_time / _leap_total
	lift = sin(clampf(t, 0.0, 1.0) * PI) * _leap_height
	if t >= 1.0:
		_leap_total = 0.0
		lift = 0.0
		squash(Vector2(1.3, 0.7))


func _tick_squash(delta: float) -> void:
	if _squash.is_equal_approx(Vector2.ONE) and _squash_speed.length_squared() < 0.001:
		_squash = Vector2.ONE
		return
	_squash_speed += (Vector2.ONE - _squash) * 520.0 * delta
	_squash_speed *= exp(-20.0 * delta)
	_squash += _squash_speed * delta


## Copia inmóvil del fotograma actual que se desvanece: estela del dash.
func spawn_ghost(layer: Node, color: Color, duration: float) -> void:
	var ghost := body.duplicate() as Sprite2D
	ghost.position = global_position + body.position
	ghost.modulate = Color(color, 0.55)
	var shader := ShaderMaterial.new()
	shader.shader = FLASH_SHADER
	shader.set_shader_parameter(&"amount", 1.0)
	shader.set_shader_parameter(&"tint", Color(color, 1.0))
	shader.set_shader_parameter(&"dither", 0.45)
	ghost.material = shader
	var head := _head.duplicate() as Sprite2D
	head.position = Vector2.ZERO
	head.scale = Vector2.ONE
	head.material = shader
	ghost.add_child(head)
	for suit in _suits:
		var piece := suit.duplicate() as Sprite2D
		piece.position = Vector2.ZERO
		piece.scale = Vector2.ONE
		piece.material = suit.material.duplicate()
		for key: StringName in [&"amount", &"tint", &"dither"]:
			piece.material.set_shader_parameter(key, shader.get_shader_parameter(key))
		ghost.add_child(piece)
	layer.add_child(ghost)
	var tween := ghost.create_tween().set_parallel()
	tween.tween_property(ghost, ^"modulate:a", 0.0, duration)
	tween.tween_method(func(v: float) -> void: shader.set_shader_parameter(&"dither", v), 0.35, 1.0, duration)
	tween.chain().tween_callback(ghost.queue_free)


func _update_octant() -> void:
	var sector := facing.angle() / (PI / 4.0)
	if absf(wrapf(sector - _octant, -4.0, 4.0)) > 0.5 + TURN_MARGIN:
		_octant = posmod(roundi(sector), 8)


func _draw() -> void:
	var lean := DayCycle.shadow_lean()
	var size := shadow_radius * (1.0 - clampf(lift / 90.0, 0.0, 0.5))
	var half := Vector2(1.0 + absf(lean) * 0.3, 0.45) * size * 1.1
	draw_texture_rect(WorldProp.SHADOW, Rect2(Vector2(size * 0.4 * lean, 0.0) - half, half * 2.0), false, Color(0.0, 0.0, 0.05, 0.1 + 0.24 * DayCycle.shadow_strength()))
