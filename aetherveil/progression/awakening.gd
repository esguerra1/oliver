class_name Awakening
extends RefCounted
## El despertar: por qué momento de la primera sesión va cada jugador y qué tiene abierto en él. Lo guarda PlayerProfile.wake.
## Cada cosa se abre justo después de haberla necesitado. Las partidas de antes, y quien entra en la sala de un amigo, lo tienen todo.
## Abrir algo nuevo poco a poco: una línea en OPENS con su etapa y otra en NEWS. Lo que no está en OPENS está siempre abierto.

enum Stage {
	## Aún no ha visto la entrada; ya la ha visto y está en la primera noche (FirstNight).
	NEW, NIGHT,
	## En la plaza a oscuras: la fragua, la mesa de Mira y el Portal, en ese orden.
	FORGE, TABLE, HUNT,
	## Ha vencido al Coloso: la plaza se enciende.
	LIGHT,
	## Desde aquí, una cosa por cada vuelta a la plaza.
	DOCK, SHOP, PETS, JOBS, ALL,
}

const OPENS: Dictionary[StringName, Stage] = {
	&"chat": Stage.FORGE, &"inventory": Stage.FORGE, &"contracts": Stage.FORGE, &"forge": Stage.FORGE, &"emotes": Stage.FORGE,
	&"tavern": Stage.TABLE, &"portal": Stage.HUNT, &"training": Stage.HUNT,
	&"talents": Stage.LIGHT, &"creator": Stage.LIGHT, &"character": Stage.LIGHT, &"path": Stage.FORGE,
	&"travel": Stage.DOCK, &"daily": Stage.DOCK, &"fishing": Stage.DOCK, &"shop": Stage.SHOP, &"pets": Stage.PETS, &"jobs": Stage.JOBS,
	&"bazaar": Stage.ALL, &"album": Stage.ALL,
}
## Lo que se cuenta al abrirse, e icono.
const NEWS: Dictionary[Stage, Array] = {
	Stage.LIGHT: ["La plaza despierta: ya puedes usar tus talentos", &"book"],
	Stage.DOCK: ["La barca de Bram ya zarpa, y hay un regalo cada día", &"island"],
	Stage.SHOP: ["Vespera ha abierto su tienda", &"coin"],
	Stage.PETS: ["Ya puedes criar mascotas: míralas en tu mochila", &"paw"],
	Stage.JOBS: ["Lyra tiene contratos para ti", &"quest"],
	Stage.ALL: ["Abren el Bazar y el Álbum", &"fragments"],
}
## Qué toca hacer en la plaza, y a quién lleva el punto del minimapa.
const ERRANDS: Dictionary[Stage, Array] = {
	Stage.FORGE: ["Lleva la savia a Kaelen, en la fragua", &"forge"],
	Stage.TABLE: ["Come con Mira antes de salir", &"tavern"],
	Stage.HUNT: ["Cruza el Portal y vence al Coloso", &"portal"],
}
## Cumplir esto cierra la etapa.
const GOALS: Dictionary[Stage, StringName] = { Stage.FORGE: &"upgrade", Stage.TABLE: &"eat", Stage.HUNT: &"boss" }
## Los primeros encargos de la historia son esto mismo: al llegar a la etapa se dan por cerrados, con su premio.
const TELLS: Dictionary[Stage, StringName] = { Stage.FORGE: &"awake", Stage.TABLE: &"steel", Stage.HUNT: &"table" }
## La primera vez que se habla con ellos cuentan algo (Scenes).
const MEETINGS: Dictionary[StringName, StringName] = { &"forge": &"first_fire", &"tavern": &"first_plate" }
## Vecinos que aún no han llegado a la plaza.
const ARRIVES: Dictionary[StringName, Stage] = { &"training": Stage.HUNT, &"travel": Stage.LIGHT, &"bazaar": Stage.SHOP }
## Cuánta penumbra queda en la plaza; después, ninguna.
const GLOOM: Dictionary[Stage, float] = { Stage.NEW: 0.8, Stage.NIGHT: 0.8, Stage.FORGE: 0.8, Stage.TABLE: 0.6, Stage.HUNT: 0.42 }
const CLOSED: String = "Todavía no: la plaza está despertando"
const PLATE: StringName = &"stew"

## Acaba de encenderse la plaza: esa vuelta se celebra y no abre nada más.
static var celebrating: bool = false


static func read(raw: Variant) -> Stage:
	# Sin el dato es una partida de antes: todo abierto.
	return clampi(int(raw), Stage.NEW, Stage.ALL) as Stage if raw is int or raw is float else Stage.ALL


static func dreaming(profile: PlayerProfile) -> bool:
	return profile.wake <= Stage.NIGHT


static func whole(profile: PlayerProfile) -> bool:
	return profile.wake >= Stage.ALL


static func is_open(profile: PlayerProfile, service: StringName) -> bool:
	return profile.wake >= OPENS.get(service, Stage.NEW)


## Dónde empieza quien pulsa «Jugar».
static func start(profile: PlayerProfile) -> StringName:
	return &"grove" if dreaming(profile) else &"hub"


## Solo hacia delante. Devuelve si cambió.
static func reach(profile: PlayerProfile, stage: Stage) -> bool:
	if stage <= profile.wake:
		return false
	# Saltárselo todo (un amigo, «ya sé jugar») no se cuenta como un momento nuevo.
	var skipping := stage > profile.wake + 1
	celebrating = stage == Stage.LIGHT
	profile.wake = stage
	if not skipping:
		_tell(profile, stage)
		profile.woke.emit(stage)
	profile.changed.emit()
	return true


static func _tell(profile: PlayerProfile, stage: Stage) -> void:
	var step := Story.current(profile)
	if not step.is_empty() and step.id == TELLS.get(stage, &""):
		profile.chapter_count = int(step.count)
		Story.claim(profile)


## Ha cumplido algo (PlayerProfile.track).
static func achieved(profile: PlayerProfile, goal: StringName) -> void:
	if GOALS.get(profile.wake, &"") == goal:
		reach(profile, (profile.wake + 1) as Stage)


## Vuelve a la plaza: después del Coloso, cada vuelta trae una cosa.
static func come_home(profile: PlayerProfile) -> void:
	if celebrating:
		celebrating = false
	elif profile.wake >= Stage.LIGHT and not whole(profile):
		reach(profile, (profile.wake + 1) as Stage)


## Lo que ese vecino quiere contar antes de atender; vacío si nada.
static func meeting(profile: PlayerProfile, service: StringName) -> StringName:
	var scene: StringName = MEETINGS.get(service, &"")
	return scene if scene != &"" and GOALS.has(profile.wake) and OPENS[service] == profile.wake and not profile.scenes.has(scene) else &""


## Lo que le dan al terminar de hablar: Kaelen pone el ámbar que falte para templar; Mira invita.
static func treat(profile: PlayerProfile, scene: StringName) -> void:
	match scene:
		&"first_fire":
			var arm := profile.gear[&"weapon_1"]
			if arm != null and arm.upgrade < ItemDB.MAX_UPGRADE:
				EconomyManager.add(EconomyManager.AMBER, maxi(0, arm.upgrade_cost() - EconomyManager.amount(EconomyManager.AMBER)))
		&"first_plate":
			if profile.food == &"":
				profile.food = PLATE
			profile.track(&"eat")
