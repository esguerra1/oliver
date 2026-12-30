class_name Arena
extends Node2D
## Arena de pruebas: suelo, paredes, capa de efectos y contenedor de jugadores.

const HALF_SIZE := Vector2(320, 200)
const TILE: int = 16

@onready var spawner: PlayerSpawner = $PlayerSpawner


func _draw() -> void:
	var area := Rect2(-HALF_SIZE, HALF_SIZE * 2.0)
	draw_rect(area.grow(12), Color("#120d1f"))
	draw_rect(area, Color("#26324a"))
	for x in range(int(-HALF_SIZE.x), int(HALF_SIZE.x), TILE):
		for y in range(int(-HALF_SIZE.y), int(HALF_SIZE.y), TILE):
			var pick := absi(hash(Vector2i(x, y))) % 9
			if pick < 4:
				draw_rect(Rect2(x, y, TILE - 1, TILE - 1), Color("#2b3a54") if pick < 3 else Color("#2c4a56"))
	draw_rect(area, Color("#5a6f9c"), false, 2.0)
