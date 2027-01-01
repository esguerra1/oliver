class_name AlbumWindow
extends GameWindow
## Álbum: los enemigos vencidos y las piezas encontradas. Las reglas están en Album.

const CARD := Vector2(50, 68)
const LIST := Vector2(266, 176)
const SIDE: float = 132.0

static var page: int = 0

var _tabs: HBoxContainer
var _list: TouchScroll
var _grid: GridContainer
var _count: Label
var _picked: StringName = &""


func build() -> void:
	_tabs = HBoxContainer.new()
	content.add_child(_tabs)
	_grid = GridContainer.new()
	_list = TouchScroll.create(_grid, LIST.y)
	_list.custom_minimum_size = LIST
	content.add_child(UiKit.row([_list, details_panel(SIDE, LIST.y)]))


func refresh() -> void:
	UiKit.clear(_tabs)
	UiKit.clear(_grid)
	_tabs.add_child(UiKit.tabs(["Enemigos", "Piezas"], page, func(i: int) -> void:
		page = i
		_picked = &""
		refresh()))
	_count = UiKit.label("", UiKit.DIM)
	_tabs.add_child(UiKit.space())
	_tabs.add_child(_count)
	if page == 0:
		_show_creatures()
	else:
		_show_items()


func _show_creatures() -> void:
	_grid.columns = 5
	var met := 0
	for id in Album.creatures():
		var times: int = profile.defeated.get(id, 0)
		met += 1 if times > 0 else 0
		if _picked == &"" and times > 0:
			_picked = id
		var card := GoodsCard.create(Album.portrait(id), "", UiKit.GOLD if Album.is_boss(id) else Color("#8d7bd8"), CARD)
		card.paint = Color.WHITE if times > 0 else Color(0.05, 0.04, 0.1)
		card.state = "%d de 3" % Album.stars(profile, id) if times > 0 else "?"
		card.dimmed = false
		card.selected = id == _picked
		card.picked.connect(func() -> void:
			_picked = id
			refresh())
		_grid.add_child(card)
	_count.text = "%d de %d" % [met, EnemyData.DB.size()]
	if _picked == &"":
		describe_text("Aún vacío", "Aquí se apunta cada enemigo que venzas, con su punto débil.")
		return
	_tell_creature(_picked)


func _tell_creature(id: StringName) -> void:
	var times: int = profile.defeated.get(id, 0)
	if times == 0:
		describe_text("¿Quién será?", "Véncelo una vez para conocerlo.", UiKit.DIM)
		return
	describe_text(EnemyData.DB[id].title, Album.NOTES[id], UiKit.GOLD)
	if Album.stars(profile, id) > 0:
		_tell_past(Lore.before(id))
	else:
		_details.add_child(UiKit.label("Su pasado: %d más" % (Album.steps(id)[0] - times), UiKit.DIM))
	_details.add_child(UiKit.label("Vencido: %d" % times))
	var steps := Album.steps(id)
	for i in steps.size():
		var done := times >= steps[i]
		_details.add_child(UiKit.row([UiKit.label("%d:" % steps[i], UiKit.BETTER if done else UiKit.DIM), UiKit.label("hecho", UiKit.BETTER) if done else UiKit.price(Album.prizes(id)[i], false)]))


func _show_items() -> void:
	_grid.columns = 8
	var owned := 0
	for id in ItemDB.ITEMS:
		var best: int = profile.found.get(id, 0)
		owned += 1 if best > 0 else 0
		if _picked == &"" and best > 0:
			_picked = id
		var slot := ItemSlot.create().show_icon(ItemDB.ITEMS[id].icon, -1, ItemDB.RARITY_COLORS[best - 1] if best > 0 else Color("#4b4266"))
		slot.direct = true
		slot.dimmed = best == 0
		slot.selected = id == _picked
		slot.clicked.connect(func(_button: int) -> void:
			_picked = id
			refresh())
		_grid.add_child(slot)
	_count.text = "%d de %d" % [owned, ItemDB.ITEMS.size()]
	if _picked == &"":
		return
	var piece := ItemDB.ITEMS[_picked]
	var rarity: int = profile.found.get(_picked, 0) - 1
	describe_text(piece.display_name, ("La mejor que has tenido: %s." % ItemDB.RARITY_NAMES[rarity] if rarity >= 0 else "Todavía no la has encontrado.")
			+ ("\n\nConjunto: %s" % ItemDB.SETS[piece.set_id].name if piece.set_id != &"" else ""), ItemDB.RARITY_COLORS[rarity] if rarity >= 0 else UiKit.DIM)
	if rarity >= 0:
		_tell_past(Lore.item(_picked))
