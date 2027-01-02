class_name StyleWindow
extends GameWindow
## La casa por fuera, el establo, las paredes de dentro y los colores: se prueba en el dibujo y se compra una vez. Y de aquí se pasa a decorar.

enum Page { DECORATE, OUTSIDE, INSIDE, COLOR }

const PAGES: Array[String] = ["Decorar", "Por fuera", "Por dentro", "Colores"]
const SHELVES: Dictionary[Page, Array] = { Page.OUTSIDE: [[&"house", "Casa"], [&"barn", "Establo"], [&"rails", "Vallas"]], Page.INSIDE: [[&"room", "Pared"], [&"ground", "Suelo"], [&"bed", "Cama"], [&"hearth", "Chimenea"]] }
const LIST := Vector2(250, 150)
const SIDE: float = 168.0
const SWATCH := Vector2(38, 38)

static var page: Page = Page.DECORATE
static var part: StringName = &"roof"
static var shelf: int = 0

## Lo que se está mirando: una arquitectura, una pared o un tinte; vacío, lo puesto.
var _picked: StringName = &""
var _tabs: VBoxContainer
var _body: HBoxContainer


func build() -> void:
	_tabs = VBoxContainer.new()
	_body = HBoxContainer.new()
	_body.add_theme_constant_override(&"separation", 8)
	_body.custom_minimum_size = Vector2(LIST.x + SIDE + 8.0, LIST.y)
	content.add_child(_tabs)
	content.add_child(_body)


func refresh() -> void:
	UiKit.clear(_tabs)
	UiKit.clear(_body)
	_tabs.add_child(UiKit.tabs(PAGES, page, func(i: int) -> void:
		page = i as Page
		shelf = 0
		_picked = &""
		refresh()))
	if SHELVES.has(page):
		shelf = mini(shelf, SHELVES[page].size() - 1)
		var names: Array[String] = []
		names.assign(SHELVES[page].map(func(entry: Array) -> String: return entry[1]))
		_tabs.add_child(UiKit.tabs(names, shelf, func(i: int) -> void:
			shelf = i
			_picked = &""
			refresh()))
	match page:
		Page.DECORATE:
			_show_decorate()
		Page.COLOR:
			_show_colors()
		_:
			_show_choices(SHELVES[page][shelf][0])


# --- Decorar ------------------------------------------------------------------------------------------

func _show_decorate() -> void:
	var home := profile.home
	var ground := ui.get_tree().get_first_node_in_group(&"home_ground") as HomeGround
	var inside := ground != null and ground.is_inside()
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 6)
	column.custom_minimum_size.x = LIST.x + SIDE
	column.add_child(UiKit.paragraph("Aquí mandas tú: mueve, gira y guarda lo que quieras, %s." % ("dentro de casa" if inside else "en toda la isla"), LIST.x + SIDE, UiKit.TEXT))
	column.add_child(UiKit.primary_button("Mover las cosas", func() -> void:
		close_requested.emit()
		ui.editor.start()))
	column.add_child(UiKit.big_button("Catálogo: comprar y poner", func() -> void: service_wanted.emit(&"home_room" if inside else &"home_decor")))
	var where := StringName(str(maxi(1, home.levels[&"cabin"]))) if inside else &"y"
	column.add_child(UiKit.big_button("Dejarlo todo como venía", func() -> void:
		home.put_back(where)
		Sfx.play(&"wood"), not home.layout[where].is_empty()))
	if home.levels[&"cabin"] < 3:
		column.add_child(UiKit.big_button("Agrandar la casa", func() -> void: service_wanted.emit(&"build_cabin")))
	_body.add_child(column)


# --- Arquitectura y paredes ---------------------------------------------------------------------------

func _level(choice: StringName) -> int:
	return maxi(1, profile.home.levels[&"pen" if choice == &"barn" else &"cabin"])


func _in_use(choice: StringName) -> StringName:
	return HomeStyle.wall(profile.home.style, _level(choice)) if choice == &"room" else HomeStyle.chosen(profile.home.style, choice)


## Cómo quedaría, con los colores de ahora y `trial` por encima.
func _preview(choice: StringName, trial: Dictionary) -> Texture2D:
	var style := profile.home.style.merged(trial, true)
	var level := _level(choice)
	match choice:
		&"house":
			return HomePaint.prop(HomeStyle.house_kind(style, level), HomeStyle.dyes(style, &"house"))
		&"barn":
			return HomePaint.prop(HomeStyle.barn_kind(style, level), HomeStyle.dyes(style, &"barn"))
		&"rails":
			var look := HomeStyle.chosen(style, &"rails")
			return load(FenceRun.FOLDER % ["fence", "" if look == &"plain" else "_" + look])
		&"bed":
			return load(WorldProp.FOLDER % HomeStyle.furniture(style, &"home_bed"))
		&"hearth":
			return load(WorldProp.FOLDER % HomeStyle.furniture(style, &"fireplace"))
	var ground := choice == &"ground"
	var file := "house_floor_%d_%s" % [level, HomeStyle.chosen(style, &"ground")] if ground else "house_%d_%s" % [level, HomeStyle.wall(style, level)]
	var whole := AtlasTexture.new()
	whole.atlas = HomePaint.picture("res://assets/world/%s.png" % file, file, HomeStyle.dyes(style, &"room"))
	var room := HomeLayout.ROOMS[level - 1]
	whole.region = Rect2(HomeGround.PICTURE_CENTER - Vector2(70, 50), Vector2(140, 100)) if ground else Rect2(HomeGround.PICTURE_CENTER + Vector2(-room.x * 0.5 - 8.0, -room.y * 0.5 - HomeLayout.WALL - 6.0), Vector2(132.0, 90.0))
	return whole


func _show_choices(choice: StringName) -> void:
	var table: Dictionary = HomeStyle.CHOICES[choice]
	var using := _in_use(choice)
	if not table.has(_picked):
		_picked = using
	var grid := GridContainer.new()
	grid.columns = 2
	for id: StringName in table:
		var mine := HomeStyle.owns(profile.home, choice, id)
		var card := GoodsCard.create(_preview(choice, { String(choice): String(id) }), table[id].name, UiKit.GOLD if mine else Color("#8d7bd8"), Vector2(118, 104))
		card.whole = true
		var open := HomeStyle.lock(profile, choice, id) == ""
		card.paint = Color.WHITE if open or mine else Color(0.07, 0.06, 0.13)
		card.state = "En uso" if id == using else "Tuyo" if mine else "" if open else "?"
		if card.state == "":
			card.cost = { HomeStyle.AMBER: int(table[id].cost[HomeStyle.AMBER]) }
		card.selected = id == _picked
		card.picked.connect(func() -> void:
			_picked = id
			refresh())
		grid.add_child(card)
	_list(grid)
	var side := _side(_preview(choice, { String(choice): String(_picked) }))
	side.add_child(UiKit.paragraph(table[_picked].name, SIDE, UiKit.GOLD))
	if table[_picked].has("text"):
		side.add_child(UiKit.paragraph(table[_picked].text, SIDE))
	_offer(side, choice, _picked, _picked == using, func() -> void: profile.home.set_style(choice, _picked))


func _list(grid: GridContainer) -> void:
	var list := TouchScroll.create(grid, LIST.y)
	list.custom_minimum_size = LIST
	list.size_flags_vertical = SIZE_SHRINK_BEGIN
	_body.add_child(list)


func _side(art: Texture2D) -> VBoxContainer:
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = SIDE
	var picture := UiKit.picture(art)
	picture.custom_minimum_size = Vector2(SIDE, 84)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	side.add_child(picture)
	_body.add_child(side)
	return side


## Precio y botón: comprar y poner, poner lo que ya es tuyo, o nada si ya está.
func _offer(side: VBoxContainer, choice: StringName, id: StringName, on: bool, use: Callable) -> void:
	if on:
		side.add_child(UiKit.label("Así está ahora", UiKit.BETTER))
		return
	var cost := HomeStyle.cost(choice, id)
	if HomeStyle.owns(profile.home, choice, id):
		side.add_child(UiKit.primary_button("Ponerlo", func() -> void: _wear(use)))
		return
	var lock := HomeStyle.lock(profile, choice, id)
	if lock != "":
		side.add_child(UiKit.paragraph(lock, SIDE))
		return
	var price := HFlowContainer.new()
	for coin: StringName in cost:
		price.add_child(UiKit.price({ coin: cost[coin] }))
	side.add_child(price)
	side.add_child(UiKit.primary_button("Comprar y poner", func() -> void:
		if _pay(cost):
			profile.home.learn_style(HomeStyle.token(choice, id))
			_wear(use), EconomyManager.can_afford(cost)))
	if not EconomyManager.can_afford(cost):
		side.add_child(UiKit.paragraph(EconomyManager.missing(cost), SIDE, UiKit.WORSE))


func _wear(use: Callable) -> void:
	use.call()
	Sfx.play(&"wood", -2.0)
	profile.changed.emit()
	refresh()


# --- Colores ------------------------------------------------------------------------------------------

func _show_colors() -> void:
	if not HomeStyle.DYES.has(_picked) and _picked != &"plain":
		_picked = &""
	var column := VBoxContainer.new()
	column.custom_minimum_size = LIST
	var flow := HFlowContainer.new()
	flow.custom_minimum_size.x = LIST.x
	var last: StringName = &""
	for id in HomeStyle.PARTS:
		var of: StringName = HomeStyle.PARTS[id].of
		if of != last:
			last = of
			var title := UiKit.label(HomeStyle.OF_NAMES[of] + ":", UiKit.DIM)
			title.custom_minimum_size.x = 58
			if of != &"house":
				var gap := Control.new()
				gap.custom_minimum_size.x = LIST.x
				flow.add_child(gap)
			flow.add_child(title)
		var button := UiKit.button(HomeStyle.PARTS[id].name, func() -> void:
			part = id
			_picked = &""
			refresh())
		button.custom_minimum_size.y = 20
		button.disabled = id == part
		if id == part:
			button.add_theme_color_override(&"font_disabled_color", UiKit.GOLD)
		flow.add_child(button)
	column.add_child(flow)
	var wearing := StringName(str(profile.home.style.get(String(part), "")))
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_child(_swatch(&"", wearing))
	for dye in HomeStyle.DYES:
		grid.add_child(_swatch(dye, wearing))
	column.add_child(grid)
	_body.add_child(column)
	var of: StringName = HomeStyle.PARTS[part].of
	var seen := _picked if _picked != &"" else wearing
	if seen == &"plain":
		seen = &""
	var side := _side(_preview({ &"fence": &"rails", &"room": &"ground" if part == &"floor" else &"room" }.get(of, of), { String(part): String(seen) }))
	if of == &"fence" and seen != &"":
		(side.get_child(0) as TextureRect).modulate = FenceRun.tint(seen)
	side.add_child(UiKit.paragraph("%s: %s" % [HomeStyle.PARTS[part].name, HomeStyle.DYES[seen].name if seen != &"" else "sin teñir"], SIDE, UiKit.GOLD))
	if seen == &"" and wearing != &"":
		side.add_child(UiKit.primary_button("Quitar el tinte", func() -> void: _wear(profile.home.set_style.bind(part, &""))))
	elif seen != &"":
		_offer(side, &"dye", seen, seen == wearing, profile.home.set_style.bind(part, seen))
		if not HomeStyle.owns(profile.home, &"dye", seen):
			side.add_child(UiKit.paragraph("Un tinte comprado vale para todo.", SIDE))


func _swatch(dye: StringName, wearing: StringName) -> DyeSwatch:
	var node := DyeSwatch.new()
	node.dye = dye
	node.mine = dye == &"" or HomeStyle.owns(profile.home, &"dye", dye)
	node.on = dye == wearing
	node.selected = _picked == (dye if dye != &"" else &"plain")
	node.custom_minimum_size = Vector2(33, 33)
	node.picked.connect(func() -> void:
		_picked = dye if dye != &"" else &"plain"
		refresh())
	return node


## Muestra de un tinte en tres tejas; con candado si aún no es tuyo.
class DyeSwatch extends Control:
	signal picked
	var dye: StringName
	var mine: bool = false
	var on: bool = false
	var selected: bool = false

	func _gui_input(event: InputEvent) -> void:
		if TouchScroll.tapped(self, event):
			Sfx.play(&"ui", -8.0)
			picked.emit()

	func _draw() -> void:
		var area := Rect2(Vector2.ZERO, size)
		draw_rect(area, UiKit.INK)
		for i in 4:
			var light := 0.95 - i * 0.24
			var color := HomePaint.tone(HomeStyle.DYES[dye].color, light) if dye != &"" else Color("#8b8d76").darkened(i * 0.14)
			draw_rect(Rect2(2, 2 + i * (size.y - 4) / 4.0, size.x - 4, ceilf((size.y - 4) / 4.0)), color)
		if dye == &"":
			draw_line(Vector2(5, size.y - 5), Vector2(size.x - 5, 5), Color("#ff7a6b"), 2.0)
		if not mine:
			draw_rect(Rect2(size.x - 13, size.y - 13, 11, 11), Color(UiKit.INK, 0.75))
			draw_arc(Vector2(size.x - 7.5, size.y - 8.5), 2.5, PI, TAU, 8, UiKit.GOLD, 1.0)
			draw_rect(Rect2(size.x - 11, size.y - 8, 7, 5), UiKit.GOLD)
		if on:
			draw_rect(area.grow(-2.5), UiKit.BETTER, false, 1.0)
		draw_rect(area.grow(-0.5), UiKit.GOLD if selected else Color("#4b4166"), false, 1.0)
