class_name RunTally
extends RefCounted
## Marcador de la incursión en curso para este jugador. Se enseña al volver al hub.

static var started: float = 0.0
static var kills: int = 0
static var damage: float = 0.0
static var hurt: float = 0.0
static var falls: int = 0
static var dodges: int = 0
static var amber: int = 0
## El último enemigo que le pegó: al perder se cuenta cómo ganarle.
static var foe: StringName = &""
static var seconds: float = 0.0
## "" en curso, "win" o "lose" al terminar y hasta que se enseña.
static var result: String = ""
## Era una Grieta Fracturada, y si se batió la marca.
static var rift: bool = false
static var record: bool = false
## Era el jefe de la semana y aún tenía premio.
static var weekly: bool = false
## Ámbar que quedó en el suelo al caer (Remnant).
static var spilled: int = 0
## Lo ganado por liberar a este guardián por primera vez (Seals).
static var prizes: Array[StringName] = []
## Bancales de casa que ha madurado esta victoria, y el Huevo de Eco que ha dejado el jefe.
static var ripe: int = 0
static var egg: StringName = &""

## Perdió la última: los vecinos lo comentan hasta la siguiente incursión.
static var beaten: bool = false


static func reset() -> void:
	started = Time.get_ticks_msec() / 1000.0
	kills = 0
	damage = 0.0
	hurt = 0.0
	falls = 0
	dodges = 0
	amber = 0
	foe = &""
	beaten = false
	result = ""
	rift = false
	record = false
	weekly = false
	prizes = []
	spilled = 0
	ripe = 0
	egg = &""


static func finish(victory: bool) -> void:
	seconds = Time.get_ticks_msec() / 1000.0 - started
	beaten = not victory
	result = "win" if victory else "lose"


static func rank() -> String:
	if result != "win":
		return "C"
	if falls == 0 and seconds < 480.0:
		return "S"
	return "A" if falls <= 1 else "B"


static func clock(value: float) -> String:
	return "%d:%02d" % [int(value) / 60, int(value) % 60]
