class_name Pet
extends Node2D
## Mascota cosmética: sigue a su dueño con inercia, da saltitos y se sienta si él se para. Solo local en cada peer.

const CELLS: Dictionary[StringName, int] = { &"pet_spore": 48, &"pet_moth": 48, &"pet_beast": 56 }
const FEET: Dictionary[StringName, int] = { &"pet_spore": 36, &"pet_moth": 38, &"pet_beast": 42 }

var id: StringName
var owner_player: PlayerController

var _velocity: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _sprite: Sprite2D


static func create(player: PlayerController, pet_id: StringName) -> Pet:
	var pet := Pet.new()
	pet.id = pet_id
	pet.owner_player = player
	pet.position = player.position + Vector2(-18, 6)
	player.get_parent().add_child.call_deferred(pet)
	return pet


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/enemies/%s.png" % id)
	_sprite.hframes = 28
	_sprite.vframes = 5
	_sprite.offset = Vector2(0, CELLS[id] * 0.5 - FEET[id])
	add_child(_sprite)


func _process(delta: float) -> void:
	if not is_instance_valid(owner_player):
		queue_free()
		return
	_time += delta
	var goal := owner_player.global_position - owner_player.aim_direction * 24.0 + Vector2(0, 4)
	var gap := goal - global_position
	if gap.length() > 260.0:
		global_position = goal
	var wish := gap.normalized() * clampf((gap.length() - 8.0) * 5.0, 0.0, 190.0)
	_velocity = _velocity.lerp(wish, 1.0 - exp(-9.0 * delta))
	global_position += _velocity * delta
	var moving := _velocity.length() > 14.0
	var look := _velocity if moving else owner_player.aim_direction
	var octant := posmod(roundi(look.angle() / (PI / 4.0)), 8)
	var step := int(_time * 13.0) % 8 if moving else 8 + int(_time * 5.0) % 4
	_sprite.frame_coords = Vector2i(step, CharacterVisual.OCTANT_ROW[octant])
	_sprite.flip_h = octant in [3, 4, 5]
