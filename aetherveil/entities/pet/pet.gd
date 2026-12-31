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

var id: StringName
var level: int = 1
var bond: int = 0
var owner_player: PlayerController

var _velocity: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _lift: float = 0.0
var _hop: float = 0.0
var _alarm: float = 0.0
var _spark_left: float = 0.0
var _sprite: Sprite2D
var _glow: Sprite2D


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


## Solo el dibujo, para el bazar y el inventario.
static func portrait(pet_id: StringName) -> Sprite2D:
	var info: Dictionary = PetDB.ALL[pet_id]
	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/enemies/%s.png" % pet_id)
	sprite.hframes = WALK + REST
	sprite.vframes = 5
	sprite.offset = Vector2(0, info.cell * 0.5 - info.feet)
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
	_sprite.scale = Vector2.ONE * (1.0 + 0.09 * (level - 1))
	_glow.scale = Vector2.ONE * (0.24 + 0.05 * level)
	_glow.modulate = Color(PetDB.ALL[id].color, 0.12 + 0.07 * level)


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
	var height: float = PetDB.ALL[id].float
	_hop = maxf(0.0, _hop - delta * 3.0)
	_lift = height + sin(_time * 3.4) * (2.4 if height > 0.0 else 0.0) + (absf(sin(_time * 11.0)) * minf(speed * 0.03, 4.0) if height <= 0.0 and moving else 0.0) + sin(_hop * PI) * 9.0
	var look := _velocity if moving else owner_player.aim_direction
	var octant := posmod(roundi(look.angle() / (PI / 4.0)), 8)
	_sprite.frame_coords = pose(_time, moving, octant)
	_sprite.flip_h = octant in [3, 4, 5]
	_sprite.position.y = -_lift
	_sprite.rotation = clampf(_velocity.x * 0.0012, -0.22, 0.22)
	_glow.position.y = -10.0 - _lift
	_tick_alarm(delta)
	if id == &"pet_ember" and moving:
		_spark_left -= delta
		if _spark_left <= 0.0:
			_spark_left = 0.16 - 0.02 * level
			var field := DebrisField.of(self)
			if field != null:
				field.burst(global_position, &"ember", 1, -_velocity.normalized(), 0.25, 4.0)
	queue_redraw()


## Saltito de alegría: al recoger algo, al curar o al subir de nivel.
func hop() -> void:
	_hop = 1.0


## Sombra Alada: el jefe prepara un golpe fuerte. Solo avisa a su dueño.
func warn(windup: float) -> void:
	if id != &"pet_shade" or windup < HEAVY_WINDUP or _alarm > 0.0:
		return
	_alarm = 0.9
	hop()
	if owner_player.is_local():
		Sfx.play(&"warn", -2.0, Vector2.INF, 1.3)
		get_tree().call_group(&"hud", &"alarm")


## La mascota del jugador de este cliente, si es de ese tipo.
static func mine(context: Node, kind: StringName) -> Pet:
	for node in context.get_tree().get_nodes_in_group(&"pets"):
		var pet := node as Pet
		if pet != null and pet.id == kind and is_instance_valid(pet.owner_player) and pet.owner_player.is_local():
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
