class_name Workers
extends RefCounted
## Ayudantes de la isla: se les paga en ámbar por un Contrato de Exploración y, pasado un tiempo real, vuelven con
## materiales. El encargo vive en HomeState.worker: { who, job, started }.

const WHO: Dictionary[StringName, Dictionary] = {
	&"mycelid": { "name": "Musgo", "race": "Micélido", "text": "Conoce los bosques: trae Madera de Éter y Fibra.", "brings": [&"wood", &"fiber"], "rare": &"dust" },
	&"galid": { "name": "Escarcha", "race": "Gálido", "text": "Baja a las minas: trae Mineral de Ceniza y Cristal Solar.", "brings": [&"ore", &"wood"], "rare": &"solar" },
}
## amounts: piezas de su primer y segundo material y del raro.
const JOBS: Array[Dictionary] = [
	{ "name": "Paseo", "time": 3600, "amber": 60, "amounts": [4, 3, 0] },
	{ "name": "Expedición", "time": 14400, "amber": 160, "amounts": [10, 8, 1] },
	{ "name": "Gran travesía", "time": 28800, "amber": 260, "amounts": [16, 14, 3] },
]


static func hire(home: HomeState, who: StringName, job: int) -> bool:
	if not home.worker.is_empty() or not WHO.has(who) or job < 0 or job >= JOBS.size():
		return false
	home.worker = { "who": who, "job": job, "started": HomeState.now() }
	home.changed.emit()
	return true


## Segundos que faltan; 0 si ya ha vuelto; -1 si no hay encargo.
static func left(home: HomeState) -> int:
	if home.worker.is_empty():
		return -1
	home.worker.started = mini(home.worker.started, HomeState.now())
	return maxi(0, int(JOBS[home.worker.job].time) - (HomeState.now() - int(home.worker.started)))


## Quién está en la isla para que se le vea: nadie si anda de encargo, y el primero si aún no se ha contratado a ninguno.
static func at_home(home: HomeState) -> StringName:
	return &"mycelid" if home.worker.is_empty() else home.worker.who if left(home) == 0 else &""


static func pay(who: StringName, job: int) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	var amounts: Array = JOBS[job].amounts
	for i in 2:
		out[WHO[who].brings[i]] = amounts[i]
	if amounts[2] > 0:
		out[WHO[who].rare] = amounts[2]
	return out


## Entrega lo traído y queda libre; vacío si aún no ha vuelto.
static func collect(home: HomeState) -> Dictionary[StringName, int]:
	var nothing: Dictionary[StringName, int] = {}
	if left(home) != 0:
		return nothing
	var haul := pay(home.worker.who, home.worker.job)
	home.worker = {}
	home.changed.emit()
	return haul


static func save(entry: Dictionary) -> Dictionary:
	return {} if entry.is_empty() else { "who": String(entry.who), "job": entry.job, "started": entry.started }


static func read(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not WHO.has(StringName(str(raw.get("who", "")))):
		return {}
	return { "who": StringName(str(raw.who)), "job": clampi(int(raw.get("job", 0)), 0, JOBS.size() - 1), "started": maxi(0, int(raw.get("started", 0))) }
