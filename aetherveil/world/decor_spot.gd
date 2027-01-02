class_name DecorSpot
extends Node2D
## Rincón vacío: cuatro piedrecitas y un brote, para saber que ahí cabe algo.

static func create(at: Vector2) -> DecorSpot:
	var spot := DecorSpot.new()
	spot.position = at
	return spot


func _draw() -> void:
	for side in [Vector2(-9, -3), Vector2(7, -4), Vector2(-6, 4), Vector2(8, 3)]:
		draw_rect(Rect2(side - Vector2(1, 1), Vector2(5, 4)), Color("#2a1d2e", 0.7))
		draw_rect(Rect2(side, Vector2(3, 2)), Color("#a79fb8"))
	draw_rect(Rect2(-1, -6, 1, 5), Color("#3c7a56"))
	draw_rect(Rect2(-3, -7, 2, 1), Color("#7fb566"))
	draw_rect(Rect2(0, -8, 2, 1), Color("#7fb566"))
