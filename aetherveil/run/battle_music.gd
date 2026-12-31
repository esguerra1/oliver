class_name BattleMusic
extends Node
## Elige la música de la incursión en la pantalla de cada uno: exploración, combate, jefe y victoria. Cada mazmorra tiene su
## tema de combate (fight_<bioma>) y su jefe el suyo (boss_<bioma>).

## Un enemigo despierto a esta distancia ya es un combate.
const NEAR: float = 170.0
## Segundos de calma antes de volver a la música de exploración: entre una pelea y la siguiente no se corta.
const CALM: float = 7.0
const EVERY: float = 0.25

var _run: RunDirector
var _left: float = 0.0
var _heat: float = 0.0


func _init(run: RunDirector) -> void:
	_run = run


func _process(delta: float) -> void:
	_heat -= delta
	_left -= delta
	if _left > 0.0:
		return
	_left = EVERY
	if not _run.active:
		_heat = 0.0
		return
	Sfx.music(track())


## La que toca ahora.
func track() -> StringName:
	if _run.won:
		return &"victory"
	if is_instance_valid(_run.boss) and _run.boss.is_alive():
		_heat = 0.0
		return StringName("boss_%s" % _run.biome_id)
	if _fighting():
		_heat = CALM
	return StringName("fight_%s" % _run.biome_id) if _heat > 0.0 else (_run.get_parent() as Arena).map.music


func _fighting() -> bool:
	if _run.channeling != &"" or _run.in_ritual():
		return true
	var me := PlayerController.local(self)
	if me == null:
		return false
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and enemy.is_alive() and (enemy.walking or enemy.state == Enemy.State.WINDUP or enemy.health < enemy.max_health) and enemy.global_position.distance_to(me.global_position) < NEAR:
			return true
	return false
