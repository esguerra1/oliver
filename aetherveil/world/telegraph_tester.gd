class_name TelegraphTester
extends Node2D
## Sustituto del jefe para probar esquivas: el servidor elige a un jugador vivo y ataca por turnos.
## El Coloso de Musgo usará este mismo patrón de RPC.

@export var enabled: bool = true
@export var interval: float = 2.2
## Solo ataca a quien entre en el Santuario.
@export var reach: float = 200.0
@export var attacks: Array[TelegraphParams] = []
@export var impact_fx: PackedScene

var _left: float = 3.0
var _next: int = 0


func _physics_process(delta: float) -> void:
	if not enabled or not multiplayer.is_server():
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = interval
	var targets := get_tree().get_nodes_in_group(&"players").filter(
			func(player: PlayerController) -> bool: return player.life_state == PlayerController.LifeState.ALIVE \
					and global_position.distance_to(player.global_position) <= reach)
	if targets.is_empty() or attacks.is_empty():
		return
	fire(attacks[_next % attacks.size()], targets.pick_random().global_position)
	_next += 1


## Solo servidor.
func fire(base: TelegraphParams, target: Vector2) -> void:
	var params: TelegraphParams = base.duplicate()
	params.position = target if params.shape == TelegraphParams.Shape.CIRCLE else global_position
	params.rotation = global_position.angle_to_point(target)
	_spawn_telegraph.rpc(params.to_dict())


@rpc("authority", "call_local", "reliable")
func _spawn_telegraph(data: Dictionary) -> void:
	var attack := TelegraphedAttack.spawn(self, TelegraphParams.from_dict(data))
	if impact_fx != null and attack.params.shape == TelegraphParams.Shape.CIRCLE:
		attack.impacted.connect(func(_targets: Array[Node2D]) -> void:
			var fx: Node2D = impact_fx.instantiate()
			fx.position = attack.position
			attack.get_parent().add_child(fx))
