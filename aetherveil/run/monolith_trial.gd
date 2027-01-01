class_name MonolithTrial
extends Node2D
## Lo que pide un monolito para purificarse. Cada incursión reparte dos pruebas distintas, así que el mismo mapa no se juega igual.
## Decide el servidor y viaja dentro del estado de RunDirector; aquí se pinta lo que hay que seguir, recoger o perseguir.
## Una prueba nueva: otra entrada en ALL, su arranque en start(), su paso en tick() y, si hace falta, su dibujo.

const ALL: Dictionary[StringName, Dictionary] = {
	&"waves": { "name": "Oleadas", "goal": "Defiende el %s: oleada %d de 3" },
	&"flame": { "name": "Luz errante", "goal": "Quédate en la luz: %d%%" },
	&"hunt": { "name": "Ladrones de luz", "goal": "Alcanza a los ladrones de luz: quedan %d" },
	&"sparks": { "name": "Chispas", "goal": "Recoge las chispas: %d de %d" },
}
## Luz errante: radio, segundos dentro para llenarla, lo que se apaga fuera (parte de lo que sube) y cada cuánto cambia de sitio.
const FLAME_RADIUS: float = 50.0
const FLAME_TIME: float = 24.0
const FLAME_FADE: float = 0.25
const FLAME_HOP: float = 7.0
## Ladrones: cuántos, a qué distancia se reparten y cuánto más aguantan.
const THIEVES: int = 3
const THIEF_FROM := Vector2(110.0, 230.0)
const THIEF_HEALTH: float = 1.5
## Chispas: cuántas hay que reunir (y por aliado), cuántas a la vez, lo que duran y a qué distancia se cogen.
const SPARKS: int = 8
const SPARKS_PER_ALLY: int = 2
const SPARKS_ONCE: int = 3
const SPARK_LIFE: float = 9.0
const SPARK_REACH: float = 20.0
## Mientras tanto siguen llegando enemigos: cada cuánto y cuántos a la vez (uno más por aliado).
const PRESS_EVERY: float = 2.6
const PRESS: int = 3

## Prueba en curso; vacío si ninguna.
var kind: StringName = &""
var color: Color
## 0 a 1 en la luz errante; cuántas llevas en las chispas; cuántos quedan en los ladrones.
var progress: float = 0.0
var need: int = 0
## Sitios de la luz o de las chispas.
var spots: Array[Vector2] = []
## Nombres de los ladrones en el árbol.
var marks: Array[String] = []

var _run: RunDirector
var _at: Vector2
var _kinds: Array = []
var _foes: Array[Enemy] = []
var _ages: Array[float] = []
var _hop: float = 0.0
var _press: float = 0.0
var _time: float = 0.0


func _init(run: RunDirector) -> void:
	_run = run
	z_index = 2
	material = Fx.GLOW_MATERIAL


## Servidor: dos pruebas distintas. Quien abre el Velo por primera vez empieza por las más claras.
static func deal(monoliths: Array, first_time: bool) -> Dictionary:
	var pool: Array = [&"waves", &"sparks"] if first_time else ALL.keys()
	pool.shuffle()
	var out := {}
	for i in monoliths.size():
		out[monoliths[i]] = pool[i % pool.size()]
	return out


func clear() -> void:
	kind = &""
	spots.clear()
	marks.clear()
	_foes.clear()
	queue_redraw()


func objective() -> String:
	match kind:
		&"flame": return ALL[kind].goal % int(progress * 100.0)
		&"hunt": return ALL[kind].goal % marks.size()
		&"sparks": return ALL[kind].goal % [int(progress), need]
	return ""


## A dónde mirar ahora; INF si basta con el monolito.
func next_spot(from: Vector2) -> Vector2:
	var goals := spots.duplicate()
	for thief in _thieves():
		goals.append(thief.global_position)
	goals.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(from) < b.distance_squared_to(from))
	return goals[0] if not goals.is_empty() else Vector2.INF


# --- Servidor ---------------------------------------------------------------------------------------

func start(id: StringName, trial: StringName) -> void:
	clear()
	var info: Dictionary = _run.biome.monoliths[id]
	kind = trial
	color = info.color
	_at = info.at
	_kinds = []
	for wave: Array in info.waves:
		_kinds.append_array(wave.filter(func(entry: StringName) -> bool: return not String(entry).ends_with("!")))
	progress = 0.0
	_press = 1.5
	_hop = 0.0
	match kind:
		&"sparks":
			need = SPARKS + SPARKS_PER_ALLY * (_team() - 1)
		&"hunt":
			for i in THIEVES:
				# Cada uno huye por su lado.
				var way := Vector2.from_angle(TAU * (i + randf() * 0.5) / THIEVES) * 90.0
				for thief in _run.spawn_group([_kinds.pick_random()], _at + Vector2(0, 50) + way, THIEF_FROM.x - 90.0, THIEF_FROM.y - 90.0, 1.0):
					thief.max_health *= THIEF_HEALTH
					thief.health = thief.max_health
					_foes.append(thief)
			_mark()


## true al completarla.
func tick(delta: float) -> bool:
	match kind:
		&"flame":
			_hop -= delta
			if _hop <= 0.0:
				_hop = FLAME_HOP
				spots.assign([_open_spot(34.0, 120.0)])
				_run._send()
			var inside := _players().any(func(player: Node2D) -> bool: return player.global_position.distance_to(spots[0]) < FLAME_RADIUS)
			progress = clampf(progress + delta / FLAME_TIME * (1.0 if inside else -FLAME_FADE), 0.0, 1.0)
			_keep_coming(delta)
			return progress >= 1.0
		&"hunt":
			var before := marks.size()
			_mark()
			if marks.size() != before:
				_run._send()
			return marks.is_empty()
		&"sparks":
			_keep_coming(delta)
			return _gather(delta)
	return false


func _gather(delta: float) -> bool:
	var changed := false
	for i in range(spots.size() - 1, -1, -1):
		_ages[i] += delta
		var taken := _players().any(func(player: Node2D) -> bool: return player.global_position.distance_to(spots[i]) < SPARK_REACH)
		if not taken and _ages[i] < SPARK_LIFE:
			continue
		if taken:
			progress += 1.0
			_run._spark_fx.rpc(spots[i], color)
		spots.remove_at(i)
		_ages.remove_at(i)
		changed = true
	if progress >= need:
		return true
	while spots.size() < SPARKS_ONCE:
		spots.append(_open_spot(50.0, 170.0))
		_ages.resize(spots.size())
		_ages[-1] = randf_range(-2.0, 1.0)
		changed = true
	if changed:
		_run._send()
	return false


func _keep_coming(delta: float) -> void:
	_foes = _foes.filter(func(foe: Variant) -> bool: return is_instance_valid(foe) and (foe as Enemy).is_alive())
	_press -= delta
	if _press <= 0.0 and _foes.size() < PRESS + _team() - 1:
		_press = PRESS_EVERY
		_foes.append_array(_run.spawn_group([_kinds.pick_random()], _at + Vector2(0, 60), 70.0, 150.0, 1.1))


## Al acabar, los que quedaban pierden las ganas.
func dismiss() -> void:
	for foe: Variant in _foes:
		if is_instance_valid(foe) and (foe as Enemy).is_alive():
			(foe as Enemy).dissolve()
	clear()


func _mark() -> void:
	_foes = _foes.filter(func(foe: Variant) -> bool: return is_instance_valid(foe) and (foe as Enemy).is_alive())
	marks.assign(_foes.map(func(foe: Enemy) -> String: return String(foe.name)))


## Un hueco pisable, sin peligro y separado de las otras chispas.
func _open_spot(near: float, far: float) -> Vector2:
	var nav := NavGrid.of(_run)
	var at := _at + Vector2(0, 50)
	for i in 14:
		at = nav.random_open(_at + Vector2(0, 50), near, far)
		if GameMap.hazard_at(_run, at) == &"" and spots.all(func(other: Vector2) -> bool: return other.distance_to(at) > 60.0):
			break
	return at


func _players() -> Array[Node]:
	return _run.get_tree().get_nodes_in_group(&"players").filter(func(player: PlayerController) -> bool: return player.life_state == PlayerController.LifeState.ALIVE)


func _team() -> int:
	return maxi(1, _run.get_tree().get_node_count_in_group(&"players"))


# --- Todos los peers --------------------------------------------------------------------------------

func state() -> Dictionary:
	return { "kind": kind, "color": color, "progress": progress, "need": need, "spots": spots, "marks": marks }


func read(data: Dictionary) -> void:
	kind = data.kind
	color = data.color
	progress = data.progress
	need = data.need
	spots.assign(data.spots)
	marks.assign(data.marks)


func _thieves() -> Array[Node]:
	if marks.is_empty():
		return []
	return _run.get_tree().get_nodes_in_group(&"enemies").filter(func(foe: Node) -> bool: return String(foe.name) in marks and (foe as Enemy).is_alive())


func _process(delta: float) -> void:
	if kind == &"" or kind == &"waves":
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	match kind:
		&"flame":
			for at in spots:
				_circle(at, FLAME_RADIUS, 0.16 + 0.04 * sin(_time * 3.0))
				_circle(at, FLAME_RADIUS * (1.0 - fmod(_time * 0.5, 1.0)), 0.08)
				_diamond(at - Vector2(0, 26 + 3.0 * sin(_time * 2.4)), 7.0)
				# Cuánto lleva.
				draw_arc(at, FLAME_RADIUS + 4.0, -PI * 0.5, -PI * 0.5 + TAU * progress, 40, Color(color.lightened(0.4), 0.9), 3.0)
		&"sparks":
			for i in spots.size():
				var hop := 4.0 * absf(sin(_time * 3.0 + i * 1.7))
				_circle(spots[i], 15.0, 0.3)
				draw_rect(Rect2(spots[i] - Vector2(1, 46), Vector2(2, 40)), Color(color, 0.25))
				_diamond(spots[i] - Vector2(0, 10.0 + hop), 6.0)
		&"hunt":
			for thief: Enemy in _thieves():
				var at := thief.global_position
				_circle(at, 20.0, 0.25)
				_diamond(at - Vector2(0, thief.data.bar_height + 16.0 + 2.0 * sin(_time * 4.0)), 6.0)


func _circle(at: Vector2, radius: float, alpha: float) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, 0.8))
	draw_circle(Vector2.ZERO, radius, Color(color, alpha))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(color, minf(1.0, alpha * 3.5)), 1.5)
	draw_set_transform(Vector2.ZERO)


func _diamond(at: Vector2, size: float) -> void:
	at = at.round()
	draw_colored_polygon(PackedVector2Array([at - Vector2(0, size * 1.4), at + Vector2(size, 0), at + Vector2(0, size * 1.4), at - Vector2(size, 0)]), color)
	draw_colored_polygon(PackedVector2Array([at - Vector2(0, size * 0.7), at + Vector2(size * 0.5, 0), at + Vector2(0, size * 0.7), at - Vector2(size * 0.5, 0)]), Color(1, 1, 1, 0.9))
