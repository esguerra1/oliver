class_name Damage
extends RefCounted
## Cuentas de un golpe contra un enemigo. Solo se usa en el servidor.

const EXECUTE_BELOW: float = 0.35


## Devuelve { amount, crit }. `facing` cero = objetivo sin espalda (muñecos).
static func resolve(hit: HitInfo, at: Vector2, health_ratio: float, facing: Vector2 = Vector2.ZERO) -> Dictionary:
	var amount := hit.damage * WeatherManager.enemy_damage_multiplier(hit.element)
	if hit.source_peer != 0:
		amount *= randf_range(0.9, 1.1)
	var chance := hit.crit_chance
	if hit.backstab > 0.0 and facing != Vector2.ZERO and facing.dot(at.direction_to(hit.origin)) < -0.35:
		chance += hit.backstab
	if health_ratio < EXECUTE_BELOW:
		amount *= 1.0 + hit.execute
	var crit := randf() < chance
	if crit:
		amount *= 1.0 + hit.crit_bonus
	return { "amount": amount, "crit": crit }


## Lo que gana quien golpea: vida robada y carga de Ultimate.
static func credit(context: Node, hit: HitInfo, dealt: float, ultimate: float) -> void:
	if hit.source_peer == 0:
		return
	var player := PlayerController.find(context, hit.source_peer)
	if player == null:
		return
	player.add_ultimate_charge(ultimate)
	if hit.lifesteal > 0.0:
		player.leech(dealt * hit.lifesteal, context as Node2D)


## Runa de Eco: el mismo golpe, a media potencia y sin poder repetirse.
static func try_echo(target: Node2D, hit: HitInfo) -> void:
	if hit.echo <= 0.0 or randf() >= hit.echo:
		return
	var copy := HitInfo.new()
	copy.damage = hit.damage * 0.5
	copy.type = hit.type
	copy.element = &"prismatic"
	copy.origin = hit.origin
	copy.source_peer = hit.source_peer
	var id := target.get_instance_id()
	target.get_tree().create_timer(0.16).timeout.connect(func() -> void:
		var again := instance_from_id(id) as Node
		if again != null and again.is_inside_tree():
			again.call(&"receive_hit", copy))
