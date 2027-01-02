class_name DecorWindow
extends GameWindow
## Adornos de un rincón de la isla (home_decor) o de la cabaña (home_room): elegir, comprar una vez y ponerlo o moverlo.

const CARD := Vector2(60, 58)
const LIST := Vector2(262, 178)
const SIDE: float = 138.0

## Rincón que se está tocando.
static var spot: int = 0

var _grid: GridContainer
var _side: VBoxContainer
var _picked: StringName = &""


func build() -> void:
	_grid = GridContainer.new()
	_grid.columns = 4
	var list := TouchScroll.create(_grid, LIST.y)
	list.custom_minimum_size = LIST
	list.size_flags_vertical = SIZE_SHRINK_BEGIN
	_side = VBoxContainer.new()
	_side.custom_minimum_size.x = SIDE
	content.add_child(UiKit.row([list, _side]))
	_picked = StringName(_placed()[spot])
	if _picked == &"":
		_picked = _fitting()[0]


func _inside() -> bool:
	return service == &"home_room"


func _placed() -> Array[String]:
	return profile.home.room if _inside() else profile.home.decor


## Lo que cabe en este rincón.
func _fitting() -> Array[StringName]:
	var kind: StringName = Decor.ROOM[spot] if _inside() else &""
	return Decor.ALL.keys().filter(func(id: StringName) -> bool: return Decor.kind(id) == kind) as Array[StringName]


func refresh() -> void:
	UiKit.clear(_grid)
	UiKit.clear(_side)
	for id in _fitting():
		var mine: bool = id in profile.home.owned_decor
		var open := Decor.open(profile, id)
		var card := GoodsCard.create(Decor.picture(id), "", UiKit.GOLD if mine else Color("#8d7bd8"), CARD)
		card.whole = true
		card.paint = Color.WHITE if open else Color(0.07, 0.06, 0.13)
		card.state = "Puesto" if String(id) in _placed() else "Tuyo" if mine else "" if open else "?"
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
	elif _placed()[spot] == String(_picked):
		_side.add_child(UiKit.big_button("Quitar de aquí", func() -> void: _put("")))
	elif _picked in home.owned_decor:
		_side.add_child(UiKit.primary_button("Poner aquí", func() -> void: _put(String(_picked))))
	else:
		var cost := { EconomyManager.AMBER: int(info.price) }
		_side.add_child(UiKit.price(cost))
		_side.add_child(UiKit.primary_button("Comprar y poner", func() -> void:
			if _pay(cost):
				home.owned_decor.append(_picked)
				_put(String(_picked)), EconomyManager.can_afford(cost)))
		if not EconomyManager.can_afford(cost):
			_side.add_child(UiKit.paragraph(EconomyManager.missing(cost), SIDE, UiKit.WORSE))
	if info.has("slots"):
		_side.add_child(UiKit.paragraph("Suma %d huecos al cofre" % info.slots, SIDE, UiKit.BETTER))
	_side.add_child(UiKit.label("Adornos: %d de %d" % [home.owned_decor.size(), Decor.ALL.size()], UiKit.DIM))


func _put(id: String) -> void:
	profile.home.place_decor(spot, id, _inside())
	Sfx.play(&"wood", -2.0)
	close_requested.emit()
