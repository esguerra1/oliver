class_name BattleMusic
extends Node
## Elige la música de la incursión en la pantalla de cada uno: exploración, combate, jefe y victoria. Cada mazmorra tiene su
## tema de combate (fight_<bioma>) y su jefe el suyo (boss_<bioma>).

## Un enemigo despierto a esta distancia ya es un combate.
const NEAR: float = 170.0
## Segundos de calma antes de volver a la música de exploración: entre una pelea y la siguiente no se corta.
const CALM: float = 12.0
const EVERY: float = 0.25

var _run: RunDirector
var _left: float = 0.0
var _heat: float = 0.0
var _place: StringName = &""


func _init(run: RunDirector) -> void:
	_run = run


func _process(delta: float) -> void:
	_heat -= delta
	_left -= delta
	if _left > 0.0:
		return
	_left = EVERY
	if not _run.active or _place != _run.biome_id:
		_heat = 0.0
		_place = _run.biome_id
		if _run.active:
			_warm()
	if not _run.active:
		return
	Sfx.music(track())


## Lo del jefe y los enemigos de esta mazmorra, listo antes de encontrarlos.
func _warm() -> void:
	var sounds: Array[StringName] = []
	for part: String in ["roar", "charge", "cry", "death"]:
		sounds.append(StringName("%s_%s" % [_run.biome.boss, part]))
	for stone: Dictionary in _run.biome.monoliths.values():
		for wave: Array in stone.waves:
			for who: StringName in wave:
				var cry := EnemyData.DB[StringName(String(who).trim_suffix("!"))].cry
				if cry not in sounds:
					sounds.append(cry)
	Sfx.warm(sounds)


## La que toca ahora.
func track() -> StringName:
	if _run.won:
		return &"victory"
	# También mientras cae: de su tema se pasa directo a la victoria.
	if is_instance_valid(_run.boss):
		_heat = 0.0
		# Silencio mientras despierta: su tema entra con el rugido.
		if not _run.boss.announced:
			return &""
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
		if enemy != null and enemy.is_alive() and (_after(enemy) or enemy.state == Enemy.State.WINDUP or enemy.health < enemy.max_health) and enemy.global_position.distance_to(me.global_position) < NEAR:
			return true
	return false


## ¿Va a por alguien? Solo el servidor sabe a quién; los demás ven que se mueve.
func _after(enemy: Enemy) -> bool:
	return enemy.target != null if multiplayer.is_server() else enemy.walking
