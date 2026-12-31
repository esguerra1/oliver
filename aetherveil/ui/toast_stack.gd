class_name ToastStack
extends Control
## Avisos cortos arriba en el centro: entran, se leen y se van en dos segundos sin parar el juego ni quedarse con los toques.

const LIFE: float = 2.0
const FADE: float = 0.2
const TALL: float = 18.0
const MOST: int = 3
## Las monedas se juntan: un aviso con la suma, no uno por moneda.
const QUIET: float = 0.9
## Dentro de una incursión solo se cuenta lo que merece la pena.
const WORTH: int = 25

var ui: GameUi
## { text, color, icon, age, slide }
var _cards: Array[Dictionary] = []
## Moneda → { sum, left }
var _purse: Dictionary[StringName, Dictionary] = {}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	EconomyManager.currency_changed.connect(func(id: StringName, _amount: int, delta: int) -> void:
		if delta > 0:
			_purse[id] = { "sum": int(_purse.get(id, { "sum": 0 }).sum) + delta, "left": QUIET })


func push(text: String, color: Color = UiKit.TEXT, icon: StringName = &"") -> void:
	if text == "":
		return
	# Repetido: se renueva en vez de apilarse.
	for card in _cards:
		if card.text == text:
			card.age = minf(card.age, FADE)
			return
	_cards.append({ "text": CrispText.fit(text, size.x - 60.0), "color": color, "icon": icon, "age": 0.0, "slide": 0.0 })
	if _cards.size() > MOST:
		_cards.pop_front()


## Lo que se avisó antes no tapa la ventana que se abre.
func wipe() -> void:
	_cards.clear()
	queue_redraw()


func _process(delta: float) -> void:
	for id: StringName in _purse.keys():
		_purse[id].left -= delta
		if _purse[id].left <= 0.0:
			var sum: int = _purse[id].sum
			_purse.erase(id)
			if sum >= WORTH or not ui.arena.run.active:
				var info := EconomyManager.info(id)
				push("+%d %s" % [sum, String(info.name).get_slice(" ", 0)], info.color, info.iconKey)
	if _cards.is_empty():
		return
	for card in _cards:
		card.age += delta
		card.slide = minf(1.0, card.slide + delta / FADE)
	_cards.assign(_cards.filter(func(card: Dictionary) -> bool: return card.age < LIFE))
	queue_redraw()


## Debajo de lo que haya arriba en ese momento.
func _top() -> float:
	if ui.busy():
		return 4.0
	if not ui.arena.run.active:
		return 20.0
	if ui.relics.bottom() > 0.0:
		return ui.relics.bottom() + 4.0
	return 92.0 if TouchControls.active and ui.hud.boss_shown() else 54.0 if ui.arena.run.is_rift() else 38.0


func _draw() -> void:
	var y := _top()
	for card in _cards:
		var alpha := minf(card.slide, clampf((LIFE - card.age) / FADE, 0.0, 1.0))
		var room := 16.0 if card.icon != &"" else 0.0
		var wide := CrispText.width(card.text) + room + 16.0
		var area := Rect2(roundf((size.x - wide) * 0.5), roundf(y - (1.0 - card.slide) * 8.0), wide, TALL)
		draw_rect(area.grow(1), Color(CrispText.EDGE, alpha))
		draw_rect(area, Color(Color("#121521"), alpha * 0.92))
		draw_rect(Rect2(area.position, Vector2(2, TALL)), Color(card.color, alpha))
		if room > 0.0:
			draw_texture_rect(ItemDB.icon(card.icon, true), Rect2(area.position + Vector2(7, 3), Vector2(12, 12)), false, Color(1, 1, 1, alpha))
		CrispText.draw(self, area.position + Vector2(8 + room, 13), card.text, Color(card.color, alpha))
		y += TALL + 3.0
