class_name Boons
extends RefCounted
## Bendiciones del Velo: al purificar un monolito cada jugador elige una de tres. Duran hasta el final de la incursión.

const ALL: Dictionary[StringName, Dictionary] = {
	&"edge": { "name": "Filo del Velo", "icon": &"t_power", "stats": { &"power": 0.22 } },
	&"sap": { "name": "Savia Antigua", "icon": &"t_health", "stats": { &"health": 0.28, &"regen": 1.0 } },
	&"eye": { "name": "Ojo Certero", "icon": &"t_crit", "stats": { &"crit": 0.14, &"crit_damage": 0.25 } },
	&"bark": { "name": "Corteza Viva", "icon": &"t_armor", "stats": { &"armor": 0.14, &"thorns": 0.2 } },
	&"haste": { "name": "Prisa de Éter", "icon": &"t_haste", "stats": { &"haste": 0.2 } },
	&"wind": { "name": "Paso de Viento", "icon": &"t_dash", "stats": { &"speed": 0.12, &"dash": 0.25 } },
	&"thirst": { "name": "Sed de Sangre", "icon": &"rune_blood", "stats": { &"lifesteal": 0.06 } },
	&"storm": { "name": "Tormenta Interior", "icon": &"t_element", "stats": { &"element": 0.35, &"area": 0.1 } },
	&"cataclysm": { "name": "Cataclismo", "icon": &"t_ult", "stats": { &"ult": 0.6 } },
	&"fortune": { "name": "Fortuna", "icon": &"chest_gold", "stats": { &"luck": 0.5, &"power": 0.08 } },
	&"mercy": { "name": "Golpe de Gracia", "icon": &"t_execute", "stats": { &"execute": 0.35 } },
}


static func offer(owned: Array[StringName], amount: int = 3) -> Array[StringName]:
	var pool: Array[StringName] = []
	for id in ALL:
		if id not in owned:
			pool.append(id)
	pool.shuffle()
	return pool.slice(0, amount)
