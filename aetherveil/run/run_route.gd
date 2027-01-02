class_name RunRoute
extends Node2D
## El camino hasta el jefe, tramo a tramo (Biomes.ALL[...].route). Cada tramo tiene su nombre y su reto, y solo salta una vez:
##   calm      se respira: un monolito, un campamento, un mirador
##   ambush    salen de donde no había nadie
##   rain      algo cae mientras se cruza: esporas, géiseres, olas o prismas
##   collapse  el suelo revienta detrás de ti: toca correr
##   dark      la luz se apaga y solo quedan los faroles
## El servidor decide; el nombre y la penumbra los pone cada pantalla para su jugador.

const DROPS: int = 12
const DROP_EVERY: float = 0.85
const AROUND: float = 130.0
## El derrumbe avanza algo más despacio que quien corre.
const RUN_SPEED: float = 96.0
const CRACK: float = 32.0
const CRACK_WARN: float = 1.3
const WARN: Dictionary[StringName, String] = { &"ambush": "¡Emboscada!", &"collapse": "¡El suelo cede! ¡Corre!" }
## Con qué cae y con qué revienta cada sitio.
const STYLE: Dictionary[StringName, Dictionary] = {
	&"grove": { "fx": &"spore", "element": &"spore", "color": Color("#ff6fae"), "from": &"spore" },
	&"cinder": { "fx": &"geyser", "element": &"fire", "color": Color("#ff2f55"), "from": &"lava" },
	&"dunes": { "fx": &"quake", "element": &"", "color": Color("#ff5a3c"), "from": &"sand" },
	&"sunken": { "fx": &"splash", "element": &"water", "color": Color("#ff4f72"), "from": &"water" },
	&"quartz": { "fx": &"shard", "element": &"", "color": Color("#ff2448"), "from": &"quartz" },
	&"eclipse": { "fx": &"prism_line", "element": &"fire", "color": Color("#ff5a3c"), "from": &"gold" },
	&"mire": { "fx": &"splash", "element": &"water", "color": Color("#ff4f72"), "from": &"wax" },
	&"peaks": { "fx": &"glacier", "element": &"ice", "color": Color("#ff3a4c"), "from": &"ice" },
	&"court": { "fx": &"needles", "element": &"", "color": Color("#ff3a3a"), "from": &"porcelain" },
}

var _run: RunDirector
var _events: MapEvents
var _plaza: PlazaWake
## Tramos que ya han saltado (servidor) y nombres que este jugador ya ha leído.
var _done: Dictionary[int, bool] = {}
var _read: Dictionary[int, bool] = {}
var _drops: Dictionary[int, int] = {}
var _drop_left: float = 0.0
## Grietas pendientes: [segundos, dónde].
var _cracks: Array[Array] = []


func _init(run: RunDirector, events: MapEvents, plaza: PlazaWake) -> void:
	_run = run
	_plaza = plaza
	_events = events


func reset() -> void:
	_done.clear()
	_read.clear()
	_drops.clear()
	_cracks.clear()
	DayCycle.gloom = 0.0


func _exit_tree() -> void:
	DayCycle.gloom = 0.0


func _process(delta: float) -> void:
	var dark := _plaza.gloom(delta)
	var me := PlayerController.local(self)
	if _run.active and me != null and _run.boss == null and not _run.dreaming():
		var route: Array = _run.biome.route
		for i in route.size():
			var depth := 1.0 - me.global_position.distance_to(route[i].at) / _reach(route[i])
			if depth <= 0.0:
				continue
			if route[i].kind == &"dark":
				dark = clampf(depth * 3.0, 0.0, 1.0)
			if depth > 0.25 and not _read.has(i):
				_read[i] = true
				# El primero lo tapa el nombre de la zona.
				if i > 0 and not WARN.has(route[i].kind):
					get_tree().call_group(&"service_listener", &"warn", route[i].name, Color("#f4e6c8"))
	if is_instance_valid(_run.boss) and _run.boss.is_alive():
		dark = maxf(dark, _run.boss.gloom())
	DayCycle.gloom = move_toward(DayCycle.gloom, dark, delta * 0.9)


func _physics_process(delta: float) -> void:
	if not _run.active or not multiplayer.is_server() or not _run.spawning or _run.boss != null:
		return
	_tick_cracks(delta)
	# Con un monolito o un ritual en marcha ya hay bastante.
	if _run.channeling != &"" or _run.in_ritual() or _run.dreaming():
		return
	_drop_left -= delta
	var route: Array = _run.biome.route
	var players := get_tree().get_nodes_in_group(&"players").filter(func(player: PlayerController) -> bool: return player.life_state == PlayerController.LifeState.ALIVE)
	for i in route.size():
		if _done.has(i) or route[i].kind in [&"calm", &"dark"]:
			continue
		var inside := players.filter(func(player: PlayerController) -> bool: return player.global_position.distance_to(route[i].at) < _reach(route[i]))
		if not inside.is_empty():
			_play(i, route[i], inside.pick_random())


func _play(i: int, part: Dictionary, player: PlayerController) -> void:
	match part.kind:
		&"ambush":
			_done[i] = true
			_warn.rpc(part.kind)
			_run.spawn_group(part.foes, player.global_position, 60.0, 110.0, 0.9)
		&"collapse":
			_done[i] = true
			collapse(part.along, player.global_position)
		&"rain":
			if _drop_left > 0.0:
				return
			_drop_left = DROP_EVERY
			_drops[i] = _drops.get(i, 0) + 1
			_done_if_spent(i)
			# Una a donde vas; las otras, alrededor: quedarse quieto tampoco vale.
			_strike(player.global_position + player.velocity * 0.7, 1.15, 13.0, 30.0, true)
			for n in 2:
				_strike(player.global_position + Vector2.from_angle(randf() * TAU) * randf_range(50.0, AROUND), 1.15 + 0.2 * n, 13.0, 26.0, true)


func _done_if_spent(i: int) -> void:
	if _drops[i] >= DROPS:
		_done[i] = true


## Servidor: el suelo cede a lo largo de esos puntos. Empieza por el extremo del que viene quien entra.
func collapse(along: Array, from: Vector2) -> void:
	_warn.rpc(&"collapse")
	var points := along.duplicate()
	if from.distance_to(points[-1]) < from.distance_to(points[0]):
		points.reverse()
	var walked := 0.0
	var due := 0.0
	for i in range(1, points.size()):
		var a: Vector2 = points[i - 1]
		var span := a.distance_to(points[i])
		while due < walked + span:
			_cracks.append([due / RUN_SPEED, a.lerp(points[i], (due - walked) / span) + Vector2(0, 14.0 * sin(due))])
			due += CRACK
		walked += span


## Que no se abra ninguna grieta más.
func hold() -> void:
	_cracks.clear()


func _tick_cracks(delta: float) -> void:
	for crack in _cracks:
		crack[0] -= delta
		if crack[0] <= 0.0:
			_strike(crack[1], CRACK_WARN, 18.0, 40.0, false)
	_cracks = _cracks.filter(func(crack: Array) -> bool: return crack[0] > 0.0)


func _strike(at: Vector2, windup: float, damage: float, radius: float, falls: bool) -> void:
	var style: Dictionary = STYLE[_run.biome_id]
	_events.strike(TelegraphParams.Shape.CIRCLE, at, windup, damage, { "radius": radius, "fx": style.fx, "element": style.element, "color": style.color, "knockback": 120.0 })
	if falls:
		AttackRelay.of(self).bolt(at + Vector2(randf_range(-70, 70), -230), at, windup, style.color, 18.0, style.from)


static func _reach(part: Dictionary) -> float:
	return part.get("reach", 130.0)


@rpc("authority", "call_local", "reliable")
func _warn(kind: StringName) -> void:
	if not WARN.has(kind):
		return
	get_tree().call_group(&"service_listener", &"warn", WARN[kind], Color("#ff9a5e"))
	CameraShake.shake(self, 0.4)
	Sfx.play(&"warn", -2.0)
	Sfx.play(&"rumble", -4.0)
