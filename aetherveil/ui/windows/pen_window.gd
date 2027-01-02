class_name PenWindow
extends GameWindow
## Establo: cuidar a las mascotas (caricias, golosinas y cosecha), elegir cuáles pasean por el prado, el comedero, el nido de los
## Huevos de Eco y los regalos que han juntado.

const CARD := Vector2(66, 70)
const WIDE: float = 424.0

var _picked: StringName = &""
var _nest_clock: Label
var _tick: float = 0.0


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or not is_instance_valid(_nest_clock):
		return
	_tick = 1.0
	var left := profile.home.nest_left()
	if left == 0:
		refresh()
	else:
		_nest_clock.text = FarmWindow.clock(left)


func refresh() -> void:
	UiKit.clear(content)
	_nest_clock = null
	_show_nest()
	if profile.pets.is_empty():
		content.add_child(UiKit.paragraph("Aquí pasean las mascotas que no llevas contigo. Consigue huevos en el Bazar de Vespera; los jefes, muy de vez en cuando, dejan un Huevo de Eco.", 300))
		return
	if not profile.pets.has(_picked):
		_picked = profile.pets.keys()[0]
	var line := HBoxContainer.new()
	var loose := profile.home.loose(profile)
	for id: StringName in profile.pets:
		var card := GoodsCard.create(null, "", PetDB.ALL[id].color, CARD)
		var face := Pet.portrait(id, profile.pet_form(id))
		face.frame_coords = Vector2i(8, 0)
		face.position = Vector2(CARD.x * 0.5, 50)
		card.add_child(face)
		card.selected = id == _picked
		card.state = "Contigo" if profile.pet == id else "En el prado" if id in loose else "Dentro"
		card.picked.connect(func() -> void:
			_picked = id
			refresh())
		line.add_child(card)
	if profile.pets.size() > 6:
		var slide := TouchScroll.create(line)
		slide.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		slide.custom_minimum_size = Vector2(WIDE, CARD.y)
		content.add_child(slide)
	else:
		content.add_child(line)
	_show_care()
	_show_meals()
	_show_gifts()


func _show_care() -> void:
	var info: Dictionary = PetDB.ALL[_picked]
	var hearts := profile.hearts(_picked)
	var level := profile.pet_level(_picked)
	content.add_child(UiKit.row([UiKit.label("%s · nivel %d" % [info.name, level], info.color), UiKit.hearts(hearts, PetDB.HEARTS), UiKit.label("Pasiva +%d%%" % roundi(hearts * PetDB.HEART_BONUS * 100.0), UiKit.BETTER if hearts > 0 else UiKit.DIM)]))
	content.add_child(UiKit.paragraph(PetDB.describe(_picked, level, hearts), WIDE))
	var next := PetDB.next_form(level, hearts)
	if next != "":
		content.add_child(UiKit.label("Siguiente forma: %s" % next, UiKit.GOLD))
	var done: bool = profile.caressed.get(_picked, 0) == Contracts.today()
	var full := PetDB.grown(level, hearts)
	var loose := _picked in profile.home.loose(profile)
	content.add_child(UiKit.row([
		UiKit.big_button("Mimada por hoy" if done else "Acariciar", func() -> void:
			if profile.caress(_picked):
				_cheer(1.5), not done),
		UiKit.big_button("Golosina (%d)" % profile.treats, _feed.bind(func() -> bool: return profile.feed_pet(_picked)), not full and profile.treats > 0),
		UiKit.big_button("Ya pasea fuera" if loose else "Sacar al prado", func() -> void:
			profile.home.favor(_picked)
			Sfx.play(&"pet"), not loose and profile.pet != _picked),
		UiKit.big_button("Dejar aquí" if profile.pet == _picked else "Llevar conmigo", func() -> void:
			profile.call_pet(_picked)
			Sfx.play(&"pet"))]))


## Dar de comer lo cosechado: lo raro alimenta mucho más.
func _show_meals() -> void:
	if PetDB.grown(profile.pet_level(_picked), profile.hearts(_picked)):
		return
	var line := HBoxContainer.new()
	line.add_child(UiKit.label("Darle:", UiKit.DIM))
	for crop in HomeState.CROPS:
		var cost := PetDB.CROPS_PER_MEAL[HomeState.CROPS[crop].tier - 1]
		if EconomyManager.amount(crop) < cost:
			continue
		var button := UiKit.button("x%d" % cost, _feed.bind(func() -> bool: return profile.feed_crop(_picked, crop)), EconomyManager.info(crop).iconKey)
		button.tooltip_text = EconomyManager.info(crop).name
		line.add_child(button)
	if line.get_child_count() == 1:
		line.add_child(UiKit.label("sin cosecha para darle de comer", UiKit.DIM))
	content.add_child(line)


func _show_gifts() -> void:
	var home := profile.home
	var free: int = profile.pets.size() - (1 if profile.pet != &"" else 0)
	var ready := home.gifts(free)
	content.add_child(HSeparator.new())
	var bottom := UiKit.row([UiKit.label("Regalos: %d de %d" % [ready, home.gift_cap()], UiKit.GOLD if ready > 0 else UiKit.DIM),
			UiKit.big_button("Recoger regalos" if ready > 0 else "Aún no hay nada", _collect.bind(ready), ready > 0), UiKit.space()])
	if home.trough_full():
		bottom.add_child(UiKit.label("Comedero lleno: regalos más deprisa", UiKit.BETTER))
	else:
		bottom.add_child(UiKit.price(HomeState.TROUGH_COST))
		bottom.add_child(UiKit.big_button("Llenar el comedero", func() -> void:
			if _pay(HomeState.TROUGH_COST):
				home.fill_trough()
				Sfx.play(&"pet_eat")))
	content.add_child(bottom)
	if not home.next_level(&"pen").is_empty():
		content.add_child(UiKit.button("Mejorar el establo", func() -> void: service_wanted.emit(&"build_pen"), &"hammer"))


## El nido: incubar un Huevo de Eco, cuánto le falta o abrirlo.
func _show_nest() -> void:
	var home := profile.home
	if home.nest.is_empty():
		for id: StringName in profile.eggs:
			if profile.eggs[id] > 0 and PetDB.needs_nest(id):
				content.add_child(UiKit.row([UiKit.icon(PetDB.ALL[id].egg), UiKit.label("Huevo de Eco: %s" % PetDB.ALL[id].name, PetDB.ALL[id].color), UiKit.space(), UiKit.primary_button("Poner en el nido", func() -> void:
					profile.warm_egg(id)
					Sfx.play(&"pet"))]))
		return
	var id: StringName = home.nest.id
	var left := home.nest_left()
	var line := UiKit.row([UiKit.icon(PetDB.ALL[id].egg), UiKit.label(PetDB.ALL[id].name, PetDB.ALL[id].color)])
	if left > 0:
		_nest_clock = UiKit.label(FarmWindow.clock(left), UiKit.GOLD)
		for part: Control in [UiKit.label("nace en", UiKit.DIM), _nest_clock, UiKit.label("· cada victoria lo adelanta %d h" % (PetDB.NEST_RUN / 3600), UiKit.DIM)]:
			line.add_child(part)
	else:
		line.add_child(UiKit.space())
		line.add_child(UiKit.primary_button("¡Está rompiendo! Abrir", func() -> void:
			if not profile.born(home.open_nest()):
				return
			_picked = id
			Sfx.play(&"rare")
			ui.sparkle(get_global_mouse_position(), PetDB.ALL[id].color, 40)
			ui.notice("¡Ha nacido %s!" % PetDB.ALL[id].name, PetDB.ALL[id].color)))
	content.add_child(line)


## Da de comer y celebra si con eso cambia de forma o sube de nivel.
func _feed(eat: Callable) -> void:
	var form := profile.pet_form(_picked)
	var level := profile.pet_level(_picked)
	if not eat.call():
		return
	_cheer(1.7)
	if profile.pet_form(_picked) > form:
		Sfx.play(&"level_up")
		ui.sparkle(get_global_mouse_position(), UiKit.GOLD, 40)
		ui.notice("¡%s ha evolucionado! Ahora es %s" % [PetDB.ALL[_picked].name, PetDB.FORM_NAMES[profile.pet_form(_picked)].to_lower()], UiKit.GOLD)
	elif profile.pet_level(_picked) > level:
		ui.notice("¡%s sube al nivel %d!" % [PetDB.ALL[_picked].name, profile.pet_level(_picked)], PetDB.ALL[_picked].color)


func _cheer(pitch: float) -> void:
	Sfx.play(&"pet_eat", 0.0, Vector2.INF, pitch)
	ui.sparkle(get_global_mouse_position(), PetDB.ALL[_picked].color, 14)
	ui.sparkle(get_global_mouse_position(), Color("#ff6b8f"), 14)


## Cosas pequeñas: un empujón, nunca un sustituto de las incursiones.
func _collect(amount: int) -> void:
	profile.home.empty_pen()
	var haul: Dictionary[StringName, int] = {}
	var treats := 0
	for i in amount:
		match randi() % 5:
			0, 1: haul[EconomyManager.AMBER] = haul.get(EconomyManager.AMBER, 0) + randi_range(10, 18)
			2: haul[&"fiber"] = haul.get(&"fiber", 0) + 1
			3: haul[&"wood"] = haul.get(&"wood", 0) + 1
			4: treats += 1 if randf() < 0.35 else 0
	profile.receive(haul)
	profile.treats += treats
	profile.changed.emit()
	var words := Salvage.describe(haul) + (", +%d golosinas" % treats if treats > 0 else "")
	ui.notice("Te han traído %s" % words.trim_prefix(", ") if words != "" else "Solo han traído una piedra bonita", Color("#8df0a0"))
	Sfx.play(&"money")
	ui.sparkle(get_global_mouse_position(), Color("#8df0a0"), 24)
