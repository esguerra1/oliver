class_name DailyRewards
extends RefCounted
## Calendario de siete días. Se avanza una casilla por día que se entra; faltar no hace perder lo andado.
## En la partida solo hay { day: casillas cobradas de esta vuelta, last: fecha del último cobro }.

const DAYS: int = 7
## Días sin entrar a partir de los que un vecino deja carta y un detalle.
const AWAY: int = 3
const CARE: Dictionary[StringName, int] = { &"potion": 2, &"ether": 1 }
const LETTERS: Array[String] = [
	"Mira: «Te guardé un sitio junto al fuego. Lleva esto, que fuera hace frío.»",
	"Kaelen: «Tu acero sigue afilado. Lo he mirado yo. Toma, para el camino.»",
	"Bram: «La barca sigue donde la dejaste. El río no tiene prisa, y yo tampoco.»",
	"Lyra: «No he pasado página sin ti. Seguimos por donde íbamos.»",
]


static func can_claim(profile: PlayerProfile) -> bool:
	# Comparar «distinto de» y no «mayor que»: con el reloj atrasado se cobra una vez y no se queda bloqueado.
	return int(profile.daily.last) != Contracts.today()


## Carta para quien vuelve tras unos días; vacía si no toca.
static func letter(profile: PlayerProfile) -> String:
	var last := int(profile.daily.last)
	return LETTERS[Contracts.today() % LETTERS.size()] if can_claim(profile) and last > 0 and Contracts.today() - last >= AWAY else ""


## Casilla que toca (0 a 6).
static func next_day(profile: PlayerProfile) -> int:
	return int(profile.daily.day) % DAYS


## Lo que da cada casilla a este jugador: ids de moneda, material, consumible o «egg».
static func reward(profile: PlayerProfile, day: int) -> Dictionary:
	if EconomyManager.DAILY[day].has("egg") and egg_for(profile) == &"":
		return { EconomyManager.FRAGMENTS: EconomyManager.DAILY_FRAGMENTS }
	return EconomyManager.DAILY[day]


## La primera mascota de huevo que aún no tiene; vacío si las tiene todas.
static func egg_for(profile: PlayerProfile) -> StringName:
	for id in PetDB.EGGS:
		if not profile.pets.has(id) and profile.eggs.get(id, 0) == 0:
			return id
	return &""


## Entrega el premio de hoy y lo devuelve; vacío si ya se cobró.
static func claim(profile: PlayerProfile) -> Dictionary:
	if not can_claim(profile):
		return {}
	var day := next_day(profile)
	var prize := reward(profile, day).duplicate()
	if letter(profile) != "":
		for id in CARE:
			prize[id] = int(prize.get(id, 0)) + CARE[id]
	profile.daily = { "day": (day + 1) % DAYS, "last": Contracts.today() }
	for id: StringName in prize:
		var amount: int = prize[id]
		if EconomyManager.INFO.has(id):
			EconomyManager.add(id, amount)
		elif EconomyManager.MATERIALS.has(id):
			profile.add_material(id, amount)
		elif ItemDB.CONSUMABLES.has(id):
			profile.add_consumable(id, amount)
		else:
			profile.add_egg(egg_for(profile))
	profile.changed.emit()
	return prize


## Icono y nombre de lo que hay en una casilla.
static func info(id: StringName) -> Dictionary:
	if ItemDB.CONSUMABLES.has(id):
		return ItemDB.CONSUMABLES[id]
	return { "name": "Huevo de mascota", "iconKey": &"egg_spore" } if id == &"egg" else EconomyManager.info(id)
