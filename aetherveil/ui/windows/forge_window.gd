class_name ForgeWindow
extends GameWindow
## Forja de Ceniza: templar hasta +5, engarzar y fundir runas, reciclar, encargar piezas y la forja especial de conjuntos.

enum Mode { UPGRADE, RUNES, RECYCLE, CRAFT, SPECIAL }

const CRAFT_COST: Array[int] = [130, 340]
## Lo que se encarga: nombre, hueco y dibujo.
const CRAFTS: Array[Array] = [
	["Arma", ItemData.Slot.WEAPON, &"scythe"], ["Pecho", ItemData.Slot.CHEST, &"chest_bark"], ["Capa", ItemData.Slot.CAPE, &"cape_ash"], ["Reliquia", ItemData.Slot.NEXUS, &"nexus_prism"],
	["Casco", ItemData.Slot.HELM, &"helm_sand"], ["Hombros", ItemData.Slot.SHOULDERS, &"shoulders_ash"], ["Guantes", ItemData.Slot.GLOVES, &"gloves_salt"],
	["Botas", ItemData.Slot.BOOTS, &"boots_bark"], ["Amuleto", ItemData.Slot.AMULET, &"amulet_seed"], ["Anillo", ItemData.Slot.RING, &"ring_grove"],
]
const SIDE: float = 158.0
## Alto de la lista de piezas: con más, se desliza.
const TALL: float = 172.0

var _mode: Mode = Mode.UPGRADE
var _tabs: HBoxContainer
var _area: VBoxContainer
var _action: VBoxContainer
var _picked: ItemInstance
var _rune: StringName = &""
var _scrap: Array = []
var _plan: StringName = &""
var _rarity: int = ItemDB.Rarity.EPIC


func build() -> void:
	_tabs = HBoxContainer.new()
	content.add_child(_tabs)
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 6)
	_area = VBoxContainer.new()
	_area.custom_minimum_size = Vector2(206, 172)
	body.add_child(_area)
	var side := VBoxContainer.new()
	side.add_child(details_panel(SIDE, 112))
	_action = VBoxContainer.new()
	_action.custom_minimum_size.y = 58
	side.add_child(_action)
	body.add_child(side)
	content.add_child(body)


func refresh() -> void:
	UiKit.clear(_area)
	UiKit.clear(_action)
	UiKit.clear(_tabs)
	_tabs.add_child(UiKit.tabs(["Mejorar", "Runas", "Reciclar", "Forjar", "Especial"], _mode, func(i: int) -> void:
		_mode = i as Mode
		_picked = null
		_rune = &""
		_scrap.clear()
		describe_text("", "")
		refresh()))
	# Lo que ya no se tiene (vendido, cambiado) deja de estar elegido.
	if _picked != null and _picked not in profile.bag and _picked not in profile.gear.values():
		_picked = null
	match _mode:
		Mode.UPGRADE: _show_upgrade()
		Mode.RUNES: _show_runes()
		Mode.RECYCLE: _show_recycle()
		Mode.CRAFT: _show_craft()
		Mode.SPECIAL: _show_special()


## Lo puesto primero (marcado) y luego la bolsa. `limit`: alto de la lista, si no es el normal.
func _items(columns: int, filter: Callable, on_pick: Callable, marked: Callable, limit: float = 0.0, worn: bool = true) -> void:
	var grid := GridContainer.new()
	grid.columns = columns
	var options: Array[ItemInstance] = []
	if worn:
		for gear_slot in PlayerProfile.GEAR:
			if profile.gear[gear_slot] != null:
				options.append(profile.gear[gear_slot])
	options.append_array(profile.bag)
	var shown := options.filter(filter)
	for item: ItemInstance in shown:
		var slot := ItemSlot.create().show_item(item)
		slot.direct = true
		slot.selected = marked.call(item)
		slot.clicked.connect(func(_button: int) -> void: on_pick.call(item))
		if not TouchControls.active:
			slot.hovered.connect(func(inside: bool) -> void:
				if inside:
					compare_item(item))
		grid.add_child(slot)
	_area.add_child(TouchScroll.create(grid, limit if limit > 0.0 else TALL))
	if shown.is_empty():
		_area.add_child(UiKit.paragraph("No tienes nada para esto. El botín de las incursiones te lo dará.", 200, UiKit.DIM))


## En el taller de tu isla todo cuesta un poco menos.
func _priced(cost: Dictionary) -> Dictionary:
	if not (ui.arena.home.is_mine() and profile.home.levels[&"craft"] > 0):
		return cost
	var out := {}
	for id: StringName in cost:
		out[id] = ceili(int(cost[id]) * (1.0 - profile.home.forge_off()))
	return out


func _pick(item: ItemInstance) -> void:
	_picked = item
	describe_item(item)
	refresh()


## Se abre con lo puesto que menos cuesta mejorar ya elegido.
func _next_to_temper() -> ItemInstance:
	var worn := profile.gear.values().filter(func(item: ItemInstance) -> bool: return item != null and item.upgrade < ItemDB.MAX_UPGRADE)
	worn.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.upgrade_cost() < b.upgrade_cost())
	return worn[0] if not worn.is_empty() else null


# --- Mejorar ----------------------------------------------------------------------------------------

func _show_upgrade() -> void:
	if _picked == null:
		_picked = _next_to_temper()
	_items(7, func(_item: ItemInstance) -> bool: return true, _pick, func(item: ItemInstance) -> bool: return item == _picked)
	if _picked == null:
		_action.add_child(UiKit.paragraph("Elige una pieza para templarla: de +1 a +%d." % ItemDB.MAX_UPGRADE, SIDE))
		return
	_offer_level()
	var pips := "Temple: %d de %d" % [_picked.upgrade, ItemDB.MAX_UPGRADE]
	if _picked.upgrade >= ItemDB.MAX_UPGRADE:
		describe_item(_picked)
		_action.add_child(UiKit.label(pips + ". ¡Al máximo!", UiKit.GOLD))
		return
	# El panel enseña cómo quedará; en verde, lo que sube.
	var after := ItemInstance.from_dict(_picked.to_dict())
	after.upgrade += 1
	describe_item(after, _picked)
	var cost := _priced({ EconomyManager.AMBER: _picked.upgrade_cost() })
	_action.add_child(UiKit.row([UiKit.label(pips, UiKit.GOLD), UiKit.space(), UiKit.price(cost)]))
	_action.add_child(UiKit.big_button("Templar a +%d" % after.upgrade, func() -> void:
		if not _pay(cost):
			return
		_picked.upgrade += 1
		_forged(_picked.color())
		profile.track(&"upgrade")
		profile.changed.emit()))


## Una pieza querida no se queda atrás: Kaelen la sube al nivel de quien la lleva.
func _offer_level() -> void:
	var price := _picked.catch_up_cost(profile.level)
	if price <= 0:
		return
	var cost := _priced({ EconomyManager.AMBER: price })
	_action.add_child(UiKit.row([UiKit.button("Subir a nivel %d" % profile.level, func() -> void:
		if not _pay(cost):
			return
		_picked.item_level = profile.level
		_forged(_picked.color())
		profile.changed.emit()), UiKit.space(), UiKit.price(cost)]))


# --- Runas ------------------------------------------------------------------------------------------

func _show_runes() -> void:
	var grid := GridContainer.new()
	grid.columns = 7
	for rank in 3:
		grid.add_child(_center_label(["I", "II", "III"][rank]))
		for base: StringName in ItemDB.base_runes():
			var id := base if rank == 0 else StringName("%s%d" % [base, rank + 1])
			var amount: int = profile.runes.get(id, 0)
			var slot := ItemSlot.create().show_entry(ItemCatalog.get_item(ItemCatalog.RUNE, id), amount)
			slot.direct = true
			slot.dimmed = amount <= 0
			slot.selected = id == _rune
			slot.clicked.connect(func(_button: int) -> void:
				_rune = id if _rune != id else &""
				refresh())
			grid.add_child(slot)
	_area.add_child(grid)
	_area.add_child(UiKit.label("Piezas con hueco", UiKit.GOLD))
	_items(7, func(item: ItemInstance) -> bool: return not item.runes.is_empty(), _pick, func(item: ItemInstance) -> bool: return item == _picked, 62.0)
	if _rune == &"":
		if _picked != null:
			describe_item(_picked)
			ItemActions.add_rune_rows(_action, self, _picked)
		if _action.get_child_count() == 0:
			_action.add_child(UiKit.paragraph("Toca una runa para fundirla, o una runa y una pieza para engarzarla.", SIDE))
		return
	var owned: int = profile.runes.get(_rune, 0)
	if _picked == null:
		describe_text("%s (tienes %d)" % [ItemDB.RUNES[_rune].display_name, owned], ItemDB.RUNES[_rune].description, ItemDB.RUNES[_rune].color)
	else:
		describe_item(_picked)
		for i in _picked.runes.size():
			var there := _picked.runes[i]
			var fee := RuneWork.fee(_picked, i)
			_action.add_child(UiKit.row([UiKit.big_button("Engarzar" if there == &"" else "Cambiar %s" % ItemDB.RUNES[there].display_name.trim_prefix("Runa de "), func() -> void:
				if can_pay(fee) and RuneWork.fit(profile, _picked, i, _rune):
					Sfx.play(&"rune")
					ui.sparkle(get_global_mouse_position(), ItemDB.RUNES[_rune].color, 24)
					refresh(), owned > 0), UiKit.price(fee)]))
	var next := ItemDB.next_rune(_rune)
	if next == &"":
		_action.add_child(UiKit.label("Nivel máximo de runa", UiKit.GOLD))
		return
	var price := { EconomyManager.TEARS: EconomyManager.FUSION_TEARS[ItemDB.rune_rank(next)] }
	var melt := UiKit.big_button("Fundir 3 en %s (%d/3)" % [ItemDB.RUNES[next].display_name.trim_prefix("Runa de "), mini(owned, 3)], func() -> void:
		if not _pay(price):
			return
		profile.runes[_rune] -= 3
		profile.add_rune(next)
		_forged(ItemDB.RUNES[next].color)
		ui.notice("Obtienes: %s" % ItemDB.RUNES[next].display_name, ItemDB.RUNES[next].color)
		_rune = next
		refresh(), owned >= 3)
	_action.add_child(UiKit.row([melt, UiKit.price(price)]))


func _center_label(text: String) -> Label:
	var label := UiKit.label(text, UiKit.GOLD)
	label.custom_minimum_size.x = 14
	label.size_flags_vertical = SIZE_SHRINK_CENTER
	return label


# --- Reciclar ---------------------------------------------------------------------------------------

func _show_recycle() -> void:
	_scrap = _scrap.filter(func(item: ItemInstance) -> bool: return item in profile.bag)
	_items(7, func(_item: ItemInstance) -> bool: return true, func(item: ItemInstance) -> void:
		if item in _scrap:
			_scrap.erase(item)
		else:
			_scrap.append(item)
		compare_item(item)
		refresh(), func(item: ItemInstance) -> bool: return item in _scrap, 0.0, false)
	var amber := 0
	for item: ItemInstance in _scrap:
		amber += item.sell_price()
	var marks := HBoxContainer.new()
	for rarity: int in [ItemDB.Rarity.COMMON, ItemDB.Rarity.RARE]:
		var mark := UiKit.button("+ %s" % ["Comunes", "Raros"][rarity], func() -> void:
			for item in profile.bag:
				if item.rarity == rarity and item.upgrade == 0 and item not in _scrap:
					_scrap.append(item)
			refresh())
		mark.add_theme_color_override(&"font_color", ItemDB.RARITY_COLORS[rarity])
		marks.add_child(mark)
	marks.add_child(UiKit.button("Nada", func() -> void:
		_scrap.clear()
		refresh()))
	_action.add_child(marks)
	_action.add_child(UiKit.big_button("Reciclar %d%s" % [_scrap.size(), "" if _scrap.is_empty() else ": +%d ámbar" % amber], func() -> void:
		var haul := Salvage.recycle(profile, _scrap)
		_scrap.clear()
		Sfx.play(&"coin", -4.0)
		_forged(Color("#ffc84a"))
		describe_text("Reciclado", Salvage.describe(haul).replace(", ", "\n"), UiKit.BETTER)
		ui.notice("Reciclado: %s" % Salvage.describe(haul), Color("#ffc84a")), not _scrap.is_empty()))


# --- Forjar -----------------------------------------------------------------------------------------

func _show_craft() -> void:
	_area.add_child(UiKit.paragraph("Encarga una pieza de tu nivel. La fina sale siempre Rara o mejor.", 204))
	var list := VBoxContainer.new()
	for entry: Array in CRAFTS:
		var name_label := UiKit.label(entry[0])
		name_label.custom_minimum_size.x = 44
		var share := 1.0 if entry[1] < ItemData.Slot.HELM else ItemData.SMALL_SHARE
		var cheap := _priced({ EconomyManager.AMBER: _craft_price(0, share) })
		var fine := _priced({ EconomyManager.AMBER: _craft_price(1, share), EconomyManager.TEARS: ceili(4 * share) })
		list.add_child(UiKit.row([UiKit.icon(entry[2]), name_label, UiKit.button("Normal", _craft.bind(entry[1], cheap, false)), UiKit.price(cheap),
				UiKit.button("Fina", _craft.bind(entry[1], fine, true)), UiKit.price(fine)]))
	_area.add_child(TouchScroll.create(list, TALL - 14.0))


func _craft_price(tier: int, share: float) -> int:
	return int(CRAFT_COST[tier] * share * EconomyManager.level_worth(profile.level))


func _craft(slot: ItemData.Slot, cost: Dictionary, fine: bool) -> void:
	if profile.bag_full():
		ui.notice("Bolsa llena")
		return
	if not _pay(cost):
		return
	var pool := ItemDB.ITEMS.keys().filter(func(id: StringName) -> bool: return ItemDB.ITEMS[id].slot == slot and ItemDB.ITEMS[id].source == &"" and not String(id).ends_with("_plain"))
	var rarity := DropTables.roll(&"craft_fine" if fine else &"craft")
	var item := ItemInstance.create(pool.pick_random(), rarity, profile.level)
	profile.add_item(item)
	describe_item(item)
	_forged(item.color())
	ui.notice("Forjado: %s (%s)" % [item.title(), ItemDB.RARITY_NAMES[item.rarity]], item.color())


# --- Especial ---------------------------------------------------------------------------------------

func _show_special() -> void:
	_area.add_child(UiKit.paragraph("Piezas únicas, siempre Épicas o Míticas. Purifica más biomas para ver sus conjuntos.", 204))
	var grid := GridContainer.new()
	grid.columns = 7
	var known := Blueprints.available(profile)
	if _plan not in known:
		_plan = known[0]
	for id in known:
		var data := ItemDB.ITEMS[id]
		var slot := ItemSlot.create().show_icon(data.icon, -1, UiKit.GOLD if data.set_id == &"" else ItemDB.RARITY_COLORS[_rarity])
		slot.direct = true
		slot.selected = id == _plan
		slot.clicked.connect(func(_button: int) -> void:
			_plan = id
			refresh())
		grid.add_child(slot)
	_area.add_child(grid)
	var sample := ItemInstance.create(_plan, _rarity as ItemDB.Rarity, profile.level)
	compare_item(sample)
	var cost := _priced(Blueprints.cost(_plan, _rarity))
	var choice := HBoxContainer.new()
	for rarity in Blueprints.RARITIES:
		var pick := UiKit.button(ItemDB.RARITY_NAMES[rarity], func() -> void:
			_rarity = rarity
			refresh())
		pick.disabled = rarity == _rarity
		pick.add_theme_color_override(&"font_disabled_color", ItemDB.RARITY_COLORS[rarity])
		choice.add_child(pick)
	_action.add_child(choice)
	_action.add_child(UiKit.price(cost))
	_action.add_child(UiKit.big_button("Forjar", func() -> void:
		if profile.bag_full():
			ui.notice("Bolsa llena")
			return
		if not _pay(cost):
			return
		var item := ItemInstance.create(_plan, _rarity as ItemDB.Rarity, profile.level)
		profile.add_item(item)
		_forged(item.color())
		ui.notice("Forjado: %s (%s)" % [item.title(), ItemDB.RARITY_NAMES[item.rarity]], item.color())))


func _forged(color: Color) -> void:
	Sfx.play(&"anvil", 0.0)
	ui.sparkle(get_global_mouse_position(), color)
	ui.sparkle(get_global_mouse_position(), Color("#ff9a3d"))
	ui.shake_window(self)
