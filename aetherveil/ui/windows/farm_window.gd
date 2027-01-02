class_name FarmWindow
extends GameWindow
## Huerta: qué plantar, regar y abonar, cómo va cada bancal y vender la cosecha.

## Bancal que se ha tocado; -1 si se abrió desde el camino.
static var bed: int = -1
## Lo que se está mirando: cultivos de diario, de caldo o raros (HomeState.CROPS.tier).
static var _tier: int = 1

const TIERS: Array[String] = ["De diario", "De caldo", "Raros"]
const HINTS: Array[String] = ["Maduran al terminar cualquier incursión.", "Al recogerlos con lluvia, de noche o abonados de día, pueden mutar.", "Solo nacen de una semilla mutada."]

var _area: HBoxContainer
var _clocks: Array[Label] = []
var _bars: Array[ProgressBar] = []
var _tick: float = 0.0


static func clock(seconds: int) -> String:
	return "%d h %02d min" % [seconds / 3600, seconds / 60 % 60] if seconds >= 3600 else "%d:%02d" % [seconds / 60, seconds % 60]


func build() -> void:
	_area = HBoxContainer.new()
	_area.add_theme_constant_override(&"separation", 8)
	content.add_child(_area)


func on_close() -> void:
	bed = -1


func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 1.0
		for i in _clocks.size():
			_clocks[i].text = _state(i)
			_bars[i].value = profile.home.progress(i)


func _state(i: int) -> String:
	var left := profile.home.left(i)
	return "Vacío" if left < 0 else "¡Lista!" if left == 0 else clock(left)


func refresh() -> void:
	UiKit.clear(_area)
	_clocks.clear()
	_bars.clear()
	_area.add_child(_show_beds())
	_area.add_child(_show_seeds())


func _beds_where(test: Callable) -> Array:
	return range(profile.home.bed_count()).filter(test)


func _show_beds() -> VBoxContainer:
	var home := profile.home
	var beds := VBoxContainer.new()
	beds.add_child(UiKit.label("Bancales", UiKit.GOLD))
	var grid := GridContainer.new()
	grid.columns = 2
	for i in home.bed_count():
		var entry := home.beds[i]
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override(&"panel", UiKit.box("button_hover" if i == bed else "box", 4, 4))
		var state := UiKit.label(_state(i), UiKit.BETTER if home.left(i) == 0 else UiKit.DIM)
		_clocks.append(state)
		var words := VBoxContainer.new()
		words.custom_minimum_size.x = 50
		words.add_theme_constant_override(&"separation", 1)
		words.add_child(state)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(48, 6)
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.value = home.progress(i)
		_bars.append(bar)
		words.add_child(bar)
		var picture := UiKit.icon(EconomyManager.info(entry.crop).iconKey if not entry.is_empty() else &"seed_wheat")
		if entry.is_empty():
			picture.modulate = Color(0.3, 0.3, 0.4)
		else:
			words.add_child(UiKit.label("%s%s" % ["Regada" if int(entry.watered) > 0 else "Seca", " · Abonada" if entry.fertilized else ""], Color("#7fc8ff") if int(entry.watered) > 0 else UiKit.DIM))
		frame.add_child(UiKit.row([picture, words]))
		grid.add_child(frame)
	beds.add_child(grid)
	var dry := _beds_where(home.can_water)
	var poor := _beds_where(home.can_fertilize)
	var compost := HomeState.compost()
	beds.add_child(UiKit.row([
		UiKit.big_button("Regar todo", func() -> void:
			for i: int in dry:
				home.water(i)
			Sfx.play(&"water_pour")
			ui.sparkle(get_global_mouse_position(), Color("#7fc8ff"), 18), not dry.is_empty()),
		UiKit.big_button("Abonar", func() -> void:
			for i: int in poor:
				var bag := HomeState.compost()
				if bag != &"" and EconomyManager.spend({ bag: 1 }):
					home.fertilize(i)
			Sfx.play(&"pluck", -4.0, Vector2.INF, 0.7)
			ui.sparkle(get_global_mouse_position(), Color("#b8f07a"), 18), not poor.is_empty() and compost != &""),
		UiKit.icon(&"mat_dust"), UiKit.label(str(EconomyManager.amount(&"dust") + EconomyManager.amount(&"remains")))]))
	if not home.next_level(&"farm").is_empty():
		beds.add_child(UiKit.big_button("Mejorar la huerta", func() -> void: service_wanted.emit(&"build_farm")))
	return beds


func _show_seeds() -> VBoxContainer:
	var free := _beds_where(func(i: int) -> bool: return profile.home.beds[i].is_empty()).size()
	var seeds := VBoxContainer.new()
	seeds.add_child(UiKit.label("Plantar" if free > 0 else "Todo plantado", UiKit.GOLD))
	seeds.add_child(UiKit.tabs(TIERS, _tier - 1, func(i: int) -> void:
		_tier = i + 1
		refresh()))
	seeds.add_child(UiKit.paragraph(HINTS[_tier - 1], 250))
	for id: StringName in HomeState.CROPS:
		var crop: Dictionary = HomeState.CROPS[id]
		if int(crop.tier) != _tier:
			continue
		var cost := HomeState.seed_cost(id, profile)
		var words := UiKit.label("%s\nTarda %s" % [crop.name, clock(profile.home.crop_time(id))], UiKit.TEXT if not cost.is_empty() else UiKit.DIM)
		words.custom_minimum_size.x = 82
		var line := UiKit.row([UiKit.icon(StringName("seed_%s" % id)), words])
		if cost.is_empty():
			line.add_child(UiKit.paragraph(crop.how if crop.has("how") else "Semillas: %s" % Biomes.ALL[crop.biome].name, 150, UiKit.DIM))
		else:
			var one := UiKit.button("Plantar", _plant.bind(id, false))
			one.disabled = free == 0
			var all := UiKit.button("Todos", _plant.bind(id, true))
			all.disabled = free < 2
			var grain := EconomyManager.amount(StringName("seed_%s" % id))
			for child: Control in [UiKit.label("Tienes %d" % grain, UiKit.BETTER) if grain > 0 else UiKit.price(cost), UiKit.space(), one, all]:
				child.size_flags_vertical = SIZE_SHRINK_CENTER
				line.add_child(child)
		seeds.add_child(line)
	seeds.add_child(UiKit.label("Vender", UiKit.GOLD))
	var sell := HFlowContainer.new()
	sell.custom_minimum_size.x = 250
	for id: StringName in HomeState.CROPS:
		var amount := EconomyManager.amount(id)
		if amount <= 0:
			continue
		var worth: int = amount * int(EconomyManager.MATERIALS[id].sellPrice)
		sell.add_child(UiKit.icon(EconomyManager.info(id).iconKey))
		sell.add_child(UiKit.button("%d" % worth, func() -> void:
			if EconomyManager.spend({ id: amount }):
				EconomyManager.add(EconomyManager.AMBER, worth)
				Sfx.play(&"money", 0.0)
				ui.sparkle(get_global_mouse_position(), Color("#ffc84a"))))
	sell.add_child(UiKit.icon(EconomyManager.info(EconomyManager.AMBER).iconKey) if sell.get_child_count() > 0 else UiKit.label("Aún no tienes cosecha", UiKit.DIM))
	seeds.add_child(sell)
	return seeds


func _plant(crop: StringName, everywhere: bool) -> void:
	var home := profile.home
	var order: Array = range(home.bed_count())
	if bed >= 0:
		order.push_front(bed)
	for i: int in order:
		if home.beds[i].is_empty():
			var cost := HomeState.seed_cost(crop, profile)
			if cost.is_empty() or not _pay(cost):
				return
			home.plant(i, crop)
			Sfx.play(&"pluck", -4.0, Vector2.INF, 0.8)
			if not everywhere:
				break
	if bed >= 0 and not everywhere:
		close_requested.emit()
