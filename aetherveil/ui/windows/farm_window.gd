class_name FarmWindow
extends GameWindow
## Huerta: qué plantar, cómo va cada bancal y vender la cosecha.

## Bancal que se ha tocado; -1 si se abrió desde el camino.
static var bed: int = -1

var _area: HBoxContainer
var _clocks: Array[Label] = []
var _tick: float = 0.0


static func clock(seconds: int) -> String:
	return "%d h %02d min" % [seconds / 3600, seconds / 60 % 60] if seconds >= 3600 else "%d:%02d" % [seconds / 60, seconds % 60]


func build() -> void:
	_area = HBoxContainer.new()
	_area.add_theme_constant_override(&"separation", 12)
	content.add_child(_area)


func on_close() -> void:
	bed = -1


func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 1.0
		for i in _clocks.size():
			_clocks[i].text = _state(i)


func _state(i: int) -> String:
	var left := profile.home.left(i)
	return "Vacío" if left < 0 else "¡Lista!" if left == 0 else clock(left)


func refresh() -> void:
	UiKit.clear(_area)
	_clocks.clear()
	var home := profile.home
	var beds := VBoxContainer.new()
	beds.add_child(UiKit.label("Bancales", UiKit.GOLD))
	var grid := GridContainer.new()
	grid.columns = 2
	for i in home.bed_count():
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override(&"panel", UiKit.box("button_hover" if i == bed else "box", 4, 4))
		var state := UiKit.label(_state(i), Color("#8df0a0") if home.left(i) == 0 else UiKit.DIM)
		state.custom_minimum_size.x = 46
		_clocks.append(state)
		var picture := UiKit.icon(EconomyManager.info(home.beds[i].crop).icon) if not home.beds[i].is_empty() else UiKit.icon(&"seed_wheat")
		if home.beds[i].is_empty():
			picture.modulate = Color(0.3, 0.3, 0.4)
		frame.add_child(UiKit.row([picture, state]))
		grid.add_child(frame)
	beds.add_child(grid)
	if not home.next_level(&"farm").is_empty():
		beds.add_child(UiKit.button("Mejorar la granja", func() -> void: service_wanted.emit(&"build_farm")))
	_area.add_child(beds)
	var free := 0
	for i in home.bed_count():
		free += 1 if home.beds[i].is_empty() else 0
	var seeds := VBoxContainer.new()
	seeds.add_child(UiKit.label("Plantar" if free > 0 else "Todo plantado", UiKit.GOLD))
	for id: StringName in HomeState.CROPS:
		var crop: Dictionary = HomeState.CROPS[id]
		var cost := { EconomyManager.AMBER: int(crop.seed) }
		var words := UiKit.label("%s\nTarda %s" % [crop.name, clock(profile.home.crop_time(id))])
		words.custom_minimum_size.x = 82
		var one := UiKit.button("Plantar", _plant.bind(id, false))
		one.disabled = free == 0
		var all := UiKit.button("Todos", _plant.bind(id, true))
		all.disabled = free < 2
		seeds.add_child(UiKit.row([UiKit.icon(StringName("seed_%s" % id)), words, UiKit.price(cost), UiKit.space(), one, all]))
	seeds.add_child(UiKit.label("Vender", UiKit.GOLD))
	var sell := HBoxContainer.new()
	for id: StringName in HomeState.CROPS:
		var amount := EconomyManager.amount(id)
		var worth: int = amount * int(HomeState.CROPS[id].sell)
		var button := UiKit.button("x%d = %d" % [amount, worth] if amount > 0 else "Nada", func() -> void:
			if EconomyManager.spend({ id: amount }):
				EconomyManager.add(EconomyManager.AMBER, worth)
				Sfx.play(&"money", 0.0)
				ui.sparkle(get_global_mouse_position(), Color("#ffc84a")))
		button.disabled = amount <= 0
		sell.add_child(UiKit.row([UiKit.icon(EconomyManager.info(id).icon), button]))
	sell.add_child(UiKit.icon(EconomyManager.info(EconomyManager.AMBER).icon))
	seeds.add_child(sell)
	_area.add_child(seeds)


func _plant(crop: StringName, everywhere: bool) -> void:
	var home := profile.home
	var order: Array = range(home.bed_count())
	if bed >= 0:
		order.push_front(bed)
	for i: int in order:
		if home.beds[i].is_empty():
			if not _pay({ EconomyManager.AMBER: int(HomeState.CROPS[crop].seed) }):
				return
			home.plant(i, crop)
			Sfx.play(&"pluck", -4.0, Vector2.INF, 0.8)
			if not everywhere:
				break
	if bed >= 0 and not everywhere:
		close_requested.emit()
