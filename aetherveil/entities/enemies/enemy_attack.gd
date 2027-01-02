class_name EnemyAttack
extends RefCounted
## Un ataque de enemigo: la zona telegrafiada y cómo se llega a ella.

var params: TelegraphParams
## Distancias entre las que lo usa.
var near: float = 0.0
var far: float = 40.0
var cooldown: float = 2.0
var ranged: bool = false
## La zona cae sobre el objetivo; si no, sale del enemigo hacia él.
var at_target: bool = false
## Se abalanza esta distancia al golpear.
var lunge: float = 0.0
var leap: float = 0.0
## Proyectil visual: altura del arco (-1 = no hay).
var arch: float = -1.0
## Cuántas zonas y con qué separación (abanico en grados o lluvia en px).
var count: int = 1
var spread: float = 0.0
## Rebotes: el recorrido (LINE) se refleja en los muros, y si no encuentra ninguno se quiebra hacia el objetivo. Con `lunge`, el
## enemigo lo recorre rodando; sin él, es un rayo.
var bounces: int = 0
## Segundos entre un tramo y el siguiente.
var beat: float = 0.16
## Segundos tras los que el golpe se repite en el mismo sitio (0 = no).
var again: float = 0.0
## Clip que se ve durante el aviso.
var clip: StringName = &"windup"
## Y al soltarlo: lo que se conjura no se da con el puño.
var release: StringName:
	get:
		return &"cast" if clip == &"roar" and lunge <= 0.0 else &"strike"


static func make(shape: TelegraphParams.Shape, windup: float, damage: float, options: Dictionary = {}) -> EnemyAttack:
	var attack := EnemyAttack.new()
	attack.params = TelegraphParams.new()
	attack.params.shape = shape
	attack.params.windup = windup
	attack.params.damage = damage
	attack.params.target_mask = PhysicsLayers.PLAYERS
	for key: String in options:
		if key in attack:
			attack.set(key, options[key])
		else:
			attack.params.set(key, options[key])
	return attack
