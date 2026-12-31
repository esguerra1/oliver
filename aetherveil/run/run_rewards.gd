class_name RunRewards
extends RefCounted
## Recompensas de este cliente: experiencia, contratos y botín propio. Nadie reparte ni compite.

## Tras tantas tiradas sin un Épico, el siguiente objeto lo es.
const PITY: int = 14
## Hay un tercio menos de enemigos: cada uno vale más, y la incursión da lo mismo que antes.
const WORTH: float = 1.6

static var _dry: int = 0


static func enemy_defeated(enemy: Enemy) -> void:
	tally(enemy)
	spoils(enemy)


static func _worth(enemy: Enemy) -> float:
	return WORTH if enemy.data.tier < 3 else 1.0


## Experiencia y contratos: en el acto.
static func tally(enemy: Enemy) -> void:
	if PlayerController.local(enemy) == null:
		return
	var profile := SaveManager.profile
	var data := enemy.data
	profile.track(&"kill")
	if enemy.elite:
		profile.track(&"elite")
	profile.track(StringName("kill_" + data.id))
	RunTally.kills += 1
	var xp := int(data.xp * _worth(enemy) * (2.2 if enemy.elite else 1.0) * (1.0 + 0.05 * (enemy.enemy_level - 1)))
	profile.add_run_xp(xp)


## Lo que cae al suelo.
static func spoils(enemy: Enemy) -> void:
	var player := PlayerController.local(enemy)
	if player == null:
		return
	var data := enemy.data
	var worth := _worth(enemy)
	var field := DebrisField.of(enemy)
	if field != null:
		field.gather(player, enemy.global_position, &"ether", 6, 14.0)
	for i in Relics.ORBS[clampi(data.tier, 0, 3)] * (2 if enemy.elite else 1):
		LootDrop.spawn(enemy, enemy.global_position, { "kind": &"orb" })
	var tier := mini(3, data.tier + (1 if enemy.elite and data.tier == 0 else 0))
	var run := RunDirector.of(enemy)
	if run != null and run.has_mod(&"thick"):
		worth *= 1.35
	drop_loot(enemy, enemy.global_position, tier, int(data.amber * worth * (2.5 if enemy.elite else 1.0)), enemy.enemy_level, enemy.echo_level)
	if tier >= 3:
		tears(enemy, enemy.global_position, 24, enemy.echo_level)


static func drop_loot(context: Node, at: Vector2, tier: int, amber: int, level: int, echo: int) -> void:
	var player := PlayerController.local(context)
	var luck := player.stat(&"luck") if player != null else 0.0
	var run := RunDirector.of(context)
	var scale := run.loot_scale() if run != null else 1.0
	var favoured: StringName = run.biome.set if run != null and run.active else &""
	for drop in LootManager.roll_drops(tier, amber, level, echo, luck, scale, favoured):
		if drop.kind == &"item":
			_dry += 1
			if (drop.item as ItemInstance).rarity >= ItemDB.Rarity.EPIC:
				_dry = 0
			elif _dry >= PITY and (drop.item as ItemInstance).data().source != &"rare":
				_dry = 0
				drop.item = ItemInstance.create((drop.item as ItemInstance).base_id, ItemDB.Rarity.EPIC, level)
		LootDrop.spawn(context, at, drop)
	if run != null and run.active:
		for drop in LootManager.roll_garden(tier, Biomes.with_set(favoured)):
			LootDrop.spawn(context, at, drop)


## Cofre Dorado: una pieza de alta rareza asegurada, además del botín de un monolito.
static func treasure(context: Node, at: Vector2, level: int, echo: int) -> void:
	var run := RunDirector.of(context)
	var epic := run.difficulty > 0 or randf() < RunChest.GOLDEN_EPIC
	var item := LootManager.roll_item(3, level, echo, 0.0, run.biome.set)
	item = ItemInstance.create(item.base_id, maxi(item.rarity, ItemDB.Rarity.EPIC if epic else ItemDB.Rarity.RARE) as ItemDB.Rarity, item.item_level)
	LootDrop.spawn(context, at, { "kind": &"item", "item": item })
	drop_loot(context, at, 2, 60, level, echo)
	tears(context, at, 10, echo)


## Las lágrimas crecen con el riesgo: ×1 sin Eco, ×3 con el Eco al máximo.
static func tears(context: Node, at: Vector2, base: int, echo: int) -> void:
	var run := RunDirector.of(context)
	var total := int(base * (1.0 + 0.5 * echo) * (run.loot_scale() if run != null else 1.0))
	for i in 6:
		LootDrop.spawn(context, at, { "kind": &"tears", "amount": maxi(1, total / 6) })


static func prop_broken(prop: Node2D) -> void:
	for i in randi_range(0, 3):
		LootDrop.spawn(prop, prop.global_position, { "kind": &"amber", "amount": randi_range(1, 3) })
	if randf() < 0.08:
		LootDrop.spawn(prop, prop.global_position, { "kind": &"potion", "amount": 1 })
