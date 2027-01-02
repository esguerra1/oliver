class_name PathWindow
extends GameWindow
## Tu camino: para qué se juega, en una pantalla. Los nueve sellos, lo que da cada uno puesto en tu personaje y lo que toca ahora.

const CARD := Vector2(58, 50)
const SIDE: float = 150.0

## Con cuál se abre; vacío, el siguiente por liberar.
static var picked: StringName = &""
## El premio de los nueve, que no es de ninguna zona.
const LAST: StringName = &"last"

var _grid: GridContainer
var _crown: Button
var _stand: PreviewStand
var _side: VBoxContainer
var _shown: StringName = &""


func build() -> void:
	var count := Seals.count(profile)
	var coming := Seals.next_title(count)
	content.add_child(UiKit.label(Seals.WHAT, UiKit.TEXT))
	content.add_child(UiKit.label("Sellos: %d de %d · Te llaman «%s»%s" % [count, Seals.all().size(), Seals.title(count), "" if coming.is_empty() else " · con %d, «%s»" % [coming[0], coming[1]]], Color("#8ff5e4")))
	var left := VBoxContainer.new()
	_grid = GridContainer.new()
	_grid.columns = 3
	left.add_child(_grid)
	_crown = UiKit.big_button("Con los nueve: %s" % Cosmetics.ALL[Seals.CROWN].name, func() -> void:
		picked = LAST
		refresh())
	left.add_child(_crown)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override(&"separation", 1)
	_side.custom_minimum_size.x = SIDE
	_stand = PreviewStand.new()
	_stand.custom_minimum_size = Vector2(SIDE, 124)
	var right := VBoxContainer.new()
	right.add_child(_stand)
	right.add_child(_side)
	content.add_child(UiKit.row([left, right]))
	right.size_flags_vertical = SIZE_SHRINK_BEGIN
	if picked == &"":
		picked = Seals.next(profile)
	if picked == &"":
		picked = LAST


func on_close() -> void:
	picked = &""


func refresh() -> void:
	UiKit.clear(_grid)
	for id in Seals.all():
		var lit := profile.cleared.has(id)
		var color: Color = Biomes.ALL[id].color
		var card := GoodsCard.create(Album.portrait(Biomes.ALL[id].boss), "", color if lit else Color("#6f668a"), CARD)
		card.paint = Color.WHITE if lit else Color(0.05, 0.04, 0.1)
		card.state = "Libre" if lit else "Ahora" if id == Seals.next(profile) else "?"
		card.selected = id == picked
		card.picked.connect(func() -> void:
			picked = id
			refresh())
		_grid.add_child(card)
	_tell(picked)


func _tell(id: StringName) -> void:
	UiKit.clear(_side)
	var last := id == LAST
	var lit := not last and profile.cleared.has(id)
	var prize: StringName = Seals.CROWN if last else Seals.PRIZES[id]
	if _shown != prize:
		_shown = prize
		var look := profile.look.duplicate()
		look[Cosmetics.ALL[prize].kind] = prize
		_stand.show_look(look)
	if not last:
		_side.add_child(UiKit.label(CrispText.fit(Seals.guardian(profile, id), SIDE), Biomes.ALL[id].color))
		_side.add_child(UiKit.label(Biomes.ALL[id].name, UiKit.DIM))
	_side.add_child(UiKit.paragraph("%s: %s" % ["Ya es tuyo" if prize in profile.cosmetics else "Da", Cosmetics.ALL[prize].name], SIDE, UiKit.GOLD))
	if prize in profile.cosmetics:
		var worn: bool = profile.look.get(Cosmetics.ALL[prize].kind, &"") == prize
		_side.add_child(UiKit.big_button("Puesto" if worn else "Ponérmelo", func() -> void:
			profile.wear(prize)
			Sfx.play(&"chain", -4.0), not worn))
	elif last:
		_side.add_child(UiKit.label("Libera a los nueve guardianes", UiKit.DIM))
	elif Biomes.unlocked(id, profile):
		_side.add_child(UiKit.primary_button("Ir al Portal", func() -> void: service_wanted.emit(&"portal"), ui.arena.in_hub() and Awakening.is_open(profile, &"portal")))
	else:
		_side.add_child(UiKit.label("Primero, el guardián anterior", UiKit.DIM))
