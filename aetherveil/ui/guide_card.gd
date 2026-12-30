class_name GuideCard
extends PanelContainer
## Tarjeta breve con «Entendido». No para el juego ni tapa la ventana: se cierra sola con ella.


static func create(id: StringName, done: Callable) -> GuideCard:
	var info: Dictionary = Guides.ALL[id]
	var card := GuideCard.new()
	card.theme = UiKit.theme()
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 0)
	words.add_child(UiKit.label(info.title, UiKit.GOLD))
	words.add_child(UiKit.paragraph(info.text, 252, UiKit.TEXT))
	card.add_child(UiKit.row([UiKit.icon(info.icon, false), words, UiKit.big_button("Entendido", done)]))
	return card


func _ready() -> void:
	reset_size()
	var view := get_viewport_rect().size
	position = Vector2(roundf((view.x - size.x) * 0.5), view.y)
	create_tween().tween_property(self, ^"position:y", view.y - size.y - 3.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
