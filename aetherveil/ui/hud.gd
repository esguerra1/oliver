class_name Hud
extends Control
## HUD de combate, dibujado a mano sobre 480x270. Solo lee el estado del jugador; nunca lo cambia.

const PORTRAIT: Texture2D = preload("res://assets/ui/portrait.png")
const BAR: Texture2D = preload("res://assets/ui/bar.png")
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
var _boss_hits: float = 0.0
var _boss_hits_left: float = 0.0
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
			# Daño acumulado de la racha, como contador junto al nombre.
			var lost := _boss_health - run.boss.health
			if lost > 0.5 and _boss_health > 0.0:
				_boss_hits += lost
				_boss_hits_left = 1.6
				_boss_flash = minf(0.7, _boss_flash + 0.25)
			_boss_health = run.boss.health
			_boss_hits_left -= delta
			if _boss_hits_left <= 0.0:
				_boss_hits = 0.0
			_boss_flash = maxf(0.0, _boss_flash - delta * 4.0)
			_boss_shown = move_toward(_boss_shown, boss_ratio, delta * (0.9 if boss_ratio > _boss_shown else 5.0))
			_boss_lag = maxf(_boss_shown, move_toward(_boss_lag, _boss_shown, delta * 0.18))
		else:
			_boss_shown = 0.0
			_boss_lag = 0.0
			_boss_health = 0.0
			_boss_hits = 0.0
	# Repintar texto cuesta: fuera de Alto, 30 veces por segundo bastan.
	if Settings.tier == Settings.HIGH or Engine.get_process_frames() % 2 == 0:
		queue_redraw()


# --- Piezas -----------------------------------------------------------------------------------------

func _text(at: Vector2, text: String, color: Color = UiKit.TEXT, align: float = 0.0, big: bool = false) -> void:
	var font := UiKit.TITLE_FONT if big else UiKit.FONT
	var points := 20 if big else 8
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var from := (at - Vector2(width * align, 0)).round()
	draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 3, Color(UiKit.INK, color.a))
	draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)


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
		draw_rect(Rect2(Vector2.ZERO, size).grow(-i * 3.0 - 1.5), Color(1.0, 0.16, 0.25, power * (0.7 - i * 0.13)), false, 3.0)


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
	var charge := player.ultimate_charge / PlayerController.MAX_ULTIMATE
	var full := charge >= 1.0
	var gold := Color("#ffc84a") if not full else Color.from_hsv(fposmod(_time * 0.35, 1.0), 0.45, 1.0)
	_bar(Rect2(at + Vector2(50, 21), Vector2(86, 5)), charge, charge, gold)
	if full:
		var glint := fposmod(_time * 90.0, 120.0)
		if glint < 84.0:
			draw_rect(Rect2(at + Vector2(50 + glint, 21), Vector2(3, 5)), Color(1, 1, 1, 0.8))
	_text(at + Vector2(140, 28), ("ESPACIO" if not TouchControls.active else "¡LISTA!") if full and fmod(_time, 0.8) < 0.55 else "%d%%" % int(charge * 100.0), gold if full else UiKit.DIM)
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
		draw_texture_rect(ItemDB.icon(ItemDB.FOODS[profile.food].icon, true), Rect2(at + Vector2(x, 34), Vector2(12, 12)), false)
		x += 16.0
	if profile.talent_points() > 0:
		_text(at + Vector2(x, 44), ("K: talentos (%d)" if not TouchControls.active else "Talentos (%d)") % profile.talent_points(), Color("#8df0a0") if fmod(_time, 1.2) < 0.8 else UiKit.DIM)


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
		if skill == null:
			continue
		var total := skill.cooldown * (1.0 - player.stat(&"haste"))
		_skill(base + Vector2(62 + i * 26, -2), skill.icon, player.cooldown_left(slot), total, SLOTS[i][1], _ready_pop.get(slot, 0.0))
	var ready := player.ultimate_charge >= PlayerController.MAX_ULTIMATE
	var at := base + Vector2(146, -4)
	if ready:
		var glow := 0.4 + 0.3 * sin(_time * 6.0)
		draw_rect(Rect2(at, Vector2(22, 22)).grow(2 + roundf(_ult_pop * 6.0)), Color(weapon.color, glow))
	_skill(at, player.race.ultimate.icon, 0.0, 0.0, "", _ult_pop if ready else 0.0, not ready)
	if not ready:
		var fill := roundf(18.0 * (1.0 - player.ultimate_charge / PlayerController.MAX_ULTIMATE))
		draw_rect(Rect2(at + Vector2(2, 2), Vector2(18, fill)), Color(0.05, 0.03, 0.1, 0.65))


## Bendiciones de la incursión, en fila bajo el retrato.
func _powers() -> int:
	return SaveManager.profile.boons.size() + SaveManager.profile.relics.size()


func _draw_powers() -> void:
	var x := 6.0
	for id in SaveManager.profile.boons:
		_power(x, ItemDB.icon(Boons.ALL[id].icon, true), UiKit.GOLD)
		x += 17.0
	for id: StringName in SaveManager.profile.relics:
		_power(x, ItemDB.icon(Relics.ALL[id].icon, true), Relics.ALL[id].color)
		var left := ui.arena.relics.time_left(id)
		var tier: int = SaveManager.profile.relics[id]
		if left > 0.0:
			_text(Vector2(x + 16, 74), str(ceili(left)), UiKit.GOLD, 1.0)
		elif tier > 1:
			_text(Vector2(x + 16, 74), str(tier), UiKit.GOLD, 1.0)
		x += 17.0


func _power(x: float, icon: Texture2D, color: Color) -> void:
	draw_rect(Rect2(x, 57, 16, 16), UiKit.INK)
	draw_rect(Rect2(x + 1, 58, 14, 14), color)
	draw_rect(Rect2(x + 2, 59, 12, 12), Color("#1d1730"))
	draw_texture_rect(icon, Rect2(x + 1, 58, 14, 14), false)


func _draw_allies() -> void:
	var y := 62.0 if _powers() == 0 else 78.0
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
		_skill(at, ItemDB.CONSUMABLES[id].icon, player.brew_left(id), float(ItemDB.CONSUMABLES[id].get("time", 1.0)), ["1", "2", "Z", "X"][i], _use_pop.get(id, 0.0), amount == 0)
		_text(at + Vector2(2, 9), str(amount), UiKit.TEXT if amount > 0 else Color("#ff6b6b"))
	# En el celular van arriba, bajo el encargo de la plaza si lo hay.
	var y := 234.0 if not TouchControls.active else 72.0
	for id: StringName in [EconomyManager.TEARS, EconomyManager.AMBER]:
		var info: Dictionary = EconomyManager.INFO[id]
		var lift := roundf(_money_pop.get(id, 0.0) * 3.0)
		var text := str(roundi(_money_shown.get(id, 0.0)))
		_text(Vector2(size.x - 6, y - lift), text, (info.color as Color).lerp(Color.WHITE, _money_pop.get(id, 0.0)), 1.0)
		var width := UiKit.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		draw_texture_rect(ItemDB.icon(info.icon, true), Rect2(size.x - 6 - width - 14, y - 10 - lift, 12, 12), false)
		y -= 13.0


func _draw_run() -> void:
	if ui.arena == null:
		return
	var run := ui.arena.run
	_text(Vector2(size.x - 76, 12), ui.arena.map.title(), UiKit.GOLD, 1.0)
	_text(Vector2(size.x - 76, 22), "%s · %s" % [WeatherManager.profile.display_name, DayCycle.label()], UiKit.DIM, 1.0)
	var goal := "Objetivo: " + run.objective()
	ui.top.goal_width = UiKit.FONT.get_string_size(goal, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	_text(Vector2(size.x - 6, 36), goal, UiKit.TEXT, 1.0)
	if not run.active:
		_draw_story()
	elif run.is_rift():
		_draw_rift(run)
	var host_away := not multiplayer.is_server() and NetworkManager.is_away(1)
	if host_away:
		_text(Vector2(size.x * 0.5, 62), "Esperando al anfitrión…", Color("#ffb35c") if fmod(_time, 1.0) < 0.6 else UiKit.DIM, 0.5, true)
	if NetworkManager.room_code() != "" and not run.active:
		_text(Vector2(size.x * 0.5, 12), ("Sala: %s" if NetworkManager.room.is_ready else "Sala: %s (conectando…)") % NetworkManager.room_code(), Color("#8ff5e4"), 0.5)
	if not run.active:
		var dps := DamageNumbers.dps()
		if dps > 0.0:
			_text(Vector2(size.x - 6, 100 if TouchControls.active else 62), "%d DPS" % roundi(dps), Color("#ff9a3d"), 1.0, true)
		return
	# Eco de Éter: color, nombre y muescas; no depende solo del color.
	var color := ECHO_COLORS[run.echo_level()]
	var pulse := 0.5 + 0.5 * sin(_time * (3.0 + run.echo_level() * 2.0))
	var area := Rect2(size.x * 0.5 - 50, 8 - roundf(_echo_pop * 2.0), 100, 5)
	if run.echo_level() >= 3:
		draw_rect(area.grow(3), Color(color, 0.12 + 0.2 * pulse))
	_bar(area, run.echo / 100.0, 0.0, color.lerp(Color.WHITE, _echo_pop), 4)
	_text(Vector2(size.x * 0.5, 24), "Eco: %s" % RunDirector.ECHO_NAMES[run.echo_level()], color, 0.5)
	# Barra del escuadrón: al llenarse, todos eligen una reliquia.
	var squad := ui.arena.relics
	if squad.level < Relics.MAX_LEVEL:
		_relic_shown = lerpf(_relic_shown, float(squad.xp) / Relics.need(squad.level), 0.15)
		_bar(Rect2(size.x * 0.5 - 50, 29, 100, 3), _relic_shown, 0.0, Color("#b9a4ff"))
	if is_instance_valid(run.boss) and run.boss.is_alive() and not ui.cinema.playing:
		_draw_boss(run.boss, run.biome.boss_name)


## Encargo de la historia en curso, bajo el objetivo.
func _draw_story() -> void:
	var step := Story.current(SaveManager.profile)
	if step.is_empty():
		return
	var done := Story.is_done(SaveManager.profile)
	var text: String = "¡Listo! Habla con Lyra" if done else step.task + ("" if int(step.count) == 1 else " (%d/%d)" % [SaveManager.profile.chapter_count, step.count])
	_text(Vector2(size.x - 6, 47), text, Color("#8df0a0") if done else Color("#8ff5e4"), 1.0)


## Grieta: el reloj contra tu marca y las dos reglas rotas.
func _draw_rift(run: RunDirector) -> void:
	var seconds := RunTally.seconds if run.won else Time.get_ticks_msec() / 1000.0 - RunTally.started
	var best: float = SaveManager.profile.rift_best.get(run.difficulty, 0.0)
	var ahead := best <= 0.0 or seconds <= best
	_text(Vector2(size.x * 0.5, 38), "%s%s" % [RunTally.clock(seconds), " / " + RunTally.clock(best) if best > 0.0 else ""], UiKit.GOLD if ahead else Color("#ff9a8a"), 0.5, true)
	for i in run.mods.size():
		var info: Dictionary = Rifts.MODS[run.mods[i]]
		_text(Vector2(size.x - 6, (66.0 if not TouchControls.active else 92.0) + i * 10.0), info.name, info.color, 1.0)


## Barra grande de jefe: abajo en PC, arriba en el móvil para no quedar bajo los pulgares.
func _draw_boss(boss: Boss, title: String) -> void:
	var wide := 300.0 if not TouchControls.active else 240.0
	var top := 219.0 if not TouchControls.active else 46.0
	var area := Rect2(roundf((size.x - wide) * 0.5), top, wide, 9)
	var tone: Color = [Color("#b3202f"), Color("#d2442a"), Color("#ff3a4e")][clampi(boss.phase - 1, 0, 2)]
	if boss.phase == 3:
		tone = tone.lerp(Color("#ff9a6a"), 0.25 + 0.25 * sin(_time * 7.0))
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
	for mark: float in Boss.PHASES:
		draw_rect(Rect2(area.position + Vector2(roundf(wide * mark) - 1, 0), Vector2(1, 9)), UiKit.INK)
		draw_rect(Rect2(area.position + Vector2(roundf(wide * mark), 0), Vector2(1, 9)), Color("#ffe9b8"))
	# Guardia: al vaciarla queda aturdido.
	var charging := boss.is_charging()
	var broken := boss.state == Enemy.State.STUN
	var guard := Rect2(area.position + Vector2(0, 13), Vector2(wide, 5 if charging or broken else 3))
	var beat := 0.5 + 0.5 * sin(_time * 16.0)
	draw_rect(guard.grow(2 if charging else 1), Color("#fff3b0").lerp(Boss.GLOW, beat) if charging else UiKit.INK)
	draw_rect(guard, Color("#3a2c10"))
	draw_rect(Rect2(guard.position, Vector2(roundf(wide * boss.poise), guard.size.y)), Color("#8ff5e4") if broken else Boss.GLOW.lerp(Color.WHITE, beat * 0.6) if charging else Boss.GLOW)
	# En el móvil, debajo; con teclado, debajo están las habilidades.
	var under := Vector2(size.x * 0.5, guard.end.y + 9 if TouchControls.active else top - 17.0)
	if charging:
		_text(under, "%s · ¡Rompe su postura!" % boss.charge_name, Color.WHITE.lerp(Boss.GLOW, beat), 0.5, true)
	elif broken:
		_text(under, "¡Aturdido! Críticos +%d%%" % roundi((BossRules.BROKEN_CRIT - 1.0) * 100.0), Color("#8ff5e4"), 0.5, true)
	elif boss.frenzied:
		_text(under, "Frenesí de Éter", Color("#ff7aa8"), 0.5, true)
	elif boss.frenzy_in < BossRules.FRENZY_WARN:
		_text(under, "Frenesí en %d" % ceili(maxf(0.0, boss.frenzy_in)), Color("#ff7aa8"), 0.5, true)
	_text(area.position + Vector2(0, -5), title, Color("#fff0d0"), 0.0, true)
	if _boss_hits > 0.0:
		_text(Vector2(area.end.x, area.position.y - 5), str(roundi(_boss_hits)), Color(Color("#ffe27a"), clampf(_boss_hits_left * 2.0, 0.0, 1.0)), 1.0, true)


## Estado de la sala: barras de señal y cuántos hay dentro.
func _draw_link() -> void:
	var crowd := multiplayer.get_peers().size() + 1
	if crowd < 2 and NetworkManager.room_code() == "":
		return
	var trip := NetworkManager.worst_ping()
	var bars := 4 if trip < 0 or trip < 80 else 3 if trip < 140 else 2 if trip < 240 else 1
	var tone: Color = [Color("#ff6b6b"), Color("#ff6b6b"), Color("#ffd45e"), Color("#8df0a0"), Color("#8df0a0")][bars] if crowd > 1 else UiKit.DIM
	var at := Vector2(164, 13)
	for i in 4:
		draw_rect(Rect2(at + Vector2(i * 3 - 1, -3 - i * 2), Vector2(4, 4 + i * 2)), UiKit.INK)
		draw_rect(Rect2(at + Vector2(i * 3, -2 - i * 2), Vector2(2, 2 + i * 2)), tone if i < bars else Color("#3a3154"))
	_text(at + Vector2(0, 10), "%d/%d" % [crowd, NetworkManager.MAX_PLAYERS], UiKit.DIM)


## Las marcas del escuadrón que quedan fuera de pantalla asoman por el borde.
func _draw_marks() -> void:
	for node in get_tree().get_nodes_in_group(PingMark.GROUP):
		var mark := node as PingMark
		var at := mark.get_global_transform_with_canvas().origin
		var inside := Rect2(Vector2(18, 18), size - Vector2(36, 36))
		if not inside.has_point(at):
			PingMark.draw_icon(self, at.clamp(inside.position, inside.end).round(), mark.color, mark.danger)


func _draw_prompt() -> void:
	if player.life_state == PlayerController.LifeState.DOWNED:
		_text(Vector2(size.x * 0.5, 96), "Estás caído", Color("#ff8a8a"), 0.5, true)
		_text(Vector2(size.x * 0.5, 108), "Un aliado puede levantarte: %d s" % ceili(player.bleedout_left) if player.revive_progress <= 0.0 else "Te están levantando…", UiKit.TEXT, 0.5)
		return
	if player.life_state == PlayerController.LifeState.DEAD:
		_text(Vector2(size.x * 0.5, 96), "Has muerto", Color("#ff5a6e"), 0.5, true)
		_text(Vector2(size.x * 0.5, 108), "Volverás al Campamento si alguien sigue en pie", UiKit.TEXT, 0.5)
		return
	var target := player.interactable
	if target == null or not is_instance_valid(target) or ui.busy():
		return
	var screen := target.get_global_transform_with_canvas().origin + Vector2(0, -58 if target is Npc else -44) + Vector2(0, roundf(sin(_time * 5.0) * 1.5))
	var width := UiKit.FONT.get_string_size(target.prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var from := (screen - Vector2(width * 0.5 + 8, 0)).round()
	draw_rect(Rect2(from, Vector2(13, 13)), UiKit.INK)
	draw_rect(Rect2(from + Vector2.ONE, Vector2(11, 10)), UiKit.GOLD)
	draw_string(UiKit.FONT, from + Vector2(4, 9), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UiKit.INK)
	_text(from + Vector2(17, 9), target.prompt)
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
		draw_rect(Rect2(Vector2(i * 2, i * 2), Vector2(size.x - i * 4, 270 - i * 4)), Color(0.9, 0.1, 0.2, power * (1.0 - i / 6.0)), false, 2.0)
