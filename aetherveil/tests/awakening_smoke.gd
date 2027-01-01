extends Node
## La primera sesión entera: la entrada, la primera noche jugada de verdad, la caída, la plaza que se enciende y lo que se abre en cada
## vuelta. Y que una partida de antes y quien llega con un amigo lo tienen todo.
##   godot --headless --fixed-fps 60 --path . res://tests/awakening_smoke.tscn -- --no-save --touch

const MOVES: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]

var main: Main
var me: PlayerController
var night: FirstNight
var fails: int = 0


func _ready() -> void:
	get_tree().create_timer(200.0).timeout.connect(func() -> void:
		check(false, "tiempo agotado en %s" % (FirstNight.Beat.find_key(night.beat) if night != null else "el arranque"))
		get_tree().quit(1))
	_rules()
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	await wait(0.2)
	await _opening()
	await _play_night()
	await _plaza()
	get_tree().quit(1 if fails > 0 else 0)


# --- Reglas, sin partida ---------------------------------------------------------------------------------

func _rules() -> void:
	var old := PlayerProfile.new()
	old.load_dict({ "version": 2, "level": 1 })
	check(Awakening.whole(old) and Awakening.start(old) == &"hub" and old.race_is_set(), "una partida de antes lo tiene todo abierto y su raza fija")
	var fresh := PlayerProfile.new()
	fresh.load_dict({ "version": 2, "wake": 0 })
	check(Awakening.start(fresh) == &"grove" and not fresh.race_is_set(), "quien empieza despierta en la Arboleda y aún elige raza")
	for service: StringName in Awakening.OPENS:
		check(not Awakening.is_open(fresh, service), "cerrado al empezar: %s" % service)
	check(Awakening.is_open(fresh, &"social") and Awakening.is_open(fresh, &"pause"), "amigos y ajustes, siempre a mano")
	fresh.track(&"upgrade")
	check(fresh.wake == Awakening.Stage.NEW, "nada se salta cumpliendo otra cosa")
	Awakening.reach(fresh, Awakening.Stage.ALL)
	Awakening.reach(fresh, Awakening.Stage.FORGE)
	check(Awakening.whole(fresh), "y nunca se vuelve a cerrar")
	fresh.load_dict({ "version": 2, "wake": "x" })
	check(Awakening.whole(fresh), "un dato estropeado no encierra a nadie")
	# El orden de la historia cambió: nadie pierde un encargo ni su premio.
	for entry: Array in [["awake", &"steel"], ["stones", &"steel"], ["steel", &"table"], ["table", &"stones"], ["grove", &"voices"]]:
		old.load_dict({ "version": 2, "story_last": entry[0], "chapter": 1 })
		check(Story.current(old).id == entry[1], "historia de antes, tras «%s» toca «%s»" % entry)
	old.load_dict(JSON.parse_string(JSON.stringify({ "version": 2, "story_last": "stones", "story_order": 2 })))
	check(Story.current(old).id == &"grove", "y una de ahora sigue donde iba")


# --- Entrada ---------------------------------------------------------------------------------------------

func _opening() -> void:
	SaveManager.profile.wake = Awakening.Stage.NEW
	main._host(Awakening.start(SaveManager.profile))
	await until(func() -> bool: return main.ui != null and main.ui.opening.playing, 6.0)
	night = main.arena.night
	me = PlayerController.local(self)
	check(night.on and main.ui.opening.playing and main.ui.busy(), "empieza la entrada y no se juega debajo")
	check(not get_tree().get_nodes_in_group(&"enemies").any(func(node: Node) -> bool: return node is Enemy), "nadie ataca mientras tanto")
	await wait(8.0)
	check(main.ui.opening._cut == 1, "los cuadros pasan solos")
	main.ui.opening.skip()
	await wait(0.4)
	check(not main.ui.opening.playing and night.beat == FirstNight.Beat.WALK and SaveManager.profile.wake == Awakening.Stage.NIGHT, "se salta con un toque y se abren los ojos")
	await wait(FirstNight.RISE_AGAIN + 1.0)
	check(not main.ui.opening.visible, "los párpados se retiran")


# --- Primera noche ---------------------------------------------------------------------------------------

func _play_night() -> void:
	check(night.hides(&"skill_1") and night.hides(&"ultimate") and not night.hides(&"attack"), "solo se ven los botones ya enseñados")
	check(get_tree().get_nodes_in_group(&"chests").is_empty(), "sin cofres ni encargos de por medio")
	await walk(me.global_position + Vector2(-60, 0))
	check(night.beat == FirstNight.Beat.HIT, "al andar toca pegar")
	# Caer no se paga: se levanta ahí mismo.
	var hit := HitInfo.new()
	hit.damage = 99999.0
	for i in 2: # el primero da un segundo aliento
		me._iframes_left = 0.0
		me.receive_hit(hit)
		await wait(0.1)
	check(me.life_state != PlayerController.LifeState.ALIVE, "se puede caer")
	await wait(FirstNight.RISE_AGAIN + 0.5)
	check(me.life_state == PlayerController.LifeState.ALIVE and main.arena.map.map_id == FirstNight.MAP and night.on, "caer no termina la noche")
	var seen: Array[StringName] = []
	night.lesson.connect(func(id: StringName) -> void: seen.append(id))
	while night.beat in [FirstNight.Beat.HIT, FirstNight.Beat.DODGE, FirstNight.Beat.SKILL]:
		if not await _fight():
			await walk(Vector2(me.global_position.x - 30.0, -95), 0.5)
	check(seen.has(&"dodge") and seen.has(&"skill") and night.beat == FirstNight.Beat.STONE, "tres enemigos, tres lecciones")
	check(not night.hides(&"skill_1") and night.hides(&"ultimate"), "las habilidades ya están; la definitiva, todavía no")
	var stone: Vector2 = main.arena.run.biome.monoliths[FirstNight.MONOLITH].at
	await walk(Vector2(-440, -95), 8.0)
	await _hold(stone + Vector2(0, 20))
	while night.beat == FirstNight.Beat.STONE:
		if not await _fight():
			await get_tree().physics_frame
	await until(func() -> bool: return not main.arena.relics.cards.is_empty(), 5.0)
	check(main.arena.relics.cards.size() == 3 and not main.ui.busy(), "el monolito da la primera carta, y nada más que eso")
	main.arena.relics.choose(0)
	await until(func() -> bool: return night.beat == FirstNight.Beat.ECHO, 2.0)
	var echo: MemoryEcho = get_tree().get_first_node_in_group(&"memory_echo")
	check(echo != null, "espera un eco")
	echo.use(me)
	await wait(0.3)
	check(SaveManager.profile.memories.size() == 1, "y cuenta su recuerdo")
	for at: Vector2 in [Vector2(-440, -150), Vector2(-405, -245), Vector2(-330, -290), Vector2(-210, -318), Vector2(-60, -325)]:
		await walk(at, 6.0)
	check(night.beat == FirstNight.Beat.FALL and main.ui.cinema.watching, "arriba se ve al Coloso y no se juega")
	await until(func() -> bool: return main.arena.in_hub(), 8.0)
	me = PlayerController.local(self)
	await wait(0.8)
	check(main.arena.in_hub() and not night.on and not main.ui.cinema.watching and me.visual.scale == Vector2.ONE, "el suelo cede y se despierta en la plaza")
	check(SaveManager.profile.wake == Awakening.Stage.FORGE and Story.current(SaveManager.profile).id == &"steel", "toca la fragua")
	check(SaveManager.profile.level <= 4, "sin subir de golpe (nivel %d)" % SaveManager.profile.level)
	check(DayCycle.forced < 0.0, "el cielo vuelve a su hora")


# --- Plaza -----------------------------------------------------------------------------------------------

func _plaza() -> void:
	var profile := SaveManager.profile
	await wait(1.0)
	check(DayCycle.gloom > 0.5, "la plaza está en penumbra (%.2f)" % DayCycle.gloom)
	check(not _npc(&"travel").visible and not _npc(&"travel").enabled and _npc(&"forge").visible, "Bram no ha llegado; Kaelen sí")
	main.ui.open_service(&"shop", null)
	check(not main.ui.busy(), "la tienda sigue cerrada")
	main.ui.open_service(&"menu", null)
	await wait(0.2)
	var shown: int = main.ui._window.find_children("*", "Button", true, false).size()
	check(shown <= 10, "el menú empieza corto (%d botones)" % shown)
	main.ui.close()
	EconomyManager.spend({ EconomyManager.AMBER: EconomyManager.amount(EconomyManager.AMBER) })
	me.server_teleport(_npc(&"forge").global_position + Vector2(-30, 24))
	await wait(0.3)
	main.ui.open_service(&"forge", _npc(&"forge"))
	check(main.ui.story.id == &"first_fire", "Kaelen habla antes de atender")
	main.ui.story.finish()
	await wait(0.2)
	var arm := profile.gear[&"weapon_1"]
	check(main.ui._window is ForgeWindow and EconomyManager.amount(EconomyManager.AMBER) >= arm.upgrade_cost(), "pone lo que falte y abre la fragua")
	main.ui.close()
	profile.track(&"upgrade")
	check(profile.wake == Awakening.Stage.TABLE and Story.current(profile).id == &"table", "templar da paso a la mesa")
	main.ui.open_service(&"tavern", _npc(&"tavern"))
	main.ui.story.finish()
	check(profile.wake == Awakening.Stage.HUNT and profile.food == Awakening.PLATE and Awakening.is_open(profile, &"portal"), "Mira invita y el Portal se abre")
	profile.track(&"boss")
	check(profile.wake == Awakening.Stage.LIGHT and Awakening.is_open(profile, &"talents"), "vencer al Coloso abre los talentos")
	main.arena.drop(&"hub", Vector2(0, 60))
	await wait(0.4)
	var dark := _lit()
	await wait(4.0)
	check(_lit() > dark and DayCycle.gloom < 0.1, "la plaza se enciende (%d a %d luces)" % [dark, _lit()])
	check(_npc(&"travel").visible and Scenes.earned(profile, &"promise"), "Bram señala la isla")
	check(not Awakening.is_open(profile, &"travel"), "pero eso es para la próxima vuelta")
	for stage: Awakening.Stage in [Awakening.Stage.DOCK, Awakening.Stage.SHOP, Awakening.Stage.PETS, Awakening.Stage.JOBS, Awakening.Stage.ALL]:
		main.arena.drop(&"hub", Vector2(0, 60))
		await wait(0.4)
		check(profile.wake == stage, "cada vuelta abre una cosa: %s" % Awakening.Stage.find_key(stage))
	check(profile.scenes.has(&"first_fire") and not Scenes.ALL.keys().any(func(id: StringName) -> bool: return Scenes.waiting(profile) == id and Scenes.ALL[id].has("wake")), "lo de la primera sesión no vuelve a salir")
	await wait(2.0) # el regalo del día se abre solo
	main.ui.close()
	main.ui.steps.practise()
	await wait(0.2)
	check(main.ui.steps.visible and main.ui.steps.current == &"walk", "los controles se pueden repasar")


func _npc(service: StringName) -> Npc:
	return main.arena.props.get_children().filter(func(node: Node) -> bool: return node is Npc and node.service == service)[0]


func _lit() -> int:
	return main.arena.props.get_children().filter(func(node: Node) -> bool: return node is WorldProp and node.glows() and node.is_lit()).size()


# --- Manos ----------------------------------------------------------------------------------------------

## Pega al más cercano. Falso si no hay nadie.
func _fight() -> bool:
	var foes := get_tree().get_nodes_in_group(&"enemies").filter(func(node: Node) -> bool: return node is Enemy and node.is_alive())
	if foes.is_empty():
		return false
	var foe: Enemy = foes[0]
	if foe.global_position.distance_to(me.global_position) > 30.0:
		await walk(foe.global_position, 0.15)
	else:
		me.try_use_skill(WeaponData.Slot.BASIC)
		await get_tree().physics_frame
	return true


func _hold(at: Vector2) -> void:
	await walk(at, 4.0)
	Input.action_press(&"interact")
	await wait(1.6)
	Input.action_release(&"interact")


func walk(goal: Vector2, limit: float = 4.0) -> void:
	while limit > 0.0 and not main.ui.cinema.watching and me.global_position.distance_to(goal) > 12.0:
		var way := me.global_position.direction_to(goal)
		for i in 4:
			var push: float = [-way.x, way.x, -way.y, way.y][i]
			if push > 0.05:
				Input.action_press(MOVES[i], push)
			else:
				Input.action_release(MOVES[i])
		await get_tree().physics_frame
		limit -= 1.0 / 60.0
	for action in MOVES:
		Input.action_release(action)


func until(done: Callable, limit: float) -> void:
	while limit > 0.0 and not done.call():
		await get_tree().physics_frame
		limit -= 1.0 / 60.0


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func check(ok: bool, what: String) -> void:
	print(("  OK     " if ok else "  FALLA  ") + what)
	if not ok:
		fails += 1
