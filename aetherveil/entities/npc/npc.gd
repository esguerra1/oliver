class_name Npc
extends Interactable
## Habitante del hub: respira, mira a quien se acerca y ofrece un servicio.

@export var display_name: String = ""
## Oficio, bajo el nombre, e icono que flota encima.
@export var title: String = ""
@export var icon: StringName = &""
@export var race_id: StringName = &"mycelid"
## Rasgo, colores y accesorio (véase Appearance); vacío, el de su raza.
@export var appearance: Dictionary = {}
## Cada habitante, con su propio diseño aunque comparta raza con otro.
const STYLES: Dictionary[StringName, Dictionary] = {
	&"forge": { "traitStyle": 2, "accessory": 1 }, &"tavern": { "traitStyle": 2, "accessory": 4, "eyeStyle": 2 }, &"bazaar": { "traitStyle": 2, "eyeStyle": 1, "accessory": 4 },
	&"contracts": { "traitStyle": 2, "accessory": 3 }, &"training": { "traitStyle": 1, "accessory": 2 }, &"travel": { "traitStyle": 3, "eyeStyle": 2 }, &"shop": { "traitStyle": 3, "accessory": 3 },
}
## Clip de reposo: &"idle", &"sit"...
@export var pose: StringName = &"idle"

var _greeted: bool = false
## Saluda de viva voz una vez por visita, y nunca dos vecinos a la vez.
var _spoke: bool = false
static var _last_talk: int = -10000
const TALK_GAP: int = 7000
var _fidget: float = 5.0
## Gestos de cada oficio mientras nadie le habla.
const HABITS: Dictionary[StringName, Array] = {
	&"forge": [&"use", &"use", &"shout"], &"tavern": [&"use", &"drink"], &"bazaar": [&"use", &"spin"], &"contracts": [&"use", &"pickup"], &"training": [&"shout", &"spin"], &"travel": [&"use", &"drink"],
}

@onready var visual: CharacterVisual = $Visual


func _ready() -> void:
	super()
	visual.set_race(race_id, appearance if not appearance.is_empty() else STYLES.get(service, {}))
	visual.set_state(pose)
	prompt = "Hablar con %s" % display_name
	var plate := NpcPlate.new()
	plate.title = display_name
	plate.role = title
	plate.icon = icon
	add_child(plate)
	_fidget = randf_range(3.0, 9.0)


func _process(delta: float) -> void:
	_fidget -= delta
	if _fidget <= 0.0:
		_fidget = randf_range(4.0, 10.0)
		var habit: StringName = HABITS.get(service, [&"use"]).pick_random()
		if not _greeted and visual.CLIPS.has(habit):
			visual.play_action(habit)
			if service == &"forge":
				Fx.debris(self, global_position + Vector2(8, -12), &"spark", 6, Vector2.RIGHT, 0.7, 10.0)
	var player := PlayerController.local(self)
	var near := player != null and player.global_position.distance_to(global_position) < 80.0
	visual.facing = global_position.direction_to(player.global_position) if near else Vector2.DOWN
	if near and not _greeted:
		visual.play_action(&"wave")
		_talk()
		get_tree().create_timer(1.2).timeout.connect(func() -> void:
			if is_inside_tree() and visual.current_action() == &"wave":
				visual.play_action(&"use"))
	_greeted = near


func _talk() -> void:
	var line := VoiceLines.greeting(service)
	var news := HubTalk.next(SaveManager.profile, service)
	if not news.is_empty():
		line = news.id
	if _spoke or line == &"" or Time.get_ticks_msec() - _last_talk < TALK_GAP:
		return
	_spoke = true
	_last_talk = Time.get_ticks_msec()
	Sfx.voice(line, global_position)
	SpeechBubble.say(self, VoiceLines.text(line) if news.is_empty() else String(news.text), &"local", false)
	if not news.is_empty():
		SaveManager.profile.said[line] = 1
		SaveManager.mark_dirty()


func use(player: PlayerController) -> void:
	visual.play_action(&"use")
	super(player)
