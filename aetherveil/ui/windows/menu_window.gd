class_name MenuWindow
extends GameWindow
## El único botón de menú (☰): lo de todos los días arriba y grande; lo demás, debajo. Lo que aún no está abierto no aparece.

## Servicio, texto, icono, si es solo de la plaza y la isla, y página con la que se abre.
const MAIN: Array[Array] = [
	[&"path", "Camino", &"quest", false], [&"character", "Ficha", &"helm_plain", false],
	[&"travel", "Isla", &"island", true], [&"shop", "Tienda", &"coin", true], [&"bazaar", "Bazar", &"fragments", true],
	[&"social", "Amigos", &"", false], [&"daily", "Regalo", &"gift", true], [&"pause", "Ajustes", &"home", false],
]
const MORE: Array[Array] = [
	[&"portal", "Portal", &"portal", true], [&"inventory", "Mochila", &"chest", false, InventoryWindow.Page.WEAPONS], [&"talents", "Talentos", &"book", false],
	[&"contracts", "Historia", &"scroll", true], [&"forge", "Forja", &"hammer", true], [&"tavern", "Taberna", &"dish", true],
	[&"pets", "Mascotas", &"paw", false, InventoryWindow.Page.PETS], [&"creator", "Aspecto", &"look_skin", false], [&"emotes", "Gestos", &"", false],
	[&"album", "Álbum", &"book", false], [&"guides", "Guía rápida", &"map", false], [&"account", "Cuenta", &"key", false],
]


func build() -> void:
	var first := _grid(8, 3)
	for entry in MAIN.filter(_open):
		var button := _button(entry, Vector2(50, 46))
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		first.add_child(button)
	content.add_child(first)
	var rest := _grid(4, 4)
	for entry in MORE.filter(_open):
		var button := _button(entry, Vector2(104, 26))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rest.add_child(button)
	content.add_child(rest)
	if NetworkManager.room_code() != "":
		var code := NetworkManager.room_code()
		content.add_child(UiKit.row([UiKit.label("Sala: %s" % code, Color("#8ff5e4")), UiKit.space(), UiKit.button("Copiar código", func() -> void:
			WebShell.copy(code)
			ui.notice("Código %s copiado" % code, Color("#8ff5e4"))), UiKit.button("Invitar", func() -> void: WebShell.invite(code))]))


func _open(entry: Array) -> bool:
	return Awakening.is_open(profile, entry[0])


func _grid(columns: int, gap: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override(&"h_separation", gap)
	grid.add_theme_constant_override(&"v_separation", gap)
	return grid


func _button(entry: Array, extent: Vector2) -> Button:
	var count := pending(entry[0]) if entry.size() < 5 else 0
	var button := UiKit.button(entry[1], func() -> void:
		if entry[0] == &"emotes":
			close_requested.emit()
			ui.wheel.open_sticky()
			return
		if entry.size() > 4:
			InventoryWindow.page = entry[4]
		service_wanted.emit(&"inventory" if entry[0] == &"pets" else entry[0]))
	button.icon = ItemDB.icon(entry[2], true) if entry[2] != &"" else EmoteWheel.icon(&"friends" if entry[0] == &"social" else &"laugh")
	button.custom_minimum_size = extent
	button.disabled = entry[3] and not ui.arena.in_hub()
	button.tooltip_text = "Solo en la plaza o en tu isla" if button.disabled else ""
	if count > 0 and not button.disabled:
		var badge := UiKit.label(str(mini(count, 99)), UiKit.GOLD)
		badge.add_theme_color_override(&"font_outline_color", CrispText.EDGE)
		badge.add_theme_constant_override(&"outline_size", 3)
		badge.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
		badge.grow_horizontal = GROW_DIRECTION_BEGIN
		badge.position += Vector2(-4, 1)
		button.add_child(badge)
	return button


## Lo pendiente de cada apartado, como «(2)».
static func pending(id: StringName) -> int:
	var profile := SaveManager.profile
	match id:
		&"social": return Social.book("requests").size()
		&"talents": return profile.talent_points() if Awakening.is_open(profile, &"talents") else 0
		&"daily": return 1 if DailyRewards.can_claim(profile) and Awakening.is_open(profile, &"daily") else 0
		&"contracts": return 1 if Story.is_done(profile) and Awakening.is_open(profile, &"contracts") else 0
	return 0
