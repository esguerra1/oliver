@tool
class_name FenceRun
extends StaticBody2D
## Una valla entera en un solo nodo: postes y travesaños repetidos, su choque y su sombra. tools/world/build_island.py las reparte.
## De lado a lado es una pieza; si se aleja de quien mira, cada tramo se ordena por su altura para poder pasar por delante y por detrás.

const STEP: float = 24.0
const FOLDER: String = "res://assets/world/props/rail_%s%s.png"

@export var posts: int = 4
@export var away: bool = false

## Forma (HomeStyle.FENCES): &"plain", la de siempre.
var look: StringName = &"plain"
## Se guardan: un dibujo que nadie sujeta se suelta al terminar de pintar.
var _rail: Texture2D
var _post: Texture2D


func _ready() -> void:
	add_to_group(&"fences")
	collision_layer = PhysicsLayers.WORLD
	collision_mask = 0
	var long := posts * STEP
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(8, long + 6) if away else Vector2(long + 6, 7)
	shape.shape = box
	shape.position = Vector2(0, long * 0.5 - 2.0) if away else Vector2(long * 0.5, -3.0)
	add_child(shape)
	_build()


func _art(part: String) -> Texture2D:
	return load(FOLDER % [part, "" if look == &"plain" else "_" + look])


func _build() -> void:
	_rail = _art("fence")
	_post = _art("post")
	queue_redraw()
	if not away:
		return
	for node in get_children():
		if node is Sprite2D:
			node.queue_free()
	for i in posts + 1:
		if i < posts:
			_piece(_art("side"), Vector2(0, i * STEP + STEP * 0.5))
		_piece(_post, Vector2(0, i * STEP))


## Forma y tinte que eligió el dueño de la isla (HomeStyle); sin tinte, su color.
func dress(shape: StringName, dye: StringName) -> void:
	if shape != look:
		look = shape
		_build()
	modulate = tint(dye)


static func tint(dye: StringName) -> Color:
	return HomeStyle.DYES[dye].color.lerp(Color.WHITE, 0.35) if HomeStyle.DYES.has(dye) else Color.WHITE


func _piece(picture: Texture2D, at: Vector2) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = picture
	sprite.position = at
	sprite.offset.y = WorldProp.BELOW - picture.get_height() * 0.5
	add_child(sprite)


func _draw() -> void:
	if away:
		return
	draw_rect(Rect2(-4, -1, posts * STEP + 8, 3), Color(0, 0, 0.05, 0.28))
	for i in posts:
		draw_texture(_rail, Vector2(i * STEP - 4, WorldProp.BELOW - _rail.get_height()))
	draw_texture(_post, Vector2(posts * STEP - 4, WorldProp.BELOW - _post.get_height()))
