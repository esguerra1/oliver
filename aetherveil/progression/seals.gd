class_name Seals
extends RefCounted
## La meta larga del juego, a la vista: nueve guardianes, nueve sellos. Cada uno se enciende para siempre la primera vez que se libera a
## su guardián y trae una apariencia que no se vende. Se cuenta con PlayerProfile.cleared: no hay nada nuevo que guardar.
## Una zona nueva añade aquí su premio; una prueba lo exige.

const PRIZES: Dictionary[StringName, StringName] = {
	&"grove": &"aura_petals", &"cinder": &"cape_anvil", &"dunes": &"nameless", &"sunken": &"aura_tide", &"quartz": &"skin_prism",
	&"eclipse": &"aura_eclipse", &"mire": &"cape_names", &"peaks": &"rope", &"court": &"aura_threads",
}
## Con los nueve encendidos.
const CROWN: StringName = &"wings_echo"
## Cómo te llaman según cuántos llevas: desde cuántos y el nombre.
const TITLES: Array[Array] = [[0, "Página en blanco"], [1, "Caminante"], [3, "Portanombres"], [5, "Voz de los ecos"], [7, "Terror del Telar"], [9, "Quien dijo que no"]]
const WHAT: String = "Nueve guardianes sujetan la herida del Velo. Libéralos."

## El que se acaba de encender: la plaza lo celebra al volver.
static var fresh: StringName = &""


static func all() -> Array[StringName]:
	return Biomes.ALL.keys().filter(func(id: StringName) -> bool: return PRIZES.has(id))


static func count(profile: PlayerProfile) -> int:
	return all().filter(func(id: StringName) -> bool: return profile.cleared.has(id)).size()


## El primero que falta; vacío si están todos.
static func next(profile: PlayerProfile) -> StringName:
	for id in all():
		if not profile.cleared.has(id):
			return id
	return &""


static func title(lit: int) -> String:
	var name := ""
	for step in TITLES:
		if lit >= int(step[0]):
			name = step[1]
	return name


## El siguiente nombre y cuántos sellos pide; vacío si ya se tiene el último.
static func next_title(lit: int) -> Array:
	for step in TITLES:
		if lit < int(step[0]):
			return step
	return []


## Cómo se llama el guardián de verdad: solo lo sabe quien lo ha liberado.
static func guardian(profile: PlayerProfile, biome: StringName) -> String:
	var info := Biomes.ALL[biome]
	var real: String = Lore.GUARDIANS[info.boss].name
	return real if profile.cleared.has(biome) and real != "" else String(info.boss_name).get_slice(",", 0)


## Entrega lo que ya se ha ganado y no se tiene, sin ponérselo. Vale para la victoria de ahora y para partidas de antes.
static func grant(profile: PlayerProfile) -> Array[StringName]:
	var won: Array[StringName] = []
	for id in all():
		if profile.cleared.has(id):
			won.append(PRIZES[id])
	if won.size() == PRIZES.size():
		won.append(CROWN)
	won.assign(won.filter(func(id: StringName) -> bool: return id not in profile.cosmetics))
	profile.cosmetics.append_array(won)
	return won


## Con qué se gana esa apariencia; vacío si se compra.
static func source(cosmetic: StringName) -> String:
	if cosmetic == CROWN:
		return "Se gana al encender los nueve sellos"
	var biome: Variant = PRIZES.find_key(cosmetic)
	return "Se gana al liberar a %s" % String(Biomes.ALL[biome].boss_name).get_slice(",", 0) if biome != null else Titles.source(cosmetic)
