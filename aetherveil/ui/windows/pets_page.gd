class_name PetsPage
extends HBoxContainer
## Pestaña de mascotas del inventario: llamar o guardar, abrir huevos y dar golosinas.

var window: GameWindow
var _stand: PreviewStand
var _side: VBoxContainer
var _cards: GridContainer
var _picked: StringName = &""
var _is_egg: bool = false
var _shown: Array = []


func _ready() -> void:
	add_theme_constant_override(&"separation", 8)
	var left := VBoxContainer.new()
	_stand = PreviewStand.new()
	_stand.custom_minimum_size = Vector2(150, 84)
	left.add_child(_stand)
	_side = VBoxContainer.new()
	_side.custom_minimum_size = Vector2(150, 92)
	left.add_child(_side)
	add_child(left)
	_cards = GridContainer.new()
	_cards.columns = 3
	_cards.custom_minimum_size = Vector2(270, 140)
	_cards.size_flags_vertical = SIZE_SHRINK_BEGIN
	add_child(_cards)


func refresh() -> void:
	var profile := window.profile
	if _picked == &"" or (_is_egg and profile.eggs.get(_picked, 0) <= 0) or (not _is_egg and not profile.pets.has(_picked)):
		_is_egg = false
		_picked = profile.pet
		if _picked == &"" and not profile.pets.is_empty():
			_picked = profile.pets.keys()[0]
		for id: StringName in profile.eggs:
			if profile.eggs[id] > 0 and _picked == &"":
				_picked = id
				_is_egg = true
	UiKit.clear(_cards)
	for id: StringName in PetDB.ALL:
		var info: Dictionary = PetDB.ALL[id]
		if profile.eggs.get(id, 0) > 0:
			_add(GoodsCard.create(ItemDB.icon(info.egg), String(info.name) if PetDB.needs_nest(id) else "Huevo de %s" % info.name, info.color, Vector2(86, 80)), id, true, "Para el nido" if PetDB.needs_nest(id) else "¡Listo para abrir!")
		if profile.pets.has(id):
			var card := GoodsCard.create(null, info.name, info.color, Vector2(86, 80))
			var face := Pet.portrait(id, PetDB.form(profile.pet_level(id), profile.hearts(id)))
			face.frame_coords = Vector2i(8, 0)
			face.position = Vector2(43, 50)
			card.add_child(face)
			_add(card, id, false, "Nivel %d%s" % [profile.pet_level(id), " · contigo" if profile.pet == id else ""])
	UiKit.clear(_side)
	if _picked == &"":
		_shown = []
		_side.add_child(UiKit.paragraph("Todavía no tienes mascotas. En el Bazar del Velo hay dos huevos distintos cada día.", 148))
		return
	var level := profile.pet_level(_picked)
	var now := [_picked, _is_egg, PetDB.form(level, profile.hearts(_picked))]
	if now != _shown:
		_shown = now
		_stand.show_pet(_picked, PetDB.form(level, profile.hearts(_picked)))
		_stand.modulate = Color(0.35, 0.3, 0.55) if _is_egg else Color.WHITE
	if _is_egg:
		_side.add_child(UiKit.label("Algo se mueve dentro…", UiKit.GOLD))
		if PetDB.needs_nest(_picked):
			_side.add_child(UiKit.paragraph("Un Huevo de Eco solo nace en el nido del establo de tu isla.", 148))
			return
		_side.add_child(UiKit.big_button("Abrir el huevo", _hatch))
		return
	var info: Dictionary = PetDB.ALL[_picked]
	_side.add_child(UiKit.label("%s · nivel %d" % [info.name, level], info.color))
	_side.add_child(UiKit.hearts(profile.hearts(_picked), PetDB.HEARTS))
	_side.add_child(UiKit.paragraph(PetDB.describe(_picked, level, profile.hearts(_picked)), 148))
	var hearts := profile.hearts(_picked)
	var grown := level >= PetDB.MAX_LEVEL
	var full := grown and profile.hearts(_picked) >= PetDB.HEARTS
	if not grown:
		var eaten: int = profile.pets[_picked]
		_side.add_child(UiKit.label("Siguiente nivel: %d/%d golosinas" % [eaten - PetDB.NEEDED[level - 1], PetDB.NEEDED[level] - PetDB.NEEDED[level - 1]], UiKit.DIM))
	var next := PetDB.next_form(level, profile.hearts(_picked))
	if next != "":
		_side.add_child(UiKit.paragraph("Siguiente forma: %s" % next, 148, UiKit.GOLD))
	var line := HBoxContainer.new()
	line.add_child(UiKit.big_button("Guardar" if profile.pet == _picked else "Llamar", func() -> void:
		profile.call_pet(_picked)
		Sfx.play(&"pet")))
	line.add_child(UiKit.big_button("Nivel máximo" if full else "Dar golosina (%d)" % profile.treats, func() -> void:
		if profile.feed_pet(_picked):
			Sfx.play(&"pet_eat")
			window.ui.sparkle(_stand.get_global_rect().get_center(), info.color, 16)
			if PetDB.form(level, hearts) < profile.pet_form(_picked):
				Sfx.play(&"level_up")
				window.ui.notice("¡%s ha evolucionado! Ahora es %s" % [info.name, PetDB.FORM_NAMES[profile.pet_form(_picked)].to_lower()], UiKit.GOLD)
			elif profile.pet_level(_picked) > level:
				Sfx.play(&"level_up", -4.0)
				window.ui.notice("¡%s sube al nivel %d!" % [info.name, profile.pet_level(_picked)], info.color), not full and profile.treats > 0))
	_side.add_child(line)


func _add(card: GoodsCard, id: StringName, egg: bool, state: String) -> void:
	card.state = state
	card.selected = id == _picked and egg == _is_egg
	card.picked.connect(func() -> void:
		_picked = id
		_is_egg = egg
		refresh())
	_cards.add_child(card)


func _hatch() -> void:
	var id := _picked
	if not window.profile.hatch(id):
		return
	Sfx.play(&"rare")
	var middle := _stand.get_global_rect().get_center()
	window.ui.sparkle(middle, PetDB.ALL[id].color, 40)
	window.ui.sparkle(middle, Color.WHITE, 20)
	window.ui.notice("¡Ha nacido %s!" % PetDB.ALL[id].name, PetDB.ALL[id].color)
	_is_egg = false
