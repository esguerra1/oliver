class_name RunWay
extends Node2D
## El camino de un mapa largo: pasos cerrados, acertijos propios y descansos donde se vuelve tras caer.
## Decide el servidor y viaja dentro del estado de RunDirector; las pantallas solo abren, cierran y pintan.
## Un mapa nuevo: una clase que herede de esta, con su _build(), _used() y, si hace falta, _tick().

const WAYS: Dictionary[StringName, String] = {
	&"eclipse": "res://run/ways/eclipse_way.gd", &"mire": "res://run/ways/mire_way.gd", &"peaks": "res://run/ways/peaks_way.gd", &"court": "res://run/ways/court_way.gd",
}
const PROP: PackedScene = preload("res://world/props/world_prop.tscn")
const REST_REACH: float = 74.0

var run: RunDirector
## Lo que ya está hecho y los números del acertijo en curso. Todo lo que hace falta para pintarlo cabe aquí.
var open: Array[StringName] = []
var vars: Dictionary[StringName, int] = {}
## Último descanso alcanzado (-1, ninguno).
var rest: int = -1

var _doors: Dictionary[StringName, WayDoor] = {}
var _switches: Dictionary[StringName, Interactable] = {}
var _rests: Array[Vector2] = []
var _time: float = 0.0


## null en los mapas que no tienen camino propio.
static func of_map(p_run: RunDirector, id: StringName) -> RunWay:
	if not WAYS.has(id):
		return null
	var way: RunWay = (load(WAYS[id]) as GDScript).new()
	way.run = p_run
	return way


func _ready() -> void:
	z_index = 1
	_build()
	_refresh(false)


# --- Lo que escribe cada mapa.

func _build() -> void:
	pass


## Servidor: alguien ha usado algo.
func _used(_id: StringName, _player: PlayerController) -> void:
	pass


## Servidor, cada fotograma.
func _tick(_delta: float, _players: Array[PlayerController]) -> void:
	pass


## Todos los peers: ha cambiado el estado.
func _shown() -> void:
	pass


## Todos los peers: un suceso suelto (run.way_event).
func event(_id: StringName, _value: int) -> void:
	pass


## Qué hay que hacer ahora; "" si toca lo de siempre.
func objective() -> String:
	return ""


func next_spot(_from: Vector2) -> Vector2:
	return Vector2.INF


## ¿Está todo listo para abrir la puerta del jefe? (los monolitos los cuenta RunDirector)
func ready_for_gate() -> bool:
	return true


## Servidor: se ha purificado un monolito.
func purified(_id: StringName) -> void:
	pass


# --- Piezas.

func door(id: StringName, at: Vector2, length: float, look: StringName, angle: float = 0.0) -> void:
	_doors[id] = WayDoor.create(at, length, look, angle)
	add_child(_doors[id])


func switch(id: StringName, at: Vector2, prompt: String, hold: float = 0.0, reach: float = 42.0) -> Interactable:
	var node := Interactable.new()
	node.position = at
	node.prompt = prompt
	node.hold_time = hold
	node.reach = reach
	node.used.connect(func(_player: PlayerController) -> void: run.request_way(id))
	_switches[id] = node
	add_child(node)
	return node


## Un objeto más del escenario, que se ordena con los personajes.
func prop(kind: StringName, at: Vector2, flip: bool = false) -> WorldProp:
	var node: WorldProp = PROP.instantiate()
	node.kind = kind
	node.flip = flip
	node.position = at
	(run.get_parent() as Arena).props.add_child(node)
	return node


func doors() -> Array[RID]:
	var out: Array[RID] = []
	for id in _doors:
		out.append(_doors[id].get_rid())
	return out


func is_open(id: StringName) -> bool:
	return id in open


func num(id: StringName) -> int:
	return vars.get(id, 0)


## Servidor: abre (o da por hecho) algo y lo cuenta a todos.
func unlock(id: StringName) -> void:
	if id not in open:
		open.append(id)
		run.refresh()


## Servidor: lo cierra otra vez.
func lock(id: StringName) -> void:
	if id in open:
		open.erase(id)
		run.refresh()


func put(id: StringName, value: int) -> void:
	if num(id) != value:
		vars[id] = value
		run.refresh()


func enable(id: StringName, value: bool) -> void:
	_switches[id].enabled = value and not run.won and run.channeling == &""


## Servidor: fallar trae compañía, avisada.
func punish(kinds: Array, at: Vector2) -> void:
	# Insistir a lo loco no llena el mapa.
	if EnemySpawner.of(run).alive_count() < 10:
		run.spawn_group(kinds, at, 40.0, 100.0, 1.0)


static func near(players: Array[PlayerController], at: Vector2, reach: float) -> bool:
	return players.any(func(player: PlayerController) -> bool: return player.global_position.distance_to(at) < reach)


func say(at: Vector2, text: String, color: Color = Color("#f4e6c8")) -> void:
	FloatingText.spawn(self, at, text, FloatingText.Style.REACTION, color)


## Servidor: lo que llega de fuera se comprueba: existe, está activo y hay alguien al lado.
func request(id: StringName, player: PlayerController) -> void:
	if player == null or not _switches.has(id) or not _switches[id].enabled or player.life_state != PlayerController.LifeState.ALIVE:
		return
	if player.global_position.distance_to(_switches[id].global_position) <= _switches[id].reach + 40.0:
		_used(id, player)


# --- Estado.

func state() -> Dictionary:
	return { "open": open, "vars": vars, "rest": rest }


func read(data: Variant) -> void:
	if not data is Dictionary:
		return
	if not multiplayer.is_server():
		if data.get("open") is Array:
			open.assign(data.open.filter(func(id: Variant) -> bool: return id is StringName or id is String))
		if data.get("vars") is Dictionary:
			vars.clear()
			for id: Variant in data.vars:
				if (id is StringName or id is String) and data.vars[id] is int:
					vars[StringName(id)] = data.vars[id]
		rest = clampi(int(data.get("rest", -1)), -1, _rests.size() - 1)
	_refresh(true)


func _refresh(loud: bool) -> void:
	for id in _doors:
		_doors[id].set_shut(id not in open, loud)
	_shown()


## Servidor: dónde vuelve quien cae.
func respawn() -> Vector2:
	return _rests[rest] if rest >= 0 else (run.get_parent() as Arena).map.landmarks[&"camp"] as Vector2


func serve(delta: float, players: Array[PlayerController]) -> void:
	for i in range(rest + 1, _rests.size()):
		if near(players, _rests[i], REST_REACH):
			rest = i
			run.way_event(&"rest", i)
			run.refresh()
			for player in players:
				player.heal(player.max_health() * 0.35)
	_tick(delta, players)


## Todos los peers.
func play(id: StringName, value: int) -> void:
	if id == &"rest":
		if value < 0 or value >= _rests.size():
			return
		var at := _rests[value]
		Fx.pulse(self, PulseFx.Kind.LEVEL_UP, at, 70.0, Color("#ffe27a"), 1.6)
		Fx.light(self, at, Color("#ffe27a"), 3.0, 1.0)
		Sfx.play(&"purify", -4.0, at, 1.25)
		say(at - Vector2(0, 46), "Descanso del camino", Color("#ffe27a"))
		return
	event(id, value)


func _process(delta: float) -> void:
	_time += delta
	if Engine.get_process_frames() % 4 == 0:
		queue_redraw()


func _draw() -> void:
	for i in _rests.size():
		var lit := i <= rest
		var tone := Color("#ffe27a") if lit else Color("#8a7c9c")
		draw_set_transform(_rests[i], 0.0, Vector2(1.0, 0.5))
		draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 28, Color(tone, 0.55), 2.0)
		draw_arc(Vector2.ZERO, 17.0, _time * 0.5, _time * 0.5 + TAU * 0.7, 20, Color(tone, 0.8), 1.5)
		draw_set_transform(Vector2.ZERO)
		if lit:
			for k in 4:
				var rise := fposmod(_time * 0.4 + k * 0.25, 1.0)
				draw_rect(Rect2(_rests[i] + Vector2(sin(k * 2.4 + _time) * 14.0, -rise * 34.0), Vector2.ONE * 2.0), Color(tone, 1.0 - rise))
	_paint()


## Marcas del acertijo en el suelo.
func _paint() -> void:
	pass


func ring(at: Vector2, radius: float, color: Color, filled: float = 0.0) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
	if filled > 0.0:
		draw_circle(Vector2.ZERO, radius, Color(color, filled))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, color, 2.0)
	draw_set_transform(Vector2.ZERO)
