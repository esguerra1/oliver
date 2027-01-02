extends SceneTree
## La economía de punta a punta, contada en incursiones:   "$GODOT" --headless --path . -s res://tools/test/economy.gd
## 1) qué entra por incursión y cuántas cuesta cada cosa, a cada nivel; 2) alguien que juega de 1 a 30 y gasta con cabeza.

const PIECES := { 0: [5.42, 8.17, 1.57, 0.16, 0.19], 1: [7.67, 11.17, 2.90, 0.23, 0.21], 2: [10.76, 16.38, 3.77, 0.33, 0.27] } # balance.gd, Arboleda
## Ámbar base por incursión: enemigos (media de las cinco), cofres, monolitos y Ritual. El Eco medio es 1.
const FIGHT: float = 800.0
const EXTRA: float = 270.0
const XP: float = 1680.0

var items: GDScript
var piece: GDScript
var money: GDScript


func _initialize() -> void:
	items = load("res://items/item_db.gd"); piece = load("res://items/item_instance.gd"); money = load("res://autoload/economy_manager.gd")
	_table()
	_life()
	quit()


func scrap(level: int, hard: int) -> float:
	var total := 0.0
	for rarity in 5:
		total += piece.create(&"axe", rarity, level).sell_price() * PIECES[hard][rarity]
	return total


func fight(level: int, hard: int) -> float:
	var risk: float = 1.0 + ([1.0, 1.5, 2.5][hard] - 1.0) * load("res://items/loot_manager.gd").EXTRA_AMBER
	return money.PAY * ((489.0 if level < 5 else FIGHT) + EXTRA) * 1.1 * risk * money.level_worth(level)


func temper(rarity: int, level: int) -> int:
	var item: RefCounted = piece.create(&"axe", rarity, level)
	var total := 0
	for step in items.MAX_UPGRADE:
		total += item.upgrade_cost(step)
	return total


## El ámbar de ese nivel de todos los edificios de la isla.
func home(step: int) -> float:
	var total := 0.0
	for plan: Dictionary in load("res://progression/home_state.gd").PLOTS.values():
		if plan.levels.size() > step:
			total += plan.levels[step].cost[money.AMBER]
	return total


func _table() -> void:
	print("nivel | dificultad | peleando | reciclando | poción | plato | azul tienda | épica tienda | azul +5 | épica +5 | mítica +5 | épica 5 niveles | mochila 45 | mítica forjada (ámbar)")
	for entry: Array in [[1, 0], [5, 0], [10, 0], [10, 1], [20, 1], [20, 2], [30, 2]]:
		var level: int = entry[0]
		var gain := fight(level, entry[1]) + scrap(level, entry[1])
		var row: Array = [items.CONSUMABLES[&"potion"].buyPrice, items.FOODS[&"stew"].buyPrice, piece.create(&"axe", 1, level).sell_price() * money.SHOP_MARKUP, piece.create(&"axe", 2, level).sell_price() * money.SHOP_MARKUP,
				temper(1, level), temper(2, level), temper(4, level), piece.create(&"axe", 2, maxi(1, level - 5)).catch_up_cost(level), money.BAG_MORE[0][money.AMBER], money.SPECIAL_FORGE[4].amber]
		print("%d | %s | %d | %d | %s" % [level, ["Normal", "Corrupto", "Cataclismo"][entry[1]], fight(level, entry[1]), scrap(level, entry[1]), " | ".join(row.map(func(price: float) -> String: return "%.2f" % (price / gain)))])


## Alguien que recoge todo, recicla lo que no usa, come antes de entrar, compra dos pociones y guarda para lo siguiente de su lista.
func _life() -> void:
	var profile: GDScript = load("res://progression/player_profile.gd")
	var goals: Array = [["templar 2 azules a +3", func(l: int) -> float: return 2.0 * (piece.create(&"axe", 1, l).upgrade_cost(0) + piece.create(&"axe", 1, l).upgrade_cost(1) + piece.create(&"axe", 1, l).upgrade_cost(2))],
		["cabaña, huerta y taller", func(_l: int) -> float: return home(0)], ["huevo", func(_l: int) -> float: return money.EGG_AMBER], ["pieza azul de la tienda", func(l: int) -> float: return piece.create(&"axe", 1, l).sell_price() * money.SHOP_MARKUP],
		["mochila 45", func(_l: int) -> float: return money.BAG_MORE[0][money.AMBER]], ["épica a +5", func(l: int) -> float: return temper(2, l)], ["isla nivel 2", func(_l: int) -> float: return home(1)],
		["otra épica a +5", func(l: int) -> float: return temper(2, l)], ["tres piezas al día", func(l: int) -> float: return 3.0 * piece.create(&"axe", 2, maxi(1, l - 5)).catch_up_cost(l)], ["mochila 60", func(_l: int) -> float: return money.BAG_MORE[1][money.AMBER]],
		["isla nivel 3", func(_l: int) -> float: return home(2)], ["mítica forjada", func(_l: int) -> float: return money.SPECIAL_FORGE[4].amber], ["mítica a +5", func(l: int) -> float: return temper(4, l)], ["tres piezas al día", func(l: int) -> float: return 3.0 * piece.create(&"axe", 2, maxi(1, l - 5)).catch_up_cost(l)],
		["dos míticas a +5", func(l: int) -> float: return 2.0 * temper(4, l)], ["Estela del alba", func(_l: int) -> float: return float(load("res://items/cosmetics.gd").ALL[&"dawn"].price)], ["Manto real", func(_l: int) -> float: return float(load("res://items/cosmetics.gd").ALL[&"cape_royal"].price)], ["Corona del Cénit", func(_l: int) -> float: return float(load("res://items/cosmetics.gd").ALL[&"aura_sun"].price)]]
	var level := 1
	var xp := 0.0
	var purse := 60.0
	var run := 0
	var last := 0
	print("\nincursión | nivel | consigue | incursiones desde lo anterior | le queda")
	while run < 400 and not goals.is_empty():
		run += 1
		var hard := 0 if level < 10 else 1 if level < 20 else 2
		purse += fight(level, hard) + scrap(level, hard) * 0.85 - 200.0
		if run % 5 == 0:
			purse += 370.0
		xp += XP * (1.0 + 0.05 * (level - 1))
		while level < 30 and xp >= profile.xp_needed(level):
			xp -= profile.xp_needed(level)
			level += 1
		while not goals.is_empty() and purse >= goals[0][1].call(level):
			purse -= goals[0][1].call(level)
			print("%d | %d | %s | %d | %d" % [run, level, goals[0][0], run - last, purse])
			last = run
			goals.pop_front()
