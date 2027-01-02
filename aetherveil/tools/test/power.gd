extends SceneTree
## ¿Sube el poder de quien juega al mismo paso que los enemigos?   "$GODOT" --headless --path . -s res://tools/test/power.gd
## A cada nivel, tres personajes: descuidado (azul sin templar), normal y el mejor montaje que se puede hacer (buscado a base de probar cambios).
## Da cuánto tarda en caer un jefe respecto al nivel 1, cuántos golpes aguantas y qué topes se tocan.

const PLANS: Array[Dictionary] = [
	{ "name": "descuidado", "rarity": [0, 1, 1, 1, 2], "upgrade": [0, 0, 1, 1, 1], "behind": 3, "runes": 0 },
	{ "name": "normal", "rarity": [0, 1, 2, 2, 4], "upgrade": [1, 2, 3, 4, 4], "behind": 1, "runes": 1 },
	{ "name": "el mejor", "rarity": [1, 2, 4, 4, 4], "upgrade": [3, 5, 5, 5, 5], "behind": 0, "runes": 3 },
]
const LEVELS: Array[int] = [1, 7, 13, 20, 30]
const HARD: Array[int] = [0, 0, 1, 2, 2]

var items: GDScript
var bonus: GDScript


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	items = load("res://items/item_db.gd"); bonus = load("res://core/stats.gd")
	var biomes: GDScript = load("res://run/biomes.gd")
	print("nivel | personaje | daño × | jefe (1 = nivel 1) | aguante × | golpes que aguanta (1 = nivel 1) | al tope")
	for i in LEVELS.size():
		for plan in PLANS:
			var stats := build(plan, i)
			var hard: Dictionary = biomes.DIFFICULTIES[HARD[i]]
			var hit := offence(stats)
			var stand := defence(stats)
			var life: float = (1.0 + load("res://entities/enemies/enemy_spawner.gd").HEALTH_PER_LEVEL * (LEVELS[i] - 1)) * hard.health * load("res://entities/enemies/boss_rules.gd").HEALTH[HARD[i]]
			var hurt: float = (1.0 + 0.05 * (LEVELS[i] - 1)) * hard.damage
			var full: Array = bonus.CAPS.keys().filter(func(key: StringName) -> bool: return stats.get(key, 0.0) >= bonus.CAPS[key] and key not in [&"phoenix", &"dawn", &"magnet"])
			print("%d %s | %s | %.2f | %.2f | %.2f | %.2f | %s" % [LEVELS[i], hard.name, plan.name, hit, life / hit, stand, stand / hurt, ", ".join(full)])
	quit()


func offence(raw: Dictionary) -> float:
	var s: Dictionary = bonus.sanitized(raw)
	return (1.0 + s.get(&"power", 0.0)) * (1.0 + s.get(&"crit", 0.0) * (0.5 + s.get(&"crit_damage", 0.0))) / (1.0 - 0.6 * s.get(&"haste", 0.0)) * (1.0 + 0.35 * s.get(&"execute", 0.0)) * (1.0 + 0.3 * s.get(&"element", 0.0)) / 1.025


func defence(raw: Dictionary) -> float:
	var s: Dictionary = bonus.sanitized(raw)
	return (1.0 + s.get(&"health", 0.0)) / (1.0 - s.get(&"armor", 0.0)) * (1.0 + 3.0 * s.get(&"lifesteal", 0.0))


func total(gear: Array, runes: Array, talents: Dictionary, level: int, plan: Dictionary, i: int) -> Dictionary:
	var out := { &"power": 0.03 * (level - 1), &"health": 0.04 * (level - 1), &"crit": 0.05 }
	var sets := {}
	for id: StringName in gear:
		var item: RefCounted = load("res://items/item_instance.gd").create(id, plan.rarity[i], maxi(1, level - int(plan.behind)))
		item.curse = &""
		item.upgrade = plan.upgrade[i]
		bonus.add(out, item.stats())
		var set_id: StringName = items.ITEMS[id].set_id
		if set_id != &"":
			sets[set_id] = sets.get(set_id, 0) + 1
	bonus.add(out, items.set_bonus(sets))
	for id: StringName in runes:
		bonus.add(out, items.RUNES[id].stats)
	bonus.add(out, load("res://progression/talents.gd").stats(talents))
	bonus.add(out, items.FOODS[&"stew"].stats)
	return out


## Cambia una pieza, una runa o un punto cada vez y se queda con lo que mejora. El normal para pronto: no busca lo perfecto.
func build(plan: Dictionary, i: int) -> Dictionary:
	var level := LEVELS[i]
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var slots: Array = [0, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 9].map(func(slot: int) -> Array: return items.ITEMS.keys().filter(func(id: StringName) -> bool: return items.ITEMS[id].slot == slot and not (slot == 0 and plan.runes < 3 and items.ITEMS[id].set_id != &"")))
	var gear: Array = [&"scythe", &"axe", &"chest_bark", &"cape_ash", &"nexus_salt", &"helm_bark", &"shoulders_sand", &"gloves_ash", &"boots_salt", &"amulet_fang", &"ring_grove", &"ring_cinder"]
	var runes: Array = []
	var pool: Array = items.RUNES.keys().filter(func(id: StringName) -> bool: return items.rune_rank(id) == clampi(plan.runes, 1, 3))
	if plan.runes > 0:
		for k in 5 * items.RARITY_SOCKETS[plan.rarity[i]]:
			runes.append(pool[k % pool.size()])
	var nodes: Array = []
	for branch: Dictionary in load("res://progression/talents.gd").BRANCHES.values():
		for node: Dictionary in branch.nodes:
			nodes.append(node.id)
	var talents := {}
	for k in level - 1:
		var id: StringName = nodes[k % nodes.size()]
		talents[id] = mini(3, talents.get(id, 0) + 1)
	var worth := func(stats: Dictionary) -> float: return offence(stats) * pow(defence(stats), 0.35)
	var best: float = worth.call(total(gear, runes, talents, level, plan, i))
	for k in (1800 if plan.runes == 3 else 30):
		var g := gear.duplicate()
		var r := runes.duplicate()
		var t := talents.duplicate()
		match dice.randi() % 3:
			0:
				var at := dice.randi() % slots.size()
				g[at] = slots[at][dice.randi() % slots[at].size()]
			1:
				if not r.is_empty():
					r[dice.randi() % r.size()] = pool[dice.randi() % pool.size()]
			2:
				var from: StringName = nodes[dice.randi() % nodes.size()]
				var to: StringName = nodes[dice.randi() % nodes.size()]
				if t.get(from, 0) > 0 and t.get(to, 0) < 3:
					t[from] -= 1
					t[to] = t.get(to, 0) + 1
		var now: float = worth.call(total(g, r, t, level, plan, i))
		if now > best:
			best = now; gear = g; runes = r; talents = t
	if plan.runes == 3:
		print("   nivel %d, el mejor: %s · %s" % [level, ", ".join(gear), ", ".join(runes)])
	if true:
		var sum := 0.0
		for id: StringName in gear:
			var item: RefCounted = load("res://items/item_instance.gd").create(id, plan.rarity[i], maxi(1, level - int(plan.behind)))
			item.upgrade = plan.upgrade[i]
			sum += item.power() * items.ITEMS[id].share()
		print("   poder de equipo, nivel %d %s: %d" % [level, plan.name, roundi(sum / 8.5)])
	return total(gear, runes, talents, level, plan, i)
