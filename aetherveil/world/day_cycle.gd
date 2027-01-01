class_name DayCycle
extends RefCounted
## Hora del día. Sale del reloj real, así que todos los jugadores ven la misma sin enviar nada por la red.
## Solo es aspecto: tiñe el mundo (WeatherManager.ambient_tint), alarga las sombras y deja que las luces pesen más de noche.

## Un día completo del juego, en segundos reales.
const LENGTH: float = 720.0
## Hora (0 a 1; 0 = medianoche) y color. La noche es azul, nunca negra: los avisos de ataque deben leerse.
const SKY: Array[Array] = [
	[0.0, Color(0.50, 0.54, 0.84)], [0.20, Color(0.54, 0.56, 0.84)], [0.27, Color(0.98, 0.80, 0.78)], [0.35, Color(1, 1, 1)],
	[0.65, Color(1, 1, 1)], [0.74, Color(1.0, 0.82, 0.66)], [0.80, Color(0.70, 0.60, 0.84)], [0.88, Color(0.50, 0.54, 0.84)], [1.0, Color(0.50, 0.54, 0.84)],
]

## Fija la hora en pruebas y capturas; negativo = la del reloj.
static var forced: float = -1.0
## Penumbra de un tramo oscuro (RunRoute), de 0 a 1. Los avisos de ataque deshacen el tinte: se leen igual.
static var gloom: float = 0.0


static func hour() -> float:
	return forced if forced >= 0.0 else fposmod(Time.get_unix_time_from_system() / LENGTH, 1.0)


static func tint() -> Color:
	var now := hour()
	for i in range(1, SKY.size()):
		if now <= SKY[i][0]:
			return (SKY[i - 1][1] as Color).lerp(SKY[i][1], (now - SKY[i - 1][0]) / (SKY[i][0] - SKY[i - 1][0]))
	return SKY[0][1]


## 0 a mediodía, 1 en plena noche.
static func night() -> float:
	return clampf((1.0 - tint().get_luminance()) * 2.4, 0.0, 1.0)


## Hacia dónde y cuánto se estira la sombra: larga al amanecer y al atardecer, corta a mediodía; de noche manda la luna.
static func shadow_lean() -> float:
	var now := hour()
	if now > 0.22 and now < 0.80:
		return lerpf(-1.0, 1.0, (now - 0.22) / 0.58)
	return -0.35


static func shadow_strength() -> float:
	return lerpf(1.0, 0.65, night())


static func label() -> String:
	var now := hour()
	return "Noche" if now < 0.22 or now > 0.82 else "Amanecer" if now < 0.32 else "Atardecer" if now > 0.70 else "Día"
