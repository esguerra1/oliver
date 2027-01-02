class_name SealRing
extends Node2D
## Los nueve sellos, alrededor del corazón de la plaza: la meta del juego se ve nada más llegar. Cada quien ve encendidos los suyos.
## Al volver de liberar a un guardián por primera vez, el suyo se enciende delante de ti.

const RADIUS := Vector2(66, 37)
const STONE: Texture2D = preload("res://assets/world/seal_stone.png")
const CELL := Vector2(18, 26)
const OFF := Color("#3a3552")
## Cuánto tarda en prenderse el nuevo, y cuándo empieza.
const DAWN: float = 1.4
const WAIT: float = 1.6

var _stones: Array[Node2D] = []
var _time: float = 0.0
## Zona que se está encendiendo y desde cuándo (negativo: aún no).
var _rising: StringName = &""
var _since: float = 0.0


func _ready() -> void:
	y_sort_enabled = true
	var ids := Seals.all()
	for i in ids.size():
		var stone := Node2D.new()
		# El hueco de arriba mira al Portal; el resto, en corro.
		stone.position = (Vector2.from_angle(-PI / 2.0 + (i + 0.5) * TAU / ids.size()) * RADIUS).round()
		stone.draw.connect(_paint.bind(stone, ids[i]))
		add_child(stone)
		_stones.append(stone)
	if Seals.fresh != &"":
		_rising = Seals.fresh
		_since = -WAIT
		Seals.fresh = &""


func _process(delta: float) -> void:
	_time += delta
	if _rising != &"":
		var before := _since
		_since += delta
		if before < 0.0 and _since >= 0.0:
			_ignite()
		if _since > DAWN:
			_rising = &""
	for stone in _stones:
		stone.queue_redraw()


func _ignite() -> void:
	var stone := _stones[Seals.all().find(_rising)]
	var color: Color = Biomes.ALL[_rising].color
	Fx.pulse(self, PulseFx.Kind.RING, stone.global_position, 54.0, color, 0.8, null, true)
	Fx.pulse(self, PulseFx.Kind.SWIRL, stone.global_position, 34.0, color, 1.2, null)
	Fx.debris(self, stone.global_position, &"gold", 18, Vector2.ZERO, 1.4, 18.0)
	Fx.light(self, stone.global_position, color, 2.4, 1.2)
	Sfx.play(&"rare", 0.0, stone.global_position)
	var ui := get_tree().get_first_node_in_group(&"service_listener") as GameUi
	if ui != null:
		ui.notice("Sello encendido: %d de %d" % [Seals.count(SaveManager.profile), _stones.size()], color, &"rune")


func _paint(stone: Node2D, id: StringName) -> void:
	var glow := 0.0
	if SaveManager.profile.cleared.has(id):
		glow = clampf(_since / DAWN, 0.0, 1.0) if id == _rising else 1.0
	var at := Vector2(-CELL.x * 0.5, -CELL.y + 4.0)
	stone.draw_texture_rect_region(STONE, Rect2(at, CELL), Rect2(Vector2.ZERO, CELL))
	var color: Color = Biomes.ALL[id].color
	var breath := 0.85 + 0.15 * sin(_time * 1.8 + stone.position.x)
	stone.draw_texture_rect_region(STONE, Rect2(at, CELL), Rect2(Vector2(CELL.x, 0), CELL), OFF.lerp(color.lightened(0.25), glow * breath))
	if glow <= 0.0:
		return
	for i in 3:
		stone.draw_rect(Rect2(-5.0 + i, -24.0 - i * 5.0, 10.0 - i * 2.0, 5.0), Color(color, glow * (0.2 - i * 0.055) * breath))
	var life := fposmod(_time * 0.4 + stone.position.x * 0.13, 1.0)
	stone.draw_rect(Rect2(Vector2(sin(_time + stone.position.y) * 4.0, -20.0 - life * 22.0).round(), Vector2.ONE), Color(color.lightened(0.5), glow * (1.0 - life)))
