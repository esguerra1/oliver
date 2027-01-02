class_name GameUi
extends Control
## Une HUD, rueda de gestos, ventanas, avisos y chispas de interfaz. También mantiene al jugador al día con su perfil.

static var SERVICES: Dictionary[StringName, Array] = {
	&"forge": [ForgeWindow, "La Forja de Ceniza"], &"shop": [ShopWindow, "Mercado del Velo"], &"tavern": [TavernWindow, "La Taberna del Nexo"], &"bazaar": [BazaarWindow, "El Bazar del Velo"],
	&"contracts": [ContractsWindow, "Crónicas de Lyra"], &"travel": [TravelWindow, "La barca de Bram"], &"training": [TrainingWindow, "Jardín de Pruebas"],
	&"build_cabin": [BuildWindow, "Cabaña"], &"build_farm": [BuildWindow, "Huerta"], &"build_craft": [BuildWindow, "Taller"], &"build_pen": [BuildWindow, "Establo"],
	&"home_farm": [FarmWindow, "Huerta"], &"home_decor": [DecorWindow, "Adornos de la isla"], &"home_room": [DecorWindow, "Muebles de la cabaña"], &"home_island": [IslandWindow, "Tu isla"], &"home_style": [StyleWindow, "Tu casa"], &"home_craft": [CraftWindow, "Taller personal"], &"home_kitchen": [CraftWindow, "Cocina y Alquimia"], &"home_worker": [WorkerWindow, "Tu ayudante"], &"home_chest": [ChestWindow, "Cofre personal"], &"home_pen": [PenWindow, "Establo"], &"portal": [PortalWindow, "Portal del Velo"],
	&"character": [CharacterWindow, "Personaje"], &"inventory": [InventoryWindow, "Mochila"], &"talents": [TalentsWindow, "Talentos"], &"pause": [PauseWindow, "Velo de Éter"],
	&"trade": [TradeWindow, "Intercambio"], &"boon": [BoonWindow, "Bendición del Velo"], &"trouble": [RoomTrouble, "Sala"], &"daily": [DailyWindow, "Regalo diario"], &"results": [ResultsWindow, "Incursión"],
	&"social": [SocialWindow, "Amigos"], &"chat": [ChatWindow, "Chat"], &"inspect": [InspectWindow, "Viajero"],
	&"menu": [MenuWindow, "Menú"], &"guides": [GuidesWindow, "Guía Rápida"], &"album": [AlbumWindow, "Álbum"], &"path": [PathWindow, "Tu camino"], &"account": [AccountWindow, "Tu cuenta"], &"creator": [CreatorWindow, "Tu personaje"],
}

## Títulos que cruzan la pantalla: margen a cada lado y lo más arriba que salen.
const BANNER_SIDE: float = 104.0
const BANNER_TOP: float = 84.0

var arena: Arena
var player: PlayerController
var hud: Hud
var wheel: EmoteWheel
var touch: TouchControls
var cinema: BossCinema
var story: StoryScene
var caption: StoryCaption
var top: TopBar
var minimap: Minimap
var steps: FirstSteps
var coach: RunCoach
var relics: RelicPicker
var fishing: FishingGame
var opening: Opening
var editor: HomeEditor

var _window: GameWindow
var _backdrop: Backdrop
var _guide: GuideCard
var _window_id: StringName = &""
var _window_origin: Node2D
var _shade: Control
var _layer: Control
var _toasts: ToastStack
## Bancales de la huerta que ya se han anunciado como listos.
var _ripe: int = 0
var _farm_check: float = 0.0
var _banner: Label
var _zones_left: float = 0.0
var _banner_tween: Tween
var _curtain: ColorRect
var _sparks: Array[Dictionary] = []
var _spark_layer: Control
var _stale: bool = false
## La última conversación y quién la contaba.
var _told: StringName = &""
var _teller: Node2D
## En plena cuenta atrás de un viaje nada se abre solo.
var _leaving: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	add_to_group(&"service_listener")
	hud = Hud.new()
	hud.ui = self
	add_child(hud)
	steps = FirstSteps.new()
	steps.ui = self
	add_child(steps)
	coach = RunCoach.new()
	coach.ui = self
	add_child(coach)
	relics = RelicPicker.new()
	relics.ui = self
	add_child(relics)
	fishing = FishingGame.new()
	fishing.ui = self
	add_child(fishing)
	editor = HomeEditor.new()
	editor.ui = self
	add_child(editor)
	minimap = Minimap.new()
	minimap.ui = self
	add_child(minimap)
	top = TopBar.new()
	top.service_wanted.connect(func(id: StringName) -> void: open_service(id, null))
	add_child(top)
	wheel = EmoteWheel.new()
	add_child(wheel)
	touch = TouchControls.new()
	touch.ui = self
	add_child(touch)
	cinema = BossCinema.new()
	cinema.ui = self
	add_child(cinema)
	caption = StoryCaption.new()
	add_child(caption)
	_shade = _full()
	_layer = _full()
	_toasts = ToastStack.new()
	_toasts.ui = self
	add_child(_toasts)
	_banner = UiKit.label("", UiKit.GOLD, true)
	# La letra del cuerpo al doble: más estrecha que la de los títulos.
	_banner.add_theme_font_override(&"font", UiKit.FONT)
	_banner.add_theme_font_size_override(&"font_size", CrispText.BODY_SIZE * 2)
	_banner.add_theme_color_override(&"font_outline_color", UiKit.INK)
	_banner.add_theme_constant_override(&"outline_size", 6)
	_banner.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_banner.offset_top = 66
	_banner.offset_bottom = 90
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner.modulate.a = 0.0
	add_child(_banner)
	story = StoryScene.new()
	story.closed.connect(_after_story)
	add_child(story)
	opening = Opening.new()
	add_child(opening)
	_spark_layer = _full()
	_spark_layer.draw.connect(_draw_sparks)
	_curtain = ColorRect.new()
	_curtain.color = Color("#17101f")
	_curtain.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_curtain.mouse_filter = MOUSE_FILTER_IGNORE
	_curtain.modulate.a = 0.0
	add_child(_curtain)
	var profile := SaveManager.profile
	profile.changed.connect(func() -> void: _stale = true)
	WebShell.back_pressed.connect(func() -> void:
		if opening.playing:
			opening.skip()
		elif editor.active() and _window == null:
			editor.stop()
		elif busy():
			close()
		else:
			toggle(&"menu"))
	Settings.quality_changed.connect(func(tier: int, by_itself: bool) -> void:
		if by_itself:
			notice("Gráficos en %s para ir más fluido" % ["Bajo", "Medio", "Alto"][tier]))
	CloudSave.notice.connect(func(text: String) -> void: notice(text, Color("#8ff5e4")))
	profile.leveled_up.connect(_on_level_up)
	profile.woke.connect(_on_woke)
	profile.story_ready.connect(func(step: Dictionary) -> void:
		if Awakening.ERRANDS.has(profile.wake) or Awakening.dreaming(profile):
			return
		notice("Historia: «%s» cumplido. Habla con Lyra." % step.title, UiKit.GOLD)
		Sfx.play(&"fanfare", -2.0))
	profile.album_step.connect(func(enemy: StringName, prize: Dictionary) -> void:
		if not Awakening.is_open(profile, &"album"):
			return
		var coin: StringName = prize.keys()[0]
		notice("Álbum: %s · +%d" % [EnemyData.DB[enemy].title, prize[coin]], EconomyManager.info(coin).color, EconomyManager.info(coin).iconKey))
	profile.contract_done.connect(func(contract: Dictionary) -> void:
		if not Awakening.is_open(profile, &"jobs"):
			return
		notice("Contrato cumplido: %s" % (contract.text % contract.count), Color("#8df0a0"))
		Sfx.play(&"contract"))
	profile.title_won.connect(func(id: StringName) -> void:
		notice("Título nuevo: «%s»" % Titles.ALL[id].name, Titles.ALL[id].color, &"t_crit")
		Sfx.play(&"rare", -2.0))


func _full() -> Control:
	var node := Control.new()
	node.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	node.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(node)
	return node


func bind_arena(p_arena: Arena) -> void:
	arena = p_arena
	# Quien viene a jugar con un amigo no hace cola: lo tiene todo abierto.
	if not multiplayer.is_server():
		Awakening.reach(SaveManager.profile, Awakening.Stage.ALL)
	arena.night.lesson.connect(steps.teach)
	arena.night.told.connect(func(who: String, text: String) -> void: caption.say(who, text, MemoryEcho.LIGHT, 2.0))
	arena.night.watch.connect(func(on: bool) -> void:
		if on:
			caption.clear()
		cinema.watching = on)
	arena.night.fell.connect(func() -> void:
		caption.clear()
		create_tween().tween_property(_curtain, ^"modulate:a", 1.0, 0.45))
	arena.travel_started.connect(func(_id: StringName) -> void:
		_leaving = true
		close()
		opening.stop()
		story.finish()
		caption.clear()
		fishing.stop()
		editor.stop()
		var tween := create_tween()
		tween.tween_interval(Arena.TRAVEL_TIME - 0.25)
		tween.tween_property(_curtain, ^"modulate:a", 1.0, 0.2))
	arena.map_changed.connect(func(map: GameMap) -> void:
		minimap.forget()
		_arrive(map))
	arena.run.finished.connect(func(victory: bool) -> void:
		if victory:
			cinema.fallen())
	arena.run.boon_offered.connect(func() -> void: _open_later(&"boon", 1.4))
	arena.trades.requested.connect(_on_trade_requested)
	arena.trades.opened.connect(func(_partner: int) -> void: open_service(&"trade", null))
	arena.trades.closed.connect(func(message: String) -> void:
		if _window_id == &"trade":
			close()
		notice(message))
	relics.bind(arena.relics)
	arena.island_asked.connect(_on_island_asked)
	_arrive(arena.map)


func bind(p_player: PlayerController) -> void:
	player = p_player
	hud.bind(player)
	if arena != null:
		arena.run.watch_fall(player)
	player.notice.connect(func(text: String) -> void: notice(text))


func _arrive(map: GameMap) -> void:
	_leaving = false
	if arena.night.on:
		_begin_night()
		return
	var profile := SaveManager.profile
	# Recién caído a la plaza, los ojos se abren despacio.
	var dazed := profile.wake == Awakening.Stage.FORGE and not profile.scenes.has(&"prologue")
	var lighting := map.map_id == &"hub" and Awakening.celebrating
	var tween := create_tween()
	tween.tween_property(_curtain, ^"modulate:a", 0.0, 1.6 if dazed else 0.25)
	banner(map.title())
	_whisper(map)
	Social.set_state(&"hub" if map.peaceful else &"run")
	if map.map_id == &"hub":
		Awakening.come_home(profile)
	if not map.peaceful:
		profile.food_used = profile.food != &""
		profile.rest_used = profile.rested
	elif profile.food_used:
		profile.food_used = false
		profile.food = &""
		profile.changed.emit()
		notice("Se acabó el efecto de la comida")
	if map.peaceful and profile.rest_used:
		profile.rest_used = false
		profile.rested = false
		profile.changed.emit()
	if map.peaceful and RunTally.result != "":
		_open_later(&"results", 4.0 if lighting else 1.0)
	elif map.map_id == &"hub":
		_tell_story(2.4 if dazed else 1.2)


## La primera noche: la entrada (una vez) y, al abrir los ojos, a jugar.
func _begin_night() -> void:
	Social.set_state(&"run")
	_curtain.modulate.a = 0.0
	opening.play(SaveManager.profile.wake == Awakening.Stage.NEW)
	while not is_instance_valid(player) or opening.playing:
		await get_tree().process_frame
		if not is_inside_tree() or not arena.night.on:
			return
	arena.night.wake_up()
	caption.say("", "Abres los ojos. No recuerdas cómo llegaste aquí.", MemoryEcho.LIGHT, 5.5)


## Un momento nuevo del despertar: se cuenta lo que trae.
func _on_woke(stage: Awakening.Stage) -> void:
	if not Awakening.NEWS.has(stage) or (arena != null and not multiplayer.is_server()):
		return
	# Al vencer al Coloso todavía se está en la mazmorra: se dice al encenderse la plaza.
	while Awakening.celebrating or busy() or dialog_open():
		await get_tree().create_timer(0.5).timeout
		if not is_inside_tree():
			return
	await get_tree().create_timer(0.8).timeout
	if is_inside_tree():
		notice(Awakening.NEWS[stage][0], UiKit.GOLD, Awakening.NEWS[stage][1])
		Sfx.play(&"fanfare", -4.0)


# --- Historia ---------------------------------------------------------------------------------------

## Al llegar: qué le pasa a este lugar, o lo que dice la voz si es una Grieta.
func _whisper(map: GameMap) -> void:
	if map.peaceful:
		return
	await get_tree().create_timer(2.6).timeout
	if not is_inside_tree() or arena.map != map or cinema.playing:
		return
	if arena.run.is_rift():
		var line := Lore.voice_line(SaveManager.profile)
		caption.say("Una voz", line[0], Color("#ff9ad0"))
		Sfx.voice(line[1])
	elif Lore.PLACES.has(map.map_id):
		caption.say("", Lore.PLACES[map.map_id], arena.run.biome.color, 3.6)


## La conversación que toca, si la hay; después, el regalo del día.
func _tell_story(seconds: float) -> void:
	if not StoryScene.auto or Scenes.waiting(SaveManager.profile) == &"":
		_offer(seconds + 0.4)
		return
	await get_tree().create_timer(seconds).timeout
	if is_inside_tree() and is_instance_valid(player) and not _leaving and not busy() and not dialog_open() and arena.map.map_id == &"hub":
		play_scene(Scenes.waiting(SaveManager.profile))


func play_scene(id: StringName) -> void:
	if id == &"" or story.playing():
		return
	close()
	hush()
	_told = id
	# La entrada ya contó el principio: en la plaza Lyra sigue desde ahí.
	var heard := id == &"prologue" and SaveManager.profile.wake == Awakening.Stage.FORGE
	story.play(id, Opening.LINES if heard else 0)


func _after_story() -> void:
	var service: StringName = Scenes.ALL[_told].get("with", &"")
	if service != &"":
		var profile := SaveManager.profile
		var ate := profile.food
		Awakening.treat(profile, _told)
		if service == &"tavern" and profile.food != ate:
			Sfx.play(&"eat")
			eat_effect()
			notice("Mira invita: %s para tu próxima incursión" % ItemDB.FOODS[profile.food].name, Color("#8df0a0"), ItemDB.FOODS[profile.food].iconKey)
		elif service == &"forge":
			open_service(service, _teller if is_instance_valid(_teller) else null)
		return
	# En la primera sesión puede haber otra esperando: primero Mira y luego Bram.
	if not Awakening.whole(SaveManager.profile) and arena != null and arena.in_hub() and Scenes.waiting(SaveManager.profile) != &"":
		_tell_story(0.9)
		return
	if arena != null and arena.map != null and arena.map.map_id == &"hub":
		_offer(0.8)


## Un eco quieto acaba de contar lo suyo (MemoryEcho).
func remember(place: StringName, memory: Dictionary, prize: Dictionary) -> void:
	caption.say(memory.who, "«%s»" % memory.text, MemoryEcho.SHADE if memory.get("shade", false) else MemoryEcho.LIGHT)
	if not prize.is_empty():
		var had := Memories.had(SaveManager.profile, place)
		var whole: bool = had == Memories.ALL[place].size()
		notice("Recuerdo %d de %d%s" % [had, Memories.ALL[place].size(), ": ¡lugar completo!" if whole else ""], UiKit.GOLD if whole else MemoryEcho.LIGHT, &"book")


## Lo único que se abre solo en la plaza, y de uno en uno: a quien aún no sabe para qué está aquí, su camino; a los demás, el regalo del día.
func _offer(seconds: float) -> void:
	var profile := SaveManager.profile
	var service: StringName = &""
	if not profile.seen_guides.has(&"path"):
		service = &"path"
	elif Awakening.is_open(profile, &"daily") and DailyRewards.can_claim(profile):
		service = &"daily"
	else:
		return
	await get_tree().create_timer(seconds).timeout
	if is_inside_tree() and is_instance_valid(player) and not _leaving and not busy() and not dialog_open() and arena.map.map_id == &"hub" and (service != &"daily" or DailyRewards.can_claim(profile)):
		open_service(service, null)


func _open_later(service: StringName, seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	if is_inside_tree() and is_instance_valid(player) and _window_id != &"trade":
		open_service(service, null)


func _on_level_up(level: int) -> void:
	banner("¡Nivel %d!" % level)
	if Awakening.is_open(SaveManager.profile, &"talents"):
		notice("Tienes un punto de talento" + ("" if TouchControls.active else ": pulsa K"), Color("#8df0a0"))
	if is_instance_valid(player):
		player.show_level_up.rpc()


# --- Ventanas ---------------------------------------------------------------------------------------

func busy() -> bool:
	return _window != null or fishing.active() or editor.active() or story.playing() or opening.playing


## Tarjeta flotante (petición de comercio) que también necesita el dedo como puntero.
func dialog_open() -> bool:
	return _layer.get_child_count() > (1 if busy() else 0)


func open_service(service: StringName, node: Node2D) -> void:
	if service == &"return":
		if multiplayer.is_server():
			arena.travel(&"hub")
		else:
			notice("El líder decide cuándo volver")
		return
	if not Awakening.is_open(SaveManager.profile, service) and not (service == &"portal" and not multiplayer.get_peers().is_empty()):
		notice(Awakening.CLOSED, UiKit.DIM)
		return
	var news := Awakening.meeting(SaveManager.profile, service)
	if news != &"" and node is Npc:
		_teller = node
		play_scene(news)
		return
	# Hablar con Vespera abre lo útil; lo bonito está en la pestaña de al lado.
	if service == &"bazaar" and node is Npc:
		service = &"shop"
	if service == &"fishing" and node is FishingSpot:
		fishing.start(node as FishingSpot)
		return
	if not SERVICES.has(service) or story.playing():
		return
	fishing.stop()
	close()
	# Los avisos de antes no tapan la ventana nueva.
	_toasts.wipe()
	if _banner_tween != null:
		_banner_tween.kill()
	_banner.modulate.a = 0.0
	_window = SERVICES[service][0].new(SERVICES[service][1])
	_window.ui = self
	_window.service = service
	_window.profile = SaveManager.profile
	_window_id = service
	_window_origin = node
	_window.close_requested.connect(close)
	_window.service_wanted.connect(func(id: StringName) -> void: open_service(id, null))
	_backdrop = Backdrop.create(_tapped_outside)
	_shade.add_child(_backdrop)
	_layer.add_child(_window)
	Sfx.play(&"open", -6.0)
	guide(&"pets" if service == &"inventory" and InventoryWindow.page == InventoryWindow.Page.PETS else service)


## Enseña esa tarjeta si es la primera vez. Devuelve si la enseñó.
func guide(id: StringName) -> bool:
	if not Guides.ALL.has(id) or SaveManager.profile.seen_guides.has(id) or (_window == null and is_instance_valid(_guide)):
		return false
	SaveManager.profile.seen_guides[id] = true
	SaveManager.mark_dirty()
	_drop_guide()
	_guide = GuideCard.create(id, _drop_guide, _window != null)
	_guide.low = id == &"fishing"
	_guide.topic = id
	add_child(_guide)
	# Sin ventana delante (pesca, reliquias) se retira sola: no hay que parar de jugar para cerrarla.
	if _window != null:
		# De una en una: primero se lee la tarjeta y luego aparece la ventana.
		_window.hide()
	else:
		_guide.create_tween().tween_callback(_drop_guide).set_delay(7.0)
	return true


## Durante una presentación de jefe, las ayudas se apartan y luego vuelven.
func veil_guide(alpha: float) -> void:
	if is_instance_valid(_guide):
		_guide.modulate.a = alpha
		_guide.visible = alpha > 0.05


## Toque en la tarjeta mientras se juega: la cierra.
func tap_guide(at: Vector2) -> bool:
	if not is_instance_valid(_guide) or not _guide.get_global_rect().has_point(at):
		return false
	_drop_guide()
	return true


## La retira si es la de ese tema: ya no hace falta.
func settle_guide(id: StringName) -> void:
	if is_instance_valid(_guide) and _guide.topic == id:
		_drop_guide()


func _drop_guide() -> void:
	if is_instance_valid(_guide):
		_guide.queue_free()
	_guide = null
	if _window != null:
		_window.show()


func _tapped_outside() -> void:
	if is_instance_valid(_guide):
		_drop_guide()
	elif _window != null and _window.closes_outside():
		close()


func close() -> void:
	if _window == null:
		return
	_drop_guide()
	var old := _window
	if _window_id == &"results" and arena.map.map_id == &"hub":
		_tell_story(0.5)
	_window = null
	if is_instance_valid(_backdrop):
		_backdrop.queue_free()
	_window_id = &""
	_window_origin = null
	old.on_close()
	var tween := old.create_tween().set_parallel()
	# Mientras se desvanece ya no recibe toques.
	old.propagate_call(&"set_mouse_filter", [MOUSE_FILTER_IGNORE])
	tween.tween_property(old, ^"scale", Vector2(0.95, 0.95), UiKit.FADE)
	tween.tween_property(old, ^"modulate:a", 0.0, UiKit.FADE)
	tween.chain().tween_callback(old.queue_free)
	Sfx.play(&"close", -8.0)


func toggle(service: StringName) -> void:
	if _window_id == service:
		close()
	elif _window_id != &"trade":
		open_service(service, null)


func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(player) or event.is_echo():
		return
	if event.is_action_pressed(&"pause"):
		if editor.active() and _window == null:
			editor.stop()
		elif busy():
			close()
		else:
			toggle(&"pause")
	elif event.is_action_pressed(&"inventory"):
		toggle(&"inventory")
	elif event is InputEventKey and event.pressed and event.keycode == KEY_P:
		toggle(&"character")
	elif event.is_action_pressed(&"talents"):
		toggle(&"talents")
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		toggle(&"chat")
	elif event is InputEventKey and event.pressed and event.keycode == KEY_O:
		toggle(&"social")
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not TouchControls.active and not busy():
		if wheel.sticky:
			wheel.tap(player, event.position)
			return
		inspect_at(event.position)


## Tocar a otro jugador en el hub abre su tarjeta.
func inspect_at(at: Vector2) -> bool:
	if not arena.in_hub():
		return false
	var spot := get_viewport().get_canvas_transform().affine_inverse() * at
	for node in get_tree().get_nodes_in_group(&"players"):
		var other := node as PlayerController
		if other != player and Rect2(other.global_position - Vector2(15, 46), Vector2(30, 52)).has_point(spot):
			InspectWindow.subject = { "tag": other.tag, "card": SocialBook.card_of(other) }
			open_service(&"inspect", null)
			return true
	return false


func _process(delta: float) -> void:
	_tick_sparks(delta)
	SafeArea.update(size, delta)
	SafeArea.fit(hud)
	SafeArea.fit(top)
	minimap.place()
	_place_banner()
	_zones_left -= delta
	if _zones_left <= 0.0:
		_zones_left = 0.2
		ScreenZones.taken = hud.zones() + touch.zones() + top.zones()
	if not is_instance_valid(player):
		return
	_watch_farm(delta)
	var profile := SaveManager.profile
	if _stale:
		_stale = false
		if player.is_inside_tree():
			player.loadout = profile.loadout()
		if _window != null:
			_window.refresh()
	# Detrás de la entrada no se ve nada: que tampoco se pinte.
	if arena.visible == opening.playing:
		arena.visible = not opening.playing
	wheel.tick(player, not busy() and player.life_state == PlayerController.LifeState.ALIVE, delta)
	hud.visible = not editor.active()
	top.face_shown = hud.visible
	player.input_enabled = not busy() and not wheel.is_open() and not cinema.playing and not cinema.watching
	# Alejarse del puesto lo cierra.
	if _window_origin != null and (not is_instance_valid(_window_origin) or _window_origin.global_position.distance_to(player.global_position) > 80.0):
		close()


# --- Avisos -----------------------------------------------------------------------------------------

## Aviso discreto en la esquina, junto a la mochila.
func corner(text: String) -> void:
	top.hint(text)


func notice(text: String, color: Color = UiKit.TEXT, icon: StringName = &"") -> void:
	_toasts.push(text, color, icon)


## Cada pocos segundos mira la huerta: un cultivo que madura se anuncia una vez, estés donde estés.
func _watch_farm(delta: float) -> void:
	_farm_check -= delta
	if _farm_check > 0.0:
		return
	_farm_check = 3.0
	var home := SaveManager.profile.home
	var ripe := 0
	for i in home.beds.size():
		ripe += 1 if home.left(i) == 0 else 0
	if ripe > _ripe and arena.map.map_id != &"island":
		notice("Cultivo listo en tu Isla" if ripe == 1 else "%d cultivos listos en tu Isla" % ripe, UiKit.BETTER, &"crop_wheat")
	_ripe = ripe


## Aviso de peligro (fenómenos del mapa, agua electrificada): letra grande del color del peligro.
## Nada escrito encima de la presentación de un jefe.
func hush() -> void:
	if _banner_tween != null:
		_banner_tween.kill()
	_banner.modulate.a = 0.0
	_toasts.wipe()


func warn(text: String, color: Color) -> void:
	_banner.add_theme_color_override(&"font_color", color)
	banner(text, false)


## Entre las dos columnas de la pantalla y siempre por debajo de los iconos, del objetivo y de la barra del jefe. Si no cabe
## en una línea, usa dos.
func _place_banner() -> void:
	_banner.offset_left = BANNER_SIDE + SafeArea.left
	_banner.offset_right = -BANNER_SIDE - SafeArea.right
	_banner.offset_top = SafeArea.top + maxf(BANNER_TOP, maxf(hud.icons_end(), hud.center_top()) + 2.0)


func banner(text: String, plain: bool = true) -> void:
	if plain:
		_banner.add_theme_color_override(&"font_color", UiKit.GOLD)
	_banner.text = text
	_banner.pivot_offset = Vector2(_banner.size.x * 0.5, 12)
	_banner.scale = Vector2(1.6, 0.3)
	if _banner_tween != null:
		_banner_tween.kill()
	_banner_tween = create_tween()
	var tween := _banner_tween
	tween.tween_property(_banner, ^"modulate:a", 1.0, 0.1)
	tween.parallel().tween_property(_banner, ^"scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(1.7)
	tween.tween_property(_banner, ^"modulate:a", 0.0, 0.5)


## Cruzar una puerta: telón, el cambio y vuelta.
func pass_through(action: Callable) -> void:
	var tween := create_tween()
	tween.tween_property(_curtain, ^"modulate:a", 1.0, 0.16)
	tween.tween_callback(action)
	tween.tween_interval(0.08)
	tween.tween_property(_curtain, ^"modulate:a", 0.0, 0.24)


func _on_island_asked(from: int, owner: int) -> void:
	var who := PlayerController.find(self, from)
	var host := PlayerController.find(self, owner)
	if who == null or host == null:
		return
	_ask_card("%s propone ir a %s" % [who.display_name, "su isla" if from == owner else "la isla de %s" % host.display_name], "Zarpar", func() -> void: arena.sail(owner))


func _on_trade_requested(from: int) -> void:
	var other := PlayerController.find(self, from)
	if other == null:
		return
	_ask_card("%s quiere comerciar contigo" % other.display_name, "Aceptar", func() -> void: arena.trades.accept(from))


func _ask_card(text: String, yes: String, action: Callable) -> void:
	var card := PanelContainer.new()
	card.position = Vector2(size.x * 0.5 - 90, 100)
	var column := VBoxContainer.new()
	card.add_child(column)
	column.add_child(UiKit.label(text))
	column.add_child(UiKit.row([UiKit.button(yes, func() -> void:
		action.call()
		card.queue_free()), UiKit.button("Ahora no", card.queue_free)]))
	_layer.add_child(card)
	card.create_tween().tween_callback(card.queue_free).set_delay(15.0)
	Sfx.play(&"pick", 0.0)


# --- Chispas de interfaz ----------------------------------------------------------------------------

func sparkle(at: Vector2, color: Color, amount: int = 14) -> void:
	for i in amount:
		_sparks.append({ "at": at, "speed": Vector2.from_angle(randf() * TAU) * randf_range(30.0, 130.0), "left": randf_range(0.25, 0.6), "color": color.lerp(Color.WHITE, randf() * 0.5) })


func eat_effect() -> void:
	sparkle(get_global_mouse_position(), Color("#8df0a0"))
	if is_instance_valid(player):
		player.show_buff.rpc(Color("#8df0a0"))


func shake_window(window: GameWindow) -> void:
	var home := window.position
	var tween := window.create_tween()
	for offset: float in [3.0, -3.0, 2.0, -1.0, 0.0]:
		tween.tween_property(window, ^"position", home + Vector2(offset, 0) * CameraShake.strength, 0.03)


func _tick_sparks(delta: float) -> void:
	if _sparks.is_empty():
		return
	for spark in _sparks:
		spark.left -= delta
		spark.speed = spark.speed * exp(-3.0 * delta) + Vector2(0, 220.0 * delta)
		spark.at += spark.speed * delta
	_sparks = _sparks.filter(func(spark: Dictionary) -> bool: return spark.left > 0.0)
	_spark_layer.queue_redraw()


func _draw_sparks() -> void:
	for spark in _sparks:
		_spark_layer.draw_rect(Rect2((spark.at as Vector2).floor(), Vector2.ONE * (2.0 if spark.left > 0.2 else 1.0)), spark.color)
