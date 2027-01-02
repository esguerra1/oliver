class_name SetPowers
extends RefCounted
## Lo que hacen los conjuntos con cuatro piezas puestas (ItemDB.SETS, `four`). Todo lo decide el servidor, mirando las estadísticas de quien
## las lleva: aquí están los números y nada más. Uno nuevo: su marca en Stats y su línea en `ultimate` o `dodged`.

## Llamarada: un golpe de fuego donde cae la Ultimate, un poco después que ella.
const FLARE_DAMAGE: float = 42.0
const FLARE_RADIUS: float = 72.0
const FLARE_DELAY: float = 0.55
## Escudo de la esquiva perfecta: parte de la vida máxima, cuánto dura y cada cuánto.
const WARD: float = 0.12
const WARD_TIME: float = 4.0
const WARD_WAIT: float = 5.0
## Arenga: cuánto acelera, cuánto dura y a qué distancia llega.
const RALLY: float = 0.18
const RALLY_TIME: float = 6.0
const RALLY_REACH: float = 150.0
## Sed: parte de la vida máxima que devuelve.
const THIRST: float = 0.15


static func ultimate(player: PlayerController, at: Vector2) -> void:
	if player.stat(&"thirst") >= 1.0:
		player.heal(player.max_health() * THIRST)
	if player.stat(&"rally") >= 1.0:
		for ally: PlayerController in player.get_tree().get_nodes_in_group(&"players"):
			if ally.global_position.distance_to(player.global_position) <= RALLY_REACH:
				ally.server_hasten(RALLY, RALLY_TIME)
	if player.stat(&"flare") >= 1.0 and AttackRelay.of(player) != null:
		var params := TelegraphParams.new()
		params.shape = TelegraphParams.Shape.CIRCLE
		params.target_mask = PhysicsLayers.ENEMIES
		params.damage_type = HitInfo.DamageType.ELEMENTAL
		params.element = &"fire"
		params.position = at
		params.radius = FLARE_RADIUS
		params.windup = FLARE_DELAY
		params.damage = FLARE_DAMAGE * (1.0 + player.stat(&"power"))
		params.knockback = 90.0
		params.source_peer = player.peer_id
		params.fx = &"flame"
		params.show_area = false
		AttackRelay.of(player).fire(params)


## `last`: cuándo saltó por última vez, en milisegundos. Devuelve cuándo cuenta ahora.
static func dodged(player: PlayerController, last: int) -> int:
	var now := Time.get_ticks_msec()
	if player.stat(&"ward") < 1.0 or now - last < WARD_WAIT * 1000.0:
		return last
	player.add_shield(player.max_health() * WARD, WARD_TIME)
	return now
