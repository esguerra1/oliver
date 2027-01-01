class_name CrispText
extends RefCounted
## La letra del juego en un solo sitio: qué fuente, a qué tamaño y siempre con borde oscuro, para que se lea sobre nieve,
## lava o cristal. Cada fuente va a su tamaño justo, el único en el que ningún píxel queda a medias.

const BODY: FontFile = preload("res://assets/fonts/pixelify.ttf")
const TITLE: FontFile = preload("res://assets/fonts/silkscreen.ttf")
const BODY_SIZE: int = 11
const TITLE_SIZE: int = 16
## De línea a línea en un texto de varias.
const LINE: int = 13
const EDGE := Color("#0b0d14")


static func width(text: String, title: bool = false) -> float:
	return (TITLE if title else BODY).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE if title else BODY_SIZE).x


## Escribe en `canvas` con la base de la letra en `at`. `align`: 0 izquierda, 0.5 centrado, 1 derecha.
## `scale`: veces el tamaño justo (2 para los números que gritan).
static func draw(canvas: CanvasItem, at: Vector2, text: String, color: Color = Color.WHITE, align: float = 0.0, title: bool = false, scale: int = 1) -> void:
	if text == "" or color.a <= 0.01:
		return
	var font := TITLE if title else BODY
	var points := (TITLE_SIZE if title else BODY_SIZE) * scale
	var from := at.round() if align == 0.0 else (at - Vector2(width(text, title) * scale * align, 0)).round()
	canvas.draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 3 if points < 20 else 4, Color(EDGE, color.a))
	canvas.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)


## Letra menuda, para rótulos en el suelo: la de los títulos a la mitad exacta.
static func small(canvas: CanvasItem, at: Vector2, text: String, color: Color) -> void:
	canvas.draw_string_outline(TITLE, at.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE / 2, 2, Color(EDGE, color.a))
	canvas.draw_string(TITLE, at.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE / 2, color)


static func small_width(text: String) -> float:
	return TITLE.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE / 2).x


## Sin borde: solo sobre un fondo liso y claro.
static func plain(canvas: CanvasItem, at: Vector2, text: String, color: Color) -> void:
	canvas.draw_string(BODY, at.round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, BODY_SIZE, color)


## Parte el texto en renglones que caben en `room`.
static func wrap(text: String, room: float) -> PackedStringArray:
	var rows: PackedStringArray = []
	var row := ""
	for word in text.split(" ", false):
		if row != "" and width(row + " " + word) > room:
			rows.append(row)
			row = word
		else:
			row = word if row == "" else row + " " + word
	if row != "":
		rows.append(row)
	return rows


## Recorta con «…» lo que no quepa.
static func fit(text: String, room: float) -> String:
	if width(text) <= room:
		return text
	var shown := text
	while shown.length() > 1 and width(shown + "…") > room:
		shown = shown.left(-1)
	return shown.strip_edges() + "…"
