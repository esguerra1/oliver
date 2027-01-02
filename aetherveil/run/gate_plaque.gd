class_name GatePlaque
extends Node2D
## A la puerta del jefe: qué Poder de Equipo se aconseja y cómo vas tú. Avisa, nunca cierra el paso. Se lee al acercarse.

const REACH: float = 170.0
const LOW := Color("#ffb35c")
const FINE := Color("#8df0a0")

var biome: StringName
var difficulty: int = 0
var _shown: float = 0.0


static func create(p_biome: StringName, p_difficulty: int) -> GatePlaque:
	var node := GatePlaque.new()
	node.biome = p_biome
	node.difficulty = p_difficulty
	node.z_index = 30
	return node


func _process(delta: float) -> void:
	var me := PlayerController.local(self)
	var near := RunDirector.of(self).boss == null and me != null and me.global_position.distance_to(global_position) < REACH
	_shown = move_toward(_shown, 1.0 if near else 0.0, delta * 3.0)
	# Se lee igual de noche.
	modulate = Color.WHITE / (WeatherManager.tint * WeatherManager.ambient_tint)
	queue_redraw()


func _draw() -> void:
	if _shown <= 0.0:
		return
	var advised := Biomes.power(biome, difficulty)
	var mine := SaveManager.profile.gear_power()
	var low := mine < advised
	var first := "Poder recomendado: %d" % advised
	var second := ("Equipo bajo: tienes %d" if low else "Vas bien: tienes %d") % mine
	var width := maxf(CrispText.width(first), CrispText.width(second) + (12.0 if low else 0.0)) + 12.0
	var area := Rect2(-roundf(width * 0.5), -15, width, 27)
	draw_rect(area, Color("#17101f", 0.82 * _shown))
	draw_rect(area.grow(-0.5), Color(LOW if low else FINE, 0.6 * _shown), false, 1.0)
	CrispText.draw(self, Vector2(-roundf(CrispText.width(first) * 0.5), -4), first, Color(UiKit.TEXT, _shown))
	var x := -roundf((CrispText.width(second) + (12.0 if low else 0.0)) * 0.5)
	if low:
		alert(self, Vector2(x, 1), Color(LOW, _shown))
		x += 12.0
	CrispText.draw(self, Vector2(x, 8), second, Color(LOW if low else FINE, _shown))


## El triángulo de aviso, a píxeles: la letra del juego no lo tiene.
static func alert(on: CanvasItem, at: Vector2, color: Color) -> void:
	for y in 8:
		var half := y / 2
		on.draw_rect(Rect2(at + Vector2(4 - half, y), Vector2(half * 2 + 1, 1)), color)
	on.draw_rect(Rect2(at + Vector2(4, 3), Vector2(1, 2)), Color(UiKit.INK, color.a))
	on.draw_rect(Rect2(at + Vector2(4, 6), Vector2(1, 1)), Color(UiKit.INK, color.a))
