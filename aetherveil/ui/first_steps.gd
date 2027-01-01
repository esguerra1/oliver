class_name FirstSteps
extends Control
## Las lecciones de los controles: una tarjeta pequeña arriba, sin tapar nada ni pintar nada en el suelo; en el celular late el
## botón del que habla. En la primera noche las pide FirstNight, una por enemigo. Desde la Guía se repasan con los muñecos.

const LESSONS: Dictionary[StringName, Dictionary] = {
	&"walk": { "title": "Muévete", "touch": "Arrastra el círculo de la izquierda", "keys": "Usa WASD", "button": &"stick" },
	&"hit": { "title": "Pega", "touch": "Acércate y toca el botón que brilla", "keys": "Apunta con el ratón y haz clic", "button": &"attack" },
	&"dodge": { "title": "Esquiva", "touch": "Suelo rojo: sal con la bota", "keys": "Suelo rojo: sal de un salto con Shift", "button": &"dash" },
	&"skill": { "title": "Tu habilidad", "touch": "Pega más fuerte y luego se recarga", "keys": "Pulsa E, R o C: pega más y se recarga", "button": &"skill_1" },
	&"stone": { "title": "Purifica el monolito", "touch": "Acércate y mantén el botón «!»", "keys": "Acércate y mantén E", "button": &"interact" },
}
## Orden del repaso en la plaza.
const PRACTICE: Array[StringName] = [&"walk", &"hit", &"dodge", &"skill"]
const WALK: float = 90.0
## Segundos pegando antes de pasar a la siguiente: da tiempo a ver los números.
const HITTING: float = 1.2
## Entre la vida y los botones de arriba.
const LEFT: float = 160.0
const RIGHT: float = 98.0

var ui: GameUi
var current: StringName = &""

var _practising: int = -1
var _walked: float = 0.0
var _hitting: float = 0.0
var _last: Vector2 = Vector2.INF
var _pop: float = 1.0
var _bound: PlayerController


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()


## Enseña esa tarjeta; vacío la retira.
func teach(id: StringName) -> void:
	if id == current:
		return
	current = id
	_pop = 1.0
	if id != &"":
		Sfx.play(&"contract", -4.0)


## Repasa los controles en la plaza, con los muñecos.
func practise() -> void:
	_practising = 0
	_walked = 0.0
	_hitting = 0.0
	_last = Vector2.INF
	teach(PRACTICE[0])


func _process(delta: float) -> void:
	visible = current != &"" and is_instance_valid(ui.player) and not ui.busy() and not ui.cinema.playing
	if not visible:
		return
	if _bound != ui.player:
		_bound = ui.player
		_bound.dash_used.connect(func(_cooldown: float) -> void:
			if current == &"dodge":
				_learned())
	_pop = maxf(0.0, _pop - delta * 3.0)
	if _practising >= 0:
		_watch(delta)
	if current != &"":
		ui.touch.point(LESSONS[current].button)
	queue_redraw()


func _watch(delta: float) -> void:
	if not ui.arena.in_hub():
		finish()
		return
	var at := ui.player.global_position
	match current:
		&"walk":
			_walked += minf(at.distance_to(_last), 12.0) if _last != Vector2.INF else 0.0
			if _walked > WALK:
				_learned()
		&"hit":
			_hitting += delta if DamageNumbers.dps() > 0.0 else 0.0
			if _hitting > HITTING:
				_learned()
		&"skill":
			if [WeaponData.Slot.SKILL_1, WeaponData.Slot.SKILL_2, WeaponData.Slot.RACE].any(func(slot: WeaponData.Slot) -> bool: return ui.player.cooldown_left(slot) > 0.0):
				_learned()
	_last = at


func _learned() -> void:
	if _practising < 0:
		return
	_practising += 1
	if _practising >= PRACTICE.size():
		finish()
	else:
		teach(PRACTICE[_practising])


func finish() -> void:
	_practising = -1
	teach(&"")


func _card() -> Rect2:
	var from := LEFT + SafeArea.left
	var room := size.x - RIGHT - SafeArea.right - from
	var wide := minf(room, 246.0)
	return Rect2(roundf(from + (room - wide) * 0.5), 4, wide, 32)


func _skip() -> Rect2:
	return Rect2(_card().position + Vector2(_card().size.x - 43, 2), Vector2(41, 14))


## ¿Ha tocado «Omitir»? Solo lo tiene el repaso.
func tap(at: Vector2) -> bool:
	if not visible or _practising < 0 or not _skip().grow(4).has_point(at):
		return false
	finish()
	Sfx.play(&"ui", -8.0)
	return true


func _unhandled_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed and not TouchControls.active and tap(press.position):
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if current == &"":
		return
	var card := _card()
	draw_rect(card, Color(UiKit.INK, 0.9))
	draw_rect(card.grow(-1), UiKit.GOLD.lerp(Color.WHITE, _pop), false, 1.0)
	var tip := LESSONS[current]
	CrispText.draw(self, card.position + Vector2(7, 13), tip.title, UiKit.GOLD)
	CrispText.draw(self, card.position + Vector2(7, 26), tip.touch if TouchControls.active else tip.keys, UiKit.TEXT)
	if _practising >= 0:
		draw_rect(_skip(), Color("#6b5aa0"))
		draw_rect(_skip().grow(-1), Color("#2b2546"))
		CrispText.draw(self, _skip().position + Vector2(5, 11), "Omitir", UiKit.DIM)
