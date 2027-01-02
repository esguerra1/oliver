class_name DecorWindow
extends GameWindow
## Catálogo de la isla (home_decor) o de la casa (home_room): se compra una vez, se pone y se coloca con HomeEditor.

const CARD := Vector2(60, 58)
const LIST := Vector2(262, 178)
const SIDE: float = 138.0

const SHELVES: Array[String] = ["Muebles", "Pared", "Alfombras"]
const KIND: Array[StringName] = [&"floor", &"wall", &"rug"]

static var shelf: int = 0

var _top: VBoxContainer
var _grid: GridContainer
var _side: VBoxContainer
var _picked: StringName = &""


func build() -> void:
	_top = VBoxContainer.new()
	content.add_child(_top)
	_grid = GridContainer.new()
	_grid.columns = 4
	var list := TouchScroll.create(_grid, LIST.y)
	list.custom_minimum_size = LIST
	list.size_flags_vertical = SIZE_SHRINK_BEGIN
	_side = VBoxContainer.new()
	_side.custom_minimum_size.x = SIDE
	content.add_child(UiKit.row([list, _side]))


func _inside() -> bool:
	return service == &"home_room"


func _placed() -> Array[String]:
	return profile.home.room if _inside() else profile.home.decor


func _fitting() -> Array[StringName]:
	var kind: StringName = KIND[shelf] if _inside() else &""
	return Decor.ALL.keys().filter(func(id: StringName) -> bool: return Decor.kind(id) == kind) as Array[StringName]


func refresh() -> void:
	UiKit.clear(_grid)
	UiKit.clear(_side)
	UiKit.clear(_top)
	if _inside():
		_top.add_child(UiKit.tabs(SHELVES, shelf, func(i: int) -> void:
			shelf = i
			refresh()))
	if _picked not in _fitting():
		_picked = _fitting()[0]
	for id in _fitting():
		var mine: bool = id in profile.home.owned_decor
		var open := Decor.open(profile, id)
		var card := GoodsCard.create(Decor.picture(id), "", UiKit.GOLD if mine else Color("#8d7bd8"), CARD)
		card.whole = true
		card.paint = Color.WHITE if open else Color(0.07, 0.06, 0.13)
		var many := profile.home.owned_decor.count(id)
		card.state = "Tienes %d" % many if many > 1 else "Puesto" if String(id) in _placed() else "Tuyo" if mine else "" if open else "?"
		if card.state == "":
			card.cost = { EconomyManager.AMBER: int(Decor.ALL[id].price) }
		card.selected = id == _picked
		card.picked.connect(func() -> void:
			_picked = id
			refresh())
		_grid.add_child(card)
	_tell()


func _tell() -> void:
	var info := Decor.ALL[_picked]
	var art := UiKit.picture(Decor.picture(_picked))
	art.custom_minimum_size = Vector2(SIDE, 92)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.modulate = Color.WHITE if Decor.open(profile, _picked) else Color(0.07, 0.06, 0.13)
	_side.add_child(art)
	_side.add_child(UiKit.paragraph(info.name, SIDE, UiKit.GOLD))
	var home := profile.home
	var lock := Decor.lock(profile, _picked)
	if lock != "":
		_side.add_child(UiKit.paragraph(lock, SIDE))
	else:
		_offer(home.owned_decor.count(_picked), _placed().count(String(_picked)))
	if info.has("slots"):
		_side.add_child(UiKit.paragraph("Suma %d huecos al cofre" % info.slots, SIDE, UiKit.BETTER))
	_side.add_child(UiKit.label("Adornos: %d de %d" % [Decor.ALL.keys().filter(func(id: StringName) -> bool: return id in home.owned_decor).size(), Decor.ALL.size()], UiKit.DIM))


## Poner lo que está guardado, mover o guardar lo puesto, y comprar otro mientras quepa.
func _offer(owned: int, placed: int) -> void:
	var home := profile.home
	var room := home.decor_slot(_picked, _inside()) >= 0
	if placed > 0:
		_side.add_child(UiKit.primary_button("Moverlo", func() -> void: _carry("d%d" % _placed().find(String(_picked)))))
		_side.add_child(UiKit.big_button("Guardarlo", func() -> void:
			home.place_decor(_placed().rfind(String(_picked)), "", _inside())
			Sfx.play(&"wood", -4.0)
			refresh()))
	if not room:
		_side.add_child(UiKit.paragraph("No queda sitio para más: guarda algo%s." % (" o agranda la casa" if _inside() and home.levels[&"cabin"] < 3 else ""), SIDE, UiKit.WORSE))
	elif owned > placed:
		_side.add_child(UiKit.primary_button("Ponerlo", _put))
	elif owned < Decor.most(_picked):
		var cost := { EconomyManager.AMBER: int(Decor.ALL[_picked].price) }
		_side.add_child(UiKit.price(cost))
		var buy := func() -> void:
			if _pay(cost):
				home.owned_decor.append(_picked)
				_put()
		_side.add_child(UiKit.big_button("Comprar otro", buy, EconomyManager.can_afford(cost)) if owned > 0 else UiKit.primary_button("Comprar y poner", buy, EconomyManager.can_afford(cost)))
		if not EconomyManager.can_afford(cost):
			_side.add_child(UiKit.paragraph(EconomyManager.missing(cost), SIDE, UiKit.WORSE))


## Lo pone en un hueco y pasa a colocarlo.
func _put() -> void:
	var home := profile.home
	var at := home.decor_slot(_picked, _inside())
	if not _inside():
		var ground := ui.get_tree().get_first_node_in_group(&"home_ground") as HomeGround
		var spot := ground.yard_spot(_picked, ui.player.global_position) if ground != null else Vector2.INF
		if spot == Vector2.INF:
			ui.notice("Aquí no cabe: acércate a un claro")
			return
		home.place_decor(at, String(_picked))
		home.move(&"y", "d%d" % at, spot)
	else:
		home.place_decor(at, String(_picked), true)
		ui.arena.home.refresh_mine()
		var ground := ui.get_tree().get_first_node_in_group(&"home_ground") as HomeGround
		if ground != null and not ground.fits("d%d" % at):
			home.place_decor(at, "", true)
			ui.notice("No cabe: guarda o aparta algo antes")
			refresh()
			return
	Sfx.play(&"wood", -2.0)
	_carry("d%d" % at)


func _carry(key: String) -> void:
	ui.arena.home.refresh_mine()
	close_requested.emit()
	ui.editor.start(key)
