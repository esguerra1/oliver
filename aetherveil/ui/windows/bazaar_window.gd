class_name BazaarWindow
extends GameWindow
## Bazar del Velo: cuatro cosméticos y dos huevos distintos cada día, golosinas y el armario.
## Tocar una tarjeta la prueba en el probador; solo el botón compra.

const DAY: int = 86400

var _page: int = 0
var _tabs: HBoxContainer
var _goods: VBoxContainer
var _stand: PreviewStand
var _side: VBoxContainer
## { type = "look" | "egg" | "treat", id }
var _picked: Dictionary = {}
var _tried: Dictionary = {}


func build() -> void:
	_tabs = HBoxContainer.new()
	content.add_child(_tabs)
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 8)
	var left := VBoxContainer.new()
	_stand = PreviewStand.new()
	left.add_child(_stand)
	_side = VBoxContainer.new()
	_side.custom_minimum_size = Vector2(120, 62)
	left.add_child(_side)
	body.add_child(left)
	_goods = VBoxContainer.new()
	_goods.custom_minimum_size = Vector2(312, 178)
	body.add_child(_goods)
	content.add_child(body)
	_picked = { "type": "look", "id": _today()[0] }


func refresh() -> void:
	UiKit.clear(_tabs)
	UiKit.clear(_goods)
	var left := DAY - int(Time.get_unix_time_from_system()) % DAY
	_tabs.add_child(MarketTabs.create(MarketTabs.STYLE, func(id: StringName) -> void: service_wanted.emit(id)))
	_tabs.add_child(UiKit.tabs(["Hoy", "Armario"], _page, func(i: int) -> void:
		_page = i
		if i == 1:
			_picked = {}
		refresh()))
	_tabs.add_child(UiKit.label(" Cambia en %d h %02d" % [left / 3600, left / 60 % 60], UiKit.DIM))
	if _page == 0:
		_show_today()
	else:
		_show_wardrobe()
	_show_picked()


## Lo de hoy, de lo más barato a lo más caro.
func _today() -> Array[StringName]:
	var ids := Cosmetics.daily(Contracts.today())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return Cosmetics.ALL[a].price < Cosmetics.ALL[b].price)
	return ids


func _show_today() -> void:
	_goods.add_theme_constant_override(&"separation", 2)
	_goods.add_child(UiKit.label("Aspecto: cambia cómo te ves, no tu fuerza", UiKit.GOLD))
	var looks := HBoxContainer.new()
	for id in _today():
		looks.add_child(_look_card(id))
	_goods.add_child(looks)
	_goods.add_child(UiKit.label("Mascotas: pelean y recogen contigo", UiKit.GOLD))
	var eggs := HBoxContainer.new()
	for id in Cosmetics.daily_eggs(Contracts.today()):
		var known: bool = profile.pets.has(id) or profile.eggs.get(id, 0) > 0
		var card := GoodsCard.create(ItemDB.icon(PetDB.ALL[id].egg), "Huevo: %s" % PetDB.ALL[id].name, PetDB.ALL[id].color, Vector2(98, 68))
		card.cost = PetDB.egg_cost(id)
		card.state = "Ya es tuyo" if known else ""
		card.dimmed = known
		_wire(card, { "type": "egg", "id": id })
		eggs.add_child(card)
	var treat := GoodsCard.create(ItemDB.icon(&"treat"), "Golosina de éter (tienes %d)" % profile.treats, Color("#b07cf0"), Vector2(98, 68))
	treat.cost = { EconomyManager.AMBER: int(ItemCatalog.get_item(ItemCatalog.TREAT, &"treat").buyPrice) }
	_wire(treat, { "type": "treat", "id": &"treat" })
	eggs.add_child(treat)
	_goods.add_child(eggs)


func _show_wardrobe() -> void:
	# Lo ganado también se enseña antes de tenerlo: es a lo que se aspira.
	var owned := Cosmetics.ALL.keys().filter(func(id: StringName) -> bool: return id in profile.cosmetics or Cosmetics.ALL[id].has("earned"))
	owned.sort_custom(func(a: StringName, b: StringName) -> bool:
		var mine := [a in profile.cosmetics, b in profile.cosmetics]
		return mine[0] if mine[0] != mine[1] else Cosmetics.KINDS.find(Cosmetics.ALL[a].kind) < Cosmetics.KINDS.find(Cosmetics.ALL[b].kind))
	var scroll := TouchScroll.new()
	scroll.custom_minimum_size = Vector2(312, 178)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 4
	grid.mouse_filter = MOUSE_FILTER_PASS
	for id: StringName in owned:
		grid.add_child(_look_card(id))
	scroll.add_child(grid)
	_goods.add_child(scroll)


func _look_card(id: StringName) -> GoodsCard:
	var info: Dictionary = Cosmetics.ALL[id]
	var card := GoodsCard.create(ItemDB.icon(Cosmetics.icon(id)), info.name, ItemDB.RARITY_COLORS[info.rarity], Vector2(74, 68))
	card.paint = (info.color as Color).lightened(0.15)
	card.cost = {} if info.has("earned") else Cosmetics.cost(id)
	card.mouse_filter = MOUSE_FILTER_PASS
	if id in profile.cosmetics:
		card.state = "Puesto" if profile.look.get(info.kind, &"") == id else "En tu armario"
	elif info.has("earned"):
		card.state = "Se gana"
		card.dimmed = true
	_wire(card, { "type": "look", "id": id })
	return card


func _wire(card: GoodsCard, entry: Dictionary) -> void:
	card.selected = _picked == entry
	card.picked.connect(func() -> void:
		_picked = entry
		refresh())


func _show_picked() -> void:
	UiKit.clear(_side)
	var show_kind: String = _picked.get("type", "")
	var tried := profile.look.duplicate()
	if show_kind == "look":
		tried[Cosmetics.ALL[_picked.id].kind] = _picked.id
	var stage := { "type": show_kind if show_kind != "treat" else "", "look": tried, "id": _picked.get("id", &"") }
	if stage != _tried:
		_tried = stage
		if show_kind == "egg":
			_stand.show_pet(_picked.id)
		else:
			_stand.show_look(tried)
	match show_kind:
		"look":
			var info: Dictionary = Cosmetics.ALL[_picked.id]
			_side.add_child(UiKit.paragraph(info.name, 118, ItemDB.RARITY_COLORS[info.rarity]))
			if _picked.id in profile.cosmetics:
				var worn: bool = profile.look.get(info.kind, &"") == _picked.id
				_side.add_child(UiKit.label("%s · %s" % [Cosmetics.KIND_NAMES[info.kind], ItemDB.RARITY_NAMES[info.rarity]], UiKit.DIM))
				_side.add_child(UiKit.big_button("Quitar" if worn else "Poner", func() -> void:
					profile.wear(_picked.id)
					Sfx.play(&"chain", -4.0), not (worn and _picked.id == &"aether")))
			elif info.has("earned"):
				_side.add_child(UiKit.paragraph(Seals.source(_picked.id), 118))
				_side.add_child(UiKit.big_button("Ver mi camino", func() -> void: service_wanted.emit(&"path")))
			else:
				_offer("%s · %s" % [Cosmetics.KIND_NAMES[info.kind], ItemDB.RARITY_NAMES[info.rarity]], Cosmetics.cost(_picked.id), func() -> void:
					profile.own_cosmetic(_picked.id)
					ui.notice("Ya es tuyo: %s" % info.name, ItemDB.RARITY_COLORS[info.rarity]))
		"egg":
			_side.add_child(UiKit.paragraph(PetDB.describe(_picked.id, 1), 118))
			if profile.pets.has(_picked.id) or profile.eggs.get(_picked.id, 0) > 0:
				_side.add_child(UiKit.label("Mírala en tu inventario", Color("#8df0a0")))
			else:
				_offer("", PetDB.egg_cost(_picked.id), func() -> void:
					profile.add_egg(_picked.id)
					ui.notice("Abre el huevo en Inventario > Mascotas", Color("#8df0a0")))
		"treat":
			_side.add_child(UiKit.paragraph("Comida especial: sube de nivel a tu mascota, hasta el 5.", 118))
			_offer("", { EconomyManager.AMBER: int(ItemCatalog.get_item(ItemCatalog.TREAT, &"treat").buyPrice) }, func() -> void:
				profile.treats += 1
				profile.changed.emit())
		_:
			_side.add_child(UiKit.paragraph("Toca algo para probártelo.", 118, UiKit.DIM))


func _offer(text: String, cost: Dictionary, deliver: Callable) -> void:
	if text != "":
		_side.add_child(UiKit.label(text, UiKit.DIM))
	var rich := EconomyManager.can_afford(cost)
	var buy := UiKit.primary_button("Comprar", func() -> void:
		if _pay(cost):
			deliver.call(), rich)
	buy.size_flags_horizontal = SIZE_EXPAND_FILL
	_side.add_child(UiKit.row([UiKit.price(cost), buy]))
	if not rich:
		_side.add_child(UiKit.paragraph(EconomyManager.missing(cost), 118, UiKit.WORSE))
