class_name HearthPet
extends Interactable
## Una mascota dentro de casa: duerme hecha un ovillo junto al fuego y se despierta si alguien se acerca o la acaricia.

const NEAR: float = 34.0

var id: StringName
var _sprite: Sprite2D
var _time: float = randf() * 5.0
var _joy: float = 0.0


static func create(pet_id: StringName, form: int, at: Vector2) -> HearthPet:
	var pet := HearthPet.new()
	pet.id = pet_id
	pet.position = at
	pet.reach = 20.0
	pet.prompt = "Acariciar a %s" % PetDB.ALL[pet_id].name
	pet._sprite = Pet.portrait(pet_id, form)
	pet.add_child(pet._sprite)
	pet.used.connect(pet._love)
	return pet


func _love(player: PlayerController) -> void:
	_joy = 2.0
	player.visual.play_action(&"use")
	Sfx.play(&"pet", -2.0, global_position)


func _process(delta: float) -> void:
	_time += delta
	_joy = maxf(0.0, _joy - delta)
	var player := PlayerController.local(self)
	var close := player != null and player.global_position.distance_to(global_position) < NEAR
	_sprite.frame_coords = Pet.extra(&"joy", _time) if _joy > 0.0 else Pet.pose(_time * 0.7, false, 2) if close else Pet.extra(&"sleep", _time)
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(WorldProp.SHADOW, Rect2(-10, -4, 20, 9), false, Color(0, 0, 0.05, 0.4))
	if _joy > 0.0:
		for i in 3:
			var rise := (2.0 - _joy) * (12.0 + i * 4.0)
			draw_texture(UiKit.heart(true), Vector2(-14 + i * 10, -30 - rise).round(), Color(1, 1, 1, minf(1.0, _joy)))
