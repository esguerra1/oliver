class_name CharacterVisual
extends Node2D
## Dibuja un personaje a partir de dos hojas con la misma cuadrícula: el cuerpo de la raza y el arma.
## Filas: S, SE, E, NE, N (el oeste es el espejo). Columnas: CLIPS. Las genera tools/characters/build_characters.py.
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

const COLUMNS: int = 21
const ROWS: int = 5
## Octante de Vector2.angle() (0 = este, en sentido horario) -> fila de la hoja.
const OCTANT_ROW: Array[int] = [2, 1, 0, 1, 2, 3, 4, 3]
## Grados que hay que pasarse del límite para girar: evita el parpadeo entre dos direcciones.
const TURN_MARGIN: float = 0.09

static var CLIPS: Dictionary[StringName, Clip] = {
	&"run": Clip.new(0, 8, 14.0),
	&"idle": Clip.new(8, 2, 1.4),
	&"attack": Clip.new(10, 4, 14.0, false),
	&"cast": Clip.new(14, 3, 8.0, false),
	&"dash": Clip.new(17, 1, 1.0),
	&"downed": Clip.new(18, 1, 1.0),
	&"revive": Clip.new(19, 1, 1.0),
	&"dead": Clip.new(20, 1, 1.0),
}

var facing: Vector2 = Vector2.DOWN

var _octant: int = 2
var _state: StringName = &"idle"
## Acción de una sola pasada (attack, cast) por encima del estado; vacía si no hay.
var _action: StringName = &""
var _time: float = 0.0

@onready var body: Sprite2D = $Body
@onready var weapon: Sprite2D = $Weapon


func _process(delta: float) -> void:
	_time += delta
	if _action != &"" and _time * CLIPS[_action].fps >= CLIPS[_action].count:
		_action = &""
		_time = 0.0
	_update_octant()
	var clip := CLIPS[_state if _action == &"" else _action]
	var step := int(_time * clip.fps)
	step = step % clip.count if clip.loop else mini(step, clip.count - 1)
	for sprite: Sprite2D in [body, weapon]:
		sprite.frame_coords = Vector2i(clip.first + step, OCTANT_ROW[_octant])
		sprite.flip_h = _octant in [3, 4, 5]


func set_body_sheet(sheet: Texture2D) -> void:
	body.texture = sheet


func set_weapon_sheet(sheet: Texture2D) -> void:
	weapon.texture = sheet


func set_state(state: StringName) -> void:
	if state == _state:
		return
	_state = state
	# Un ataque sigue mientras se camina; el dash y la caída lo cortan.
	if state not in [&"idle", &"run"]:
		_action = &""
	if _action == &"":
		_time = 0.0


func play_action(action: StringName) -> void:
	if _state in [&"downed", &"dead"]:
		return
	_action = action
	_time = 0.0


## Copia inmóvil del fotograma actual que se desvanece: estela del dash.
func spawn_ghost(layer: Node, color: Color, duration: float) -> void:
	var ghost := body.duplicate() as Sprite2D
	ghost.position = global_position
	ghost.modulate = color
	layer.add_child(ghost)
	var tween := ghost.create_tween()
	tween.tween_property(ghost, ^"modulate:a", 0.0, duration)
	tween.tween_callback(ghost.queue_free)


func _update_octant() -> void:
	var sector := facing.angle() / (PI / 4.0)
	if absf(wrapf(sector - _octant, -4.0, 4.0)) > 0.5 + TURN_MARGIN:
		_octant = posmod(roundi(sector), 8)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 11.0, Color(0.0, 0.0, 0.0, 0.3))
