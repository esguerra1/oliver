class_name HomePet
extends Node2D
## Mascota suelta en el establo de la isla: pasea por el corral, come del comedero, se echa a dormir de noche y corre a quien la mima.
## Solo es vida: cada pantalla mueve la suya.

enum Mood { REST, WALK, EAT, SLEEP, COME, JOY }

const YARD := Rect2(-540, 26, 214, 56)
const TROUGH := Vector2(-452, 18)
const PACE: float = 24.0
const RUN: float = 92.0
## Desde qué distancia se acerca a saludar, y cuánto espera entre saludos.
const GREET: float = 58.0

var id: StringName

var _mood: Mood = Mood.REST
var _left: float = 0.0
var _goal: Vector2
var _place: int = 0
var _time: float = randf() * 9.0
var _shy: float = 0.0
var _love: float = 0.0
var _friend: Node2D
var _sprite: Sprite2D


static func create(pet_id: StringName, form: int, place: int) -> HomePet:
	var pet := HomePet.new()
	pet.id = pet_id
	pet._place = place
	pet.position = Vector2(YARD.position.x + YARD.size.x * (place + 0.5) / HomeState.LOOSE, YARD.get_center().y + (14 if place % 2 else -14))
	pet._goal = pet.position
	pet._left = randf_range(0.5, 2.0)
	pet._sprite = Pet.portrait(pet_id, form)
	pet.add_child(pet._sprite)
	return pet


## Una caricia: corre hasta quien la mima y suelta corazones.
func love() -> void:
	_friend = PlayerController.local(self)
	_enter(Mood.COME, 3.0)


func mood() -> Mood:
	return _mood


func _enter(mood_now: Mood, seconds: float) -> void:
	_mood = mood_now
	_left = seconds


func _process(delta: float) -> void:
	_time += delta
	_left -= delta
	_shy = maxf(0.0, _shy - delta)
	if _love > 0.0:
		_love = maxf(0.0, _love - delta * 0.55)
	var moving := false
	match _mood:
		Mood.WALK:
			moving = _step(_goal, PACE, delta)
			if not moving:
				_arrive()
		Mood.COME:
			moving = is_instance_valid(_friend) and _step(_friend.global_position + Vector2(18 if _place % 2 else -18, 4), RUN, delta)
			if not moving or _left <= 0.0:
				_love = 1.0
				_enter(Mood.JOY, 1.5)
				Fx.debris(self, global_position - Vector2(0, 14), &"gold", 8, Vector2.ZERO, 0.8, 20.0)
		_:
			if _left <= 0.0:
				_choose()
	_notice_friend()
	_pose(moving)
	queue_redraw()


## Avanza; devuelve si aún no ha llegado.
func _step(goal: Vector2, pace: float, delta: float) -> bool:
	var gap := goal - position
	if gap.length() < 3.0:
		return false
	position += gap.limit_length(pace * delta)
	_goal = goal
	return true


func _arrive() -> void:
	if position.distance_to(TROUGH + Vector2(_place * 15 - 22, 0)) < 6.0:
		_enter(Mood.EAT, randf_range(4.0, 7.0))
	else:
		_enter(Mood.REST, randf_range(1.5, 4.0))


func _choose() -> void:
	var night := DayCycle.night() > 0.6
	var roll := randf()
	if _mood != Mood.SLEEP and roll < (0.6 if night else 0.14):
		_enter(Mood.SLEEP, randf_range(8.0, 16.0))
	elif roll > 0.82:
		_goal = TROUGH + Vector2(_place * 15 - 22, 0)
		_enter(Mood.WALK, 9.0)
	else:
		_goal = YARD.position + Vector2(randf(), randf()) * YARD.size
		_enter(Mood.WALK, 9.0)


## Si te acercas, levanta la cabeza y da un brinco; no en cada paso.
func _notice_friend() -> void:
	var player := PlayerController.local(self)
	if player != null and _shy <= 0.0 and _mood in [Mood.REST, Mood.SLEEP] and player.global_position.distance_to(global_position) < GREET:
		_shy = randf_range(6.0, 12.0)
		_goal = player.global_position
		_enter(Mood.JOY, 0.9)


func _pose(moving: bool) -> void:
	var octant := posmod(roundi((_goal - position).angle() / (PI / 4.0)), 8) if moving else 2
	var clip: StringName = { Mood.EAT: &"eat", Mood.SLEEP: &"sleep", Mood.JOY: &"joy" }.get(_mood, &"")
	if clip != &"":
		_sprite.frame_coords = Pet.extra(clip, _time)
		_sprite.flip_h = _mood == Mood.JOY and _goal.x < position.x
	else:
		_sprite.frame_coords = Pet.pose(_time * (1.3 if _mood == Mood.COME else 0.7), moving, octant)
		_sprite.flip_h = octant in [3, 4, 5]


func _draw() -> void:
	draw_texture_rect(WorldProp.SHADOW, Rect2(-9, -3, 18, 8), false, Color(0, 0, 0.05, 0.34))
	if _mood == Mood.SLEEP:
		for i in 2:
			var life := fposmod(_time * 0.4 + i * 0.5, 1.0)
			var at := Vector2(8 + life * 9.0, -22 - life * 16.0).round()
			var tone := Color(0.86, 0.9, 1.0, 1.0 - life)
			draw_rect(Rect2(at, Vector2(5, 1)), tone)
			draw_rect(Rect2(at + Vector2(3, 1), Vector2(1, 1)), tone)
			draw_rect(Rect2(at + Vector2(2, 2), Vector2(1, 1)), tone)
			draw_rect(Rect2(at + Vector2(0, 3), Vector2(5, 1)), tone)
	if _love > 0.0:
		for i in 3:
			var rise := (1.0 - _love) * (22.0 + i * 6.0)
			draw_texture(UiKit.heart(true), Vector2(-14 + i * 10 + sin(rise * 0.3 + i) * 2.0, -34 - rise).round(), Color(1, 1, 1, minf(1.0, _love * 2.0)))
