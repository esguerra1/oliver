class_name CharacterStage
extends Control
## El centro de la ficha: el personaje de pie bajo el arco, respirando, con un halo del color de su raza. Se gira arrastrando o con las flechas.

const ART: Texture2D = preload("res://assets/ui/stage.png")
const FOOT := Vector2(64, 137)
const TURN: float = 14.0

var _visual: CharacterVisual
var _halo := Color.WHITE
var _octant: int = 0
var _drag: float = 0.0
var _time: float = 0.0


func _init() -> void:
	custom_minimum_size = ART.get_size()
	clip_contents = true


## Se llama cada vez que cambia algo de lo que se ve. `outfit`: lo mismo que PlayerProfile.outfit.
func show_hero(profile: PlayerProfile, outfit: Dictionary) -> void:
	if not is_instance_valid(_visual):
		_visual = CharacterVisual.portrait(profile.race, &"", profile.appearance())
		_visual.scale = Vector2.ONE * 2.0
		_visual.position = FOOT
		add_child(_visual)
		for turn: int in [-1, 1]:
			var arrow := UiKit.button("", _turn.bind(turn))
			arrow.flat = true
			arrow.custom_minimum_size = Vector2(26, 24)
			arrow.position = Vector2(8 if turn < 0 else 94, 124)
			arrow.draw.connect(_draw_arrow.bind(arrow, turn))
			add_child(arrow)
	_halo = RaceDB.get_race(profile.race).color
	_visual.set_weapon_sheet.call_deferred(ItemDB.WEAPONS[profile.gear[&"weapon_1"].data().weapon_id].sheet)
	_visual.dress(outfit)
	_face()


func _turn(by: int) -> void:
	_octant = posmod(_octant + by, 8)
	_face()


func _face() -> void:
	_visual.facing = Vector2.DOWN.rotated(_octant * PI / 4.0)


func _gui_input(event: InputEvent) -> void:
	var drag := event as InputEventMouseMotion
	if drag == null or not drag.button_mask & MOUSE_BUTTON_MASK_LEFT:
		return
	_drag += drag.relative.x
	while absf(_drag) >= TURN:
		_turn(-1 if _drag > 0.0 else 1)
		_drag -= signf(_drag) * TURN


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_texture(ART, Vector2.ZERO)
	# Halo de rayos tras la cabeza: gira muy despacio, a píxel entero.
	var at := Vector2(64, 62)
	draw_arc(at, 30.0, 0, TAU, 40, Color(_halo, 0.35), 1.0)
	draw_arc(at, 27.0, 0, TAU, 40, Color(UiKit.GOLD, 0.55), 1.0)
	for i in 16:
		var ray := Vector2.from_angle(i * TAU / 16.0 + _time * 0.08)
		var long := 42.0 if i % 2 == 0 else 36.0
		draw_line((at + ray * 31.0).round(), (at + ray * (long + sin(_time * 1.6 + i) * 1.5)).round(), Color(UiKit.GOLD, 0.5 if i % 2 == 0 else 0.3), 1.0)
	for i in 7:
		var life := fposmod(_time * 0.16 + i * 0.31, 1.0)
		var spark := Vector2(26 + fposmod(i * 37.0, 76.0) + sin(_time + i) * 3.0, 132 - life * 84.0).floor()
		draw_rect(Rect2(spark, Vector2.ONE), Color(_halo.lightened(0.4), sin(life * PI) * 0.9))


## Flecha curva, como si rodeara la tarima.
func _draw_arrow(on: Button, turn: int) -> void:
	var color := Color("#fff0c0") if on.is_hovered() else UiKit.GOLD
	for pass_color: Array in [[UiKit.INK, Vector2(0, 1)], [color, Vector2.ZERO]]:
		for i in 12:
			var t := i / 11.0
			var x := 19.0 - t * 13.0 if turn > 0 else 7.0 + t * 13.0
			on.draw_rect(Rect2(Vector2(x, 9.0 + sin(t * PI * 0.5) * 5.0).round() + pass_color[1], Vector2(2, 2)), pass_color[0])
		for i in 4:
			var tip := Vector2(4 + i, 14) if turn > 0 else Vector2(21 - i, 14)
			on.draw_rect(Rect2(tip + Vector2(0, -i) + pass_color[1], Vector2(1, i * 2 + 1)), pass_color[0])
