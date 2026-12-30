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
	print("\n# Mejorar un arma de +0 a +5\nrareza | ámbar | lágrimas")
	var instance: GDScript = load("res://items/item_instance.gd")
	for rarity in items.RARITY_NAMES.size():
		var item: RefCounted = instance.create(&"axe", rarity, 1)
		var amber := 0
		var tears := 0
		for step in items.MAX_UPGRADE:
			item.upgrade = step
			amber += item.upgrade_cost()
			tears += item.upgrade_tears()
		print("%s | %d | %d" % [items.RARITY_NAMES[rarity], amber, tears])
	quit()
