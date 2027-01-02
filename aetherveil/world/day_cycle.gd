class_name DayCycle
extends RefCounted
## Hora del día. Sale del reloj real, así que todos los jugadores ven la misma sin enviar nada por la red.
## Solo es aspecto: tiñe el mundo (WeatherManager.ambient_tint), alarga las sombras y deja que las luces pesen más de noche.

## Un día completo del juego, en segundos reales.
const LENGTH: float = 720.0
## Hora (0 a 1; 0 = medianoche) y color: noche verdeazulada, amanecer rosado, mediodía limpio y tarde de brasa. La noche nunca es
## negra: enemigos y avisos deben leerse.
const SKY: Array[Array] = [
	[0.0, Color(0.42, 0.57, 0.80)], [0.19, Color(0.42, 0.57, 0.80)], [0.245, Color(0.80, 0.68, 0.82)], [0.30, Color(1.0, 0.86, 0.75)],
	[0.37, Color(1, 1, 1)], [0.62, Color(1, 1, 1)], [0.70, Color(1.0, 0.86, 0.64)], [0.76, Color(1.0, 0.70, 0.48)], [0.81, Color(0.74, 0.54, 0.66)],
	[0.87, Color(0.42, 0.57, 0.80)], [1.0, Color(0.42, 0.57, 0.80)],
]
## Entre qué horas manda el sol; fuera, la luna.
const SUNRISE: float = 0.22
const SUNSET: float = 0.82
## Lo más oscuro que puede verse el mundo sumando hora y clima (luminancia).
const DIMMEST: float = 0.40

## La ciudad vive en un anochecer que no acaba.
const CITY: float = 0.832
const CITY_TINT := Color(0.88, 0.79, 0.99)

## Fija la hora en pruebas y capturas; negativo = la del reloj.
static var forced: float = -1.0
## Hora parada de un lugar (Biomes: «hour»); negativo = el tiempo pasa.
static var place: float = -1.0
## Penumbra de un tramo oscuro (RunRoute), de 0 a 1. Los avisos de ataque deshacen el tinte: se leen igual.
static var gloom: float = 0.0


static func hour() -> float:
	return forced if forced >= 0.0 else place if place >= 0.0 else fposmod(Time.get_unix_time_from_system() / LENGTH, 1.0)


## ¿Es de noche en el reloj, diga lo que diga la luz del lugar?
static func moon_is_up() -> bool:
	var now := forced if forced >= 0.0 else fposmod(Time.get_unix_time_from_system() / LENGTH, 1.0)
	return now < SUNRISE or now > SUNSET


static func tint() -> Color:
	var now := hour()
	# Más clara que una noche: aquí se viene a ver caras y escaparates.
	if now == CITY:
		return CITY_TINT
	for i in range(1, SKY.size()):
		if now <= SKY[i][0]:
			return (SKY[i - 1][1] as Color).lerp(SKY[i][1], (now - SKY[i - 1][0]) / (SKY[i][0] - SKY[i - 1][0]))
	return SKY[0][1]


## 0 a mediodía, 1 en plena noche.
static func night() -> float:
	return clampf((1.0 - tint().get_luminance()) * 2.4, 0.0, 1.0)


## Recorrido del astro que manda ahora: -1 sale, 0 en lo alto, 1 se pone.
static func _path() -> float:
	var now := hour()
	if now > SUNRISE and now < SUNSET:
		return lerpf(-1.0, 1.0, (now - SUNRISE) / (SUNSET - SUNRISE))
	return lerpf(-1.0, 1.0, fposmod(now - SUNSET, 1.0) / (1.0 - SUNSET + SUNRISE))


## Hacia dónde se tumba la sombra: a la izquierda al salir el sol, a la derecha al ponerse.
static func shadow_lean() -> float:
	return _path()


## Dónde cae la sombra de la punta de algo que mide 1: larga con el sol bajo, corta a mediodía.
static func shadow_cast() -> Vector2:
	var path := _path()
	return Vector2(path * 0.92, 0.46 - 0.16 * absf(path))


## Se apaga cuando sol y luna se relevan, para que la sombra no salte de un lado a otro. La de luna es más débil.
static func shadow_strength() -> float:
	var sun := hour() > SUNRISE and hour() < SUNSET
	return smoothstep(0.0, 0.16, 1.0 - absf(_path())) * (1.0 if sun else 0.62)


## Rayos de sol bajo: al amanecer y al caer la tarde.
static func beams() -> float:
	var now := hour()
	return maxf(smoothstep(0.24, 0.29, now) * (1.0 - smoothstep(0.34, 0.40, now)), smoothstep(0.60, 0.70, now) * (1.0 - smoothstep(0.76, 0.81, now)))


## Bruma baja: de noche y, sobre todo, al amanecer.
static func haze() -> float:
	return clampf(night() * 0.55 + 0.45 * (1.0 - smoothstep(0.0, 0.09, absf(hour() - 0.26))), 0.0, 1.0)


## El color de la hora, aclarado lo justo si con el clima encima quedaría demasiado oscuro.
static func over(weather: Color) -> Color:
	var base := tint()
	var light := (base * weather).get_luminance()
	return base if light >= DIMMEST else Color(base * (DIMMEST / light), 1.0)


static func label() -> String:
	var now := hour()
	return "Noche" if now < 0.22 or now > 0.82 else "Amanecer" if now < 0.32 else "Atardecer" if now > 0.70 else "Día"
