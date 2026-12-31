class_name RelicPicker
extends Control
## «Elige una Reliquia»: tres cartas pequeñas que no paran el juego. Se tocan, o teclas 3, 4 y 5 (6 las cambia).
## Tocar el título las pliega para después.

const CARD := Vector2(100, 76)
const GAP: float = 5.0
const TOP: float = 60.0

var ui: GameUi
var folded: bool = false
var _time: float = 0.0
var _pop: float = 0.0
var _deny: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _system() -> RelicSystem:
	return ui.arena.relics if ui.arena != null else null


func bind(system: RelicSystem) -> void:
	system.offered.connect(func() -> void:
		folded = false
		_pop = 1.0
		ui.guide(&"relics")
		Sfx.play(&"fanfare", -10.0, Vector2.INF, 1.25))


func _process(delta: float) -> void:
	visible = _system() != null and not _system().cards.is_empty() and not ui.busy() and not ui.cinema.playing and is_instance_valid(ui.player) \
			and ui.player.life_state == PlayerController.LifeState.ALIVE
	if not visible:
		return
	_time += delta
	_pop = maxf(0.0, _pop - delta * 3.0)
	_deny = maxf(0.0, _deny - delta * 3.0)
	queue_redraw()


## Bajo la barra del jefe cuando en el celular está arriba.
func _top() -> float:
	return 100.0 if TouchControls.active and ui.hud.boss_shown() else TOP


## Hasta dónde llega por abajo, o 0 si no hay cartas a la vista.
func bottom() -> float:
	return 0.0 if _system() == null or _system().cards.is_empty() else _header().end.y if folded else _reroll().end.y


func _header() -> Rect2:
	return Rect2(roundf(size.x * 0.5) - 80, _top() - 19, 160, 17)


func _card(i: int) -> Rect2:
	var count := _system().cards.size()
	var wide := count * CARD.x + (count - 1) * GAP
	return Rect2(Vector2(roundf((size.x - wide) * 0.5) + i * (CARD.x + GAP), _top() + roundf(_pop * -14.0)), CARD)


func _reroll() -> Rect2:
	return Rect2(roundf(size.x * 0.5) - 62, _top() + CARD.y + 3, 124, 19)


## Atiende un toque o clic. Devuelve si era para las cartas.
func tap(at: Vector2) -> bool:
	if not visible:
		return false
	if _header().grow(4).has_point(at):
		folded = not folded
		return true
	if folded:
		return false
	for i in _system().cards.size():
		if _card(i).has_point(at):
			_take(i)
			return true
	if _reroll().grow(3).has_point(at):
		_redeal()
		return true
	return false


func _take(i: int) -> void:
	if i >= _system().cards.size():
		return
	var id := _system().cards[i]
	_system().choose(i)
	_pop = 1.0
	ui.notice("Reliquia: %s" % Relics.title(id, SaveManager.profile.relics.get(id, 1)), Relics.ALL[id].color)
	ui.player.show_buff.rpc(Relics.ALL[id].color)
	Sfx.play(&"gem_2", -2.0)


func _redeal() -> void:
	if _system().reroll():
		_pop = 1.0
		Sfx.play(&"money", -4.0)
	else:
		_deny = 1.0
		Sfx.play(&"lock", -4.0)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	var press := event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT and not TouchControls.active and tap(press.position):
		get_viewport().set_input_as_handled()
	var key := event as InputEventKey
	if key != null and key.pressed and not folded:
		if key.keycode in [KEY_3, KEY_4, KEY_5]:
			_take(key.keycode - KEY_3)
		elif key.keycode == KEY_6:
			_redeal()


func _draw() -> void:
	var system := _system()
	if system == null or system.cards.is_empty():
		return
	var header := _header()
	var glow := 0.5 + 0.5 * sin(_time * 4.0)
	draw_rect(header, Color(UiKit.INK, 0.92))
	draw_rect(header.grow(-1), Color("#b9a4ff").lerp(UiKit.GOLD, glow), false, 1.0)
	_line(header.get_center() + Vector2(0, 4), "Elige una Reliquia%s %s" % [" (%d)" % system.pending if system.pending > 1 else "", "+" if folded else "-"], UiKit.GOLD)
	if folded:
		return
	for i in system.cards.size():
		var id := system.cards[i]
		var info: Dictionary = Relics.ALL[id]
		var area := _card(i)
		draw_rect(area, Color(UiKit.INK, 0.92))
		draw_rect(area.grow(-1), info.color, false, 1.0)
		draw_rect(area.grow(-2), Color("#241c3a", 0.92))
		draw_texture(ItemDB.icon(info.icon, true), area.position + Vector2(roundf(CARD.x * 0.5) - 10, 3))
		var tier: int = SaveManager.profile.relics.get(id, 0) + 1
		_line(area.position + Vector2(CARD.x * 0.5, 33), Relics.title(id, tier), info.color)
		draw_multiline_string(CrispText.BODY, area.position + Vector2(4, 46), info.text, HORIZONTAL_ALIGNMENT_CENTER, CARD.x - 8, CrispText.BODY_SIZE, 4, UiKit.TEXT)
		if not TouchControls.active:
			CrispText.draw(self, area.position + Vector2(5, 11), str(i + 3), UiKit.GOLD)
	var again := _reroll()
	var price := Relics.reroll_price(system.rerolls)
	var rich := EconomyManager.amount(EconomyManager.AMBER) >= price
	draw_rect(again, Color(UiKit.INK, 0.92))
	draw_rect(again.grow(-1), Color("#ff5a6e") if _deny > 0.0 else Color("#6b5aa0"), false, 1.0)
	CrispText.draw(self, again.position + Vector2(8, 13), "Cambiar cartas", UiKit.TEXT if rich else UiKit.DIM)
	draw_texture_rect(ItemDB.icon(&"coin", true), Rect2(again.end - Vector2(34, 15), Vector2(11, 11)), false)
	CrispText.draw(self, again.end - Vector2(21, 6), str(price), UiKit.GOLD if rich else Color("#ff6b6b"))


func _line(at: Vector2, text: String, color: Color) -> void:
	CrispText.draw(self, at, text, color, 0.5)
