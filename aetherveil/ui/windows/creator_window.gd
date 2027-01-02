class_name CreatorWindow
extends GameWindow
## Crear o retocar al personaje: raza (solo antes de empezar: luego ya no se cambia), piel, rasgo, ojos, accesorio y nombre, con el resultado
## ampliado sobre un pedestal. Lo que se elige se guarda al momento; quien valida es Appearance.

const VIEWS: Array[Vector2] = [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]
const VIEW_NAMES: Array[String] = ["Frente", "Lado", "Espalda", "Lado"]
const WIDE: float = 212.0
const LABEL: float = 52.0
const ROWS_HIGH: float = 158.0
## Lo que pide al menú quien acaba de crear su primer personaje.
const PLAY: StringName = &"play"

## El menú lo pone al abrirla para alguien que empieza de cero.
static var first: bool = false

var _stage: Stage
var _rows: VBoxContainer
var _name: LineEdit
var _view: Button


func build() -> void:
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 8)
	content.add_child(body)
	var left := VBoxContainer.new()
	body.add_child(left)
	_stage = Stage.new()
	left.add_child(_stage)
	_view = UiKit.button("Girar: Frente", func() -> void:
		_stage.view = (_stage.view + 1) % VIEWS.size()
		_view.text = "Girar: %s" % VIEW_NAMES[_stage.view])
	_view.custom_minimum_size = Vector2(0, 18)
	left.add_child(_view)
	var acts := HBoxContainer.new()
	for entry: Array in [["Quieto", &"idle"], ["Correr", &"run"], ["Atacar", &"attack"]]:
		var button := UiKit.button(entry[0], func() -> void: _stage.show_clip(entry[1]))
		button.custom_minimum_size = Vector2(0, 18)
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		acts.add_child(button)
	left.add_child(acts)
	var right := VBoxContainer.new()
	right.add_theme_constant_override(&"separation", 3)
	body.add_child(right)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override(&"separation", 3)
	# Solo se deslizan las opciones: el nombre y «Listo» están siempre a la vista.
	right.add_child(TouchScroll.create(_rows, ROWS_HIGH))
	_name = UiKit.field("Tu nombre", PlayerProfile.NAME_LENGTH, "Tu nombre")
	_name.text = profile.player_name
	_name.size_flags_horizontal = SIZE_EXPAND_FILL
	_name.text_changed.connect(func(_typed: String) -> void: _rename())
	right.add_child(UiKit.row([_tag("Nombre"), _name]))
	var dice := UiKit.big_button("Aleatorio", func() -> void:
		if _free():
			profile.adopt_race(Appearance.RACE_ORDER.pick_random())
		_wear(Appearance.random(profile.race))
		_stage.show_clip(&"cheer"))
	dice.size_flags_horizontal = SIZE_EXPAND_FILL
	var starting := first and ui == null
	first = false
	if starting and CloudSave.available() and not CloudSave.linked():
		acts.hide() # no caben los dos, y quien ya tiene cuenta no viene a probar poses
		left.add_child(UiKit.button("Ya tengo cuenta", func() -> void: service_wanted.emit(&"account")))
	# La primera vez, de aquí se va directo a jugar.
	var done := UiKit.primary_button("¡Jugar!" if starting else "Listo", func() -> void:
		if starting:
			_rename()
			service_wanted.emit(PLAY)
		else:
			close_requested.emit())
	done.size_flags_horizontal = SIZE_EXPAND_FILL
	right.add_child(UiKit.row([dice, done]))


## Empezada la partida ya no se cambia de raza: solo de aspecto.
func _free() -> bool:
	return not profile.race_is_set()


func on_close() -> void:
	_rename()


func _rename() -> void:
	var clean := PlayerProfile.clean_name(_name.text)
	if clean != "" and clean != profile.player_name:
		profile.player_name = clean
		profile.changed.emit()


func _wear(look: Dictionary) -> void:
	profile.restyle(look)
	if ui == null:
		refresh()


func _put(key: String, value: Variant) -> void:
	var look := profile.appearance()
	look[key] = value
	_wear(look)


func refresh() -> void:
	var look := profile.appearance()
	var race := RaceDB.get_race(profile.race)
	_stage.wear(look, race)
	UiKit.clear(_rows)
	if _free():
		_rows.add_child(RaceRow.create(profile.race, func(id: StringName) -> void:
			profile.adopt_race(id)
			_stage.show_clip(&"cheer")
			refresh()))
		_rows.add_child(UiKit.label("Elige bien: tu raza es para siempre", Color("#8ff5e4")))
	_rows.add_child(UiKit.label("%s · %s" % [race.display_name, race.role], UiKit.GOLD))
	var facts := UiKit.paragraph("%s %s: %s" % [race.passive_description, race.active_skill.display_name, race.active_skill.description], WIDE)
	facts.max_lines_visible = 3
	_rows.add_child(facts)
	var skins: Array = Appearance.SKINS[profile.race]
	_rows.add_child(_swatches("Piel", skins, skins[look.skinPalette], func(i: int) -> void: _put("skinPalette", i)))
	var trait_info: Dictionary = Appearance.TRAITS[profile.race]
	_rows.add_child(_choice(trait_info.label, trait_info.names, look.traitStyle, "traitStyle"))
	_rows.add_child(_swatches("Color", Appearance.DYES if look.traitColor in Appearance.DYES else [look.traitColor] + Appearance.DYES.slice(1), look.traitColor, func(i: int) -> void:
		_put("traitColor", Appearance.TRAIT_COLORS[profile.race] if i == 0 and look.traitColor == Appearance.TRAIT_COLORS[profile.race] else Appearance.DYES[i])))
	_rows.add_child(_choice("Ojos", Appearance.EYES, look.eyeStyle, "eyeStyle"))
	_rows.add_child(_swatches("Brillo", Appearance.EYE_DYES, look.eyeColor, func(i: int) -> void: _put("eyeColor", Appearance.EYE_DYES[i])))
	_rows.add_child(_choice("Accesorio", Appearance.ACCESSORIES, look.accessory, "accessory"))


func _tag(text: String) -> Label:
	var node := UiKit.label(text, UiKit.DIM)
	node.custom_minimum_size.x = LABEL
	return node


func _choice(text: String, names: Array, current: int, key: String) -> Control:
	var value := UiKit.label(names[current])
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.size_flags_horizontal = SIZE_EXPAND_FILL
	var step := func(by: int) -> void: _put(key, posmod(current + by, names.size()))
	var back := UiKit.button("<", step.bind(-1))
	var next := UiKit.button(">", step.bind(1))
	for button: Button in [back, next]:
		button.custom_minimum_size = Vector2(30, 16)
	return UiKit.row([_tag(text), back, value, next])


func _swatches(text: String, colors: Array, current: String, pick: Callable) -> Control:
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override(&"separation", 0)
	for i in colors.size():
		var swatch := Swatch.new()
		swatch.color = Color(colors[i])
		swatch.chosen = colors[i] == current
		swatch.custom_minimum_size = Vector2(floorf((WIDE - LABEL - 4.0) / maxi(colors.size(), 5)), 16)
		swatch.picked.connect(pick.bind(i))
		strip.add_child(swatch)
	return UiKit.row([_tag(text), strip])


## Muestra de color; toda la casilla se toca.
class Swatch extends Control:
	signal picked
	var color: Color
	var chosen: bool = false

	func _gui_input(event: InputEvent) -> void:
		if TouchScroll.tapped(self, event):
			Sfx.play(&"ui", -8.0)
			picked.emit()

	func _draw() -> void:
		var area := Rect2(Vector2(1, 2), Vector2(minf(size.x - 2.0, 18.0), size.y - 4.0))
		draw_rect(area.grow(1.0), UiKit.GOLD if chosen else UiKit.INK)
		if chosen:
			draw_rect(area, UiKit.INK)
			area = area.grow(-1.0)
		draw_rect(area, color)
		draw_rect(Rect2(area.position, Vector2(area.size.x, 2)), color.lightened(0.3))


## Pedestal de La Raíz Flotante con el personaje ampliado sin suavizar.
class Stage extends Control:
	var view: int = 0
	var _visual: CharacterVisual
	var _time: float = 0.0
	var _loop: StringName = &""
	var _race: StringName = &""

	func _init() -> void:
		custom_minimum_size = Vector2(142, 160)
		clip_contents = true
		texture_filter = TEXTURE_FILTER_NEAREST
		mouse_filter = MOUSE_FILTER_IGNORE

	func wear(look: Dictionary, race: RaceData) -> void:
		if not is_instance_valid(_visual):
			_visual = CharacterVisual.portrait(race.id, race.weapon, look)
			_visual.scale = Vector2.ONE * 3.0
			add_child(_visual)
			_visual.dress(SaveManager.profile.outfit())
		elif race.id != _race:
			_visual.set_weapon_sheet(ItemDB.WEAPONS[race.weapon].sheet)
		_race = race.id
		_visual.set_race(race.id, look)

	func show_clip(clip: StringName) -> void:
		_loop = clip if clip in [&"attack"] else &""
		_visual.set_state(&"run" if clip == &"run" else &"idle")
		if clip not in [&"run", &"idle"]:
			_visual.play_action(clip)
			_time = 0.0

	func _process(delta: float) -> void:
		_time += delta
		_visual.position = Vector2(size.x * 0.5, size.y - 25.0).floor()
		_visual.facing = VIEWS[view]
		if _loop != &"" and not _visual.is_acting() and _time > 0.6:
			_time = 0.0
			_visual.play_action([&"attack", &"attack_b", &"attack_c"].pick_random())
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UiKit.INK)
		for i in 8:
			draw_rect(Rect2(1, 1 + i * (size.y - 2) / 8.0, size.x - 2, (size.y - 2) / 8.0 + 1), Color("#1b2348").lerp(Color("#4a3a86"), i / 8.0))
		for i in 26: # motas de éter que suben
			var x := fposmod(i * 53.7 + sin(_time + i) * 5.0, size.x)
			var y := fposmod(i * 31.3 - _time * (5.0 + i % 5 * 3.0), size.y)
			draw_rect(Rect2(Vector2(x, y).floor(), Vector2.ONE * (1 + i % 2)), Color("#8ff5e4", 0.25 + 0.3 * absf(sin(_time * 1.5 + i))))
		var foot := Vector2(size.x * 0.5, size.y - 23.0).floor()
		for step: Array in [[60.0, 20.0, "#1c1430"], [58.0, 16.0, "#3b2f5c"], [56.0, 12.0, "#54447e"], [52.0, 6.0, "#7a67ac"], [50.0, 2.0, "#9a88cc"]]:
			draw_set_transform(foot + Vector2(0, step[1]), 0.0, Vector2(1, 0.34))
			draw_circle(Vector2.ZERO, step[0], Color(step[2]))
		draw_set_transform(foot + Vector2(0, 2), 0.0, Vector2(1, 0.34))
		draw_arc(Vector2.ZERO, 42.0, 0.0, TAU, 40, Color("#8ff5e4", 0.5 + 0.3 * sin(_time * 2.0)), 2.0)
		draw_arc(Vector2.ZERO, 34.0, _time * 0.5, _time * 0.5 + 4.4, 32, Color("#ffd98a", 0.7), 2.0)
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(Vector2(0.5, 0.5), size - Vector2.ONE), Color("#5a4297"), false, 1.0)
