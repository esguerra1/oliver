class_name Remnant
extends Interactable
## Tu rastro: al caer del todo se queda donde moriste una parte de tu ámbar, nunca todo. Vuelve a por él y es tuyo otra vez; si caes antes
## de recogerlo, el viejo se pierde. Es de cada jugador: nadie más lo ve ni hay nada que enviar.

## Parte del ámbar que se queda, con tope: como mucho lo de media incursión de tu nivel. Quien ahorra no lo pierde todo por jugar.
const SHARE: float = 0.2
const MOST: float = 500.0
const LEAST: int = 20
const GROUP_NAME: StringName = &"remnant"
const COLOR := Color("#ffc84a")

var amount: int = 0
var _time: float = randf() * 6.0


## Lo que perdería ahora mismo. Nada mientras aprende a jugar.
static func toll(profile: PlayerProfile) -> int:
	if profile.wake < Awakening.Stage.LIGHT:
		return 0
	var lost := int(minf(profile.currencies[EconomyManager.AMBER] * SHARE, MOST * EconomyManager.level_worth(profile.level)))
	return lost if lost >= LEAST else 0


## Ha caído aquí. Devuelve cuánto deja.
static func leave(run: RunDirector, at: Vector2) -> int:
	var profile := SaveManager.profile
	profile.remnant = {}
	for node in run.find_children("*", "Remnant", false, false):
		node.queue_free()
	var lost := toll(profile)
	if lost > 0 and EconomyManager.spend({ EconomyManager.AMBER: lost }):
		profile.remnant = { "biome": String(run.biome_id), "amount": lost, "x": roundf(at.x), "y": roundf(at.y) }
		run.add_child(_create(at, lost))
	return lost


## Al entrar en la zona donde está.
static func place(run: RunDirector) -> void:
	var left: Dictionary = SaveManager.profile.remnant
	if not left.is_empty() and StringName(str(left.biome)) == run.biome_id:
		run.add_child(_create(Vector2(left.x, left.y), left.amount))


static func read(raw: Variant) -> Dictionary:
	if raw is Dictionary and Biomes.ALL.has(StringName(str(raw.get("biome", "")))) and int(raw.get("amount", 0)) > 0:
		return { "biome": str(raw.biome), "amount": mini(int(raw.amount), int(MOST * EconomyManager.level_worth(PlayerProfile.MAX_LEVEL))), "x": float(raw.get("x", 0.0)), "y": float(raw.get("y", 0.0)) }
	return {}


static func _create(at: Vector2, lost: int) -> Remnant:
	var mark := Remnant.new()
	mark.position = at
	mark.amount = lost
	return mark


func _ready() -> void:
	super()
	add_to_group(GROUP_NAME)
	prompt = "Recuperar %d de ámbar" % amount
	reach = 36.0
	used.connect(_take)
	# Luz propia: de noche y con tormenta se tiene que ver desde lejos.
	for glow: Array in [[Vector2(0, -6), Vector2(1.3, 0.8), 0.8], [Vector2(0, -44), Vector2(0.28, 2.6), 0.9]]:
		var light := Sprite2D.new()
		light.texture = Fx.GLOW
		light.material = Fx.GLOW_MATERIAL
		light.position = glow[0]
		light.scale = glow[1]
		light.modulate = Color(COLOR, glow[2])
		light.show_behind_parent = true
		add_child(light)


func _take(player: PlayerController) -> void:
	enabled = false
	SaveManager.profile.remnant = {}
	EconomyManager.add(EconomyManager.AMBER, amount)
	player.notice.emit("Recuperas lo tuyo: %d de ámbar" % amount)
	Sfx.play(&"money", 0.0)
	Fx.pulse(self, PulseFx.Kind.RING, global_position, 44.0, COLOR, 0.7)
	Fx.debris(self, global_position - Vector2(0, 10), &"gold", 20, Vector2.ZERO, 1.3, 24.0)
	var tween := create_tween()
	tween.tween_property(self, ^"modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	_time += delta
	# Deshace el tinte de la hora y del clima.
	var tint := WeatherManager.tint * WeatherManager.ambient_tint
	self_modulate = Color(1.0 / maxf(tint.r, 0.2), 1.0 / maxf(tint.g, 0.2), 1.0 / maxf(tint.b, 0.2))
	queue_redraw()


## Una brasa dorada en el suelo, con un hilo de luz que se ve de lejos.
func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.42))
	draw_circle(Vector2.ZERO, 15.0, Color(COLOR, 0.16))
	draw_arc(Vector2.ZERO, 15.0 + sin(_time * 2.2) * 1.5, 0.0, TAU, 28, Color(COLOR, 0.75), 1.0)
	draw_set_transform(Vector2.ZERO)
	for i in 6:
		draw_rect(Rect2(-1.0, -12.0 - i * 9.0, 2.0, 9.0), Color(COLOR, 0.5 * (1.0 - i / 6.0) * (0.8 + 0.2 * sin(_time * 3.0 - i))))
	draw_circle(Vector2(0, -7.0 + sin(_time * 2.0) * 2.0).round(), 4.0, Color(COLOR.darkened(0.3), 0.95))
	draw_circle(Vector2(0, -7.0 + sin(_time * 2.0) * 2.0).round(), 2.5, COLOR.lightened(0.5))
	for i in 5:
		var t := fposmod(_time * 0.4 + i * 0.2, 1.0)
		draw_rect(Rect2(Vector2(sin(i * 2.4 + _time) * 11.0, -t * 34.0).round(), Vector2.ONE), Color(COLOR.lightened(0.3), 1.0 - t))
