class_name PreviewStand
extends Control
## Probador: tu personaje girando con lo que estás mirando puesto, o una mascota.

var _visual: CharacterVisual
var _pet: Sprite2D
var _floats: float = 0.0
var _time: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(120, 112)
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE


func show_look(look: Dictionary) -> void:
	_clear()
	var profile := SaveManager.profile
	_visual = CharacterVisual.portrait(profile.race, RaceDB.get_race(profile.race).weapon, profile.appearance())
	add_child(_visual)
	_visual.dress(look)
	_place()


## Otro jugador, a partir de su tarjeta.
func show_card(card: Dictionary) -> void:
	_clear()
	_visual = CharacterVisual.portrait(StringName(card.r), StringName(card.w[0]) if not card.w.is_empty() else &"", Appearance.unpack(card.a, StringName(card.r)))
	add_child(_visual)
	var worn := {}
	for kind: String in card.k:
		worn[StringName(kind)] = card.k[kind]
	_visual.dress(worn)
	_place()


func show_pet(id: StringName, level: int = 1) -> void:
	_clear()
	_pet = Pet.portrait(id)
	_pet.scale = Vector2.ONE * (2.0 + 0.18 * (level - 1))
	_floats = PetDB.ALL[id].float
	add_child(_pet)
	_place()


func _clear() -> void:
	for node: Node in [_visual, _pet]:
		if is_instance_valid(node):
			node.queue_free()
	_visual = null
	_pet = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place()


func _place() -> void:
	var foot := Vector2(size.x * 0.5, size.y - 16.0).floor()
	if _visual != null:
		_visual.scale = Vector2.ONE * 2.0
		_visual.position = foot
	if _pet != null:
		_pet.position = foot


func _process(delta: float) -> void:
	_time += delta
	# Gira a tirones de pixel art: un octavo de vuelta cada poco, con más rato de frente y de espaldas.
	var octant := int(_time / 0.55) % 8
	if _visual != null:
		_visual.facing = Vector2.DOWN.rotated(octant * PI / 4.0)
	if _pet != null:
		_pet.frame_coords = Vector2i(8 + int(_time * 5.0) % 4, 0 if int(_time / 1.4) % 4 != 1 else 1)
		_pet.position.y = size.y - 18.0 - _floats * 1.6 + sin(_time * 3.4) * 3.0
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.INK)
	draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), Color("#211a38"))
	var foot := Vector2(size.x * 0.5, size.y - 14.0)
	for i in 5:
		draw_set_transform(foot, 0.0, Vector2(1, 0.36))
		draw_circle(Vector2.ZERO, 46.0 - i * 8.0, Color("#6a4fb0", 0.10 + i * 0.03))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), Color("#5a4297"), false, 1.0)
