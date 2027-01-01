class_name HarvestNode
extends Interactable
## Algo que se recoge en una incursión: tronco de éter, veta de ceniza o seta de fibra. El sitio lo decide el servidor;
## lo que da es de cada jugador, así nadie se lo quita a nadie.

const KINDS: Dictionary[StringName, Dictionary] = {
	&"wood": { "prop": &"node_wood", "prompt": "Talar", "sound": &"chop", "chips": &"bark", "light": Color("#8ff5e4") },
	&"ore": { "prop": &"node_ore", "prompt": "Picar", "sound": &"mine", "chips": &"stone", "light": Color("#ff7a2e") },
	&"solar": { "prop": &"node_solar", "prompt": "Extraer", "sound": &"mine", "chips": &"gold", "light": Color("#ffd45e") },
	&"fiber": { "prop": &"node_fiber", "prompt": "Recoger", "sound": &"pluck", "chips": &"leaf", "light": Color("#f29bc8") },
}
const HITS: int = 3

var kind: StringName = &"wood"

var _sprite: Sprite2D
var _struck: int = 0
var _time: float = randf() * 6.0


static func create(id: StringName, at: Vector2) -> HarvestNode:
	var node := HarvestNode.new()
	node.kind = id if KINDS.has(id) else &"wood"
	node.position = at
	return node


func _ready() -> void:
	super()
	var info := KINDS[kind]
	prompt = info.prompt
	hold_time = 1.1
	reach = 32.0
	_sprite = Sprite2D.new()
	var run := RunDirector.of(self)
	# Cada zona tiene su propio tronco, su veta y su seta; si no hay uno propio, el de siempre.
	var own := "res://assets/world/props/%s_%s.png" % [info.prop, run.biome_id if run != null and run.active else &""]
	_sprite.texture = load(own if ResourceLoader.exists(own) else "res://assets/world/props/%s.png" % info.prop)
	_sprite.offset.y = WorldProp.BELOW - _sprite.texture.get_height() / 2.0
	add_child(_sprite)
	var glow := Sprite2D.new()
	glow.texture = Fx.GLOW
	glow.material = Fx.GLOW_MATERIAL
	glow.position = Vector2(0, -12)
	glow.scale = Vector2.ONE * 0.6
	glow.modulate = Color(info.light, 0.5)
	add_child(glow)
	used.connect(_gather)


func _process(delta: float) -> void:
	_time += delta
	var player := PlayerController.local(self)
	var busy := player != null and player.interactable == self
	var step := int(player.interact_progress * (HITS + 0.5)) if busy else 0
	if step > _struck and step <= HITS:
		_strike(player)
	_struck = step
	_sprite.scale = _sprite.scale.lerp(Vector2.ONE, minf(1.0, delta * 12.0))
	queue_redraw()


func _strike(player: PlayerController) -> void:
	var info := KINDS[kind]
	player.visual.play_action(&"use")
	_sprite.scale = Vector2(1.14, 0.88)
	Fx.debris(self, global_position - Vector2(0, 6), info.chips, 7, player.global_position.direction_to(global_position), 1.0, 14.0)
	Sfx.play(info.sound, -2.0, global_position, randf_range(0.94, 1.08))


func _gather(player: PlayerController) -> void:
	enabled = false
	set_process(false)
	var source := RunDirector.of(self)
	var amount := maxi(1, roundi(randi_range(2, 3) * (source.loot_scale() if source != null else 1.0)))
	SaveManager.profile.add_material(kind, amount)
	SaveManager.profile.track(&"gather", amount)
	var info := EconomyManager.info(kind)
	FloatingText.spawn(player, global_position - Vector2(0, 34), "+%d %s" % [amount, info.name], FloatingText.Style.INFO, info.color)
	Fx.debris(self, global_position, KINDS[kind].chips, 20, Vector2.ZERO, 1.5, 18.0)
	Fx.light(self, global_position - Vector2(0, 10), KINDS[kind].light, 1.8, 0.5)
	Sfx.play(&"pick")
	var tween := create_tween()
	tween.tween_property(_sprite, ^"scale", Vector2(1.3, 0.2), 0.16)
	tween.parallel().tween_property(self, ^"modulate:a", 0.0, 0.3)
	tween.tween_callback(queue_free)


## Destello que gira encima: se distingue del adorno del mapa.
func _draw() -> void:
	draw_texture_rect(WorldProp.SHADOW, Rect2(-20, -6, 40, 15), false, Color(0, 0, 0.05, 0.36))
	var shine := fposmod(_time, 2.4)
	if shine < 0.5:
		var size := roundf(sin(shine / 0.5 * PI) * 4.0)
		var at := Vector2(sin(_time * 0.7) * 10.0, -22.0).round()
		draw_rect(Rect2(at - Vector2(size, 0), Vector2(size * 2.0 + 1.0, 1)), Color.WHITE)
		draw_rect(Rect2(at - Vector2(0, size), Vector2(1, size * 2.0 + 1.0)), Color.WHITE)
