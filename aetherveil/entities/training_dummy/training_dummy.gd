class_name TrainingDummy
extends StaticBody2D
## Muñeco de prueba. Autoridad: servidor. Muestra el contrato receive_hit() que seguirá todo enemigo.

@export var max_health: float = 300.0
@export var ultimate_per_hit: float = 8.0

var health: float = 300.0:
	set(value):
		if value < health:
			_flash = 0.12
		health = value
		queue_redraw()

var _flash: float = 0.0


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		queue_redraw()


## Solo se llama en el servidor (ver TelegraphedAttack).
func receive_hit(hit: HitInfo) -> void:
	var damage := hit.damage * WeatherManager.enemy_damage_multiplier(hit.element)
	health = health - damage if health > damage else max_health
	if hit.source_peer == 0:
		return
	for node in get_tree().get_nodes_in_group(&"players"):
		var player := node as PlayerController
		if player.peer_id == hit.source_peer:
			player.add_ultimate_charge(ultimate_per_hit)


func _draw() -> void:
	var body := Color.WHITE if _flash > 0.0 else Color("#6f9a4f")
	draw_circle(Vector2(0, 0), 11, Color(0, 0, 0, 0.35))
	draw_rect(Rect2(-9, -25, 18, 25), Color("#1d2a1c"))
	draw_rect(Rect2(-8, -24, 16, 23), body)
	draw_rect(Rect2(-5, -18, 3, 4), Color("#1d2a1c"))
	draw_rect(Rect2(2, -18, 3, 4), Color("#1d2a1c"))
	draw_rect(Rect2(-12, -32, 24, 3), Color("#1d1426"))
	draw_rect(Rect2(-12, -32, 24.0 * health / max_health, 3), Color("#ff4d5e"))
