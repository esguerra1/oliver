class_name MemoryEcho
extends Interactable
## Un eco quieto (Memories): una silueta de luz que repite un gesto. Al tocarla cuenta su recuerdo y se va. Es de cada jugador:
## nadie más la ve ni hay nada que enviar.

const LIGHT := Color("#8ff5e4")
const SHADE := Color("#e5b979")
## Quien fue borrado no tiene ni cara.
const SHADOW := Color("#1d1233")

var place: StringName
var memory: Dictionary

var _body: CharacterVisual
var _time: float = randf() * 6.0
var _tone: Color = LIGHT


static func create(p_place: StringName, p_memory: Dictionary, at: Vector2) -> MemoryEcho:
	var echo := MemoryEcho.new()
	echo.place = p_place
	echo.memory = p_memory
	echo.position = at
	return echo


func _ready() -> void:
	super()
	add_to_group(&"memory_echo")
	prompt = "Escuchar"
	reach = 40.0
	hold_time = 0.0
	_tone = SHADE if memory.get("shade", false) else LIGHT
	var glow := Sprite2D.new()
	glow.texture = Fx.GLOW
	glow.material = Fx.GLOW_MATERIAL
	glow.position = Vector2(0, -20)
	glow.scale = Vector2.ONE * 1.1
	glow.modulate = Color(_tone, 0.55)
	add_child(glow)
	_body = CharacterVisual.person(memory.body) if PeopleFrames.SIZE.has(memory.body) else CharacterVisual.portrait(memory.body)
	add_child(_body)
	_body.set_state(memory.pose if (_body.CLIPS[memory.pose] as CharacterVisual.Clip).loop else &"idle")
	used.connect(_tell)


func _process(delta: float) -> void:
	_time += delta
	# Tiembla como una llama: se ve que no está del todo aquí.
	var paint := SHADOW if memory.get("shade", false) else LIGHT * 1.15
	_body.modulate = Color(paint, 0.74 + 0.12 * sin(_time * 2.3) + (0.1 if sin(_time * 17.0) > 0.93 else 0.0))
	if enabled and fposmod(_time, 2.6) < delta and not (_body.CLIPS[memory.pose] as CharacterVisual.Clip).loop:
		_body.play_action(memory.pose)
	queue_redraw()


func _tell(_player: PlayerController) -> void:
	enabled = false
	var prize := Memories.keep(SaveManager.profile, place, memory)
	Sfx.play(&"rune", -4.0)
	Sfx.hush_voice()
	Sfx.voice(Memories.voice(memory))
	get_tree().call_group(&"service_listener", &"remember", place, memory, prize)
	Fx.pulse(self, PulseFx.Kind.RING, global_position, 46.0, _tone, 0.8)
	Fx.debris(self, global_position - Vector2(0, 14), &"ether", 16, Vector2.ZERO, 1.0, 30.0)
	var tween := create_tween()
	tween.tween_interval(3.2)
	tween.tween_property(self, ^"modulate:a", 0.0, 1.6)
	tween.tween_callback(queue_free)


## Círculo de luz en el suelo y motas que suben.
func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.42))
	draw_arc(Vector2.ZERO, 17.0 + sin(_time * 2.0) * 1.5, 0.0, TAU, 32, Color(_tone, 0.5), 1.0)
	draw_set_transform(Vector2.ZERO)
	for i in 5:
		var t := fposmod(_time * 0.32 + i * 0.2, 1.0)
		draw_rect(Rect2(Vector2(sin(i * 2.4 + _time * 0.6) * 15.0, -t * 52.0).round(), Vector2.ONE * (2.0 if i % 2 == 0 else 1.0)), Color(_tone, sin(t * PI) * 0.9))
