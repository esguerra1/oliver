class_name Wind
## Un solo viento para todo: cruza el mapa en rachas y cada cosa se inclina según lo que sopla donde está. Árboles y hierba
## lo leen en wind.gdshaderinc (la misma fórmula); hojas, trazos y capas, aquí. Si cambias una, cambia la otra.

## Largo de una racha: cuánto cambia el viento por píxel.
const REACH: float = 0.011

## Avanza más deprisa cuanto más sopla. Se acumula: multiplicar el tiempo haría saltar las plantas al cambiar el clima.
static var _clock: float = 0.0


## Lo llama el mapa una vez por cuadro.
static func advance(delta: float, materials: Array[ShaderMaterial]) -> void:
	_clock += delta * (0.9 + absf(WeatherManager.wind) * 2.2)
	for material in materials:
		material.set_shader_parameter(&"wind", WeatherManager.wind)
		material.set_shader_parameter(&"clock", _clock)


## Lo que sopla en `x`: 0 es calma; el signo, hacia dónde.
static func at(x: float) -> float:
	var wind := WeatherManager.wind
	var way := clampf(wind * 10.0, -1.0, 1.0)
	var front := 0.5 + 0.5 * sin(x * REACH * (-1.0 if wind < 0.0 else 1.0) - _clock)
	var mood := 0.65 + 0.35 * sin(_clock * 0.37 + x * 0.004)
	return wind * 0.7 + way * (0.28 + 0.5 * absf(wind)) * front * front * mood
