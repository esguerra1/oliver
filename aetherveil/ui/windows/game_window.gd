class_name GameWindow
extends PanelContainer
## Base de toda ventana: título, cierre, animación de entrada y zona de detalles a la derecha.

signal close_requested
## Pide abrir otra ventana en su lugar.
signal service_wanted(id: StringName)

var ui: GameUi
var profile: PlayerProfile
var content: VBoxContainer
var title: String = ""
## Con qué servicio se abrió (GameUi.SERVICES).
var service: StringName = &""
var _details: VBoxContainer


func _init(p_title: String = "") -> void:
	title = p_title


func _ready() -> void:
	theme = UiKit.theme()
	var column := VBoxContainer.new()
	add_child(column)
	var close := UiKit.button("X", func() -> void: close_requested.emit())
	column.add_child(UiKit.row([UiKit.label(title, UiKit.GOLD, true), UiKit.space(), close]))
	content = VBoxContainer.new()
	column.add_child(content)
	build()
	refresh()
	_center.call_deferred()


func _center() -> void:
	reset_size()
	position = ((get_viewport_rect().size - size) * 0.5).floor()
	pivot_offset = size * 0.5
	scale = Vector2(0.9, 0.8)
	modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(self, ^"scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, ^"modulate:a", 1.0, 0.1)


## Se crea una vez.
func build() -> void:
	pass


## Se repite cada vez que cambia el perfil.
func refresh() -> void:
	pass


func on_open() -> void:
	pass


func on_close() -> void:
	pass


## Da el aviso de error o, si no lo hay, el de éxito. Devuelve si salió bien.
func tell(problem: String, done: String) -> bool:
	if problem != "" or done != "":
		Social.alerted.emit(&"info", "", problem if problem != "" else done, "")
	return problem == ""


## Cobra o avisa de que no alcanza.
func _pay(cost: Dictionary) -> bool:
	if not EconomyManager.spend(cost):
		ui.notice("No te alcanza")
		Sfx.play(&"lock", -4.0)
		return false
	Sfx.play(&"money", -2.0)
	ui.sparkle(get_global_mouse_position(), Color("#ffc84a"))
	return true


## Lo que llevas de cada material, en una fila.
func purse(ids: Array) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_child(UiKit.label("Tienes:", UiKit.DIM))
	for id: StringName in ids:
		line.add_child(UiKit.icon(EconomyManager.info(id).icon))
		line.add_child(UiKit.label(str(EconomyManager.amount(id)), EconomyManager.info(id).color))
	return line


# --- Panel de detalles ------------------------------------------------------------------------------

func details_panel(width: float, height: float) -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override(&"panel", UiKit.box("box", 4, 5))
	frame.custom_minimum_size = Vector2(width, height)
	_details = VBoxContainer.new()
	_details.add_theme_constant_override(&"separation", 1)
	frame.add_child(_details)
	_details.add_child(UiKit.paragraph("Toca un objeto para ver los detalles; tócalo otra vez para usarlo." if TouchControls.active else "Pasa el ratón por encima para ver los detalles.", width - 10, Color("#6f668a")))
	return frame


func describe_item(item: ItemInstance, against: ItemInstance = null) -> void:
	UiKit.clear(_details)
	if item == null:
		return
	var width := _details.get_parent_control().custom_minimum_size.x - 10
	_details.add_child(UiKit.paragraph(item.title(), width, item.color()))
	_details.add_child(UiKit.label("%s · nivel %d" % [ItemDB.RARITY_NAMES[item.rarity], item.item_level], UiKit.DIM))
	var stats := item.stats()
	var other := against.stats() if against != null and against != item else {}
	for key: StringName in stats:
		if not Stats.INFO.has(key) or absf(stats[key]) < 0.0005:
			continue
		var better := float(stats[key]) - float(other.get(key, 0.0))
		var color := Color("#ff8a8a") if float(stats[key]) < 0.0 else UiKit.TEXT
		if against != null and against != item:
			color = Color("#8df0a0") if better > 0.0005 else Color("#ff9a8a") if better < -0.0005 else UiKit.TEXT
		_details.add_child(UiKit.label(Stats.describe(key, stats[key]), color))
	for rune in item.runes:
		_details.add_child(UiKit.label("Hueco vacío" if rune == &"" else ItemDB.RUNES[rune].display_name, Color("#6f668a") if rune == &"" else ItemDB.RUNES[rune].color))
	if item.data().slot == ItemData.Slot.WEAPON:
		var weapon := ItemDB.WEAPONS[item.data().weapon_id]
		_details.add_child(UiKit.paragraph("%s. Con Foco: %s" % [weapon.skill_1.display_name, weapon.focus_skill.display_name], width))
	var set_id := item.data().set_id
	if set_id != &"":
		var count: int = profile.set_counts().get(set_id, 0)
		_details.add_child(UiKit.paragraph("%s (%d/2): %s" % [ItemDB.SETS[set_id].name, mini(2, count), Stats.describe_all(ItemDB.SETS[set_id].stats, ", ")],
				width, Color("#8df0a0") if count >= 2 else UiKit.DIM))


func describe_text(heading: String, text: String, color: Color = UiKit.GOLD) -> void:
	UiKit.clear(_details)
	var width := _details.get_parent_control().custom_minimum_size.x - 10
	_details.add_child(UiKit.paragraph(heading, width, color))
	_details.add_child(UiKit.paragraph(text, width))


## Bolsa como rejilla reutilizable (inventario, forja, comercio).
func fill_bag(grid: GridContainer, on_click: Callable, chosen: Array = []) -> void:
	UiKit.clear(grid)
	for i in PlayerProfile.BAG_SIZE:
		var slot := ItemSlot.create()
		var item: ItemInstance = profile.bag[i] if i < profile.bag.size() else null
		slot.show_item(item)
		slot.selected = item != null and item in chosen
		if item != null:
			slot.hovered.connect(func(inside: bool) -> void:
				if inside:
					describe_item(item, worn_like(item)))
			slot.clicked.connect(func(button: int) -> void: on_click.call(item, button))
		grid.add_child(slot)


func worn_like(item: ItemInstance) -> ItemInstance:
	for gear_slot in PlayerProfile.GEAR:
		if PlayerProfile.SLOT_OF[gear_slot] == item.data().slot:
			var worn: ItemInstance = profile.gear[gear_slot]
			if worn != null and (item.data().slot != ItemData.Slot.WEAPON or worn.base_id == item.base_id):
				return worn
	return null
