class_name EnemyQuirk
extends Node
## Lo que hace distinta a una especie además de sus golpes: volver a levantarse, acechar, curar a otro, esconderse en lo alto.
## Decide el servidor; lo que se ve sale por Enemy.show_quirk. Cuál lleva cada una, en EnemyData.quirk.

## Cada cuánto intenta su maña, lo que tarda en hacerla y hasta dónde llega.
const CASTS: Dictionary[StringName, Dictionary] = {
	&"mend": { "every": 7.0, "takes": 1.7, "reach": 190.0, "color": "#ff5a48" },
	&"sign": { "every": 8.0, "takes": 1.3, "reach": 200.0, "color": "#ffd45e" },
	&"rally": { "every": 10.0, "takes": 1.3, "reach": 190.0, "color": "#ffb35c" },
}
const MEND_SHARE: float = 0.32
const MEND_BELOW: float = 0.72
const WARD_SECONDS: float = 5.0
const WARD_ARMOR: float = 0.45
const RALLY_SECONDS: float = 5.0
const RALLY_PACE: float = 1.45
## Un golpe de al menos esta parte de su vida le corta lo que esté haciendo.
const BREAKS: float = 0.07
const TWIN_REACH: float = 320.0
const TWIN_DOWN: float = 5.0
const TWIN_BACK: float = 0.45
const RISE_DOWN: float = 1.5
const RISE_BACK: float = 0.4
## Quien acecha no se mueve hasta que alguien pasa a esta distancia.
const LURK: Dictionary[StringName, float] = { &"lure": 74.0, &"wait": 88.0 }
const LURE_CALL: float = 4.5
const HUNG_ARMOR: float = 0.35

var kind: StringName
## Compañera atada a esta (twin).
var partner: Enemy
## En el suelo, a punto de levantarse: nada le hace daño.
var down: bool = false

var _me: Enemy
var _left: float = 3.0
var _cast: bool = false
var _friend: Enemy
var _risen: bool = false
var _asleep: bool = false
var _told: bool = false


static func attach(enemy: Enemy) -> EnemyQuirk:
	if enemy.data.quirk == &"":
		return null
	var quirk := EnemyQuirk.new()
	quirk.kind = enemy.data.quirk
	quirk._me = enemy
	quirk._asleep = LURK.has(quirk.kind)
	quirk._left = randf_range(2.0, 4.0)
	enemy.add_child(quirk)
	return quirk


## true: ya ha decidido por ella en este paso.
func think(delta: float) -> bool:
	_left -= delta
	if down:
		if _me._state_left <= 0.0:
			_get_up()
		return true
	if _asleep:
		return _lurk()
	match kind:
		&"twin":
			if partner == null and _left <= 0.0:
				_left = 1.0
				_pair()
		&"mend", &"sign", &"rally":
			if _me.state == Enemy.State.CHASE and _left <= 0.0 and _me.target != null:
				_left = 1.0
				return _begin()
	return false


## Lo que multiplica al daño que recibe.
func armor() -> float:
	if kind != &"hung" or _me.state in [Enemy.State.RECOVER, Enemy.State.STUN]:
		return 1.0
	if not _told:
		_told = true
		_me._status.rpc("Está en lo alto", Color("#ffd45e"))
	return HUNG_ARMOR


## Le han dado: quien acechaba despierta y quien conjuraba lo pierde si el golpe es de los buenos.
func hurt(amount: float) -> void:
	_asleep = false
	if _cast and amount >= _me.max_health * BREAKS:
		_me._interrupted()


## Se ha quedado sin vida. true: todavía no muere.
func spares() -> bool:
	match kind:
		&"twin":
			if partner == null or not is_instance_valid(partner) or not partner.is_alive():
				return false
			if partner.quirk.down:
				partner.quirk.down = false
				partner.quirk.partner = null
				partner._die.call_deferred(Vector2.ZERO)
				return false
			_fall(TWIN_DOWN, "¡Su hilo la sostiene!")
			return true
		&"rise":
			if _risen:
				return false
			_risen = true
			_fall(RISE_DOWN, "")
			return true
	return false


## Suelta lo que estaba conjurando. true: el golpe era esto.
func release() -> bool:
	if not _cast:
		return false
	_cast = false
	_left = CASTS[kind].every * randf_range(0.9, 1.2)
	match kind:
		&"mend":
			if is_instance_valid(_friend) and _friend.is_alive():
				_friend.health = minf(_friend.max_health, _friend.health + _friend.max_health * MEND_SHARE)
				_friend._status.rpc("Cosido", Color("#9dffc4"))
		&"sign":
			if is_instance_valid(_friend) and _friend.is_alive():
				_friend.ward(WARD_ARMOR, WARD_SECONDS)
				_friend._status.rpc("Firmado", Color("#ffd45e"))
		&"rally":
			for other in _near(CASTS[kind].reach):
				other.hasten(RALLY_PACE, RALLY_SECONDS)
			_me.show_quirk.rpc(&"bell", "", 0.0)
	return true


func cancel() -> void:
	if _cast:
		_cast = false
		_left = CASTS[kind].every * 0.6
		_me.show_quirk.rpc(&"cut", "", 0.0)


func _begin() -> bool:
	var spec := CASTS[kind]
	var friends := _near(spec.reach)
	_friend = null
	for other in friends:
		if kind == &"mend" and (other.health > other.max_health * MEND_BELOW or other.data.id == _me.data.id):
			continue
		if kind == &"sign" and other.warded():
			continue
		if _friend == null or other.health / other.max_health < _friend.health / _friend.max_health:
			_friend = other
	if _friend == null:
		return false
	_cast = true
	_me.velocity = Vector2.ZERO
	_me.state = Enemy.State.WINDUP
	_me._state_left = spec.takes
	_me.facing = _me.global_position.direction_to(_friend.global_position)
	_me._act.rpc(&"roar", spec.takes)
	if kind != &"rally":
		_me.show_quirk.rpc(&"tie", _friend.name, spec.takes)
	return true


func _near(reach: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as Enemy
		if other != null and other != _me and other.is_alive() and other.data.tier < 3 and other.data.speed > 0.0 and other.global_position.distance_to(_me.global_position) < reach:
			out.append(other)
	return out


func _pair() -> void:
	for other in _near(TWIN_REACH):
		if other.quirk != null and other.quirk.kind == &"twin" and other.quirk.partner == null:
			partner = other
			other.quirk.partner = _me
			_me.show_quirk.rpc(&"tie", other.name, 600.0)
			return


func _fall(seconds: float, text: String) -> void:
	down = true
	_me.health = 1.0
	_me._cancel_attack()
	_me._impulse = Vector2.ZERO
	_me._stagger(seconds, text)
	_me.show_quirk.rpc(&"down", "", seconds)


func _get_up() -> void:
	down = false
	_me.health = _me.max_health * (RISE_BACK if kind == &"rise" else TWIN_BACK)
	_me.poise = 1.0
	if kind == &"rise":
		_me.hasten(1.3, 999.0)
		_me.damage_scale *= 1.15
	_me.state = Enemy.State.RECOVER
	_me._state_left = 0.7
	_me.show_quirk.rpc(&"up", "", 0.7)


func _lurk() -> bool:
	_me.velocity = Vector2.ZERO
	_me.walking = false
	if _me.state == Enemy.State.APPEAR and _me._state_left > 0.0:
		return true
	_me.state = Enemy.State.CHASE
	var near := INF
	for player: PlayerController in get_tree().get_nodes_in_group(&"players"):
		if player.life_state == PlayerController.LifeState.ALIVE and not player.is_veiled():
			near = minf(near, player.global_position.distance_to(_me.global_position))
	if near < LURK[kind] or _me.target != null:
		_asleep = false
		for i in _me._cooldowns.size():
			_me._cooldowns[i] = 0.0
		return false
	if kind == &"lure" and _left <= 0.0 and near < 240.0:
		_left = LURE_CALL
		_me._status.rpc(["¿Hay alguien?", "Por aquí…", "Tengo frío", "No me dejes"].pick_random(), Color("#ffe6a8"))
	return true
