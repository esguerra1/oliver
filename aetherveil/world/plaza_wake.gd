class_name PlazaWake
extends Node
## La plaza que despierta: qué luces están encendidas y qué vecinos han llegado para este jugador (Awakening). Es de cada pantalla:
## nadie más lo ve ni hay nada que enviar.

## Cada rincón se enciende en su etapa; lo que no cae en ninguno, al vencer al Coloso. [centro, radio, etapa]
const CORNERS: Array[Array] = [
	[Vector2(0, 36), 30.0, Awakening.Stage.FORGE], [Vector2(-330, -160), 110.0, Awakening.Stage.FORGE],
	[Vector2(-392, 80), 130.0, Awakening.Stage.TABLE], [Vector2(-394, 380), 150.0, Awakening.Stage.HUNT], [Vector2(0, -180), 130.0, Awakening.Stage.HUNT],
]
## Píxeles por segundo a los que corre la luz desde donde nace.
const SPREAD: float = 420.0
const SOURCES: Dictionary[Awakening.Stage, Vector2] = { Awakening.Stage.TABLE: Vector2(-410, 90), Awakening.Stage.HUNT: Vector2(-372, 354), Awakening.Stage.LIGHT: Vector2(0, -200) }
const GLOOM_SPEED: float = 0.32

var _props: Node
var _gloom: float = 0.0
## Hasta qué etapa se ve encendida.
var _shown: Awakening.Stage = Awakening.Stage.ALL


func setup(map: GameMap, props: Node) -> void:
	_props = props if map.map_id == &"hub" else null
	if _props == null:
		return
	var profile := SaveManager.profile
	_shown = profile.wake
	# Recién vencido el Coloso se llega a oscuras, y entonces se enciende.
	if Awakening.celebrating:
		_shown = Awakening.Stage.HUNT
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			if is_instance_valid(props) and _props == props:
				_light(Awakening.Stage.LIGHT))
	for prop in _lamps():
		prop.set_lit(1.0 if _stage_of(prop) <= _shown else 0.0)
	_gloom = Awakening.GLOOM.get(_shown, 0.0)
	_gather(_shown)


func _ready() -> void:
	SaveManager.profile.woke.connect(func(stage: Awakening.Stage) -> void:
		if is_instance_valid(_props) and _props.is_inside_tree():
			_light(stage))


## Penumbra de la plaza ahora (RunRoute la suma a la del recorrido).
func gloom(delta: float) -> float:
	if not is_instance_valid(_props):
		return 0.0
	_gloom = move_toward(_gloom, Awakening.GLOOM.get(_shown, 0.0), delta * GLOOM_SPEED)
	return _gloom


func _lamps() -> Array[WorldProp]:
	var out: Array[WorldProp] = []
	for node in _props.get_children():
		if node is WorldProp and node.glows():
			out.append(node)
	return out


func _stage_of(prop: WorldProp) -> Awakening.Stage:
	for corner in CORNERS:
		if prop.position.distance_to(corner[0]) < float(corner[1]):
			return corner[2]
	return Awakening.Stage.LIGHT


## Enciende lo de esa etapa en oleada, y trae a quien llegue con ella.
func _light(stage: Awakening.Stage) -> void:
	_shown = stage
	_gather(stage)
	var source: Vector2 = SOURCES.get(stage, Vector2.ZERO)
	var late := _lamps().filter(func(prop: WorldProp) -> bool: return not prop.is_lit() and _stage_of(prop) <= stage)
	if late.is_empty():
		return
	Sfx.play(&"purify" if stage == Awakening.Stage.LIGHT else &"rune", -2.0)
	if stage == Awakening.Stage.LIGHT:
		Fx.pulse(_props, PulseFx.Kind.RING, source, 700.0, Color("#ffe2a0"), 1.6, null, true)
	for prop: WorldProp in late:
		var tween := prop.create_tween()
		tween.tween_interval(prop.position.distance_to(source) / SPREAD)
		tween.tween_callback(func() -> void:
			Fx.debris(prop, prop.global_position - Vector2(0, 24), &"spark", 8, Vector2.ZERO, 0.9, 16.0)
			Sfx.play(&"orb", -8.0, prop.global_position, randf_range(0.8, 1.1)))
		tween.tween_method(prop.set_lit, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Vecinos: quien aún no ha llegado ni se ve ni se le puede hablar.
func _gather(stage: Awakening.Stage) -> void:
	for node in _props.get_children():
		if node is Npc:
			_place(node, stage >= Awakening.ARRIVES.get(node.service, Awakening.Stage.NEW))
		elif node is Townsfolk:
			node.visible = stage >= Awakening.Stage.LIGHT
		elif node is ArcaneRing:
			node.set_power(1.0 if stage >= Awakening.Stage.LIGHT else 0.35)


func _place(node: Node2D, here: bool) -> void:
	var comes := here and not node.visible and node is Npc
	node.visible = here
	if comes:
		Fx.arrive(node, Color("#b9a4ff"))
	if node is Interactable:
		node.enabled = here
