class_name RunRewards
extends RefCounted
## Recompensas de este cliente: experiencia, contratos y botín propio. Nadie reparte ni compite.

## Hay un tercio menos de enemigos: cada uno vale más, y la incursión da lo mismo que antes.
const WORTH: float = 1.6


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
	note(enemy, &"elite" if enemy.elite else &"kill")
	profile.track(StringName("kill_" + data.id))
	RunTally.kills += 1
	Album.note(profile, data.id)
	var xp := int(data.xp * _worth(enemy) * (2.2 if enemy.elite else 1.0) * (1.0 + 0.05 * (enemy.enemy_level - 1)))
	profile.add_run_xp(xp)


## Lo apunta en el diario de caza (Diary), con la dureza de la zona.
static func note(context: Node, goal: StringName) -> void:
	var run := RunDirector.of(context)
	var profile := SaveManager.profile
	if run == null or not run.active or run.dreaming() or profile.home.levels[&"cabin"] == 0:
		return
	if Diary.write(profile.home, goal, Biomes.power(run.biome_id, run.difficulty)):
		profile.track(&"diary")
		context.get_tree().call_group(&"service_listener", &"notice", "Diario de caza lleno: tu ayudante puede llevárselo", UiKit.GOLD)


## Un jefe vencido, en la pantalla de cada uno: el diario, la huerta, la mascota que venía contigo y, rara vez, un Huevo de Eco.
static func boss_fallen(context: Node, zone: StringName) -> void:
	var profile := SaveManager.profile
	note(context, &"boss")
	profile.pet_triumph()
	RunTally.ripe = profile.home.run_done()
	var egg := PetDB.echo_of(zone)
	if PetDB.ALL.has(egg) and DropTables.echo_due(profile.droughts):
		profile.add_egg(egg)
		profile.track(&"echo_egg")
		RunTally.egg = egg
		context.get_tree().call_group(&"service_listener", &"notice", "¡Un Huevo de Eco! Algo de él quiere quedarse contigo", PetDB.ALL[egg].color)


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
	drop_loot(enemy, enemy.global_position, tier, int(data.amber * worth * (2.5 if enemy.elite else 1.0)), enemy.enemy_level, enemy.echo_level,
			&"rift" if tier >= 3 and run != null and run.is_rift() else &"")
	if tier >= 3:
		tears(enemy, enemy.global_position, 24, enemy.echo_level)


static func drop_loot(context: Node, at: Vector2, tier: int, amber: int, level: int, echo: int, table: StringName = &"") -> void:
	var player := PlayerController.local(context)
	var luck := player.stat(&"luck") if player != null else 0.0
	var run := RunDirector.of(context)
	var scale := run.loot_scale() if run != null else 1.0
	var favoured: StringName = run.biome.set if run != null and run.active else &""
	var drops := LootManager.roll_drops(tier, amber, level, echo, luck, scale, favoured, table)
	_settle(drops, tier >= 3)
	for drop in drops:
		LootDrop.spawn(context, at, drop)
	if run != null and run.active:
		for drop in LootManager.roll_garden(tier, Biomes.with_set(favoured)):
			LootDrop.spawn(context, at, drop)


## Las garantías contra la mala suerte (DropTables), que se guardan con la partida.
static func _settle(drops: Array[Dictionary], boss: bool) -> void:
	var droughts := SaveManager.profile.droughts
	var gear := drops.filter(func(drop: Dictionary) -> bool: return drop.kind == &"item")
	for drop: Dictionary in gear:
		_raise(drop, DropTables.after_drought(droughts, (drop.item as ItemInstance).rarity))
	if boss and not gear.is_empty() and DropTables.gold_due(droughts, gear.map(func(drop: Dictionary) -> int: return (drop.item as ItemInstance).rarity)):
		_raise(gear.back(), ItemDB.Rarity.MYTHIC)


## La misma pieza, con otra rareza.
static func _raise(drop: Dictionary, rarity: ItemDB.Rarity) -> void:
	var item: ItemInstance = drop.item
	if item.rarity != rarity:
		drop.item = ItemInstance.create(item.base_id, rarity, item.item_level)


## Cofre Dorado: una pieza Rara o mejor asegurada (Épica o mejor desde Corrupto), además del botín de un monolito.
static func treasure(context: Node, at: Vector2, level: int, echo: int) -> void:
	var run := RunDirector.of(context)
	var drop := { "kind": &"item", "item": LootManager.roll_item(&"golden", level, DropTables.bonus(0.0, echo, run.loot_scale()), run.biome.set) }
	if run.difficulty > 0:
		_raise(drop, maxi(drop.item.rarity, ItemDB.Rarity.EPIC) as ItemDB.Rarity)
	LootDrop.spawn(context, at, drop)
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
