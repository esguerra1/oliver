class_name RuneData
extends Resource
## Una runa engarzable. `effect` es una regla especial que lee el combate; `stats`, bonificación directa.

@export var id: StringName
@export var display_name: String
@export var icon: StringName
@export var color: Color = Color.WHITE
@export var stats: Dictionary = {}
@export_multiline var description: String


static func make(p_id: StringName, p_name: String, p_icon: StringName, p_color: Color, p_stats: Dictionary, p_text: String) -> RuneData:
	var rune := RuneData.new()
	rune.id = p_id
	rune.display_name = p_name
	rune.icon = p_icon
	rune.color = p_color
	rune.stats = p_stats
	rune.description = p_text
	return rune
