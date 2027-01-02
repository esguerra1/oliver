class_name Hud
extends Control
## HUD de combate, dibujado a mano sobre 480x270. Solo lee el estado del jugador; nunca lo cambia.

const PORTRAIT: Texture2D = preload("res://assets/ui/portrait.png")
const BAR: Texture2D = preload("res://assets/ui/bar.png")
## Línea de las monedas, justo debajo del minimapa. Lo demás de esa columna (Eco, red) va detrás, línea a línea.
const INFO_Y: float = 93.0
## A la izquierda de los botones y el minimapa: ahí acaba el recuadro del objetivo.
const GOAL_RIGHT: float = 101.0
const GOAL_WIDE: float = 150.0
## Arriba en el centro, solo el jefe: hueco que dejan el retrato y los botones.
const BOSS_TOP: float = 19.0
const ALONE: String = "Vuelves a La Raíz Flotante con todo lo que recogiste"
const SLOTS: Array[Array] = [[WeaponData.Slot.SKILL_1, "E"], [WeaponData.Slot.SKILL_2, "R"], [WeaponData.Slot.RACE, "C"]]
const ECHO_COLORS: Array[Color] = [Color("#6fd6c8"), Color("#9adf6a"), Color("#ffd24a"), Color("#ff8a3d"), Color("#ff4a5e")]

var ui: GameUi
var player: PlayerController

var _time: float = 0.0
var _alarm: float = 0.0
## Rastros blancos de las barras: lo que se acaba de perder tarda en irse.
var _health_lag: float = 1.0
var _health_shown: float = 1.0
var _boss_health: float = 0.0
var _boss_flash: float = 0.0
var _boss_lag: float = 1.0
var _boss_shown: float = 0.0
var _hurt: float = 0.0
var _heal: float = 0.0
var _ready_pop: Dictionary[int, float] = {}
var _was_cooling: Dictionary[int, bool] = {}
var _ult_pop: float = 0.0
var _swap_pop: float = 0.0
var _use_pop: Dictionary[StringName, float] = {}
var _money_pop: Dictionary[StringName, float] = {}
var _money_shown: Dictionary[StringName, float] = {}
var _echo_pop: float = 0.0
var _relic_shown: float = 0.0
var _echo_level: int = 0
var _head: AtlasTexture
## Hasta dónde llega lo ya dibujado: columna izquierda, columna derecha y recuadro del objetivo.
var _left_y: float = 60.0
var _icons_wide: float = 0.0
var _right_y: float = INFO_Y
var _goal_end: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	add_to_group(&"hud")
	EconomyManager.currency_changed.connect(func(id: StringName, _amount: int, _delta: int) -> void: _money_pop[id] = 1.0)


func _show_face() -> void:
	_head.atlas = Appearance.face(player.appearance)


func bind(p_player: PlayerController) -> void:
	player = p_player
	_head = AtlasTexture.new()
	_head.region = Rect2(8, 14, 32, 26)
	_show_face()
	player.loadout_changed.connect(_show_face)
	_health_shown = 1.0
	_health_lag = 1.0
	player.hurt.connect(func(_amount: float) -> void: _hurt = 1.0)
	player.weapon_swapped.connect(func(_index: int, _weapon: WeaponData) -> void: _swap_pop = 1.0)
	player.consumable_used.connect(func(id: StringName) -> void: _use_pop[id] = 1.0)
	player.ultimate_changed.connect(func(charge: float, maximum: float) -> void:
		if charge >= maximum and _ult_pop <= 0.0:
			_ult_pop = 1.0)


## ¿Está la barra del jefe en pantalla?
func boss_shown() -> bool:
	return is_instance_valid(ui.arena.run.boss) and ui.arena.run.boss.is_alive()


## Bajo el recuadro del objetivo y la barra del jefe: donde pueden ponerse los avisos.
func center_top() -> float:
	return maxf(_goal_end, BOSS_TOP + 30.0 if boss_shown() else 0.0) + 5.0


## Donde acaban los iconos de la izquierda.
func icons_end() -> float:
	return _left_y


## Lo que ocupa: retrato e iconos, objetivo y columna de la derecha.
func zones() -> Array[Rect2]:
	var out: Array[Rect2] = [Rect2(0, 0, 168, 42), Rect2(0, 0, 6.0 + _icons_wide, _left_y), Rect2(size.x - 80.0, 0, 80, _right_y),
			Rect2(size.x - GOAL_RIGHT - GOAL_WIDE - 6.0, 0, GOAL_WIDE + 14.0, _goal_end)]
	if boss_shown():
		out.append(Rect2(size.x * 0.25, 0, size.x * 0.5, BOSS_TOP + 26.0))
	for i in out.size():
		out[i].position += position
	return out


## La pantalla entera, también lo que queda fuera de la zona segura.
func _screen() -> Rect2:
	return Rect2(-position, get_viewport_rect().size)


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	_time += delta
	_alarm = maxf(0.0, _alarm - delta)
	var ratio := player.health / player.max_health()
	if ratio > _health_shown + 0.01:
		_heal = 1.0
	_health_shown = move_toward(_health_shown, ratio, delta * 3.0) if ratio > _health_shown else ratio
	_health_lag = maxf(_health_shown, move_toward(_health_lag, _health_shown, delta * (0.0 if _hurt > 0.55 else 0.6)))
	_hurt = maxf(0.0, _hurt - delta * 2.0)
	_heal = maxf(0.0, _heal - delta * 1.6)
	_swap_pop = maxf(0.0, _swap_pop - delta * 5.0)
	_ult_pop = maxf(0.0, _ult_pop - delta * 1.5)
	_echo_pop = maxf(0.0, _echo_pop - delta * 0.8)
	for table: Dictionary in [_ready_pop, _use_pop, _money_pop]:
		for key: Variant in table:
			table[key] = maxf(0.0, table[key] - delta * 3.5)
	for entry in SLOTS:
		var cooling := player.cooldown_left(entry[0]) > 0.0
		if _was_cooling.get(entry[0], false) and not cooling:
			_ready_pop[entry[0]] = 1.0
		_was_cooling[entry[0]] = cooling
	for id: StringName in EconomyManager.INFO:
		var goal := float(EconomyManager.amount(id))
		_money_shown[id] = move_toward(_money_shown.get(id, goal), goal, maxf(30.0, absf(goal - _money_shown.get(id, goal)) * 6.0) * delta)
	var run := ui.arena.run if ui.arena != null else null
	if run != null:
		if run.echo_level() > _echo_level:
			_echo_pop = 1.0
		_echo_level = run.echo_level()
		if is_instance_valid(run.boss):
			var boss_ratio := run.boss.health / run.boss.max_health
			if ui.cinema.playing:
				boss_ratio = 0.0 # se llena al terminar la presentación
			var lost := _boss_health - run.boss.health
			if lost > 0.5 and _boss_health > 0.0:
				_boss_flash = minf(0.7, _boss_flash + 0.25)
			_boss_health = run.boss.health
			_boss_flash = maxf(0.0, _boss_flash - delta * 4.0)
			_boss_shown = move_toward(_boss_shown, boss_ratio, delta * (2.4 if boss_ratio > _boss_shown else 5.0))
			_boss_lag = maxf(_boss_shown, move_toward(_boss_lag, _boss_shown, delta * 0.18))
		else:
			_boss_shown = 0.0
			_boss_lag = 0.0
			_boss_health = 0.0
	# Repintar texto cuesta: fuera de Alto, 30 veces por segundo bastan.
	if Settings.tier == Settings.HIGH or Engine.get_process_frames() % 2 == 0:
		queue_redraw()


# --- Piezas -----------------------------------------------------------------------------------------

func _text(at: Vector2, text: String, color: Color = UiKit.TEXT, align: float = 0.0, big: bool = false) -> void:
	CrispText.draw(self, at, text, color, align, big)


## Barra con marco, brillo superior, rastro y muescas.
func _bar(area: Rect2, ratio: float, lag: float, color: Color, notches: int = 0) -> void:
	draw_rect(area.grow(1), UiKit.INK)
	draw_rect(area, Color("#2b2340"))
	var inner := area.size.x
	draw_rect(Rect2(area.position, Vector2(roundf(inner * clampf(lag, 0, 1)), area.size.y)), Color("#fff2dc"))
	var width := roundf(inner * clampf(ratio, 0, 1))
	draw_rect(Rect2(area.position, Vector2(width, area.size.y)), color)
	draw_rect(Rect2(area.position, Vector2(width, 1)), color.lightened(0.45))
	draw_rect(Rect2(area.position + Vector2(0, area.size.y - 1), Vector2(width, 1)), color.darkened(0.3))
	for i in range(1, notches):
		draw_rect(Rect2(area.position + Vector2(roundf(inner * i / notches), 0), Vector2(1, area.size.y)), Color(UiKit.INK, 0.45))


## Icono con enfriamiento radial, tecla y destello al volver a estar listo.
func _skill(at: Vector2, icon: StringName, left: float, total: float, key: String, pop: float, dim: bool = false) -> void:
	var area := Rect2(at - Vector2.ONE * roundf(pop * 2.0), Vector2(22, 22) + Vector2.ONE * roundf(pop * 4.0))
	draw_rect(area, UiKit.INK)
	draw_rect(area.grow(-1), Color("#6b5aa0") if left <= 0.0 else Color("#3a3154"))
	draw_rect(area.grow(-2), Color("#1d1730"))
	if icon != &"":
		draw_texture_rect(ItemDB.icon(icon, true), Rect2(area.position + (area.size - Vector2(20, 20)) * 0.5, Vector2(20, 20)), false, Color(1, 1, 1, 0.35 if dim else 1.0))
	if left > 0.0 and total > 0.0:
		_pie(area.grow(-2), clampf(left / total, 0.0, 1.0))
		_text(area.get_center() + Vector2(0, 4), "%.1f" % left if left < 1.0 else str(ceili(left)), UiKit.TEXT, 0.5)
	if pop > 0.0:
		draw_rect(area.grow(-1), Color(1, 1, 1, pop * 0.7))
	_text(Vector2(at.x + 22, at.y + 23), key, UiKit.GOLD, 1.0)


func _pie(area: Rect2, ratio: float) -> void:
	var center := area.get_center()
	var points := PackedVector2Array([center])
	var steps := 24
	for i in steps + 1:
		var angle := -PI / 2.0 + TAU * (1.0 - ratio) + TAU * ratio * i / steps
		var way := Vector2.from_angle(angle)
		points.append(center + way * (area.size.x * 0.5 / maxf(absf(way.x), absf(way.y))))
	if ratio > 0.01:
		draw_colored_polygon(points, Color(0.05, 0.03, 0.1, 0.72))


# --- Todo el HUD ------------------------------------------------------------------------------------

func _draw() -> void:
	if not is_instance_valid(player):
		return
	_draw_player()
	if not TouchControls.active:
		_draw_skills()
	_draw_powers()
	_draw_allies()
	_draw_purse()
	if not ui.busy():
		_draw_run()
	_draw_link()
	_draw_marks()
	_draw_prompt()
	_draw_danger()
	_draw_alarm()


## Sombra Alada: el borde de la pantalla late en rojo.
func alarm() -> void:
	_alarm = 0.7


func _draw_alarm() -> void:
	if _alarm <= 0.0:
		return
	var power := _alarm / 0.7 * (0.55 + 0.45 * sin(_time * 34.0))
	for i in 5:
		draw_rect(_screen().grow(-i * 3.0 - 1.5), Color(1.0, 0.16, 0.25, power * (0.7 - i * 0.13)), false, 3.0)


func _draw_player() -> void:
	var jolt := Vector2(sin(_time * 70.0) * 2.0 * _hurt, 0).round()
	var at := Vector2(4, 4) + jolt
	draw_texture(PORTRAIT, at)
	draw_texture_rect(_head, Rect2(at + Vector2(8, 12), Vector2(32, 26)), false, Color(1, 1.0 - _hurt * 0.7, 1.0 - _hurt * 0.7))
	var ratio := player.health / player.max_health()
	var color := Color("#e8485a") if ratio > 0.3 else Color("#ff3048").lerp(Color("#ffb0a0"), 0.5 + 0.5 * sin(_time * 10.0))
	color = color.lerp(Color("#ffc4d0"), _heal * 0.7)
	_bar(Rect2(at + Vector2(50, 7), Vector2(104, 10)), _health_shown, _health_lag, color, 5)
	if player.shield > 0.0:
		draw_rect(Rect2(at + Vector2(50, 7), Vector2(roundf(104.0 * minf(1.0, player.shield / player.max_health())), 3)), Color("#8fd6ff"))
	_text(at + Vector2(102, 16), "%d / %d" % [ceili(player.health), player.max_health()], UiKit.TEXT, 0.5)
	if not (ui.arena != null and ui.arena.night.hides(&"ultimate")):
		_draw_charge(at)
	var profile := SaveManager.profile
	_bar(Rect2(at + Vector2(50, 30), Vector2(70, 2)), float(profile.xp) / PlayerProfile.xp_needed(profile.level), 0.0, Color("#8d9bff"))
	_text(at + Vector2(24, 48), str(player.level), UiKit.GOLD, 0.5)
	# Esquiva lista.
	draw_rect(Rect2(at + Vector2(124, 30), Vector2(12, 2)), UiKit.INK)
	draw_rect(Rect2(at + Vector2(124, 30), Vector2(roundf(12.0 * clampf(player.dash_ratio(), 0, 1)), 2)), Color("#73d9ff"))
	var x := 50.0
	if player.is_focused():
		_text(at + Vector2(x, 44), "¡FOCO!", Color("#fff2a8"))
		x += 34.0
	if profile.food != &"":
		draw_texture_rect(ItemDB.icon(ItemDB.FOODS[profile.food].iconKey, true), Rect2(at + Vector2(x, 34), Vector2(12, 12)), false)


func _draw_charge(at: Vector2) -> void:
	var charge := player.ultimate_charge / PlayerController.MAX_ULTIMATE
	var full := charge >= 1.0
	var gold := Color("#ffc84a") if not full else Color.from_hsv(fposmod(_time * 0.35, 1.0), 0.45, 1.0)
	_bar(Rect2(at + Vector2(50, 21), Vector2(86, 5)), charge, charge, gold)
	if full:
		var glint := fposmod(_time * 90.0, 120.0)
		if glint < 84.0:
			draw_rect(Rect2(at + Vector2(50 + glint, 21), Vector2(3, 5)), Color(1, 1, 1, 0.8))
	# Con el jefe delante, su barra ocupa ese sitio: el «¡LISTA!» ya está en el botón.
	if not full:
		_text(at + Vector2(140, 28), "%d s" % ceili(player.ultimate_left()), UiKit.DIM)
	elif _boss_shown <= 0.0:
		_text(at + Vector2(140, 28), "¡LISTA!" if TouchControls.active else "¡LISTA! · Espacio", gold)


func _draw_skills() -> void:
	var base := Vector2(6, 270 - 28)
	for i in player.weapons.size():
		var weapon := player.weapons[i]
		var active := i == player.weapon_index
		var area := Rect2(base + Vector2(i * 27, -4 if active else 2), Vector2(24, 24) + (Vector2.ONE * roundf(_swap_pop * 3.0) if active else Vector2.ZERO))
		draw_rect(area, UiKit.INK)
		draw_rect(area.grow(-1), weapon.color if active else Color("#3a3154"))
		draw_rect(area.grow(-2), Color("#1d1730"))
		draw_texture_rect(ItemDB.icon(weapon.basic_attack.icon, true), Rect2(area.position + Vector2(2, 2), Vector2(20, 20)), false, Color(1, 1, 1, 1.0 if active else 0.45))
		var wait := player.weapon_cooldown(i)
		if not active and wait.left > 0.0:
			_pie(area.grow(-2), clampf(float(wait.left) / float(wait.total), 0.0, 1.0))
	_text(base + Vector2(25, 26), "Q", UiKit.GOLD, 0.5)
	var weapon := player.current_weapon()
	for i in SLOTS.size():
		var slot: WeaponData.Slot = SLOTS[i][0]
		var skill := player.get_skill(weapon, slot, player.is_focused())
		if skill == null or ui.arena != null and ui.arena.night.hides(FirstNight.SKILLS[i]):
			continue
		var total := skill.cooldown * (1.0 - player.stat(&"haste"))
		_skill(base + Vector2(62 + i * 26, -2), skill.icon, player.cooldown_left(slot), total, SLOTS[i][1], _ready_pop.get(slot, 0.0))
	if ui.arena != null and ui.arena.night.hides(&"ultimate"):
		return
	var ready := player.ultimate_charge >= PlayerController.MAX_ULTIMATE
	var at := base + Vector2(146, -4)
	if ready:
		var glow := 0.4 + 0.3 * sin(_time * 6.0)
		draw_rect(Rect2(at, Vector2(22, 22)).grow(2 + roundf(_ult_pop * 6.0)), Color(weapon.color, glow))
	_skill(at, player.race.ultimate.icon, 0.0, 0.0, "", _ult_pop if ready else 0.0, not ready)
	if not ready:
		var fill := roundf(18.0 * (1.0 - player.ultimate_charge / PlayerController.MAX_ULTIMATE))
		draw_rect(Rect2(at + Vector2(2, 2), Vector2(18, fill)), Color(0.05, 0.03, 0.1, 0.65))
		_text(at + Vector2(11, 15), str(ceili(player.ultimate_left())), UiKit.GOLD, 0.5)
	else:
		_text(at + Vector2(11, -3), "¡LISTA!", UiKit.GOLD, 0.5)


## Bendiciones de la incursión, en fila bajo el retrato.
func _powers() -> int:
	return SaveManager.profile.boons.size() + SaveManager.profile.relics.size()


func _draw_powers() -> void:
	_icons_wide = 0.0
	var at := Vector2(6, 60)
	for id in SaveManager.profile.boons:
		at = _power(at, ItemDB.icon(Boons.ALL[id].icon, true), UiKit.GOLD, "")
	for id: StringName in SaveManager.profile.relics:
		var left := ui.arena.relics.time_left(id)
		var tier: int = SaveManager.profile.relics[id]
		at = _power(at, ItemDB.icon(Relics.ALL[id].icon, true), Relics.ALL[id].color, str(ceili(left)) if left > 0.0 else str(tier) if tier > 1 else "")
	_left_y = 62.0 if _powers() == 0 else at.y + 21.0


## Icono y, a su derecha, su número: así ninguno pisa al de al lado. Devuelve dónde va el siguiente.
func _power(at: Vector2, icon: Texture2D, color: Color, number: String) -> Vector2:
	var wide := 16.0 + (CrispText.width(number) + 2.0 if number != "" else 0.0)
	if at.x > 6.0 and at.x + wide > size.x * 0.5 - 68.0:
		at = Vector2(6, at.y + 19.0)
	draw_rect(Rect2(at, Vector2(16, 16)), UiKit.INK)
	draw_rect(Rect2(at + Vector2.ONE, Vector2(14, 14)), color)
	draw_rect(Rect2(at + Vector2(2, 2), Vector2(12, 12)), Color("#1d1730"))
	draw_texture_rect(icon, Rect2(at + Vector2.ONE, Vector2(14, 14)), false)
	_text(at + Vector2(17, 12), number, UiKit.GOLD)
	_icons_wide = maxf(_icons_wide, at.x + wide)
	return at + Vector2(wide + 4.0, 0)


func _draw_allies() -> void:
	var y := _left_y
	for node in get_tree().get_nodes_in_group(&"players"):
		var ally := node as PlayerController
		if ally == player:
			continue
		var icon: StringName = StringName("race_%s" % ally.race.id)
		var down := ally.life_state != PlayerController.LifeState.ALIVE
		draw_texture_rect(ItemDB.icon(icon, true), Rect2(6, y, 16, 16), false, Color(1, 1, 1, 0.4) if down else Color.WHITE)
		var away := NetworkManager.is_away(ally.peer_id)
		var called := ally.display_name if ally.display_name != "" else "Aliado"
		_text(Vector2(25, y + 7), called + (" (ausente)" if away else ""), UiKit.DIM if away else UiKit.TEXT)
		var trip := NetworkManager.ping(ally.peer_id)
		if trip >= 0 and not away and not down:
			_text(Vector2(77, y + 15), "%d ms" % trip, Color("#8df0a0") if trip < 90 else Color("#ffd45e") if trip < 180 else Color("#ff6b6b"))
		if down:
			var dead := ally.life_state == PlayerController.LifeState.DEAD
			draw_texture_rect(EmoteWheel.icon(&"skull" if dead else &"help"), Rect2(7, y + sin(_time * 8.0), 14, 14), false)
			_text(Vector2(25, y + 16), "Muerto" if dead else "¡Caído! %ds" % ceili(ally.bleedout_left), Color("#ff6b6b"))
		else:
			_bar(Rect2(25, y + 10, 48, 4), ally.health / ally.max_health(), 0.0, Color("#6fdc7a"))
		y += 22.0


func _draw_purse() -> void:
	var profile := SaveManager.profile
	var x := size.x - 54.0
	# Los dos primeros atajos siempre; los otros, solo si se llevan encima.
	for i in PlayerProfile.QUICK.size() if not TouchControls.active else 0:
		var id := profile.quick[i]
		var amount: int = profile.consumables.get(id, 0)
		if i > 1 and amount == 0:
			continue
		var at := Vector2(x + (26.0 * i if i < 2 else 26.0 * (1 - i)), 240)
		_skill(at, ItemDB.CONSUMABLES[id].iconKey, player.brew_left(id), float(ItemDB.CONSUMABLES[id].get("time", 1.0)), ["1", "2", "Z", "X"][i], _use_pop.get(id, 0.0), amount == 0)
		_text(at + Vector2(2, 9), str(amount), UiKit.TEXT if amount > 0 else Color("#ff6b6b"))
	# Bajo el minimapa, en una sola línea.
	var edge := size.x - 6.0
	for id: StringName in [EconomyManager.AMBER, EconomyManager.TEARS]:
		var info: Dictionary = EconomyManager.INFO[id]
		var pop: float = _money_pop.get(id, 0.0)
		var text := _short(roundi(_money_shown.get(id, 0.0)))
		var at := Vector2(edge, INFO_Y - roundf(pop * 3.0))
		_text(at, text, (info.color as Color).lerp(Color.WHITE, pop), 1.0)
		edge -= CrispText.width(text) + 14.0
		draw_texture_rect(ItemDB.icon(info.iconKey, true), Rect2(edge, at.y - 10, 12, 12), false)
		edge -= 5.0
	_right_y = INFO_Y + 13.0


## 12500 → 12.5k: en la esquina no hace falta más.
static func _short(amount: int) -> String:
	return str(amount) if amount < 10000 else "%sk" % String.num(floorf(amount / 100.0) / 10.0, 1).trim_suffix(".0")


func _draw_run() -> void:
	if ui.arena == null:
		return
	var run := ui.arena.run
	var fighting := boss_shown() and not ui.cinema.playing
	_draw_goal(run, fighting)
	var host_away := not multiplayer.is_server() and NetworkManager.is_away(1)
	if host_away:
		_text(Vector2(size.x * 0.5, center_top() + 10.0), "Esperando al anfitrión…", Color("#ffb35c") if fmod(_time, 1.0) < 0.6 else UiKit.DIM, 0.5)
	if NetworkManager.room_code() != "" and not run.active and not ui.steps.visible:
		_text(Vector2(size.x * 0.5, 14), ("Sala: %s" if NetworkManager.room.is_ready else "Sala: %s (conectando…)") % NetworkManager.room_code(), Color("#8ff5e4"), 0.5)
	if not run.active:
		var dps := DamageNumbers.dps()
		if dps > 0.0:
			_right_y += 4.0
			_text(Vector2(size.x - 6, _right_y), "%d DPS" % roundi(dps), Color("#ff9a3d"), 1.0, true)
			_right_y += 14.0
		return
	if not run.dreaming():
		_draw_echo(run)
	if fighting:
		_draw_boss(run.boss, run.biome.boss_name.get_slice(",", 0))


## Eco de Éter bajo el minimapa: nombre, color y muescas; no depende solo del color. Debajo, la barra del escuadrón: al
## llenarse, todos eligen una reliquia.
func _draw_echo(run: RunDirector) -> void:
	var wide := Minimap.EXTENT.x
	var from := size.x - 6.0 - wide
	var color := ECHO_COLORS[run.echo_level()]
	_text(Vector2(size.x - 6, _right_y - roundf(_echo_pop * 2.0)), "Eco: %s" % RunDirector.ECHO_NAMES[run.echo_level()], color.lerp(Color.WHITE, _echo_pop), 1.0)
	var area := Rect2(from, _right_y + 4.0, wide, 3)
	if run.echo_level() >= 3:
		draw_rect(area.grow(2), Color(color, 0.15 + 0.15 * sin(_time * (3.0 + run.echo_level() * 2.0))))
	_bar(area, run.echo / 100.0, 0.0, color.lerp(Color.WHITE, _echo_pop), 4)
	var squad := ui.arena.relics
	if squad.level < Relics.MAX_LEVEL:
		_relic_shown = lerpf(_relic_shown, float(squad.xp) / Relics.need(squad.level), 0.15)
		_bar(Rect2(from, _right_y + 9.0, wide, 2), _relic_shown, 0.0, Color("#b9a4ff"))
	_right_y += 23.0


## Qué toca hacer, en un recuadro discreto a la izquierda de los botones: el encargo de la historia si estás en casa, o el
## objetivo de la incursión. Con el jefe delante baja, y deja el centro para su barra.
func _draw_goal(run: RunDirector, fighting: bool) -> void:
	if ui.steps.visible:
		return # el tutorial ya dice qué toca
	var text := run.objective()
	var color := UiKit.TEXT
	var step := Story.current(SaveManager.profile)
	if not run.active and Awakening.ERRANDS.has(SaveManager.profile.wake):
		text = Awakening.ERRANDS[SaveManager.profile.wake][0]
		color = Color("#8ff5e4")
	elif not run.active and not step.is_empty():
		var done := Story.is_done(SaveManager.profile)
		text = "¡Listo! Habla con Lyra" if done else step.task + ("" if int(step.count) == 1 else " (%d/%d)" % [Story.progress(SaveManager.profile), step.count])
		color = UiKit.BETTER if done else Color("#8ff5e4")
	var right := size.x - GOAL_RIGHT
	var room := GOAL_WIDE if run.active or NetworkManager.room_code() == "" else minf(GOAL_WIDE, right - size.x * 0.5 - 48.0)
	var first := text
	var rest := ""
	while CrispText.width(first) > room and first.contains(" "):
		rest = first.get_slice(" ", first.get_slice_count(" ") - 1) + (" " + rest if rest != "" else "")
		first = first.left(first.rfind(" "))
	var lines: Array[Array] = [[first, color]]
	if rest != "":
		lines.append([CrispText.fit(rest, room), color])
	if run.is_rift():
		lines.append_array(_rift_lines(run))
	var wide := 0.0
	for line in lines:
		wide = maxf(wide, CrispText.width(line[0]))
	var area := Rect2(right - wide - 6.0, BOSS_TOP + 33.0 if fighting else 6.0, wide + 10.0, lines.size() * 12.0 + 4.0).abs()
	draw_rect(area, Color(UiKit.INK, 0.5))
	draw_rect(Rect2(area.end.x - 2.0, area.position.y, 2, area.size.y), Color(color, 0.7))
	for i in lines.size():
		_text(Vector2(right, area.position.y + 11.0 + i * 12.0), lines[i][0], lines[i][1], 1.0)
	_goal_end = area.end.y


## Grieta: el reloj contra tu marca y las dos reglas rotas.
func _rift_lines(run: RunDirector) -> Array[Array]:
	var seconds := RunTally.seconds if run.won else Time.get_ticks_msec() / 1000.0 - RunTally.started
	var best: float = SaveManager.profile.rift_best.get(run.difficulty, 0.0)
	var ahead := best <= 0.0 or seconds <= best
	var lines: Array[Array] = [["%s%s" % [RunTally.clock(seconds), " / " + RunTally.clock(best) if best > 0.0 else ""], UiKit.GOLD if ahead else Color("#ff9a8a")]]
	for id: StringName in run.mods:
		lines.append([Rifts.MODS[id].name, Rifts.MODS[id].color])
	return lines


## Barra del jefe: arriba en el centro, y nada más allí.
func _draw_boss(boss: Boss, title: String) -> void:
	var wide := clampf((size.x * 0.5 - 170.0) * 2.0, 140.0, 260.0)
	var area := Rect2(roundf((size.x - wide) * 0.5), BOSS_TOP, wide, 8)
	var tone := Color("#b3202f") if boss.phase == 1 else Color("#ff3a4e").lerp(Color("#ff9a6a"), 0.25 + 0.25 * sin(_time * 7.0))
	tone = tone.lerp(Color.WHITE, clampf(_boss_flash, 0.0, 0.7))
	# Marco dorado con remates.
	draw_rect(area.grow(3), Color(UiKit.INK, 0.85))
	draw_rect(area.grow(2), Color("#8a5a1c"))
	draw_rect(area.grow(1), Color("#e0b45c"), false, 1.0)
	_bar(area, _boss_shown, _boss_lag, tone)
	for side: float in [-1.0, 1.0]:
		var tip := Vector2(area.get_center().x + side * (wide * 0.5 + 5.0), area.get_center().y)
		draw_colored_polygon([tip + Vector2(-6, 0), tip + Vector2(0, -6), tip + Vector2(6, 0), tip + Vector2(0, 6)], UiKit.INK)
		draw_colored_polygon([tip + Vector2(-4, 0), tip + Vector2(0, -4), tip + Vector2(4, 0), tip + Vector2(0, 4)], Color("#e0b45c"))
	# Donde cambia de fase.
	for part: float in boss.marks():
		var mark := area.position + Vector2(roundf(wide * part), 0)
		draw_rect(Rect2(mark - Vector2(1, 0), Vector2(1, 8)), UiKit.INK)
		draw_rect(Rect2(mark, Vector2(1, 8)), Color("#ffe9b8"))
	# Guardia: al vaciarla queda aturdido.
	var charging := boss.is_charging()
	var broken := boss.state == Enemy.State.STUN
	var guard := Rect2(area.position + Vector2(0, 12), Vector2(wide, 6 if charging or broken else 4))
	var beat := 0.5 + 0.5 * sin(_time * 16.0)
	draw_rect(guard.grow(2 if charging else 1), Color("#fff3b0").lerp(Boss.GLOW, beat) if charging else UiKit.INK)
	draw_rect(guard, Color("#3a2c10"))
	draw_rect(Rect2(guard.position, Vector2(roundf(wide * boss.poise), guard.size.y)), Color("#8ff5e4") if broken else Boss.GLOW.lerp(Color.WHITE, beat * 0.6) if charging else Boss.GLOW)
	# Fuera del ataque cargado no baja de aquí: derribarlo es cosa de ese momento.
	if not charging and not broken:
		draw_rect(Rect2(guard.position + Vector2(roundf(wide * BossRules.POSTURE_FLOOR), 0), Vector2(1, guard.size.y)), Color("#ffe9b8"))
	_text(Vector2(size.x * 0.5, BOSS_TOP - 6.0), title, UiKit.GOLD, 0.5)
	var under := Vector2(size.x * 0.5, guard.end.y + 12.0)
	if charging:
		_text(under, "%s · ¡Rompe su postura!" % boss.charge_name, Color.WHITE.lerp(Boss.GLOW, beat), 0.5)
	elif broken:
		_text(under, "¡Aturdido! Críticos +%d%%" % roundi((BossRules.BROKEN_CRIT - 1.0) * 100.0), Color("#8ff5e4"), 0.5)
	elif boss.frenzied:
		_text(under, "Frenesí de Éter", Color("#ff7aa8"), 0.5)
	elif boss.frenzy_in < BossRules.FRENZY_WARN:
		_text(under, "Frenesí en %d" % ceili(maxf(0.0, boss.frenzy_in)), Color("#ff7aa8"), 0.5)
	else:
		_text(under, "Postura", Boss.GLOW, 0.5)


## Cuántos sois, el retardo y los fotogramas: pequeño y apagado, bajo las monedas. Se quita en Ajustes.
func _draw_link() -> void:
	if not Settings.show_net:
		return
	var crowd := multiplayer.get_peers().size() + 1
	var parts: PackedStringArray = []
	var tone := UiKit.DIM
	if crowd > 1:
		var trip := NetworkManager.worst_ping()
		parts.append("%d/%d" % [crowd, NetworkManager.MAX_PLAYERS])
		if trip >= 0:
			parts.append("%d ms" % trip)
			tone = UiKit.DIM if trip < 140 else Color("#ffd45e") if trip < 240 else Color("#ff6b6b")
	parts.append("%d FPS" % roundi(Engine.get_frames_per_second()))
	_text(Vector2(size.x - 6, _right_y), " · ".join(parts), Color(tone, 0.8), 1.0)


## Las marcas del escuadrón que quedan fuera de pantalla asoman por el borde.
func _draw_marks() -> void:
	for node in get_tree().get_nodes_in_group(PingMark.GROUP):
		var mark := node as PingMark
		var at := mark.get_global_transform_with_canvas().origin - position
		var inside := Rect2(Vector2(18, 18), size - Vector2(36, 36))
		if not inside.has_point(at):
			PingMark.draw_icon(self, at.clamp(inside.position, inside.end).round(), mark.color, mark.danger)


## Caído: quién puede ayudarte o, si no queda nadie, qué va a pasar.
func _fate() -> String:
	if player.revive_progress > 0.0:
		return "Te están levantando…"
	return "Un aliado puede levantarte: %d s" % ceili(player.bleedout_left) if _someone_stands() else _alone()


## Cae todo el grupo: a dónde se vuelve y qué se queda aquí.
func _alone() -> String:
	var run := RunDirector.of(self)
	var back := "Vuelves al último descanso" if run != null and run.way != null and run.way.rest >= 0 else ALONE
	return back if RunTally.spilled <= 0 else "Dejas aquí %d de ámbar: vuelve a por él" % RunTally.spilled


func _someone_stands() -> bool:
	return get_tree().get_nodes_in_group(&"players").any(func(other: PlayerController) -> bool:
		return other != player and other.life_state == PlayerController.LifeState.ALIVE)


func _draw_prompt() -> void:
	if player.life_state == PlayerController.LifeState.DOWNED:
		_text(Vector2(size.x * 0.5, 96), "Estás caído", Color("#ff8a8a"), 0.5, true)
		_text(Vector2(size.x * 0.5, 112), _fate(), UiKit.TEXT, 0.5)
		return
	if player.life_state == PlayerController.LifeState.DEAD:
		_text(Vector2(size.x * 0.5, 96), "Has muerto", Color("#ff5a6e"), 0.5, true)
		_text(Vector2(size.x * 0.5, 112), "Volverás al Campamento en un momento" if _someone_stands() and RunTally.spilled <= 0 else _alone(), UiKit.TEXT, 0.5)
		return
	var target := player.interactable
	if target == null or not is_instance_valid(target) or ui.busy():
		return
	# Si está hablando, primero se lee lo que dice; el botón ya enseña el «!».
	if target.get_children().any(func(part: Node) -> bool: return part is SpeechBubble):
		return
	var screen := target.get_global_transform_with_canvas().origin - position + Vector2(0, -58 if target is Npc else -44) + Vector2(0, roundf(sin(_time * 5.0) * 1.5))
	# En el celular no hay tecla E: se enseña el mismo «!» del botón.
	var finger := TouchControls.active
	var words := ("Mantén: " if finger and target.hold_time > 0.0 else "") + target.prompt
	var width := CrispText.width(words)
	var from := (screen - Vector2(width * 0.5 + 8, 0)).round()
	draw_rect(Rect2(from, Vector2(13, 13)), UiKit.INK)
	draw_rect(Rect2(from + Vector2.ONE, Vector2(11, 10)), UiKit.BETTER if finger else UiKit.GOLD)
	CrispText.plain(self, from + Vector2(5 if finger else 4, 9), "!" if finger else "E", UiKit.INK)
	_text(from + Vector2(17, 9), words)
	if target.hold_time > 0.0 and player.interact_progress > 0.0:
		_bar(Rect2(from + Vector2(0, 17), Vector2(width + 17, 3)), player.interact_progress, 0.0, Color("#8ff5e4"))


## Borde rojo con la vida baja o al recibir un golpe. Con los destellos apagados queda fijo y tenue.
func _draw_danger() -> void:
	var ratio := player.health / player.max_health()
	var power := _hurt * 0.55 if CharacterVisual.flashes else 0.0
	if ratio < 0.3 and player.life_state == PlayerController.LifeState.ALIVE:
		power = maxf(power, 0.28 + (0.14 * sin(_time * 5.0) if CharacterVisual.flashes else 0.0))
	if power <= 0.01:
		return
	for i in 6:
		draw_rect(_screen().grow(-i * 2.0), Color(0.9, 0.1, 0.2, power * (1.0 - i / 6.0)), false, 2.0)
