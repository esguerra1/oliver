class_name MainMenu
extends Control
## Menú: nombre, raza con el personaje animado, crear o unirse.

signal host_pressed
signal join_pressed(address: String)

const SHOW_CLIPS: Array[StringName] = [&"attack", &"attack_b", &"attack_c", &"cheer", &"wave", &"spin"]

var _name: LineEdit
var _address: LineEdit
var _status: Label
var _race_title: Label
var _race_text: Label
var _visual: CharacterVisual
var _clip_left: float = 1.5
var _time: float = 0.0
var _motes: Array[Vector3] = []


func _ready() -> void:
	theme = UiKit.theme()
	size = Vector2(480, 270)
	_center()
	get_viewport().size_changed.connect(_center)
	var ground := TextureRect.new()
	var view := AtlasTexture.new()
	view.atlas = load("res://assets/world/hub_ground.png")
	view.region = Rect2(30, 190, 800, 270)
	ground.texture = view
	ground.modulate = Color(0.42, 0.4, 0.62)
	ground.position.x = -160
	add_child(ground)
	for i in 60:
		_motes.append(Vector3(randf() * 480.0, randf() * 270.0, randf_range(4.0, 16.0)))
	var motes := Control.new()
	motes.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	motes.mouse_filter = MOUSE_FILTER_IGNORE
	motes.draw.connect(func() -> void:
		for mote in _motes:
			motes.draw_rect(Rect2(Vector2(mote.x + sin(_time + mote.z) * 6.0, mote.y).floor(), Vector2.ONE), Color("#8ff5e4", 0.35 + 0.35 * sin(_time * 2.0 + mote.x))))
	motes.name = "Motes"
	add_child(motes)

	var title := UiKit.label("VELO DE ÉTER", Color("#e9dcff"), true)
	title.add_theme_font_size_override(&"font_size", 40)
	title.add_theme_color_override(&"font_outline_color", UiKit.INK)
	title.add_theme_constant_override(&"outline_size", 8)
	title.position = Vector2(0, 14)
	title.size = Vector2(480, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	var panel := PanelContainer.new()
	panel.position = Vector2(236, 66)
	add_child(panel)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 196
	column.add_theme_constant_override(&"separation", 5)
	panel.add_child(column)
	_name = LineEdit.new()
	_name.placeholder_text = "Tu nombre"
	_name.max_length = PlayerProfile.NAME_LENGTH
	_name.text = SaveManager.profile.player_name
	_name.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_child(UiKit.row([UiKit.label("Nombre"), _name]))
	var races := HBoxContainer.new()
	for id: StringName in RaceDB.RACES:
		var pick := UiKit.button("", _pick_race.bind(id), StringName("race_%s" % id))
		pick.tooltip_text = RaceDB.RACES[id].display_name
		pick.size_flags_horizontal = SIZE_EXPAND_FILL
		pick.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		races.add_child(pick)
	column.add_child(races)
	_race_title = UiKit.label("", UiKit.GOLD)
	column.add_child(_race_title)
	_race_text = UiKit.paragraph("", 196)
	_race_text.custom_minimum_size.y = 40
	column.add_child(_race_text)
	column.add_child(UiKit.button("Crear partida", func() -> void:
		_store()
		host_pressed.emit()))
	_address = LineEdit.new()
	if NetworkManager.uses_rooms():
		_address.placeholder_text = "Código de sala"
		_address.max_length = WebRoom.CODE_LENGTH
	else:
		_address.text = "127.0.0.1"
	_address.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_child(UiKit.row([_address, UiKit.button("Unirse", func() -> void:
		_store()
		show_status("Conectando…")
		join_pressed.emit(_address.text.strip_edges()))]))
	_status = UiKit.paragraph("", 196, Color("#ffb35c"))
	column.add_child(_status)

	_visual = (load("res://entities/player/player.tscn") as PackedScene).instantiate().get_node(^"Visual").duplicate()
	_visual.position = Vector2(126, 200)
	_visual.scale = Vector2(3, 3)
	add_child(_visual)
	_pick_race(SaveManager.profile.race)


## Más ancho que 16:9 (celulares): el menú queda centrado y el fondo sobra a los lados.
func _center() -> void:
	position = ((get_viewport_rect().size - Vector2(480, 270)) * 0.5).round()


func show_status(text: String) -> void:
	_status.text = text


func _pick_race(id: StringName) -> void:
	var race := RaceDB.get_race(id)
	SaveManager.profile.race = race.id
	_race_title.text = "%s · nivel %d · %d de vida" % [race.display_name, SaveManager.profile.level, race.max_health]
	_race_text.text = race.passive_description
	_visual.set_body_sheet(race.sheet)
	var weapon: ItemInstance = SaveManager.profile.gear[&"weapon_1"]
	_visual.set_weapon_sheet(ItemDB.WEAPONS[weapon.data().weapon_id].sheet)
	_visual.play_action(&"cheer")
	_clip_left = 1.8


func _store() -> void:
	var clean := PlayerProfile.clean_name(_name.text)
	SaveManager.profile.player_name = clean if clean != "" else "Viajero"
	SaveManager.save_game()


func _process(delta: float) -> void:
	_time += delta
	for i in _motes.size():
		_motes[i].y -= _motes[i].z * delta
		if _motes[i].y < 0.0:
			_motes[i].y = 270.0
	($Motes as Control).queue_redraw()
	# El personaje mira al cursor y de vez en cuando enseña un golpe.
	_visual.facing = (_visual.position - Vector2(0, 40)).direction_to(get_global_mouse_position())
	_clip_left -= delta
	if _clip_left <= 0.0:
		_clip_left = randf_range(1.4, 2.6)
		_visual.play_action(SHOW_CLIPS.pick_random())
