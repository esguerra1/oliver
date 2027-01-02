class_name RitualArena
extends Node2D
## Cámara de Ritual: un círculo rúnico que aparece en un sitio distinto en cada incursión. Al reunirse dentro, se cierra
## SECONDS segundos con oleadas rápidas y rayos avisados; quien resiste gana un Cofre Dorado.
## El servidor elige el sitio, las oleadas y los rayos; cada cliente solo impide que su jugador cruce la barrera.

signal changed

enum Step { NONE, IDLE, ACTIVE, DONE, REST }

const GROUP: StringName = &"ritual_arena"
const RADIUS: float = 112.0
const SECONDS: float = 30.0
## Tiempo dentro del círculo para despertarlo, y descanso tras fallar.
const CHARGE: float = 2.0
const REST: float = 14.0
const WAVE_EVERY: float = 7.0
const WAVE_SIZE: int = 3
## Enemigos a la vez a solas; uno más por aliado.
const CROWD: int = 5
## Segundos entre rayos: al empezar y al final.
const RAY_EVERY := Vector2(3.6, 2.4)
const RAY_WINDUP: float = 1.15
const RAY_DAMAGE: float = 16.0
const XP: int = 110

## Último sitio dentro del círculo del jugador de esta pantalla.
var _kept: Vector2 = Vector2.INF
var step: Step = Step.NONE
var left: float = 0.0
## 0 a 1: cuánto falta para que despierte.
var charge: float = 0.0
## Quién quedó dentro al cerrarse.
var inside: Array[int] = []

var _run: RunDirector
var _enemies: Array[Enemy] = []
var _wave: int = 0
var _wave_left: float = 0.0
var _ray_left: float = 0.0
var _sync_left: float = 0.0
var _chest: RunChest
var _time: float = 0.0
## El mismo en todos los mapas: violeta sobre fondo oscuro se distingue de la arena, la lava y el agua.
var _color: Color = Color("#c98bff")
var _warned: float = 0.0
var _wall: Node2D
## Ya enseñó su tarjeta en este mapa.
var _told: bool = false


static func of(context: Node) -> RitualArena:
	return context.get_tree().get_first_node_in_group(GROUP) as RitualArena


func _ready() -> void:
	add_to_group(GROUP)
	# Después de que se muevan jugadores y enemigos.
	process_physics_priority = 50
	_run = get_node(^"../Run")
	_wall = Node2D.new()
	_wall.z_index = 3
	_wall.material = Fx.GLOW_MATERIAL
	_wall.draw.connect(_draw_wall)
	add_child(_wall)


## Todos los peers, al cambiar de mapa.
func reset() -> void:
	step = Step.NONE
	charge = 0.0
	inside.clear()
	_enemies.clear()
	_chest = null
	_told = false
	for node in get_children():
		if node != _wall:
			node.queue_free()
	_redraw()


func busy() -> bool:
	return step == Step.ACTIVE


func contains(at: Vector2, margin: float = 0.0) -> bool:
	return at.distance_to(global_position) < RADIUS + margin


# ====================================================================================================
# Servidor
# ====================================================================================================

func _physics_process(delta: float) -> void:
	if _run.active and multiplayer.is_server():
		_serve(delta)
	if step == Step.ACTIVE:
		left = maxf(0.0, left - delta)
		_hold_player()
	else:
		_kept = Vector2.INF


func _serve(delta: float) -> void:
	if step == Step.NONE:
		if NavGrid.of(self).is_ready() and _run.spawning and not _run.dreaming():
			_place()
		return
	match step:
		Step.IDLE: _wait_for_team(delta)
		Step.ACTIVE: _endure(delta)
		Step.REST:
			left -= delta
			if left <= 0.0:
				_become(Step.IDLE)


## El hueco más despejado entre muchos candidatos, lejos del campamento, los monolitos y la puerta.
func _place() -> void:
	var nav := NavGrid.of(self)
	var bounds := GameMap.of(self).bounds
	var best := Vector2.INF
	var score := -1.0
	for i in 90:
		var at := Vector2(randf_range(bounds.position.x + 140.0, bounds.end.x - 140.0), randf_range(-400.0, bounds.end.y - 140.0))
		if not nav.is_open(at) or not nav.is_inside(at) or at.length() < 230.0:
			continue
		if _run.biome.monoliths.values().any(func(info: Dictionary) -> bool: return at.distance_to(info.at) < 60.0):
			continue
		var worth := _openness(at) + randf() * 0.12
		if _run.biome.camps.any(func(camp: Array) -> bool: return at.distance_to(camp[0]) < 120.0):
			worth -= 0.25
		if worth > score:
			score = worth
			best = at
	position = best if best != Vector2.INF else _run.biome.camps[0][0]
	_become(Step.IDLE)


## Parte del círculo que se puede pisar sin peligro, de 0 a 1.
func _openness(at: Vector2) -> float:
	var nav := NavGrid.of(self)
	var good := 0.0
	for ring: float in [40.0, 75.0, 104.0]:
		for i in 12:
			var spot := at + Vector2.from_angle(TAU * i / 12.0) * ring
			if nav.is_open(spot):
				good += 0.5 if GameMap.hazard_at(self, spot) != &"" else 1.0
	return good / 36.0


func _team() -> Array[PlayerController]:
	var team: Array[PlayerController] = []
	for player: PlayerController in get_tree().get_nodes_in_group(&"players"):
		if player.life_state == PlayerController.LifeState.ALIVE and not NetworkManager.is_away(player.peer_id):
			team.append(player)
	return team


## Despierta cuando los que están cerca han entrado todos. Ni en plena defensa de un monolito ni con el jefe en pie.
func _wait_for_team(delta: float) -> void:
	var near := _team().filter(func(player: PlayerController) -> bool: return contains(player.global_position, 170.0))
	var ready := not near.is_empty() and near.all(func(player: PlayerController) -> bool: return contains(player.global_position, -34.0))
	# Con enemigos alrededor empezaría injusto: primero se limpia la zona.
	_warned = maxf(0.0, _warned - delta)
	if ready and get_tree().get_nodes_in_group(&"enemies").any(func(node: Node) -> bool: return node is Enemy and (node as Enemy).is_alive() and contains((node as Enemy).global_position, 60.0)):
		ready = false
		if _warned == 0.0:
			_warned = 8.0
			_hint.rpc()
	var before := charge
	if ready and _run.channeling == &"" and _run.boss == null and not _run.won:
		charge = minf(1.0, charge + delta / CHARGE)
	else:
		charge = maxf(0.0, charge - delta * 1.5)
	if charge >= 1.0:
		start()
		return
	_sync_left -= delta
	if charge != before and _sync_left <= 0.0:
		_sync_left = 0.15
		_charge.rpc(charge)


## Servidor. También lo llaman las pruebas.
func start() -> void:
	inside.clear()
	for player in _team():
		if contains(player.global_position, 12.0):
			inside.append(player.peer_id)
	_enemies.clear()
	left = SECONDS
	_wave = 0
	_wave_left = 0.6
	_ray_left = 3.0
	_become(Step.ACTIVE)


func _endure(delta: float) -> void:
	var fighting := _team().filter(func(player: PlayerController) -> bool: return player.peer_id in inside and contains(player.global_position, 40.0))
	if fighting.is_empty():
		_clear_enemies()
		left = REST
		_become(Step.REST)
		return
	if left <= 0.0:
		_clear_enemies()
		RelicSystem.of(self).earn(Relics.RITUAL_XP)
		_become(Step.DONE)
		return
	_enemies = _enemies.filter(func(enemy: Variant) -> bool: return is_instance_valid(enemy) and (enemy as Enemy).is_alive())
	for enemy in _enemies:
		var gap := enemy.global_position - global_position
		if gap.length() > RADIUS - 8.0:
			enemy.global_position = global_position + gap.limit_length(RADIUS - 8.0)
	_wave_left -= delta
	# Limpiar rápido trae la siguiente antes, pero nunca se amontonan.
	if (_wave_left <= 0.0 or (_enemies.is_empty() and _wave_left < WAVE_EVERY - 2.0)) and left > 3.0:
		_wave_left = WAVE_EVERY
		_summon(fighting.size())
	_ray_left -= delta
	if _ray_left <= 0.0 and left > 1.5:
		_ray_left = lerpf(RAY_EVERY.y, RAY_EVERY.x, left / SECONDS)
		_cast_rays(fighting)
	_sync_left -= delta
	if _sync_left <= 0.0:
		_sync_left = 1.0
		_send()


func _summon(players: int) -> void:
	_wave += 1
	var kinds: Array = []
	for info: Dictionary in _run.biome.monoliths.values():
		for wave: Array in info.waves:
			for kind: StringName in wave:
				kinds.append(StringName(String(kind).trim_suffix("!")))
	var room := CROWD + players - 1 - _enemies.size()
	var group: Array = []
	for i in mini(room, WAVE_SIZE + (players - 1)):
		group.append(kinds.pick_random())
	if _wave == 4 and not group.is_empty():
		group[0] = StringName(String(group[0]) + "!")
	_enemies.append_array(_run.spawn_group(group, global_position, 45.0, RADIUS - 22.0, 1.0))


func _cast_rays(team: Array) -> void:
	var turn := randf() * PI
	match randi() % 3:
		0: # Una cruz que pasa por el centro.
			for i in 2:
				_ray(global_position, turn + PI * 0.5 * i, 26.0, RAY_WINDUP)
		1: # Barras paralelas con dos huecos.
			var side := Vector2.from_angle(turn + PI * 0.5)
			var gap := randi() % 5
			for i in 5:
				if i != gap and i != (gap + 2) % 5:
					_ray(global_position + side * (i - 2) * 44.0, turn, 38.0, RAY_WINDUP + 0.15)
		_: # Uno hacia cada jugador.
			for player: PlayerController in team:
				_ray(player.global_position, turn, 28.0, RAY_WINDUP - 0.1)
				turn += PI * 0.4


func _ray(through: Vector2, angle: float, width: float, windup: float) -> void:
	var way := Vector2.from_angle(angle)
	var middle := global_position + (through - global_position).slide(way)
	_run.get_node(^"../Events").call(&"strike", TelegraphParams.Shape.LINE, middle - way * RADIUS, windup, RAY_DAMAGE,
			{ "length": RADIUS * 2.0, "width": width, "rotation": angle, "fx": &"volt_line", "element": &"", "color": Color("#ff3f66"), "knockback": 120.0 })


func _clear_enemies() -> void:
	for enemy: Variant in _enemies:
		if is_instance_valid(enemy) and (enemy as Enemy).is_alive():
			(enemy as Enemy).dissolve()
	_enemies.clear()


func _become(next: Step) -> void:
	step = next
	charge = 0.0
	_send()


# ====================================================================================================
# Todos los peers
# ====================================================================================================

func _state() -> Array:
	return [int(step), position, left, inside]


func _send() -> void:
	_sync.rpc(_state())


func send_to(peer: int) -> void:
	_sync.rpc_id(peer, _state())


@rpc("authority", "call_local", "reliable")
func _hint() -> void:
	_tell("Limpia la zona para despertar el círculo", _color)


@rpc("authority", "call_remote", "unreliable")
func _charge(value: float) -> void:
	charge = clampf(value, 0.0, 1.0)


@rpc("authority", "call_local", "reliable")
func _sync(state: Array) -> void:
	var before := _shown
	step = state[0] as Step
	_shown = step
	position = state[1]
	left = state[2]
	inside.assign(state[3])
	if step == before:
		return
	charge = 0.0
	match step:
		Step.ACTIVE: _on_closed()
		Step.DONE: _on_survived(before == Step.ACTIVE)
		Step.REST:
			Sfx.play(&"ritual_end", 0.0, global_position)
			_tell("El ritual se apaga…", UiKit.DIM)
	_redraw()
	changed.emit()
	_run.changed.emit()

var _shown: Step = Step.NONE


func _tell(text: String, color: Color) -> void:
	get_tree().call_group(&"service_listener", &"warn", text, color)


func _on_closed() -> void:
	_tell("¡Resiste 30 segundos!", _color)
	Fx.pulse(self, PulseFx.Kind.RING, global_position, RADIUS + 30.0, _color, 0.7, null, true)
	Fx.light(self, global_position, _color, 4.0, 0.8)
	CameraShake.shake(self, 0.5, global_position, 500.0)
	Sfx.play(&"ritual")


func _on_survived(fresh: bool) -> void:
	if _chest == null:
		_chest = RunChest.create(Vector2.ZERO, true)
		add_child(_chest)
	if not fresh:
		return
	_tell("¡Ritual superado!", UiKit.GOLD)
	Fx.pulse(self, PulseFx.Kind.LEVEL_UP, global_position, 90.0, _color, 2.0)
	Fx.pulse(self, PulseFx.Kind.RING, global_position, RADIUS + 40.0, UiKit.GOLD, 0.9, null, true)
	Fx.debris(self, global_position, &"gold", 40, Vector2.ZERO, 2.0, 30.0)
	CameraShake.shake(self, 0.4, global_position, 500.0)
	Sfx.play(&"fanfare", 0.0)
	SaveManager.profile.track(&"ritual")
	RunRewards.note(self, &"ritual")
	SaveManager.profile.add_run_xp(XP)


## Cada cual sujeta a su propio jugador: los de dentro no salen, los de fuera no entran.
func _hold_player() -> void:
	var player := PlayerController.local(self)
	if player == null or player.life_state == PlayerController.LifeState.DEAD:
		return
	var gap := player.global_position - global_position
	var far := gap.length()
	var edge := RADIUS - 7.0
	# Solo lo para un muro: un enemigo a su espalda no puede dejarlo fuera.
	var mask := player.collision_mask
	player.collision_mask = PhysicsLayers.WORLD
	if player.peer_id in inside:
		# Más lejos es que volvió al campamento.
		if far > edge and far < RADIUS + 60.0:
			player.move_and_collide(gap.normalized() * (edge - far))
			# Una roca en medio puede impedir la vuelta en línea recta: entonces, a donde estaba.
			if player.global_position.distance_to(global_position) > edge + 1.0 and _kept != Vector2.INF:
				player.global_position = _kept
		if player.global_position.distance_to(global_position) <= edge + 1.0:
			_kept = player.global_position
	elif far < RADIUS + 8.0 and far > RADIUS - 30.0:
		player.move_and_collide(gap.normalized() * (RADIUS + 8.0 - far))
	player.collision_mask = mask


# --- Dibujo -----------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if step == Step.NONE:
		return
	_time += delta
	# Solo se repinta si está a la vista.
	var camera := get_viewport().get_camera_2d()
	var near := camera != null and camera.get_screen_center_position().distance_to(global_position) < 460.0
	visible = near
	if near:
		_redraw()
		if not _told and step == Step.IDLE and camera.get_screen_center_position().distance_to(global_position) < 190.0:
			_told = true
			get_tree().call_group(&"service_listener", &"guide", &"ritual")


func _redraw() -> void:
	queue_redraw()
	if _wall != null:
		_wall.queue_redraw()


func _draw() -> void:
	if step == Step.NONE:
		return
	var tone := _color if step != Step.REST else Color("#7a7290")
	var power := 1.0 if step == Step.ACTIVE else 0.35 if step == Step.DONE else 0.55 + 0.15 * sin(_time * 2.0) + 0.4 * charge
	var spin := _time * (0.5 if step == Step.ACTIVE else 0.12 + charge)
	draw_circle(Vector2.ZERO, RADIUS, Color(0.10, 0.05, 0.20, 0.34 if step != Step.DONE else 0.15))
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 56, Color(0.09, 0.06, 0.12, 0.7), 5.0)
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 56, Color(tone, 0.45 * power + 0.15), 2.0)
	draw_arc(Vector2.ZERO, RADIUS - 9.0, 0.0, TAU, 56, Color(tone, 0.4 * power), 1.0)
	draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 30, Color(tone, 0.6 * power), 1.0)
	# Dos triángulos cruzados y ocho runas que giran.
	for side in 2:
		var star := PackedVector2Array()
		for i in 4:
			star.append(Vector2.from_angle(TAU * i / 3.0 + side * PI / 3.0 - spin * 0.4) * (RADIUS - 26.0))
		draw_polyline(star, Color(tone, 0.30 * power), 1.0)
	for i in 8:
		var at := (Vector2.from_angle(TAU * i / 8.0 + spin) * (RADIUS - 18.0)).round()
		for bit in 9:
			if (RUNES[i % RUNES.size()] >> bit) & 1:
				@warning_ignore("integer_division")
				draw_rect(Rect2(at + Vector2(bit % 3 - 1, bit / 3 - 1) * 3.0, Vector2.ONE * 3.0), Color(tone, 0.85 * power))
	if step == Step.IDLE and charge > 0.0:
		draw_arc(Vector2.ZERO, RADIUS - 4.0, -PI * 0.5, -PI * 0.5 + TAU * charge, 48, Color.WHITE, 3.0)
	elif step == Step.ACTIVE:
		draw_arc(Vector2.ZERO, RADIUS - 4.0, -PI * 0.5, -PI * 0.5 + TAU * left / SECONDS, 48, Color(1, 1, 1, 0.8), 3.0)
		var text := str(ceili(left))
		var wide := UiKit.TITLE_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
		draw_string(UiKit.TITLE_FONT, Vector2(-wide * 0.5, 16), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color(tone, 0.45))

## Dibujos de 3x3, un bit por punto.
const RUNES: Array[int] = [0b101010111, 0b010111101, 0b111010010, 0b110011110]


## Barrera de luz: cortinas alrededor del círculo cerrado, y una columna que se ve de lejos mientras espera.
func _draw_wall() -> void:
	if step == Step.IDLE:
		var clear := Color(_color, 0.0)
		var lit := Color(_color, 0.20 + 0.06 * sin(_time * 2.0) + 0.3 * charge)
		_wall.draw_polygon([Vector2(-13, -190), Vector2(13, -190), Vector2(17, 0), Vector2(-17, 0)], [clear, clear, lit, lit])
	if step != Step.ACTIVE:
		return
	const PARTS: int = 36
	for i in PARTS:
		var a := Vector2.from_angle(TAU * i / PARTS) * RADIUS
		var b := Vector2.from_angle(TAU * (i + 1) / PARTS) * RADIUS
		var high := 26.0 + 9.0 * sin(_time * 5.0 + i * 1.7)
		var lit := Color(_color, 0.42 + 0.12 * sin(_time * 7.0 + i))
		var clear := Color(_color, 0.0)
		_wall.draw_polygon([a - Vector2(0, high), b - Vector2(0, high), b, a], [clear, clear, lit, lit])
