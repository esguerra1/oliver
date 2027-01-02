class_name MainMenu
extends Control
## Menú: nombre, raza con el personaje animado, crear o unirse.

signal host_pressed
signal join_pressed(address: String)
signal resume_pressed

const SHOW_CLIPS: Array[StringName] = [&"attack", &"attack_b", &"attack_c", &"cheer", &"wave", &"spin"]

var _name: LineEdit
var _address: LineEdit
var _status: Label
var _races: RaceRow
var _race_title: Label
var _race_text: Label
var _race_skills: VBoxContainer
var _visual: CharacterVisual
var _clip_left: float = 1.5
var _time: float = 0.0
var _social: Button
var _account: Button
var _window: GameWindow
var _backdrop: Backdrop
var _motes: Array[Vector3] = []


func _ready() -> void:
	theme = UiKit.theme()
	size = Vector2(480, 270)
	_center()
	get_viewport().size_changed.connect(_center)
	# Velo oscuro sobre la plaza viva (MenuWorld): el título y el personaje se leen con cualquier clima.
	var shade := TextureRect.new()
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color("#120b1fd8"), Color("#120b1f30")])
	fade.fill_to = Vector2(0, 1)
	fade.width = 4
	fade.height = 64
	shade.texture = fade
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.position = Vector2(-300, 0)
	shade.size = Vector2(1080, 150)
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shade)
	var pedestal := Control.new()
	pedestal.position = Vector2(126, 200)
	pedestal.draw.connect(func() -> void:
		pedestal.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.36))
		pedestal.draw_circle(Vector2(0, 4), 60.0, Color("#120b1f", 0.55))
		pedestal.draw_arc(Vector2.ZERO, 56.0, 0.0, TAU, 40, Color("#b9a4ff"), 2.0)
		pedestal.draw_arc(Vector2.ZERO, 46.0, _time * 0.6, _time * 0.6 + 4.6, 32, Color("#ffd98a"), 2.0))
	pedestal.name = "Pedestal"
	add_child(pedestal)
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

	var title := UiKit.label("VELO\nDE ÉTER", Color("#e9dcff"), true)
	title.add_theme_font_size_override(&"font_size", CrispText.TITLE_SIZE * 2)
	title.add_theme_constant_override(&"line_spacing", -9)
	title.add_theme_color_override(&"font_outline_color", UiKit.INK)
	title.add_theme_constant_override(&"outline_size", 8)
	title.position = Vector2(4, 2)
	title.size = Vector2(230, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	var panel := PanelContainer.new()
	panel.position = Vector2(236, 4)
	panel.size = Vector2(240, 262)
	add_child(panel)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 218
	column.add_theme_constant_override(&"separation", 3)
	panel.add_child(column)
	_name = UiKit.field("Tu nombre", PlayerProfile.NAME_LENGTH, "Tu nombre")
	_name.text = SaveManager.profile.player_name
	_name.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_child(UiKit.row([UiKit.label("Nombre"), _name]))
	_races = RaceRow.create(SaveManager.profile.race, _pick_race)
	column.add_child(_races)
	_race_title = UiKit.label("", UiKit.GOLD)
	column.add_child(_race_title)
	# La ficha de la raza se desliza: el nombre, «Jugar» y el código de sala no se mueven de su sitio.
	var scroll := TouchScroll.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var sheet := VBoxContainer.new()
	sheet.mouse_filter = MOUSE_FILTER_PASS
	scroll.add_child(sheet)
	_race_text = UiKit.paragraph("", 208)
	sheet.add_child(_race_text)
	_race_skills = VBoxContainer.new()
	_race_skills.add_theme_constant_override(&"separation", 1)
	sheet.add_child(_race_skills)
	column.add_child(scroll.whole_lines())
	var recent := WebShell.recent_room()
	if not recent.is_empty():
		column.add_child(UiKit.button("Volver a la sala %s" % recent.code, func() -> void:
			_store()
			resume_pressed.emit()))
	column.add_child(UiKit.primary_button("Jugar", _play))
	_address = UiKit.field("", 200, "Código de sala")
	if NetworkManager.uses_rooms():
		_address.placeholder_text = "Código de sala"
		# Se puede pegar el código con espacios, en minúsculas o el enlace entero: se arregla solo.
		_address.text_changed.connect(func(typed: String) -> void:
			var clean := WebRoom.tidy(typed)
			if clean != typed:
				_address.text = clean
				_address.caret_column = clean.length())
		_address.text = WebShell.invited_to()
	else:
		_address.text = "127.0.0.1"
	_address.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_child(UiKit.row([_address, UiKit.button("Unirse", func() -> void:
		_store()
		if NetworkManager.uses_rooms() and WebRoom.complaint(WebRoom.tidy(_address.text)) != "":
			show_status(WebRoom.complaint(WebRoom.tidy(_address.text)))
			return
		show_status("Buscando la sala %s…" % _address.text if NetworkManager.uses_rooms() else "Conectando…")
		join_pressed.emit(_address.text.strip_edges()))]))
	_status = UiKit.paragraph("", 196, Color("#ffb35c"))
	_status.hide() # sin nada que decir, el sitio es para la ficha de la raza
	column.add_child(_status)

	var model := (load("res://entities/player/player.tscn") as PackedScene).instantiate()
	_visual = model.get_node(^"Visual").duplicate()
	model.free()
	_visual.position = Vector2(126, 196)
	_visual.scale = Vector2(2, 2)
	add_child(_visual)
	_pick_race(SaveManager.profile.race)
	if NetworkManager.uses_rooms() and _address.text != "":
		show_status("Te invitaron a la sala %s: toca «Unirse»." % _address.text)
	var style := UiKit.big_button("Cambiar aspecto" if SaveManager.profile.race_is_set() else "Crear personaje", func() -> void:
		_store_name()
		open_window(&"creator"))
	style.position = Vector2(80, 222)
	style.size = Vector2(100, 22)
	add_child(style)
	var version := UiKit.label("Versión %s" % ProjectSettings.get_setting("application/config/version", "1"), UiKit.DIM)
	version.position = Vector2(80, 248)
	add_child(version)
	_social = UiKit.big_button("Amigos", func() -> void:
		_store()
		Social.set_state(&"menu")
		open_window(&"social"))
	_social.position = Vector2(8, 222)
	_social.size = Vector2(64, 22)
	add_child(_social)
	if CloudSave.available():
		_account = UiKit.button("", func() -> void: open_window(&"account"), &"key")
		_account.position = Vector2(8, 198)
		add_child(_account)
		CloudSave.state_changed.connect(_show_account)
		CloudSave.notice.connect(show_status)
		_show_account()
	SaveManager.profile_loaded.connect(_show_profile)


func _play() -> void:
	_store()
	host_pressed.emit()


## Se ha entrado o salido de una cuenta: otra partida, otros datos.
func _show_profile() -> void:
	_name.text = SaveManager.profile.player_name
	_pick_race(SaveManager.profile.race)


func _show_account() -> void:
	_account.text = "Tu cuenta" if CloudSave.linked() else "Guardar mi cuenta"


## Primero se juega: la cuenta espera en su botón y en el creador. A quien vuelve se le recuerda lo que tiene pendiente.
func welcome() -> void:
	if CloudSave.must_choose():
		CloudSave.play_as_guest()
	_first_look()
	if _status.text == "" and not Awakening.dreaming(SaveManager.profile):
		var next := Ahead.list(SaveManager.profile, 1)
		if not next.is_empty():
			show_status(next[0].text)


## Una sala falló: se explica y se ofrece reintentar, seguir en solitario o volver a pasar el enlace.
func show_trouble(kind: StringName, reason: String, address: String) -> void:
	RoomTrouble.kind = kind
	RoomTrouble.reason = reason
	RoomTrouble.address = address
	open_window(&"trouble")
	var window := _window as RoomTrouble
	window.retry.connect(func(where: String) -> void:
		_address.text = where
		show_status("Buscando la sala %s…" % where if NetworkManager.uses_rooms() else "Conectando…")
		join_pressed.emit(where))
	window.go_home.connect(func() -> void:
		_store()
		host_pressed.emit())


## Desde el menú solo se abren las ventanas sociales.
func open_window(id: StringName) -> void:
	if is_instance_valid(_window):
		_window.queue_free()
	if is_instance_valid(_backdrop):
		_backdrop.queue_free()
	if id not in [&"social", &"chat", &"inspect", &"account", &"creator", &"trouble"]:
		return
	_window = GameUi.SERVICES[id][0].new(GameUi.SERVICES[id][1])
	_window.profile = SaveManager.profile
	_window.close_requested.connect(_close.bind(id))
	_window.service_wanted.connect(func(wanted: StringName) -> void:
		if wanted == CreatorWindow.PLAY:
			_close(id)
			_play()
		else:
			open_window(wanted))
	_window.top_level = true
	_backdrop = Backdrop.create(func() -> void:
		if is_instance_valid(_window) and _window.closes_outside():
			_close(id))
	_backdrop.top_level = true
	add_child(_backdrop)
	add_child(_window)


func _close(id: StringName) -> void:
	_window.on_close()
	_window.queue_free()
	if is_instance_valid(_backdrop):
		_backdrop.queue_free()
	if id == &"creator":
		_show_profile()
		SaveManager.save_soon()
	elif id == &"account":
		_first_look.call_deferred()


## Quien empieza de cero crea su personaje antes de nada.
func _first_look() -> void:
	if SaveManager.profile.player_name == "" and is_inside_tree():
		CreatorWindow.first = WebShell.invited_to() == ""
		open_window(&"creator")


## Más ancho que 16:9 (celulares): el menú queda centrado y el fondo sobra a los lados.
func _center() -> void:
	position = ((get_viewport_rect().size - Vector2(480, 270)) * 0.5).round()


func show_status(text: String) -> void:
	if text == "" and _status.text != "":
		return
	_status.text = text
	_status.visible = text != ""


func _pick_race(id: StringName) -> void:
	var race := RaceDB.get_race(id)
	SaveManager.profile.adopt_race(race.id)
	_races.mark(race.id)
	_races.visible = not SaveManager.profile.race_is_set()
	_race_title.text = "%s · %s" % [race.display_name, race.role]
	_race_text.text = "Nivel %d · %d de vida. %s %s" % [SaveManager.profile.level, race.max_health, race.passive_description, race.finisher_description]
	UiKit.clear(_race_skills)
	var weapon := ItemDB.WEAPONS[race.weapon]
	_race_line(race.weapon, weapon.display_name, weapon.skill_1.description)
	for skill: SkillData in [race.skill_2, race.active_skill, race.ultimate]:
		_race_line(skill.icon, skill.display_name, skill.description)
	_visual.set_race(race.id, SaveManager.profile.appearance())
	_visual.set_weapon_sheet(weapon.sheet)
	_visual.play_action(&"cheer")
	_clip_left = 1.8


func _race_line(icon: StringName, title: String, text: String) -> void:
	_race_skills.add_child(UiKit.row([UiKit.icon(icon), UiKit.paragraph("%s: %s" % [title, text], 182, UiKit.TEXT)]))


func _store_name() -> void:
	SaveManager.profile.player_name = PlayerProfile.clean_name(_name.text)


func _store() -> void:
	var clean := PlayerProfile.clean_name(_name.text)
	SaveManager.profile.player_name = clean if clean != "" else "Viajero"
	SaveManager.save_game()


func _process(delta: float) -> void:
	_time += delta
	var news: int = Social.book("requests").size() + Social.unread()
	_social.text = "Amigos" + (" (%d)" % news if news > 0 else "")
	for i in _motes.size():
		_motes[i].y -= _motes[i].z * delta
		if _motes[i].y < 0.0:
			_motes[i].y = 270.0
	($Motes as Control).queue_redraw()
	($Pedestal as Control).queue_redraw()
	# El personaje mira al cursor y de vez en cuando enseña un golpe.
	_visual.facing = (_visual.position - Vector2(0, 40)).direction_to(get_global_mouse_position())
	_clip_left -= delta
	if _clip_left <= 0.0:
		_clip_left = randf_range(1.4, 2.6)
		_visual.play_action(SHOW_CLIPS.pick_random())
