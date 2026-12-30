class_name Sprout
extends Node2D
## Guardián de Micelio: un hongo plantado que dispara esporas al enemigo más cercano. Existe en todos los peers;
## como todo golpe de un jugador, el daño solo cuenta en el servidor.

const SHEET: Texture2D = preload("res://assets/world/props/mushroom_small.png")
const LIFE: float = 9.0
const EVERY: float = 1.05
const REACH: float = 145.0
const MOST: int = 5

var _params: TelegraphParams
var _left: float = LIFE
var _next: float = 0.35
var _squash: float = 0.0
var _age: float = 0.0


static func plant(caster: PlayerController, at: Vector2, params: TelegraphParams) -> void:
	var group := StringName("sprouts_%d" % caster.peer_id)
	var mine := caster.get_tree().get_nodes_in_group(group)
	if mine.size() >= MOST:
		(mine[0] as Sprout)._left = 0.0
	var sprout := Sprout.new()
	sprout.position = at
	sprout._params = params
	sprout.add_to_group(group)
	Fx.under(caster).add_child(sprout)
	Fx.debris(caster, at, &"moss", 10, Vector2.ZERO, 1.0, 2.0)
	Fx.debris(caster, at, &"spore", 10, Vector2.ZERO, 1.2, 8.0)
	Sfx.play(&"slime", -6.0, at, 1.4)


func _physics_process(delta: float) -> void:
	_age += delta
	_left -= delta
	_next -= delta
	_squash = move_toward(_squash, 0.0, delta * 3.0)
	if _left <= 0.0:
		Fx.debris(self, global_position, &"spore", 12, Vector2.ZERO, 1.2)
		queue_free()
		return
	if _next <= 0.0:
		_next = EVERY
		_shoot()
	queue_redraw()


func _shoot() -> void:
	var best: Enemy = null
	var closest := REACH
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and enemy.is_alive() and enemy.global_position.distance_to(global_position) < closest:
			closest = enemy.global_position.distance_to(global_position)
			best = enemy
	if best == null:
		return
	_squash = 1.0
	var shot: TelegraphParams = _params.duplicate()
	for field: StringName in [&"source_peer", &"crit_chance", &"crit_bonus", &"lifesteal"]:
		shot.set(field, _params.get(field))
	shot.shape = TelegraphParams.Shape.CIRCLE
	shot.radius = 20.0
	shot.damage = 12.0 * (_params.damage / 8.0 if _params.radius < 60.0 else 1.4)
	shot.windup = 0.28
	shot.knockback = 40.0
	shot.stun = 0.0
	shot.interrupts = false
	shot.fx = &""
	shot.show_area = false
	shot.position = best.global_position
	Fx.bolt(self, global_position - Vector2(0, 14), best.global_position, shot.windup, Color("#ff9ccb"), 3.0, 16.0, &"spore")
	TelegraphedAttack.spawn(self, shot)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.3))
	draw_arc(Vector2.ZERO, 15.0 + sin(_age * 4.0), 0.0, TAU, 20, Color(1.0, 0.61, 0.8, 0.8), 2.0)
	var grow := minf(1.0, _age * 5.0) * minf(1.0, _left * 4.0)
	var pulse := 1.0 + sin(_age * 5.0) * 0.04
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(pulse + _squash * 0.25, (2.0 - pulse) - _squash * 0.25) * grow * 1.5)
	draw_texture(SHEET, Vector2(-SHEET.get_width() * 0.5, -SHEET.get_height() + 4.0))
