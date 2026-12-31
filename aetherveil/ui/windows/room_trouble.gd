class_name RoomTrouble
extends GameWindow
## No se pudo entrar en una sala, o se cortó: qué ha pasado en una frase y tres salidas claras.

signal retry(address: String)
signal go_home

const TITLES: Dictionary[StringName, String] = {
	&"full": "Sala llena", &"closed": "La sala se cerró", &"lost": "Se perdió la conexión", &"silent": "La sala no contesta", &"version": "Versiones distintas", &"link": "No se pudo entrar",
}
const HINTS: Dictionary[StringName, String] = {
	&"full": "Espera a que alguien salga y reintenta.", &"closed": "Pide a tu amigo que la abra otra vez, o juega por tu cuenta.", &"lost": "Tu progreso está guardado.",
	&"silent": "Quien la creó debe tener el juego abierto.", &"version": "Cierra el juego y vuelve a abrirlo en los dos teléfonos.", &"link": "Prueba a reintentar; suele entrar a la segunda.",
}

## Lo rellena quien la abre.
static var kind: StringName = &"link"
static var reason: String = ""
static var address: String = ""


func _init(_title: String = "") -> void:
	super(TITLES.get(kind, TITLES[&"link"]))


func closes_outside() -> bool:
	return false


func refresh() -> void:
	UiKit.clear(content)
	content.add_child(UiKit.paragraph(reason, 270, UiKit.TEXT))
	content.add_child(UiKit.paragraph(HINTS.get(kind, ""), 270))
	var again := UiKit.big_button("Reintentar", func() -> void:
		retry.emit(address)
		close_requested.emit(), address != "")
	var home := UiKit.big_button("Volver al Hub", func() -> void:
		close_requested.emit()
		go_home.emit())
	var link := UiKit.big_button("Copiar enlace de sala", func() -> void: pass, address != "")
	link.pressed.connect(func() -> void:
		WebShell.copy(WebShell.room_link(address))
		link.text = "¡Enlace copiado!")
	for button: Button in [again, home, link]:
		button.custom_minimum_size.y = 28
	content.add_child(UiKit.row([again, home, link]))
