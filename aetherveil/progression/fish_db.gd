class_name FishDB
extends RefCounted
## Pesca: qué hay en cada sitio y cuánto cuesta acertar. Los peces se guardan como materiales (EconomyManager.MATERIALS), se
## cocinan con Mira (los platos con receta de ItemCatalog) o se venden.

## Lo que paga Mira por cada uno, de más común a más raro.
static var SELL: Dictionary[StringName, int] = _prices()
## Peso de cada captura por sitio. egg y rune: probabilidad de que salga eso en lugar de un pez.
const PLACES: Dictionary[StringName, Dictionary] = {
	&"island": { "fish": { &"fish_silver": 64.0, &"fish_ember": 24.0, &"fish_moon": 10.0, &"fish_gold": 2.0 }, "egg": 0.006, "rune": 0.0 },
	&"sunken": { "fish": { &"fish_silver": 34.0, &"fish_ember": 26.0, &"fish_moon": 32.0, &"fish_gold": 8.0 }, "egg": 0.03, "rune": 0.06 },
}
## Runas que solo salen pescando en el Santuario Hundido.
const RUNES: Array[StringName] = [&"tide"]
## Segundos: espera antes de que pique, y margen para tirar. Quien tira enseguida lo hace perfecto.
const WAIT := Vector2(1.5, 4.0)
const BITE: float = 0.85
const PERFECT: float = 0.32
## Tira y afloja, por rareza. gain: lo que ganas por segundo tirando bien; turn: cada cuánto cambia de lado el pez (segundos).
const FIGHT: Dictionary[int, Dictionary] = {
	0: { "gain": 0.52, "turn": Vector2(1.1, 1.6) },
	1: { "gain": 0.42, "turn": Vector2(0.95, 1.4) },
	2: { "gain": 0.34, "turn": Vector2(0.85, 1.25) },
	3: { "gain": 0.30, "turn": Vector2(0.8, 1.2) },
	4: { "gain": 0.27, "turn": Vector2(0.7, 1.1) },
}
## Con cuánto se empieza, y lo que suma haber tirado a tiempo.
const GRIP: float = 0.35
const GRIP_PERFECT: float = 0.2
## Lo que se pierde por segundo sin tirar y tirando al revés, y el margen al cambiar de lado.
const SLACK: float = 0.16
const WRONG: float = 0.42
const REACT: float = 0.45
## Un tirón perfecto multiplica el peso de los peces raros y las sorpresas.
const PERFECT_LUCK: float = 1.6
## Capturas de cada charco del Santuario antes de agotarse.
const SPOT_CATCHES: int = 4


static func _prices() -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	var fishes := ItemCatalog.of([ItemCatalog.FISH])
	for id in fishes:
		out[id] = fishes[id].sellPrice
	return out


## { kind: "fish" | "egg" | "rune", id }
static func roll(place: StringName, perfect: bool, luck: float) -> Dictionary:
	var info: Dictionary = PLACES.get(place, PLACES[&"island"])
	var bonus := (PERFECT_LUCK if perfect else 1.0) * (1.0 + luck * 0.5)
	if randf() < float(info.egg) * bonus:
		return { "kind": &"egg", "id": PetDB.EGGS.pick_random() }
	if randf() < float(info.rune) * bonus:
		return { "kind": &"rune", "id": RUNES.pick_random() }
	var total := 0.0
	var weights := {}
	for id: StringName in info.fish:
		weights[id] = float(info.fish[id]) * (1.0 if id == &"fish_silver" else bonus)
		total += weights[id]
	var dice := randf() * total
	for id: StringName in weights:
		dice -= weights[id]
		if dice <= 0.0:
			return { "kind": &"fish", "id": id }
	return { "kind": &"fish", "id": &"fish_silver" }
