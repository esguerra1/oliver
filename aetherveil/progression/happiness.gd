class_name Happiness
extends RefCounted
## Lo a gusto que se está en la isla, de 0 a 100: la casa, los adornos, las reliquias y los animales. Solo suma a lo que traen los
## ayudantes, nunca fuerza: una isla desnuda no castiga a nadie.

const YIELD: float = 0.4
const CABIN: int = 12
const OUTSIDE: int = 2
const INSIDE: int = 3
const TROPHY: int = 1
const PET: int = 2
const DAIS: int = 5


## Cada motivo con lo que suma.
static func parts(home: HomeState, profile: PlayerProfile) -> Array[Array]:
	var placed := func(list: Array[String]) -> int: return list.filter(func(id: String) -> bool: return id != "").size()
	return [
		["Cabaña", home.levels[&"cabin"] * CABIN], ["Adornos del prado", placed.call(home.decor) * OUTSIDE], ["Muebles", placed.call(home.room) * INSIDE],
		["Reliquias de jefes", profile.cleared.size() * TROPHY + (DAIS if home.relic != &"" else 0)], ["Mascotas en el establo", home.loose(profile).size() * PET],
	]


static func of(home: HomeState, profile: PlayerProfile) -> int:
	return clampi(parts(home, profile).reduce(func(sum: int, part: Array) -> int: return sum + int(part[1]), 0), 0, 100)
