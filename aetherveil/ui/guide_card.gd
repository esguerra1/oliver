class_name GuideCard
extends PanelContainer
## Tarjeta breve con «Entendido». Si abre un puesto, sale centrada antes que su ventana; jugando, se queda en una franja
## libre (entre el marcador y los controles) y se retira sola.

const PLAY_Y: float = 92.0

## Encima de una ventana (centrada) o en plena partida.
var _alone: bool = false
## Abajo del todo: al pescar, el corcho queda en el centro y hay que verlo.
var low: bool = false


static func create(id: StringName, done: Callable, alone: bool = false) -> GuideCard:
	var info: Dictionary = Guides.ALL[id]
	var card := GuideCard.new()
	card._alone = alone
	card.theme = UiKit.theme()
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 0)
	words.add_child(UiKit.label(info.title, UiKit.GOLD))
	words.add_child(UiKit.paragraph(info.text, 200, UiKit.TEXT))
	card.add_child(UiKit.row([UiKit.icon(info.icon, false), words, UiKit.big_button("Entendido", done)]))
	return card


func _ready() -> void:
	reset_size()
	var view := get_viewport_rect().size
	var top := roundf((view.y - size.y) * 0.5) if _alone else view.y - size.y - 2.0 if low else PLAY_Y
	position = Vector2(roundf((view.x - size.x) * 0.5), top + 14.0)
	modulate.a = 0.0
	create_tween().tween_property(self, ^"modulate:a", 1.0, 0.12)
	create_tween().tween_property(self, ^"position:y", top, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
