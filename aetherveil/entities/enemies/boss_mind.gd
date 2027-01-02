class_name BossMind
extends RefCounted
## Lo que un jefe nota de los jugadores, solo en el servidor: que alguien se queda lejos, que se amontonan o que están
## levantando a un caído, que lo machacan sin parar, que alguien bebe o desde dónde suelen pegarle. Decide a quién y cuándo; el ataque con que responde lo pone cada jefe.

var _boss: Boss
var _wait: float = 6.0
## Segundos que lleva lejos cada jugador.
var _far: Dictionary[int, float] = {}
var _crowd: float = 0.0
## Cuántos había en pie la última vez, y segundos hasta poder burlarse otra vez.
var _standing: int = 0
var _gloat: float = 0.0
## Segundos que llevan pegándole sin parar (vale igual un arma rápida que una lenta), lo que dura el último golpe en su cuenta,
## cuánto más aguanta hoy antes de cubrirse y segundos hasta poder repetirlo.
var _pressed: float = 0.0
var _under: float = 0.0
var _patience: float = 0.0
var _guard_wait: float = 4.0
## Costumbre de quien le pega: -1 siempre pegado, 1 siempre de lejos.
var habit: float = 0.0
## Quien está bebiendo, y segundos hasta ir a por él.
var _tempting: PlayerController
var _tempt_left: float = 0.0


func _init(boss: Boss) -> void:
	_boss = boss


## ¿Alguien lleva un rato lejos?
func runs_away() -> bool:
	return _far.values().any(func(seconds: float) -> bool: return seconds > 2.5)


## Siempre: va anotando lo que hacen.
func watch(delta: float) -> void:
	_wait -= delta
	_guard_wait -= delta
	_tempt_left -= delta
	_under -= delta
	_pressed = maxf(0.0, _pressed + (delta if _under > 0.0 else -delta))
	var living := _boss._living()
	_gloat -= delta
	if living.size() < _standing and _gloat <= 0.0:
		_gloat = BossRules.GLOAT_WAIT
		_boss._speak.rpc("kill")
	_standing = living.size()
	for player: PlayerController in living:
		var gap := player.global_position.distance_to(_boss.global_position)
		_far[player.peer_id] = _far.get(player.peer_id, 0.0) + delta if gap > _boss.far_limit() else maxf(0.0, _far.get(player.peer_id, 0.0) - delta * 2.0)
	_crowd = _crowd + delta if crowd(living) != Vector2.INF else 0.0


## Le han dado: cuenta para hartarse y para saber cómo pelean.
func felt(hit: HitInfo) -> void:
	var who := PlayerController.find(_boss, hit.source_peer) if hit.source_peer != 0 else null
	if who == null or hit.reaction or _boss._wits.is_empty():
		return
	var near := who.global_position.distance_to(_boss.global_position) < BossRules.GUARD_REACH + _boss.data.radius
	habit = lerpf(habit, -1.0 if near else 1.0, 0.08)
	_under = BossRules.PRESS_MEMORY


## ¿Llevan demasiado rato pegándole? Tira los dados una sola vez por cada apuro: no siempre se cubre.
func cornered() -> bool:
	if _guard_wait > 0.0 or _pressed < float(_boss._wits.press) + _patience:
		return false
	_pressed = 0.0
	_patience = randf_range(-0.8, 1.2)
	if randf() > _boss._sharp(_boss._wits.guards):
		return false
	_guard_wait = float(_boss._wits.rest) * randf_range(0.8, 1.3)
	return true


func tempt(player: PlayerController) -> void:
	_tempting = player
	_tempt_left = BossRules.PUNISH_DELAY


## Va a por quien bebía, tras un instante de reacción. Si llega tarde, se le olvida.
func punish() -> bool:
	if not is_instance_valid(_tempting) or _tempt_left > 0.0:
		return false
	var player := _tempting
	_tempting = null
	if _tempt_left < -0.8 or player.life_state != PlayerController.LifeState.ALIVE or _boss.is_held():
		return false
	_boss.reach(player)
	return true


## Centro de dos o más jugadores pegados entre sí; Vector2.INF si no los hay.
static func crowd(players: Array[Node]) -> Vector2:
	for one: Node2D in players:
		var near := players.filter(func(other: Node2D) -> bool: return other.global_position.distance_to(one.global_position) < BossRules.CROWD)
		if near.size() >= 2:
			var sum := Vector2.ZERO
			for player: Node2D in near:
				sum += player.global_position
			return sum / near.size()
	return Vector2.INF


## Cuando le toca atacar: true si ha respondido a algo y ya no hace falta el ataque de turno.
func react() -> bool:
	if _wait > 0.0:
		return false
	var living := _boss._living()
	var rescuer := _rescuer(living)
	if rescuer != null:
		_rest(1.0)
		_boss.hunt(rescuer)
		return false
	if _crowd >= BossRules.CROWD_TIME:
		_crowd = 0.0
		_rest(1.0)
		_boss.scatter(crowd(living))
		return true
	for player: PlayerController in living:
		if _far.get(player.peer_id, 0.0) >= BossRules.FAR_TIME:
			_far.clear()
			_rest(0.75)
			_boss.reach(player)
			return true
	return false


func _rest(factor: float) -> void:
	_wait = BossRules.REACT_WAIT[_boss.phase - 1] * factor


## Quien levanta a un compañero, salvo que se proteja con un escudo o el jefe esté provocado o cegado.
func _rescuer(living: Array[Node]) -> PlayerController:
	if _boss.is_held():
		return null
	for player: PlayerController in _boss.get_tree().get_nodes_in_group(&"players"):
		var helper := player.helper() if player.life_state == PlayerController.LifeState.DOWNED else null
		if helper != null and helper in living and helper.shield <= 0.0:
			return helper
	return null
