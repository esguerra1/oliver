class_name Talents
extends RefCounted
## Árbol de habilidades: tres ramas. Un nodo pide puntos gastados en su rama para abrirse.

const RANKS: int = 3
## Puntos que hay que gastar en la rama para abrir cada fila.
const ROW_COST: Array[int] = [0, 2, 5, 8, 11]
const BRANCHES: Dictionary[StringName, Dictionary] = {
	&"blade": { "name": "Filo", "color": Color("#ff7a5c"), "nodes": [
		{ "id": &"power", "name": "Filo templado", "icon": &"t_power", "stats": { &"power": 0.04 } },
		{ "id": &"crit", "name": "Punto débil", "icon": &"t_crit", "stats": { &"crit": 0.03 } },
		{ "id": &"bleed", "name": "Sed de savia", "icon": &"t_bleed", "stats": { &"lifesteal": 0.01 } },
		{ "id": &"execute", "name": "Golpe de gracia", "icon": &"t_execute", "stats": { &"execute": 0.08 } },
		{ "id": &"cleave", "name": "Barrido amplio", "icon": &"t_cleave", "stats": { &"area": 0.07, &"crit_damage": 0.08 } },
	] },
	&"root": { "name": "Raíz", "color": Color("#7be07a"), "nodes": [
		{ "id": &"health", "name": "Savia espesa", "icon": &"t_health", "stats": { &"health": 0.05 } },
		{ "id": &"armor", "name": "Piel de corteza", "icon": &"t_armor", "stats": { &"armor": 0.025 } },
		{ "id": &"regen", "name": "Rebrote", "icon": &"t_regen", "stats": { &"regen": 0.5 } },
		{ "id": &"thorns", "name": "Zarzas", "icon": &"t_thorns", "stats": { &"thorns": 0.10 } },
		{ "id": &"second", "name": "Mano tendida", "icon": &"t_second", "stats": { &"rescue": 0.20, &"healing": 0.08 } },
	] },
	&"ether": { "name": "Éter", "color": Color("#8fa8ff"), "nodes": [
		{ "id": &"haste", "name": "Pulso rápido", "icon": &"t_haste", "stats": { &"haste": 0.03 } },
		{ "id": &"dash", "name": "Paso ligero", "icon": &"t_dash", "stats": { &"dash": 0.07, &"speed": 0.01 } },
		{ "id": &"ult", "name": "Marea interior", "icon": &"t_ult", "stats": { &"ult": 0.10 } },
		{ "id": &"element", "name": "Prisma vivo", "icon": &"t_element", "stats": { &"element": 0.08 } },
		{ "id": &"echo", "name": "Eco afortunado", "icon": &"t_echo", "stats": { &"luck": 0.10, &"power": 0.02 } },
	] },
}


static func spent(talents: Dictionary, branch: StringName) -> int:
	var total := 0
	for node: Dictionary in BRANCHES[branch].nodes:
		total += int(talents.get(node.id, 0))
	return total


static func can_learn(talents: Dictionary, branch: StringName, row: int, points: int) -> bool:
	var node: Dictionary = BRANCHES[branch].nodes[row]
	return points > 0 and int(talents.get(node.id, 0)) < RANKS and spent(talents, branch) >= ROW_COST[row]


static func stats(talents: Dictionary) -> Dictionary:
	var total := {}
	for branch: StringName in BRANCHES:
		for node: Dictionary in BRANCHES[branch].nodes:
			Stats.add(total, node.stats, clampi(int(talents.get(node.id, 0)), 0, RANKS))
	return total
