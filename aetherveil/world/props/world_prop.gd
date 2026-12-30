@tool
class_name WorldProp
extends StaticBody2D
## Un objeto del escenario. Basta elegir `kind` en el inspector: imagen, colisión, sombra, viento y luz salen de KINDS.
## El origen es la base del objeto, así el orden por Y es correcto.

const FOLDER := "res://assets/world/props/%s.png"
## Píxeles vacíos bajo la base en cada imagen (BELOW en tools/world/build_props.py).
const BELOW: float = 26.0
const SWAY: ShaderMaterial = preload("res://world/shaders/wind_sway.tres")
const GLOW: Texture2D = preload("res://assets/world/glow.png")
const GLOW_MATERIAL: CanvasItemMaterial = preload("res://world/shaders/glow.tres")
## Los objetos altos se vuelven translúcidos cuando tapan al jugador (ver GameMap).
const TALL_GROUP: StringName = &"tall_props"

## radius: colisión (0 = se atraviesa). shadow: radio de la sombra. glow/at/size: luz.
const KINDS: Dictionary[StringName, Dictionary] = {
	&"tree_a": { "radius": 7.0, "shadow": 24.0, "sway": true, "tall": true },
	&"tree_b": { "radius": 7.0, "shadow": 22.0, "sway": true, "tall": true },
	&"tree_coral": { "radius": 7.0, "shadow": 23.0, "sway": true, "tall": true },
	&"tree_violet": { "radius": 7.0, "shadow": 24.0, "sway": true, "tall": true },
	&"pine": { "radius": 7.0, "shadow": 18.0, "sway": true, "tall": true },
	&"pine_frost": { "radius": 7.0, "shadow": 18.0, "sway": true, "tall": true },
	&"great_tree": { "radius": 58.0, "shadow": 90.0, "glow": Color("#3fd0c9"), "at": Vector2(0, -52), "size": 2.4 },
	&"bush": { "shadow": 13.0, "sway": true },
	&"bush_flower": { "shadow": 13.0, "sway": true },
	&"bush_frost": { "shadow": 13.0, "sway": true },
	&"bush_violet": { "shadow": 13.0, "sway": true },
	&"fern": { "shadow": 9.0, "sway": true },
	&"reeds": { "sway": true },
	&"mushroom_big": { "radius": 8.0, "shadow": 14.0, "tall": true, "glow": Color("#c25fa8"), "at": Vector2(0, -34), "size": 0.9 },
	&"mushroom_small": { "shadow": 7.0, "glow": Color("#8c3a86"), "at": Vector2(0, -8), "size": 0.45 },
	&"rock_a": { "radius": 13.0, "shadow": 18.0 },
	&"rock_b": { "radius": 7.0, "shadow": 10.0 },
	&"rock_big": { "radius": 22.0, "shadow": 30.0 },
	&"crystal": { "radius": 8.0, "shadow": 12.0, "glow": Color("#3fd0c9"), "at": Vector2(0, -16), "size": 0.95 },
	&"crystal_aether": { "radius": 8.0, "shadow": 12.0, "glow": Color("#8d63e8"), "at": Vector2(0, -16), "size": 0.95 },
	&"pillar": { "radius": 12.0, "shadow": 17.0, "tall": true },
	&"pillar_broken": { "radius": 12.0, "shadow": 17.0 },
	&"wall": { "radius": 11.0, "length": 24.0, "shadow": 0.0 },
	&"monolith_spore": { "radius": 19.0, "shadow": 26.0, "tall": true, "glow": Color("#c25fa8"), "at": Vector2(0, -52), "size": 1.3 },
	&"monolith_frost": { "radius": 19.0, "shadow": 26.0, "tall": true, "glow": Color("#3fd0c9"), "at": Vector2(0, -52), "size": 1.3 },
	&"lantern": { "radius": 3.0, "shadow": 6.0, "glow": Color("#f0953e"), "at": Vector2(9, -28), "size": 1.3 },
	&"campfire": { "radius": 11.0, "shadow": 14.0, "glow": Color("#f0953e"), "at": Vector2(0, -8), "size": 1.9 },
	&"tent": { "radius": 19.0, "shadow": 28.0 },
	&"crate": { "radius": 9.0, "shadow": 12.0 },
	&"furnace": { "radius": 20.0, "shadow": 28.0, "tall": true, "glow": Color("#f0953e"), "at": Vector2(0, -12), "size": 1.7 },
	&"anvil": { "radius": 10.0, "shadow": 14.0 },
	&"board": { "radius": 7.0, "length": 20.0, "shadow": 0.0, "tall": true },
	&"barrel": { "radius": 9.0, "shadow": 12.0 },
	&"table": { "radius": 16.0, "shadow": 22.0, "glow": Color("#f0953e"), "at": Vector2(0, -16), "size": 0.8 },
	&"stall": { "radius": 12.0, "length": 24.0, "shadow": 0.0, "tall": true },
	&"portal": { "radius": 9.0, "length": 30.0, "shadow": 0.0, "glow": Color("#8d63e8"), "at": Vector2(0, -44), "size": 2.0 },
	&"root_arch": { "shadow": 0.0, "tall": true },
	&"log": { "radius": 6.0, "length": 16.0, "shadow": 0.0 },
}

@export var kind: StringName = &"tree_a":
	set(value):
		kind = value
		_rebuild()
@export var flip: bool = false:
	set(value):
		flip = value
		_rebuild()

var _glow: Sprite2D
var _flicker: float = 0.0


func _validate_property(property: Dictionary) -> void:
	if property.name == "kind":
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ",".join(KINDS.keys())


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_node_ready() or not KINDS.has(kind):
		return
	var data := KINDS[kind]
	var sprite: Sprite2D = $Sprite
	sprite.texture = load(FOLDER % kind)
	sprite.offset.y = BELOW - sprite.texture.get_height() / 2.0
	sprite.flip_h = flip
	sprite.material = SWAY if data.get("sway", false) else null
	_setup_collision(data.get("radius", 0.0), data.get("length", 0.0))
	_setup_glow(data)
	if data.get("tall", false):
		add_to_group(TALL_GROUP)
	queue_redraw()


func _setup_collision(radius: float, half_length: float) -> void:
	var shape: CollisionShape2D = $Shape
	shape.set_deferred(&"disabled", radius <= 0.0)
	if radius <= 0.0:
		return
	if half_length > 0.0:
		var capsule := CapsuleShape2D.new()
		capsule.radius = radius
		capsule.height = (half_length + radius) * 2.0
		shape.shape = capsule
		shape.rotation = PI / 2.0
	else:
		var circle := CircleShape2D.new()
		circle.radius = radius
		shape.shape = circle
	shape.position.y = -radius * 0.5


## Halo aditivo y sin CanvasModulate: brilla igual de día que con tormenta, y no hay límite de luces por objeto.
func _setup_glow(data: Dictionary) -> void:
	if is_instance_valid(_glow):
		_glow.free()
	set_process(data.has("glow") and not Engine.is_editor_hint())
	if not data.has("glow"):
		return
	_glow = Sprite2D.new()
	_glow.texture = GLOW
	_glow.material = GLOW_MATERIAL
	_glow.position = data["at"] * Vector2(-1.0 if flip else 1.0, 1.0)
	_glow.scale = Vector2.ONE * float(data["size"])
	_glow.modulate = data["glow"]
	_glow.z_index = 1
	add_child(_glow)
	_flicker = 0.10 if kind in [&"campfire", &"lantern", &"furnace"] else 0.0


func _process(_delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0 + position.x
	var pulse := sin(time * 1.6) * 0.12
	if _flicker > 0.0:
		pulse = (sin(time * 11.0) + sin(time * 17.3)) * _flicker * 0.5
	# Con el día oscuro la luz pesa más.
	var darkness := 1.0 - (WeatherManager.tint * WeatherManager.ambient_tint).get_luminance()
	_glow.modulate.a = clampf(0.42 + darkness * 0.8 + pulse, 0.0, 1.0)


func _draw() -> void:
	var shadow: float = KINDS[kind].get("shadow", 0.0) if KINDS.has(kind) else 0.0
	if shadow > 0.0:
		draw_set_transform(Vector2(shadow * 0.18, 0.0), 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, shadow, Color(0.04, 0.05, 0.14, 0.34))
