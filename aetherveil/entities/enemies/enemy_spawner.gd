class_name EnemySpawner
extends MultiplayerSpawner
## Crea enemigos en todos los peers. Escala vida y daño con el número de jugadores, su nivel y el Eco de Éter.

const GROUP: StringName = &"enemy_spawner"
const ENEMY: PackedScene = preload("res://entities/enemies/enemy.tscn")
## Se cargan al salir: su hoja solo ocupa memoria en su incursión.
const BOSSES: Dictionary[String, String] = {
	"moss_colossus": "res://entities/enemies/boss_colossus.tscn", "vulcanor": "res://entities/enemies/boss_vulcanor.tscn", "dune_devourer": "res://entities/enemies/boss_devourer.tscn",
	"salt_leviathan": "res://entities/enemies/boss_leviathan.tscn", "crystal_oracle": "res://entities/enemies/boss_oracle.tscn",
	"ekkarion": "res://entities/enemies/boss_ekkarion.tscn", "naerun": "res://entities/enemies/boss_naerun.tscn", "morvath": "res://entities/enemies/boss_morvath.tscn", "maitehk": "res://entities/enemies/boss_maitehk.tscn",
}
const HEALTH_PER_PLAYER: float = 0.45
## Sube al paso del equipo de doce huecos (tools/test/power.gd).
const HEALTH_PER_LEVEL: float = 0.13
## Y cuánto más pega todo por cada jugador de más: en grupo hay quien levante a los caídos.
const DAMAGE_PER_PLAYER: float = 0.1
## Son menos que antes, así que cada uno aguanta un poco más.
const TOUGHNESS: float = 1.15

## Lo mantiene RunDirector.
var echo_level: int = 0
var difficulty: int = 0

var _next: int = 0


static func of(context: Node) -> EnemySpawner:
	return context.get_tree().get_first_node_in_group(GROUP) as EnemySpawner


func _enter_tree() -> void:
	spawn_function = _build
	add_to_group(GROUP)


## Solo servidor.
func spawn_enemy(kind: StringName, at: Vector2, elite: bool = false, appear: float = 0.55) -> Enemy:
	var data := EnemyData.DB[kind]
	var players := get_tree().get_nodes_in_group(&"players")
	var level := 1.0
	if not players.is_empty():
		level = 0.0
		for player: PlayerController in players:
			level += float(player.level) / players.size()
	var scale := (1.0 + HEALTH_PER_PLAYER * maxi(0, players.size() - 1)) * (1.0 + HEALTH_PER_LEVEL * (level - 1.0)) * (1.0 + 0.12 * echo_level)
	var hard := Biomes.DIFFICULTIES[difficulty]
	var run := RunDirector.of(self)
	if run != null and run.has_mod(&"thick"):
		scale *= Rifts.THICK
	if data.tier >= 3:
		scale *= BossRules.health(difficulty, players.size())
	var squad := RelicSystem.of(self).level
	scale *= 1.0 + Relics.ENEMY_HEALTH * squad
	_next += 1
	return spawn({
		"id": _next, "kind": String(kind), "at": at, "elite": elite, "level": roundi(level), "echo": echo_level, "appear": BossWits.of(kind).get("intro", Boss.INTRO_TIME) if data.tier >= 3 else appear,
		"rush": Rifts.FRENZY if run != null and run.has_mod(&"frenzy") else 1.0,
		"affix": String(Enemy.AFFIXES.keys().pick_random()) if elite and data.tier < 3 else "",
		"health": roundf(data.health * (TOUGHNESS if data.tier < 3 else 1.0) * scale * float(hard.health) * (2.4 if elite else 1.0)),
		"damage": (1.0 + DAMAGE_PER_PLAYER * maxi(0, players.size() - 1)) * (1.0 + 0.05 * (level - 1.0)) * (1.0 + 0.10 * echo_level) * (1.0 + Relics.ENEMY_DAMAGE * squad) * (1.25 if elite else 1.0) * float(hard.damage),
	}) as Enemy


func clear() -> void:
	for node in get_node(spawn_path).get_children():
		node.queue_free()


func alive_count() -> int:
	return get_node(spawn_path).get_children().filter(func(node: Node) -> bool: return (node as Enemy).is_alive()).size()


func _build(info: Dictionary) -> Node:
	var enemy: Enemy = ((load(BOSSES[info.kind]) as PackedScene) if BOSSES.has(info.kind) else ENEMY).instantiate()
	enemy.setup(info)
	return enemy
