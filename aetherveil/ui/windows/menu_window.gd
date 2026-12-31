class_name MenuWindow
extends GameWindow
## ☰: todo lo que no hace falta tener a mano en combate.

## Servicio, texto, icono, si es solo de la plaza y la isla, y página con la que se abre.
const ENTRIES: Array[Array] = [
	[&"portal", "Portal", &"portal", true], [&"travel", "Isla", &"island", true], [&"contracts", "Contratos", &"quest", true],
	[&"forge", "Forja", &"hammer", true], [&"shop", "Mercado", &"coin", true], [&"tavern", "Taberna", &"dish", true],
	[&"bazaar", "Bazar", &"fragments", true], [&"inventory", "Equipo", &"chest", false, InventoryWindow.Page.WEAPONS], [&"inventory", "Mascotas", &"paw", false, InventoryWindow.Page.PETS],
	[&"daily", "Regalo diario", &"gift", true],
	[&"talents", "Talentos", &"book", false], [&"creator", "Aspecto", &"look_skin", false], [&"social", "Amigos", &"", false], [&"emotes", "Gestos", &"", false],
	[&"guides", "Guía Rápida (?)", &"map", false], [&"account", "Cuenta", &"key", false], [&"pause", "Ajustes", &"home", false],
]


func build() -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", 4)
	grid.add_theme_constant_override(&"v_separation", 4)
	var hub := ui.arena.in_hub()
	for entry in ENTRIES:
		var button := UiKit.button(entry[1] + _news(entry[0], entry[1]), func() -> void:
			if entry[0] == &"emotes":
				close_requested.emit()
				ui.wheel.open_sticky()
				return
			if entry.size() > 4:
				InventoryWindow.page = entry[4]
			service_wanted.emit(entry[0]))
		button.icon = ItemDB.icon(entry[2], true) if entry[2] != &"" else EmoteWheel.icon(&"friends" if entry[0] == &"social" else &"laugh")
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(112, 27)
		button.disabled = entry[3] and not hub
		button.tooltip_text = "Solo en la plaza o en tu isla" if button.disabled else ""
		grid.add_child(button)
	content.add_child(grid)
	if NetworkManager.room_code() != "":
		var code := NetworkManager.room_code()
		content.add_child(UiKit.row([UiKit.label("Sala: %s" % code, Color("#8ff5e4")), UiKit.space(), UiKit.button("Copiar código", func() -> void:
			WebShell.copy(code)
			ui.notice("Código %s copiado" % code, Color("#8ff5e4"))), UiKit.button("Invitar", func() -> void: WebShell.invite(code))]))


## Lo pendiente de cada apartado, como «(2)».
static func pending(id: StringName) -> int:
	var profile := SaveManager.profile
	match id:
		&"social": return Social.book("requests").size()
		&"talents": return profile.talent_points()
		&"daily": return 1 if DailyRewards.can_claim(profile) and profile.tutorial_done else 0
		&"contracts": return 1 if Story.is_done(profile) else 0
	return 0


func _news(id: StringName, _text: String) -> String:
	var count := pending(id)
	return " (%d)" % count if count > 0 else ""
