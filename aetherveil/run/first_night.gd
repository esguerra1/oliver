class_name FirstNight
extends Node
## La primera noche: el guion jugable con el que empieza quien entra por primera vez (Awakening). Despierta en la Arboleda, tres
## enemigos le enseñan a pegar, a esquivar y a usar su habilidad, purifica un monolito, escucha a un eco, ve al Coloso de lejos y
## el suelo cede. Aquí está qué pasa y cuándo; lo que se lee lo pinta FirstSteps con `lesson`.
## Solo ocurre a solas y en la partida propia: no hay nada que enviar.

## Toca enseñar esto (FirstSteps.LESSONS); vacío: ya lo sabe.
signal lesson(id: StringName)
## Una frase al aire: quién y qué.
signal told(who: String, text: String)
## Mirar sin jugar: bandas y fuera botones.
signal watch(on: bool)
## El suelo se ha abierto: telón.
signal fell

enum Beat { SLEEP, WALK, HIT, DODGE, SKILL, STONE, CARD, ECHO, RUN, FALL }

const MAP: StringName = &"grove"
## De la laguna a las ruinas, y de ahí a la senda rota: el trozo más bonito de la Arboleda, sin desvíos.
const START := Vector2(330, -92)
const FOES: Array[Dictionary] = [
	{ "beat": Beat.HIT, "kind": &"sporeling", "at": Vector2(190, -98), "from": 300.0 },
	{ "beat": Beat.DODGE, "kind": &"sapro_beast", "at": Vector2(15, -95), "from": 150.0 },
	{ "beat": Beat.SKILL, "kind": &"thorn_shaman", "at": Vector2(-190, -98), "from": -30.0 },
]
const MONOLITH: StringName = &"spore"
const WAVES: Array = [[&"sporeling", &"sporeling"], [&"sporeling", &"thorn_shaman", &"sporeling"]]
const ECHO_AT := Vector2(-425, -92)
const CRACKS: Array[Vector2] = [Vector2(-400, -262), Vector2(-210, -318), Vector2(-70, -326)]
## El suelo cede al subir de aquí, y se abre del todo al llegar allí.
const RUN_FROM: float = -212.0
const EDGE: float = -95.0
const SLEEPER := Vector2(0, -735)
## Dónde despierta al caer: a los pies de Lyra.
const AWAKE_AT := Vector2(-270, -140)
## Aquí un golpe duele más que en ninguna parte: quien ignora un aviso lo nota. A cambio, no se puede perder.
const STING: float = 1.8
## El de la esquiva aguanta más: que dé tiempo a verle dos avisos.
const STURDY: float = 1.5
const RISE_AGAIN: float = 1.8
## De noche, pero se ve todo.
const HOUR: float = 0.845
## Botones que aún no se han enseñado, por momento.
const LATER: Array[StringName] = [&"skill_1", &"skill_2", &"race_skill", &"ultimate", &"swap_weapon", &"use_consumable_1", &"use_consumable_2", &"use_consumable_3", &"use_consumable_4"]
const SKILLS: Array[StringName] = [&"skill_1", &"skill_2", &"race_skill"]

var on: bool = false
var beat: Beat = Beat.SLEEP

var _arena: Arena
var _foe: Enemy
var _from: Vector2
var _walked: float = 0.0
var _down: float = 0.0
var _hour: float = -1.0
var _dealt: bool = false
var _heard: bool = false


func _init(arena: Arena) -> void:
	_arena = arena


func _ready() -> void:
	# Llega un amigo a mitad: la noche se deja y se juega juntos.
	multiplayer.peer_connected.connect(func(_id: int) -> void:
		if on and multiplayer.is_server():
			leave(Awakening.Stage.FORGE))


## ¿Le toca vivirla? En su propia partida y sin nadie más.
func due(map_id: StringName) -> bool:
	return map_id == MAP and multiplayer.is_server() and multiplayer.get_peers().is_empty() and Awakening.dreaming(SaveManager.profile)


func begin(map: GameMap) -> void:
	on = true
	beat = Beat.SLEEP
	_foe = null
	_walked = 0.0
	_down = 0.0
	_dealt = false
	_heard = false
	map.landmarks = map.landmarks.duplicate()
	map.landmarks[&"camp"] = START
	_hour = DayCycle.forced
	DayCycle.forced = HOUR


func end() -> void:
	if not on:
		return
	on = false
	watch.emit(false)
	DayCycle.forced = _hour


func _exit_tree() -> void:
	end()


## Ya ha abierto los ojos.
func wake_up() -> void:
	if not on or beat != Beat.SLEEP:
		return
	Awakening.reach(SaveManager.profile, Awakening.Stage.NIGHT)
	var me := PlayerController.local(self)
	_from = me.global_position
	me.visual.play_action(&"get_up", 0.6)
	_go(Beat.WALK, &"walk")


## «Ya sé jugar»: directo a la plaza, con todo abierto.
func skip() -> void:
	leave(Awakening.Stage.ALL)


## Se acaba antes de tiempo, y a la plaza.
func leave(stage: Awakening.Stage) -> void:
	lesson.emit(&"")
	beat = Beat.FALL
	Awakening.reach(SaveManager.profile, stage)
	RunTally.result = ""
	_arena.travel(&"hub")


## ¿Ese botón todavía no se enseña?
func hides(action: StringName) -> bool:
	return on and action in LATER and not (beat >= Beat.SKILL and action in SKILLS)


func objective() -> String:
	match beat:
		Beat.HIT, Beat.DODGE, Beat.SKILL: return "Vence al eco" if _facing() else "Sigue el camino"
		Beat.STONE: return "Purifica el %s" % _arena.run.biome.monoliths[MONOLITH].name
		Beat.CARD: return "Elige una reliquia"
		Beat.ECHO: return "Sigue el camino" if _heard else "Escucha al eco"
		Beat.RUN: return "¡Sube por la senda!"
	return "Sigue el camino"


func next_spot() -> Vector2:
	match beat:
		Beat.HIT, Beat.DODGE, Beat.SKILL:
			if _facing():
				return _foe.global_position
		Beat.STONE: return _arena.run.biome.monoliths[MONOLITH].at + Vector2(0, 14)
		Beat.CARD: return ECHO_AT
		Beat.ECHO: return CRACKS[0] if _heard else ECHO_AT
		Beat.RUN: return CRACKS[-1]
	return Vector2(_arena.run.biome.monoliths[MONOLITH].at.x, START.y)


func _physics_process(delta: float) -> void:
	var me := PlayerController.local(self) if on else null
	if me == null or beat in [Beat.SLEEP, Beat.FALL]:
		return
	if _pick_up(me, delta):
		return
	match beat:
		Beat.WALK:
			_walked = maxf(_walked, me.global_position.distance_to(_from))
			if _walked > 46.0:
				_meet(0)
		Beat.HIT, Beat.DODGE, Beat.SKILL:
			_teach_with(me)
		Beat.STONE:
			if _arena.run.channeling != &"":
				lesson.emit(&"")
		Beat.CARD:
			if _dealt and _arena.relics.cards.is_empty():
				_go(Beat.ECHO)
				_call_echo()
		Beat.ECHO:
			if me.global_position.y < RUN_FROM:
				_crack(me)
		Beat.RUN:
			if me.global_position.x > EDGE:
				_drop(me)


func _go(next: Beat, teach: StringName = &"") -> void:
	beat = next
	lesson.emit(teach)
	_arena.run.changed.emit()


## Caer no cuenta: se levanta donde estaba, con la vida entera.
func _pick_up(me: PlayerController, delta: float) -> bool:
	if me.life_state == PlayerController.LifeState.ALIVE:
		_down = 0.0
		return false
	_down += delta
	if _down > RISE_AGAIN:
		_down = 0.0
		me.server_respawn(me.global_position, 1.0)
		told.emit("", "Aún no.")
	return true


## ¿Hay alguien delante?
func _facing() -> bool:
	return is_instance_valid(_foe) and _foe.is_alive()


# --- Los tres que enseñan ------------------------------------------------------------------------------

func _meet(i: int) -> void:
	_foe = null
	_go(FOES[i].beat)


func _teach_with(me: PlayerController) -> void:
	var i := FOES.find_custom(func(info: Dictionary) -> bool: return info.beat == beat)
	if _foe == null:
		if me.global_position.x < float(FOES[i].from):
			_foe = EnemySpawner.of(self).spawn_enemy(FOES[i].kind, FOES[i].at, false, 0.9)
			_foe.damage_scale *= STING
			if beat == Beat.DODGE:
				_foe.max_health *= STURDY
				_foe.health = _foe.max_health
			_arena.run.changed.emit()
			lesson.emit([&"hit", &"dodge", &"skill"][i])
		return
	if _facing():
		return
	# Entre uno y otro se respira.
	me.heal(me.max_health(), false)
	if i + 1 < FOES.size():
		_meet(i + 1)
	else:
		_go(Beat.STONE, &"stone")
		_arena.run.changed.emit()


# --- Monolito, carta y eco ------------------------------------------------------------------------------

## RunDirector: se ha purificado.
func purified() -> void:
	var me := PlayerController.local(self)
	me.heal(me.max_health(), false)
	_go(Beat.CARD)
	# Primero el estallido y el nivel nuevo; la carta, cuando ya se pueden leer.
	await get_tree().create_timer(2.2).timeout
	if on and beat == Beat.CARD:
		_arena.relics.earn(Relics.need(0))
		_dealt = true


func _call_echo() -> void:
	var waiting := Memories.waiting(SaveManager.profile, MAP)
	if waiting.is_empty():
		return
	var echo := MemoryEcho.create(MAP, waiting[0], ECHO_AT)
	echo.used.connect(func(_player: PlayerController) -> void:
		_heard = true
		_arena.run.changed.emit())
	_arena.run.add_child(echo)
	Fx.arrive(echo, MemoryEcho.LIGHT)
	Sfx.play(&"rune", -4.0, ECHO_AT)


# --- El Coloso y la caída -------------------------------------------------------------------------------

func _crack(me: PlayerController) -> void:
	_go(Beat.RUN)
	_arena.route.collapse(CRACKS, me.global_position)


## La cámara sube hasta el Santuario: algo enorme abre los ojos. Y el suelo no aguanta más.
func _drop(me: PlayerController) -> void:
	_go(Beat.FALL)
	_arena.enemies.clear()
	_arena.route.hold()
	var camera := me.camera
	watch.emit(true)
	me.shelter(9.0)
	var sleeper := _sleeper()
	camera.held = true
	Sfx.music(&"")
	Sfx.play(&"rumble", -2.0)
	var pan := create_tween()
	pan.tween_property(camera, ^"global_position", SLEEPER - Vector2(0, 44), 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(1.7).timeout
	if not is_instance_valid(me) or not on:
		return
	sleeper.play(&"roar", 1.3)
	Sfx.play(&"moss_colossus_roar")
	CameraShake.shake(self, 1.0)
	Fx.pulse(self, PulseFx.Kind.RING, SLEEPER, 170.0, Color("#cbe04a"), 0.9)
	await get_tree().create_timer(1.5).timeout
	if not is_instance_valid(me) or not on:
		return
	var back := create_tween()
	back.tween_property(camera, ^"global_position", me.global_position, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await back.finished
	if not is_instance_valid(me) or not on:
		return
	_open_ground(me)
	await get_tree().create_timer(0.55).timeout
	fell.emit()
	await get_tree().create_timer(0.55).timeout
	if not is_instance_valid(me) or not on:
		return
	me.visual.position = Vector2.ZERO
	me.visual.scale = Vector2.ONE
	me.visual.rotation = 0.0
	me.visual.modulate = Color.WHITE
	watch.emit(false)
	camera.held = false
	RunTally.result = ""
	Awakening.reach(SaveManager.profile, Awakening.Stage.FORGE)
	SaveManager.save_soon()
	_arena.drop(&"hub", AWAKE_AT)


func _sleeper() -> BossVisual:
	var scene := (load(EnemySpawner.BOSSES["moss_colossus"]) as PackedScene).instantiate()
	var visual: BossVisual = scene.get_node(^"Visual")
	scene.remove_child(visual)
	scene.free()
	visual.position = SLEEPER
	_arena.props.add_child(visual)
	visual.setup(EnemyData.DB[&"moss_colossus"], 1.0)
	visual.facing = Vector2.DOWN
	return visual


func _open_ground(me: PlayerController) -> void:
	var at := me.global_position
	CameraShake.shake(self, 1.0)
	Sfx.play(&"break", 0.0, at, 0.6)
	Sfx.play(&"gate", 0.0)
	var hole := Chasm.new()
	hole.position = at + Vector2(0, 4)
	_arena.run.add_child(hole)
	for i in 10:
		Fx.debris(self, at + Vector2.from_angle(TAU * i / 10.0) * Vector2(40, 18), &"stone", 7, Vector2.ZERO, 1.6, 16.0)
	var tween := me.create_tween().set_parallel().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(me.visual, ^"position", Vector2(0, 46), 0.6).set_delay(0.12)
	tween.tween_property(me.visual, ^"scale", Vector2(0.35, 0.35), 0.6).set_delay(0.12)
	tween.tween_property(me.visual, ^"rotation", 2.4, 0.6).set_delay(0.12)
	tween.tween_property(me.visual, ^"modulate", Color(0.25, 0.2, 0.45), 0.6).set_delay(0.12)


## La grieta que se lo traga: crece a saltos, con el borde quebrado.
class Chasm extends Node2D:
	const WIDE := Vector2(74, 30)
	var _time: float = 0.0
	var _rim: PackedFloat32Array = []

	func _ready() -> void:
		z_index = -1
		for i in 26:
			_rim.append(randf_range(0.78, 1.12))

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var size := ease(minf(_time / 0.3, 1.0), 0.4)
		for ring: Array in [[1.0, Color("#6b5d58")], [0.93, Color("#2c2233")], [0.8, Color("#171021")], [0.55, Color("#0b0714")]]:
			var points := PackedVector2Array()
			for i in _rim.size():
				points.append((Vector2.from_angle(TAU * i / _rim.size()) * WIDE * _rim[i] * size * float(ring[0]) + Vector2(0, (1.0 - float(ring[0])) * 10.0)).round())
			draw_colored_polygon(points, ring[1])
