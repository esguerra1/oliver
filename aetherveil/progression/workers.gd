class_name Workers
extends RefCounted
## Ayudantes de la isla: se les paga en ámbar por un Contrato de Exploración y, pasado un tiempo real, vuelven con
## materiales. También leen un Diario lleno (Diary): viajan gratis, más lejos y traen más. El encargo vive en HomeState.worker:
## { who, job, started, diary (grado, o -1 si fue pagado), happy }.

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
	home.worker = { "who": who, "job": job, "started": HomeState.now(), "diary": -1, "happy": 0 }
	home.changed.emit()
	return true


## Se lleva el mejor diario lleno.
static func send_diary(home: HomeState, who: StringName, happy: int) -> bool:
	if not home.worker.is_empty() or not WHO.has(who) or home.diaries.is_empty():
		return false
	var best: int = home.diaries.max()
	home.diaries.erase(best)
	home.worker = { "who": who, "job": 0, "started": HomeState.now(), "diary": best, "happy": happy }
	home.changed.emit()
	return true


static func time(entry: Dictionary) -> int:
	return Diary.seconds(entry.diary) if entry.diary >= 0 else int(JOBS[entry.job].time)


static func haul(entry: Dictionary) -> Dictionary[StringName, int]:
	return Diary.pay(entry.who, entry.diary, entry.happy) if entry.diary >= 0 else pay(entry.who, entry.job)


## Segundos que faltan; 0 si ya ha vuelto; -1 si no hay encargo.
static func left(home: HomeState) -> int:
	if home.worker.is_empty():
		return -1
	home.worker.started = mini(home.worker.started, HomeState.now())
	return maxi(0, time(home.worker) - (HomeState.now() - int(home.worker.started)))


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
	var brought := haul(home.worker)
	home.worker = {}
	home.changed.emit()
	return brought


static func save(entry: Dictionary) -> Dictionary:
	return {} if entry.is_empty() else { "who": String(entry.who), "job": entry.job, "started": entry.started, "diary": entry.diary, "happy": entry.happy }


static func read(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not WHO.has(StringName(str(raw.get("who", "")))):
		return {}
	return { "who": StringName(str(raw.who)), "job": clampi(int(raw.get("job", 0)), 0, JOBS.size() - 1), "started": maxi(0, int(raw.get("started", 0))),
			"diary": clampi(int(raw.get("diary", -1)), -1, Diary.GRADES - 1), "happy": clampi(int(raw.get("happy", 0)), 0, 100) }
