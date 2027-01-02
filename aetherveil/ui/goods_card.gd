class_name GoodsCard
extends Control
## Tarjeta grande para el dedo: dibujo, nombre, precio o estado y borde con el color de la rareza.

signal picked

var icon: Texture2D
var paint: Color = Color.WHITE
var title: String = ""
var state: String = ""
var cost: Dictionary = {}
var edge: Color = Color("#d8d6e6")
var selected: bool = false
var dimmed: bool = false
## El dibujo entero aunque haya que encogerlo; si no, llena la tarjeta y se recorta.
var whole: bool = false
var _inside: bool = false


static func create(p_icon: Texture2D, p_title: String, p_edge: Color, extent: Vector2 = Vector2(74, 62)) -> GoodsCard:
	var card := GoodsCard.new()
	card.icon = p_icon
	card.title = p_title
	card.edge = p_edge
	card.custom_minimum_size = extent
	card.clip_contents = true
	return card


func _ready() -> void:
	mouse_entered.connect(func() -> void:
		_inside = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_inside = false
		queue_redraw())


func _gui_input(event: InputEvent) -> void:
	if TouchScroll.tapped(self, event):
		UiKit.squeeze(self)
		Sfx.play(&"ui", -8.0)
		picked.emit()


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	draw_rect(area, UiKit.INK)
	draw_rect(area.grow(-1), Color("#2b2546").lerp(edge, 0.2 if selected or _inside else 0.07))
	# Brillo del color de la rareza al pie.
	for i in 4:
		draw_rect(Rect2(2, size.y - 6.0 - i * 5.0, size.x - 4, 5), Color(edge, 0.15 - i * 0.035))
	draw_rect(area.grow(-1.5), UiKit.GOLD if selected else Color(edge, 0.9), false, 1.0)
	if icon != null:
		# Lo que no cabe se encoge a la mitad o al tercio: así los cuadros del dibujo siguen siendo iguales.
		var room := Vector2(size.x - 6.0, size.y - 18.0)
		var shrink := clampi(ceili(maxf(icon.get_width() / room.x, icon.get_height() / room.y) - 0.25), 1, 4) if whole else 1
		var drawn := icon.get_size() / shrink
		var top := 4.0 if not whole else maxf(3.0, room.y - drawn.y + 2.0)
		draw_texture_rect(icon, Rect2(Vector2((size.x - drawn.x) * 0.5, top - (1 if _inside else 0)).floor(), drawn), false, Color(paint, 0.4) if dimmed else paint)
	var words := CrispText.BODY.get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, size.x - 4, CrispText.BODY_SIZE)
	draw_multiline_string(CrispText.BODY, Vector2(2, size.y - 16.0 - words.y + 9.0), title, HORIZONTAL_ALIGNMENT_CENTER, size.x - 4, CrispText.BODY_SIZE, -1, UiKit.TEXT if not dimmed else UiKit.DIM)
	if state != "":
		CrispText.draw(self, Vector2(size.x * 0.5, size.y - 5), state, UiKit.BETTER if not dimmed else UiKit.DIM, 0.5)
		return
	var parts: Array[Array] = []
	var wide := 0.0
	for id: StringName in cost:
		if int(cost[id]) > 0:
			var text := str(cost[id])
			parts.append([id, text])
			wide += 12.0 + CrispText.width(text) + 3.0
	var x := floorf((size.x - wide) * 0.5) + 1.0
	for part in parts:
		draw_texture_rect(ItemDB.icon(EconomyManager.info(part[0]).iconKey, true), Rect2(x, size.y - 14, 11, 11), false)
		var enough: bool = EconomyManager.amount(part[0]) >= int(cost[part[0]])
		CrispText.draw(self, Vector2(x + 12, size.y - 5), part[1], EconomyManager.info(part[0]).color if enough else Color("#ff6b6b"))
		x += 15.0 + CrispText.width(part[1])
