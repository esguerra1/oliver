class_name Stats
extends RefCounted
## Bonificaciones del personaje. Todo lo que da equipo, runas, talentos o comida es un diccionario
## { nombre: cantidad }, así que sumar fuentes es sumar diccionarios.

## formato: "%" porcentaje, "+" valor plano, "!" efecto que se tiene o no se tiene (el nombre ya lo dice todo).
const INFO: Dictionary[StringName, Array] = {
	&"power": ["Daño", "%"],
	&"health": ["Vida máxima", "%"],
	&"crit": ["Prob. de crítico", "%"],
	&"crit_damage": ["Daño crítico", "%"],
	&"armor": ["Reducción de daño", "%"],
	&"haste": ["Recarga rápida", "%"],
	&"regen": ["Vida por segundo", "+"],
	&"speed": ["Velocidad", "%"],
	&"healing": ["Curación recibida", "%"],
	&"lifesteal": ["Robo de vida", "%"],
	&"luck": ["Suerte", "%"],
	&"ult": ["Carga de Ultimate", "%"],
	&"element": ["Daño elemental", "%"],
	&"thorns": ["Espinas", "%"],
	&"execute": ["Daño a heridos", "%"],
	&"dash": ["Recarga de esquiva", "%"],
	&"rescue": ["Velocidad al reanimar", "%"],
	&"area": ["Tamaño de área", "%"],
	&"tide": ["Velocidad al curar", "%"],
	&"magnet": ["Alcance del botín", "%"],
	&"wisdom": ["Experiencia de incursión", "%"],
	&"phoenix": ["Renaces una vez por incursión con el 30% de la vida", "!"],
	&"dawn": ["Tus críticos sueltan un rayo de luz", "!"],
}
## Topes: protegen el equilibrio y, en el servidor, descartan valores imposibles de un cliente.
const CAPS: Dictionary[StringName, float] = {
	&"power": 4.0, &"health": 3.0, &"crit": 0.75, &"crit_damage": 2.5, &"armor": 0.65, &"haste": 0.5, &"regen": 12.0,
	&"speed": 0.4, &"healing": 1.0, &"lifesteal": 0.15, &"luck": 1.5, &"ult": 1.0, &"element": 1.5, &"thorns": 0.6,
	&"execute": 0.6, &"dash": 0.5, &"rescue": 1.5, &"area": 0.4, &"tide": 0.4,
	&"magnet": 1.5, &"wisdom": 0.3, &"phoenix": 1.0, &"dawn": 1.0,
}


static func add(into: Dictionary, bonus: Dictionary, scale: float = 1.0) -> void:
	for key: StringName in bonus:
		into[key] = float(into.get(key, 0.0)) + float(bonus[key]) * scale


## Deja solo estadísticas conocidas, numéricas y dentro de su tope.
static func sanitized(raw: Dictionary) -> Dictionary:
	var clean := {}
	for key: StringName in CAPS:
		if raw.has(key) and (raw[key] is float or raw[key] is int):
			clean[key] = clampf(float(raw[key]), -0.5, CAPS[key])
	return clean


static func describe(key: StringName, value: float) -> String:
	var info: Array = INFO.get(key, [String(key), "+"])
	if info[1] == "!":
		return info[0]
	var amount := "%+.0f%%" % (value * 100.0) if info[1] == "%" else "%+.1f" % value
	return "%s %s" % [amount, info[0]]


static func describe_all(bonus: Dictionary, separator: String = "\n") -> String:
	var lines: PackedStringArray = []
	for key: StringName in bonus:
		if absf(bonus[key]) > 0.0001:
			lines.append(describe(key, bonus[key]))
	return separator.join(lines)
