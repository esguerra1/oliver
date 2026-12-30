class_name AreaSkill
extends SkillData
## Habilidad genérica: una zona de golpe con aviso previo, en el jugador o en el punto apuntado.

@export var telegraph: TelegraphParams
@export var impact_fx: PackedScene


func execute(caster: PlayerController, origin: Vector2, target: Vector2) -> void:
	var params: TelegraphParams = telegraph.duplicate()
	params.position = target if cast_range > 0.0 else origin
	params.rotation = origin.angle_to_point(target)
	params.source_peer = caster.peer_id
	var attack := TelegraphedAttack.spawn(caster, params)
	if impact_fx != null:
		attack.impacted.connect(_spawn_fx.bind(attack))


func _spawn_fx(_targets: Array[Node2D], attack: TelegraphedAttack) -> void:
	var fx: Node2D = impact_fx.instantiate()
	fx.position = attack.position
	attack.get_parent().add_child(fx)
