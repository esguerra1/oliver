class_name Pet
extends Node2D
## Mascota: sigue a su dueño como atada a un muelle, flota o da saltitos y se sienta si él se para.
## Cada peer mueve la suya: por la red solo viajan su id y su nivel. Las pasivas que cambian números las aplica
## quien tiene autoridad (crítico en el perfil, burbuja en el servidor); aquí vive lo que se ve y se recoge.

const STIFFNESS: float = 26.0
const DAMPING: float = 7.2
const HEAVY_WINDUP: float = 0.75
## Dibujos de su hoja: andar y reposo.
const WALK: int = 8
const REST: int = 4
## Filas de la hoja: cinco lados y, abajo, comer, dormir y alegrarse (cuatro dibujos cada uno).
const SIDES: int = 5
const EXTRA: Dictionary[StringName, int] = { &"eat": 0, &"sleep": 4, &"joy": 8 }
## Cada cuánto husmea una exploradora.
const SNIFF: float = 0.5

var id: StringName
var level: int = 1
var bond: int = 0:
	set(value):
		bond = value
		_dress()
var owner_player: PlayerController

var _velocity: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _lift: float = 0.0
var _hop: float = 0.0
var _alarm: float = 0.0
var _spark_left: float = 0.0
var _sprite: Sprite2D
var _glow: Sprite2D
var _form: int = 0
var _sniff_left: float = 0.0
## Lo que ha olido cerca: se ve un globo con una exclamación. Nunca señala el camino.
var _scent: float = 0.0
var _known: Vector2 = Vector2.INF


static func create(player: PlayerController, pet_id: StringName, pet_level: int) -> Pet:
	var pet := Pet.new()
	pet.id = pet_id
	pet.owner_player = player
	pet.level = pet_level
	pet.position = player.position + Vector2(-18, 6)
	player.get_parent().add_child.call_deferred(pet)
	return pet


## Dibujo de su hoja: andando o en reposo, y hacia dónde mira.
static func pose(time: float, moving: bool, octant: int) -> Vector2i:
	return Vector2i(int(time * 13.0) % WALK if moving else WALK + int(time * 5.0) % REST, CharacterVisual.OCTANT_ROW[octant])


static func sheet(pet_id: StringName, form: int) -> String:
	return "res://assets/enemies/pets/%s_%d.png" % [pet_id, form]


## Comer, dormir o alegrarse: dibujos de la última fila.
static func extra(clip: StringName, time: float) -> Vector2i:
	return Vector2i(EXTRA[clip] + int(time * (2.4 if clip == &"sleep" else 7.0)) % 4, SIDES)


## Solo el dibujo, para el bazar y el inventario.
static func portrait(pet_id: StringName, form: int = 0) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(sheet(pet_id, form))
	sprite.hframes = WALK + REST
	sprite.vframes = SIDES + 1
	sprite.offset = Vector2(0, PetDB.CELL * 0.5 - PetDB.FEET)
	return sprite


func _ready() -> void:
	add_to_group(&"pets")
	_glow = Sprite2D.new()
	_glow.texture = Fx.GLOW
	_glow.material = Fx.GLOW_MATERIAL
	add_child(_glow)
	_sprite = portrait(id)
	add_child(_sprite)
	grow(level)


func grow(new_level: int) -> void:
	level = clampi(new_level, 1, PetDB.MAX_LEVEL)
	if _sprite == null:
		return
	_dress()
	_glow.scale = Vector2.ONE * (0.24 + 0.05 * level)
	_glow.modulate = Color(PetDB.ALL[id].color, 0.12 + 0.07 * level)


func _dress() -> void:
	var now := PetDB.form(level, bond)
	if _sprite != null and now != _form:
		_form = now
		_sprite.texture = load(sheet(id, _form))


func _process(delta: float) -> void:
	if not is_instance_valid(owner_player) or not owner_player.is_inside_tree():
		queue_free()
		return
	delta = minf(delta, 0.05)
	_time += delta
	var side := -1.0 if owner_player.aim_direction.x >= 0.0 else 1.0
	var goal := owner_player.global_position + Vector2(side * 24.0, 5.0)
	var gap := goal - global_position
	if gap.length() > 300.0:
		global_position = goal
		_velocity = Vector2.ZERO
	# Muelle con algo de rebote: arranca tarde, se pasa un poco y vuelve.
	_velocity += (gap * STIFFNESS - _velocity * DAMPING) * delta
	_velocity = _velocity.limit_length(330.0)
	global_position += _velocity * delta
	var speed := _velocity.length()
	var moving := speed > 16.0
	_hop = maxf(0.0, _hop - delta * 3.0)
	# Las que vuelan ya vuelan en su dibujo.
	_lift = (absf(sin(_time * 11.0)) * minf(speed * 0.02, 2.0) if moving else 0.0) + sin(_hop * PI) * 9.0
	var look := _velocity if moving else owner_player.aim_direction
	var octant := posmod(roundi(look.angle() / (PI / 4.0)), 8)
	_sprite.frame_coords = pose(_time, moving, octant)
	_sprite.flip_h = octant in [3, 4, 5]
	_sprite.position.y = -_lift
	_sprite.rotation = clampf(_velocity.x * 0.0012, -0.22, 0.22)
	_glow.position.y = -10.0 - _lift
	_tick_alarm(delta)
	_sniff(delta)
	if PetDB.does(id, &"crit") and moving:
		_spark_left -= delta
		if _spark_left <= 0.0:
			_spark_left = 0.16 - 0.02 * level
			var field := DebrisField.of(self)
			if field != null:
				field.burst(global_position, &"ember" if id == &"pet_ember" else &"gold", 1, -_velocity.normalized(), 0.25, 4.0)
	queue_redraw()


## Saltito de alegría: al recoger algo, al curar o al subir de nivel.
func hop() -> void:
	_hop = 1.0


## Exploradora: hay un cofre sin abrir o un acertijo a medias cerca. Solo lo cuenta a su dueño, y una vez por hallazgo.
func _sniff(delta: float) -> void:
	_scent = maxf(0.0, _scent - delta)
	if not PetDB.does(id, &"scout") or not owner_player.is_local():
		return
	_sniff_left -= delta
	if _sniff_left > 0.0:
		return
	_sniff_left = SNIFF
	var run := RunDirector.of(self)
	if run == null or not run.active:
		return
	var found := run.trial.next_spot(global_position) if run.trial.kind != &"waves" else Vector2.INF
	for node in get_tree().get_nodes_in_group(Interactable.GROUP):
		var chest := node as RunChest
		if chest != null and chest.enabled and chest.global_position.distance_to(global_position) < found.distance_to(global_position):
			found = chest.global_position
	if found.distance_to(global_position) < PetDB.nose(level, bond) and found.distance_to(_known) > 40.0:
		_known = found
		_scent = 2.6
		hop()
		Sfx.play(&"pet", -2.0, Vector2.INF, 1.3)


## Exploradora: el jefe prepara un golpe fuerte. Solo avisa a su dueño.
func warn(windup: float) -> void:
	if not PetDB.does(id, &"scout") or windup < HEAVY_WINDUP or _alarm > 0.0:
		return
	_alarm = 0.9
	hop()
	if owner_player.is_local():
		Sfx.play(&"warn", -2.0, Vector2.INF, 1.3)
		get_tree().call_group(&"hud", &"alarm")


## La mascota del jugador de este cliente, si tiene ese papel.
static func mine(context: Node, role: StringName) -> Pet:
	for node in context.get_tree().get_nodes_in_group(&"pets"):
		var pet := node as Pet
		if pet != null and PetDB.does(pet.id, role) and is_instance_valid(pet.owner_player) and pet.owner_player.is_local():
			return pet
	return null


func _tick_alarm(delta: float) -> void:
	if _alarm <= 0.0:
		return
	_alarm -= delta
	var on := _alarm > 0.0 and fmod(_alarm, 0.22) > 0.1
	_sprite.modulate = Color(2.2, 0.5, 0.5) if on else Color.WHITE


func _draw() -> void:
	var half := Vector2(7.0, 3.0) * (1.0 + 0.09 * (level - 1)) * (1.0 - clampf(_lift / 60.0, 0.0, 0.4))
	draw_texture_rect(WorldProp.SHADOW, Rect2(-half * 1.1, half * 2.2), false, Color(0, 0, 0.05, 0.34))
	if _alarm > 0.0:
		var at := Vector2(-2, -44.0 - _lift)
		draw_rect(Rect2(at + Vector2(-2, -2), Vector2(8, 16)), Color("#17101f"))
		draw_rect(Rect2(at, Vector2(4, 7)), Color("#ff3a52"))
		draw_rect(Rect2(at + Vector2(0, 9), Vector2(4, 3)), Color("#ff3a52"))
	elif _scent > 0.0:
		var at := Vector2(0, -46.0 - _lift - (4.0 * absf(sin(_time * 6.0)))).round()
		draw_rect(Rect2(at - Vector2(7, 8), Vector2(14, 15)), Color("#17101f"))
		draw_rect(Rect2(at - Vector2(6, 7), Vector2(12, 13)), Color("#fff4d0"))
		draw_rect(Rect2(at + Vector2(-2, 7), Vector2(4, 2)), Color("#17101f"))
		draw_rect(Rect2(at + Vector2(-1, -5), Vector2(2, 6)), Color("#d8862a"))
		draw_rect(Rect2(at + Vector2(-1, 3), Vector2(2, 2)), Color("#d8862a"))
