class_name Diary
extends RefCounted
## Diarios de caza: se escriben solos al pelear y, llenos, los pide el ayudante de la isla. Cuanto más dura la zona donde se escribieron,
## más largo el viaje y mejor lo que trae. HomeState.diary es el que se está escribiendo: { ink, hard }; HomeState.diaries, los llenos (su grado).

## Tinta que llena uno: más o menos una incursión entera.
const FULL: float = 100.0
const MOST: int = 3
const INK: Dictionary[StringName, float] = { &"kill": 1.0, &"elite": 3.0, &"boss": 35.0, &"ritual": 6.0 }
const GRADES: int = 5
const NAMES: Array[String] = ["Diario de paseo", "Diario de caza", "Diario de expedición", "Diario de asedio", "Diario de leyenda"]
## Cada grado, tantas unidades de Poder aconsejado (Biomes.power).
const STEP: int = 45
const HOURS: Array[float] = [8.0, 11.0, 14.0, 18.0, 22.0]


## Apunta un logro hecho en una zona de ese Poder. Devuelve si con eso se ha llenado uno.
static func write(home: HomeState, goal: StringName, power: int) -> bool:
	if not INK.has(goal) or home.diaries.size() >= MOST:
		return false
	var drops := INK[goal]
	home.diary.ink += drops
	home.diary.hard += drops * power
	if home.diary.ink < FULL:
		return false
	home.diaries.append(grade(home.diary.hard / home.diary.ink))
	home.diary = blank()
	home.changed.emit()
	return true


static func blank() -> Dictionary:
	return { "ink": 0.0, "hard": 0.0 }


## De 0 a GRADES - 1.
static func grade(power: float) -> int:
	return clampi(int(power / STEP), 0, GRADES - 1)


static func seconds(rank: int) -> int:
	return int(HOURS[rank] * 3600.0)


## Lo que trae quien se lo lleva. La felicidad de la isla (0 a 100) suma hasta Happiness.YIELD.
static func pay(who: StringName, rank: int, happy: int) -> Dictionary[StringName, int]:
	var more := 1.0 + Happiness.YIELD * happy / 100.0
	var info := Workers.WHO[who]
	return {
		info.brings[0]: roundi((10 + 4 * rank) * more), info.brings[1]: roundi((8 + 3 * rank) * more), info.rare: roundi((1 + rank) * more),
		EconomyManager.AMBER: roundi((90 + 70 * rank) * more), EconomyManager.TEARS: roundi((2 + 2 * rank) * more),
	}


static func read(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return blank()
	var ink := clampf(float(raw.get("ink", 0.0)), 0.0, FULL - 1.0)
	return { "ink": ink, "hard": clampf(float(raw.get("hard", 0.0)), 0.0, ink * STEP * GRADES) }


static func read_list(raw: Variant) -> Array[int]:
	var out: Array[int] = []
	if raw is Array:
		for entry: Variant in (raw as Array).slice(0, MOST):
			if entry is float or entry is int:
				out.append(clampi(int(entry), 0, GRADES - 1))
	return out
