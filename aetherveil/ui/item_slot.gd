class_name ItemSlot
extends Control
## Casilla de objeto o runa: marco, borde con el color de la rareza, huecos de runa y número.

signal clicked(button: int)
signal hovered(inside: bool)

## Todas las casillas del juego miden lo mismo.
const SIDE: int = 28

var item: ItemInstance
var icon: Texture2D
var ghost: Texture2D
var tint: Color = Color.WHITE
var count: int = -1
var selected: bool = false
var dimmed: bool = false
## Elegir no gasta nada: en táctil basta un toque.
var direct: bool = false

static var _tapped: int = 0

var _inside: bool = false


static func create() -> ItemSlot:
	var slot := ItemSlot.new()
	slot.custom_minimum_size = Vector2(SIDE, SIDE)
	return slot


func show_item(p_item: ItemInstance) -> ItemSlot:
	item = p_item
	icon = ItemDB.icon(p_item.data().icon, true) if p_item != null else null
	queue_redraw()
	return self


func show_icon(id: StringName, amount: int = -1, color: Color = Color.WHITE) -> ItemSlot:
	icon = ItemDB.icon(id, true)
	count = amount
	tint = color
	queue_redraw()
	return self


## Una entrada de ItemCatalog: su dibujo, cuántas se llevan y el borde de su rareza.
func show_entry(entry: Dictionary, amount: int = -1) -> ItemSlot:
	dimmed = amount == 0
	return show_icon(entry.iconKey, amount, ItemCatalog.rarity_color(entry.rarity))


func _ready() -> void:
	mouse_entered.connect(func() -> void: _hover(true))
	mouse_exited.connect(func() -> void: _hover(false))


func _hover(inside: bool) -> void:
	_inside = inside
	hovered.emit(inside)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed and press.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		accept_event()
		UiKit.squeeze(self)
		# En táctil no hay «pasar por encima»: el primer toque enseña los detalles y el segundo actúa.
		if TouchControls.active and not direct and _tapped != get_instance_id():
			_tapped = get_instance_id()
			Sfx.play(&"ui", -14.0)
			hovered.emit(true)
			return
		clicked.emit(press.button_index)


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	draw_rect(area, UiKit.INK)
	draw_rect(area.grow(-1), Color("#2f3650"))
	draw_rect(area.grow(-2), Color("#1a1e2e"))
	var edge := item.color() if item != null else tint
	if item != null or (icon != null and tint != Color.WHITE):
		draw_rect(area.grow(-2), Color(edge, 0.16))
		draw_rect(area.grow(-1.5), Color(edge, 0.95), false, 1.0)
	var picture := icon if icon != null else ghost
	if picture != null:
		var at := ((size - picture.get_size()) * 0.5).floor()
		if _inside and icon != null:
			at.y -= 1
		draw_texture(picture, at, Color(1, 1, 1, 0.22 if icon == null else 0.4 if dimmed else 1.0))
	if item != null:
		for i in item.runes.size():
			var at := Vector2(4 + i * 5, size.y - 6)
			draw_rect(Rect2(at - Vector2.ONE, Vector2(5, 5)), UiKit.INK)
			draw_rect(Rect2(at, Vector2(3, 3)), ItemDB.RUNES[item.runes[i]].color if item.runes[i] != &"" else Color("#4b4266"))
		if item.upgrade > 0:
			_corner("+%d" % item.upgrade, UiKit.GOLD)
	elif count >= 0:
		_corner(str(count), UiKit.TEXT if count > 0 else Color("#ff6b6b"))
	if selected:
		draw_rect(area.grow(-0.5), UiKit.GOLD, false, 1.0)
	elif _inside:
		draw_rect(area.grow(-0.5), Color(1, 1, 1, 0.6), false, 1.0)


func _corner(text: String, color: Color) -> void:
	var width := CrispText.width(text)
	var at := Vector2(size.x - width - 1, size.y - 2)
	CrispText.draw(self, at, text, color)
