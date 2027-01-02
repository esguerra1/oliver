extends SceneTree
## Tablas de equilibrio sacadas de los datos del juego:   $GODOT --headless --path . -s res://tools/test/balance.gd
## Cuenta golpes que aciertan a un solo objetivo, sin críticos ni bonos: sirve para comparar, no para predecir.

func _initialize() -> void:
	_run.call_deferred()

func hit(skill: Resource) -> float:
	return skill.telegraph.damage * maxi(1, skill.repeats) if skill != null and &"telegraph" in skill and skill.telegraph != null else 0.0

## Lo que la cifra no cuenta: "+terreno" daña aparte; en "abanico" un solo objetivo recibe solo una parte.
func note(skill: Resource) -> String:
	return ("+terreno" if skill.zone_element != &"" else "") + (" abanico" if skill.fan > 0.0 or skill.scatter > 0.0 else "") + (" apoyo" if skill.heal + skill.shield + skill.taunt_time > 0.0 else "")

func _run() -> void:
	var items: GDScript = load("res://items/item_db.gd")
	print("# Armas\narma | daño/s básico | habilidad 1 | cada s | con Foco")
	var dps := {}
	for id: StringName in items.WEAPONS:
		var weapon: Resource = items.WEAPONS[id]
		var basic: Resource = weapon.basic_attack
		var damage := 0.0
		for step in basic.combo:
			damage += step.damage * maxi(1, basic.repeats)
		dps[id] = damage / (basic.cooldown * (basic.combo.size() + 0.45))
		print("%s | %.1f | %.0f%s | %.1f | %.0f%s" % [weapon.display_name, dps[id], hit(weapon.skill_1), note(weapon.skill_1), weapon.skill_1.cooldown, hit(weapon.focus_skill), note(weapon.focus_skill)])
	var middle: float = dps.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0) / dps.size()
	print("\n# Enemigos (nivel 1)\nenemigo | vida | s en caer (media %.1f daño/s) | golpe mayor | xp | ámbar" % middle)
	var enemies: GDScript = load("res://entities/enemies/enemy_data.gd")
	for id: StringName in enemies.DB:
		var e: RefCounted = enemies.DB[id]
		var worst := 0.0
		for attack in e.attacks:
			worst = maxf(worst, attack.params.damage)
		print("%s | %.0f | %.1f | %s | %d | %d" % [e.title, e.health, e.health / (middle * (1.0 - e.armor)), "%.0f" % worst if worst > 0.0 else "en su guion", e.xp, e.amber])
	print("\n# Incursiones (Normal, sin Eco)\nincursión | enemigos | xp | ámbar de enemigos")
	var biomes: Dictionary = load("res://run/biomes.gd").ALL
	var rewards: GDScript = load("res://run/run_rewards.gd")
	var first_xp := 0
	for key: StringName in biomes:
		if not biomes[key].has("camps"):
			continue
		var groups: Array = biomes[key].camps.map(func(camp: Array) -> Array: return camp[1])
		for stone: StringName in biomes[key].monoliths:
			groups.append_array(biomes[key].monoliths[stone].waves)
		groups.append([biomes[key].boss])
		var count := 0
		var xp := 0
		var amber := 0
		for group: Array in groups:
			for name: StringName in group:
				var elite := String(name).ends_with("!")
				var e: RefCounted = enemies.DB[StringName(String(name).trim_suffix("!"))]
				var worth: float = rewards.WORTH if e.tier < 3 else 1.0
				count += 1
				xp += int(e.xp * worth * (2.2 if elite else 1.0))
				amber += int(e.amber * worth * (2.5 if elite else 1.0))
		first_xp = xp if first_xp == 0 else first_xp
		print("%s | %d | %d | %d" % [biomes[key].name, count, xp, amber])
	var profile: GDScript = load("res://progression/player_profile.gd")
	var total := 0
	for level in range(1, profile.MAX_LEVEL):
		total += profile.xp_needed(level)
	print("\n# Progreso\nnivel máximo %d: %d xp en total" % [profile.MAX_LEVEL, total])
	print("\n# Mejorar un arma de +0 a +5\nrareza | ámbar")
	var instance: GDScript = load("res://items/item_instance.gd")
	for rarity in items.RARITY_NAMES.size():
		var item: RefCounted = instance.create(&"axe", rarity, 1)
		var amber := 0
		for step in items.MAX_UPGRADE:
			item.upgrade = step
			amber += item.upgrade_cost()
		print("%s | %d" % [items.RARITY_NAMES[rarity], amber])
	_drops(biomes, enemies, items)
	_prices(items)
	quit()

## Lo que cuesta cada cosa a nivel 5, en ámbar y en incursiones ganadas (enemigos y reciclarlo todo, en la Arboleda).
const RUN_INCOME: float = 1700.0
func _prices(items: GDScript) -> void:
	var piece: GDScript = load("res://items/item_instance.gd")
	var money: GDScript = load("res://autoload/economy_manager.gd")
	var list := {}
	for id: StringName in [&"potion", &"bomb", &"ether", &"tonic"]:
		list[items.CONSUMABLES[id].name] = items.CONSUMABLES[id].buyPrice
	for id: StringName in [&"stew", &"mush"]:
		list[items.FOODS[id].name] = items.FOODS[id].buyPrice
	for rarity in items.RARITY_NAMES.size():
		var item: RefCounted = piece.create(&"axe", rarity, 5)
		list["Escaparate " + items.RARITY_NAMES[rarity]] = int(item.sell_price() * money.SHOP_MARKUP)
		var total := 0
		for step in items.MAX_UPGRADE:
			total += item.upgrade_cost(step)
		list["Mejorar a +5 " + items.RARITY_NAMES[rarity]] = total
	list["Huevo"] = money.EGG_AMBER
	list["Mochila 45"] = money.BAG_MORE[0][money.AMBER]
	list["Mochila 60"] = money.BAG_MORE[1][money.AMBER]
	print("\n# Precios\nqué | ámbar | incursiones")
	for what: String in list:
		print("%s | %d | %.2f" % [what, list[what], list[what] / RUN_INCOME])

## Las tablas de color y lo que dan partidas enteras de verdad simuladas, con sus garantías.
func _drops(biomes: Dictionary, enemies: GDScript, items: GDScript) -> void:
	var tables: GDScript = load("res://items/drop_tables.gd")
	var loot: GDScript = load("res://items/loot_manager.gd")
	print("\n# Color de cada pieza, en %% (Normal → Cataclismo con Eco al máximo)\nde dónde | %s" % " | ".join(items.RARITY_NAMES))
	for id: StringName in tables.ODDS:
		var cells: PackedStringArray = []
		# La forja y el mercader no dependen de la suerte ni del riesgo.
		var high: Array = tables.weights(id, 1.0 if id in [&"craft", &"craft_fine", &"shop"] else tables.bonus(0.0, 4, 2.5))
		var total: float = high.reduce(func(a: float, b: float) -> float: return a + b)
		for i in high.size():
			cells.append("%s → %s" % [tables.ODDS[id][i], snappedf(100.0 * high[i] / total, 0.01)])
		print("%s | %s" % [tables.NAMES[id], " | ".join(cells)])
	print("\n# Piezas por incursión (Eco 1, sin suerte, 3 cofres, con el Ritual)\nincursión | dificultad | %s | en total" % " | ".join(items.RARITY_NAMES))
	for key: StringName in [&"grove", &"quartz", &"court"]:
		for difficulty in 3:
			var scale: float = [1.0, 1.5, 2.5][difficulty]
			var counts := [0, 0, 0, 0, 0]
			var dry := {}
			var runs := 1500
			for n in runs:
				var got: Array = []
				for source: Array in _sources(biomes[key], enemies):
					var drops: Array = loot.roll_drops(source[0], 0, 5, 1, 0.0, scale, biomes[key].set, source[1]).filter(func(drop: Dictionary) -> bool: return drop.kind == &"item")
					var colors: Array = drops.map(func(drop: Dictionary) -> int: return tables.after_drought(dry, drop.item.rarity))
					if source[0] == 3 and tables.gold_due(dry, colors):
						colors[-1] = 4
					got.append_array(colors)
				var golden: int = tables.roll(&"golden", tables.bonus(0.0, 1, scale))
				got.append(maxi(golden, 2) if difficulty > 0 else golden)
				for rarity: int in got:
					counts[rarity] += 1
			print("%s | %s | %s | %.1f" % [biomes[key].name, load("res://run/biomes.gd").DIFFICULTIES[difficulty].name, " | ".join(counts.map(func(n: int) -> String: return "%.2f" % (float(n) / runs))), float(counts.reduce(func(a: int, b: int) -> int: return a + b)) / runs])
			var scrap := 0.0
			for rarity in counts.size():
				scrap += load("res://items/item_instance.gd").create(&"axe", rarity, 5).sell_price() * float(counts[rarity]) / runs
			print("   reciclarlo todo, a nivel 5: %d de ámbar" % scrap)

## Todo lo que suelta botín en una incursión: [categoría, tabla propia].
func _sources(biome: Dictionary, enemies: GDScript) -> Array:
	var groups: Array = biome.camps.map(func(camp: Array) -> Array: return camp[1])
	for stone: StringName in biome.monoliths:
		groups.append_array(biome.monoliths[stone].waves)
	groups.append([biome.boss])
	var out: Array = [[2, &""], [2, &""], [2, &""], [1, &"chest"], [1, &"chest"], [1, &"chest"]]
	for group: Array in groups:
		for name: StringName in group:
			var tier: int = enemies.DB[StringName(String(name).trim_suffix("!"))].tier
			out.append([mini(3, tier + (1 if String(name).ends_with("!") and tier == 0 else 0)), &""])
	return out
