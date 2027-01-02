class_name LairShift
extends Node
## La sala del jefe se transforma cuando se enfurece: la hierba se pudre, el bronce se pone al rojo, la arena se vuelve noche,
## el agua se hace abismo y la geoda se apaga. Solo cambia el dibujo del suelo, y solo cuesta mientras dura el duelo.

const SHADER: Shader = preload("res://fx/lair_shift.gdshader")
const HALF_TALL: float = 240.0
const GROW: float = 340.0
## ramp: del tono más oscuro al más claro. corner y el medio ancho van a juego con ARENA_N y ARENA_X de build_grove.py.
const LOOKS: Dictionary[StringName, Dictionary] = {
	&"grove": { "corner": 2.0, "ramp": ["#2f233d", "#412f54", "#583f6b", "#765687", "#aa7fb5"], "edge": "#c8e05a", "low": 0.16, "high": 0.52 },
	&"cinder": { "corner": 3.6, "ramp": ["#261519", "#542123", "#822d26", "#c14628", "#ff7530"], "edge": "#ff9a3d", "low": 0.07, "high": 0.52, "ember": 0.8 },
	&"dunes": { "corner": 2.1, "ramp": ["#222b51", "#303e6d", "#44588f", "#637db5", "#acc8f5"], "edge": "#8ff0dc", "low": 0.25, "high": 0.82 },
	&"sunken": { "corner": 2.3, "ramp": ["#101a30", "#162847", "#1e3a61", "#2d567f", "#68a8bd"], "edge": "#8fe8ff", "low": 0.18, "high": 0.66 },
	&"quartz": { "corner": 1.55, "ramp": ["#261a3f", "#3a265e", "#543484", "#7548ab", "#ba7ff0"], "edge": "#ff9fd0", "low": 0.3, "high": 0.9 },
	&"eclipse": { "corner": 2.0, "ramp": ["#0b0612", "#1c0f26", "#3a1630", "#7a2a38", "#ffb84a"], "edge": "#ffd76a", "low": 0.10, "high": 0.92, "ember": 0.85, "veins": 1.0 },
	&"mire": { "corner": 2.0, "ramp": ["#121a2a", "#24344a", "#3d5a6c", "#8a4c78", "#ffb0d0"], "edge": "#ff9cc4", "low": 0.08, "high": 0.80 },
	&"peaks": { "corner": 2.0, "ramp": ["#2a0c14", "#5c1620", "#8e2a30", "#c44a48", "#ffc8b4"], "edge": "#ff6a52", "low": 0.16, "high": 0.96 },
	&"court": { "corner": 2.0, "ramp": ["#1c0410", "#4a0a1a", "#8a1626", "#d83a38", "#ffe0b0"], "edge": "#ffd76a", "low": 0.18, "high": 0.97, "ember": 0.8, "veins": 1.0 },
}

var _ground: Sprite2D
var _paint: ShaderMaterial
var _radius: float = 0.0
var _most: float = 0.0


static func begin(run: RunDirector, at: Vector2) -> LairShift:
	var map := GameMap.of(run)
	if map == null or not LOOKS.has(run.biome_id) or map.has_node(^"LairShift"):
		return null
	var shift := LairShift.new()
	shift.name = "LairShift"
	shift._ground = map.get_node(^"Ground")
	shift._dress(LOOKS[run.biome_id], at, run.biome.lair_width)
	map.add_child(shift)
	return shift


func _dress(look: Dictionary, at: Vector2, wide: float) -> void:
	_paint = ShaderMaterial.new()
	_paint.shader = SHADER
	var ramp: PackedVector3Array = []
	for tone: String in look.ramp:
		var color := Color(tone)
		ramp.append(Vector3(color.r, color.g, color.b))
	var corner := _ground.position
	_most = wide * 2.0 + HALF_TALL
	for entry: Array in [[&"center", at - corner], [&"middle", RunDirector.LAIR - corner], [&"half_size", Vector2(wide, HALF_TALL)], [&"ramp", ramp],
			[&"edge", Color(look.edge)], [&"corner", look.corner], [&"low", look.low], [&"high", look.high], [&"ember", look.get("ember", 0.0)], [&"veins", look.get("veins", 0.0)]]:
		_paint.set_shader_parameter(entry[0], entry[1])
	_ground.material = _paint


func _process(delta: float) -> void:
	_radius = minf(_radius + GROW * delta * (0.6 + _radius / 260.0), _most)
	_paint.set_shader_parameter(&"radius", _radius)
	if _radius >= _most:
		set_process(false)


func _exit_tree() -> void:
	if is_instance_valid(_ground):
		_ground.material = null
