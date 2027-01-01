class_name Meadow
extends Node2D
## Hierba viva sobre el suelo del mapa. Se reparte en parches que se dibujan una vez; el viento y los pasos los mueve el
## sombreador, así que no cuesta nada por mata.

const SHEET: Texture2D = preload("res://assets/world/tufts.png")
const CELL := Vector2(12, 12)
const PATCH: float = 240.0
const FAR := Vector2(99999, 99999)

var material_shared := ShaderMaterial.new()


## La de un mapa, o null si en él no crece nada.
static func of_map(scene_path: String) -> Meadow:
	var path := scene_path.get_basename() + "_tufts.tres"
	if not ResourceLoader.exists(path):
		return null
	var meadow := Meadow.new()
	meadow._plant(load(path) as TuftField)
	return meadow


func _plant(field: TuftField) -> void:
	material_shared.shader = preload("res://world/shaders/meadow.gdshader")
	var patches: Dictionary[Vector2i, PackedInt32Array] = {}
	# En un celular justo, la mitad.
	var step := 1 if Settings.density > 0.6 else 2
	for i in range(0, field.spots.size(), step):
		var cell := Vector2i((field.spots[i] / PATCH).floor())
		if not patches.has(cell):
			patches[cell] = PackedInt32Array()
		patches[cell].append(i)
	for cell in patches:
		var patch := Node2D.new()
		patch.material = material_shared
		patch.draw.connect(_draw_patch.bind(patch, field, patches[cell]))
		add_child(patch)


func _draw_patch(patch: Node2D, field: TuftField, which: PackedInt32Array) -> void:
	for i in which:
		patch.draw_texture_rect_region(SHEET, Rect2(field.spots[i] - Vector2(CELL.x * 0.5, CELL.y - 1.0), CELL), Rect2(Vector2(field.kinds[i] * CELL.x, 0), CELL), field.tones[i])


func _process(_delta: float) -> void:
	var feet := PackedVector2Array()
	for node in get_tree().get_nodes_in_group(&"players"):
		if feet.size() < 4:
			feet.append((node as Node2D).global_position)
	while feet.size() < 4:
		feet.append(FAR)
	material_shared.set_shader_parameter(&"feet", feet)
