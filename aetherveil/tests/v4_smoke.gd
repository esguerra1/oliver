extends Node
## Reliquias y Mareas: aspecto, cartas de reliquias, pesca, cámara de ritual, mejoras solares y cámara sin vibración.
##   godot --headless --fixed-fps 60 --path . res://tests/v4_smoke.tscn -- --no-save

var main: Main
var me: PlayerController
var profile: PlayerProfile
var fails: int = 0


func _ready() -> void:
	get_tree().create_timer(200.0).timeout.connect(func() -> void:
		check(false, "tiempo agotado")
		get_tree().quit(1))
	_looks()
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	await wait(0.2)
	main._host(&"dunes")
	await wait(0.8)
	me = PlayerController.local(self)
	profile = SaveManager.profile
	main.arena.run.spawning = false
	await _camera()
	await _relics()
	await _second_breath()
	await _ritual()
	await _fishing()
	_solar()
	get_tree().quit(1 if fails > 0 else 0)


func _looks() -> void:
	for race in Appearance.RACE_ORDER:
		var wild := Appearance.read({ "skinPalette": 999, "traitStyle": -4, "traitColor": "[b]rojo", "eyeStyle": "x", "eyeColor": "#FFFFFF", "accessory": 2.0 }, race)
		check(wild.skinPalette == Appearance.SKINS[race].size() - 1 and wild.traitStyle == 0 and wild.traitColor == Appearance.default_for(race).traitColor and wild.eyeColor == "#ffffff" and wild.accessory == 2, "un aspecto manipulado de %s se corrige" % race)
	var look := Appearance.random(&"galid")
	check(Appearance.unpack(Appearance.pack(look), &"galid") == look, "la versión corta conserva el aspecto")
	check(Appearance.face(look) != null and Appearance.head_sheet(look) != null and Appearance.face(look) == Appearance.face(look), "se compone y se reutiliza")
	var old := PlayerProfile.new()
	old.load_dict({ "level": 3, "race": "noctalid" })
	check(Appearance.face(old.appearance()) != null and int(old.appearance().get("skinPalette", 0)) >= 0, "una partida sin aspecto carga con el de siempre")


## Andando en línea recta, la distancia en pantalla entre el jugador y la cámara no puede ir y volver.
func _camera() -> void:
	me.server_teleport(Vector2(0, -345))                     # la escalinata: recta y despejada
	await wait(0.6)
	var flips := 0
	var last := Vector2.ZERO
	var way := Vector2.ZERO
	var at := me.global_position
	Input.action_press(&"move_up")
	for i in 45:
		await get_tree().physics_frame
		await get_tree().process_frame
		var gap := CameraShake._pixel(me.global_position) - me.camera.global_position
		var step := gap - last
		# Solo cuenta el paso regular: chocar con un recurso del mapa (salen al azar) sí debe mover la cámara.
		if i > 8 and absf(me.global_position.distance_to(at) - 2.0) > 0.02:
			break
		at = me.global_position
		if i > 1 and step.y != 0.0:
			if step.y * way.y < 0.0:
				flips += 1
			way = step
		last = gap
	Input.action_release(&"move_up")
	check(me.global_position.y < -375.0 and flips == 0, "la cámara sigue sin vibrar (%d vaivenes en %.0f px)" % [flips, -345.0 - me.global_position.y])


func _relics() -> void:
	var system := RelicSystem.of(self)
	system.earn(Relics.need(0))
	await wait(0.2)
	check(system.level == 1 and system.pending == 1 and system.cards.size() == 3, "subir de nivel ofrece tres cartas")
	var distinct := {}
	for id in system.cards:
		distinct[id] = true
	check(distinct.size() == 3, "distintas entre sí")
	EconomyManager.add(EconomyManager.AMBER, 500)
	var purse: int = profile.currencies[EconomyManager.AMBER]
	check(system.reroll() and profile.currencies[EconomyManager.AMBER] == purse - Relics.reroll_price(0) and system.cards.size() == 3, "cambiarlas cuesta ámbar")
	var picked := system.cards[1]
	system.choose(1)
	check(profile.relics.get(picked, 0) == 1 and system.pending == 0 and system.cards.is_empty(), "elegir una la guarda (%s)" % Relics.title(picked, 1))
	var full := {}
	for id in Relics.ALL:
		full[id] = Relics.ALL[id].tiers
	check(Relics.offer(full).is_empty() and Relics.read({ "giant": 99, "nada": 3 }).size() == 1, "sin cartas repetidas de más, y lo que llega de fuera se valida")
	profile.relics.clear()
	profile.relics.clear()
	profile.changed.emit()


## A solas en Normal, el primer golpe mortal no acaba la incursión; con alguien al lado sí te pueden levantar y no hace falta.
func _second_breath() -> void:
	var relics := RelicSystem.of(me)
	relics._alone_spent = false
	check(relics.spare(me) == RelicSystem.ALONE and relics.spare(me) == 0.0, "a solas hay un segundo aliento por incursión, no dos")
	relics._alone_spent = false
	RunDirector.of(me).difficulty = 1
	check(relics.spare(me) == 0.0, "fuera de Normal no lo hay")
	RunDirector.of(me).difficulty = 0
	me.health = 1.0
	me._server_apply_damage.rpc_id(1, 9999.0, HitInfo.DamageType.PHYSICAL)
	await wait(0.2)
	check(me.life_state == PlayerController.LifeState.ALIVE and me.health >= me.max_health() * 0.45, "y se sigue en pie con media vida")
	me.health = me.max_health()


func _ritual() -> void:
	var ritual := RitualArena.of(self)
	check(ritual.step == RitualArena.Step.IDLE, "la incursión tiene su círculo rúnico (%s)" % ritual.position)
	me.server_teleport(ritual.position)
	await wait(0.2)
	ritual.start()
	await wait(1.6)
	check(ritual.busy() and ritual._enemies.size() >= 2, "se cierra y llega la primera oleada (%d)" % ritual._enemies.size())
	for i in 24:
		me._knockback = Vector2(420, 0)
		await get_tree().physics_frame
	me.health = me.max_health()
	check(me.global_position.distance_to(ritual.position) <= RitualArena.RADIUS + 2.0, "nadie sale hasta terminar")
	for i in 60:
		me.health = me.max_health()
		me.shelter(0.4)
		if not main.arena.get_node(^"FxLayer").get_children().filter(func(node: Node) -> bool: return node is TelegraphedAttack and node.params.fx == &"volt_line").is_empty():
			check(true, "caen rayos que esquivar")
			break
		await wait(0.1)
		if i == 59:
			check(false, "caen rayos que esquivar")
	ritual.left = 0.05
	await wait(1.0)
	check(ritual.step == RitualArena.Step.DONE and is_instance_valid(ritual._chest), "sobrevivir trae el Cofre Dorado")
	me.global_position = ritual.position + Vector2(0, 90)
	ritual._chest._open(me)
	await wait(0.2)
	var best := -1
	for node in get_tree().get_nodes_in_group(&"loot_layer") + [me.get_parent()]:
		for child in node.find_children("*", "", true, false):
			if child is LootDrop and child.drop.get("kind") == &"item":
				best = maxi(best, child.drop.item.rarity)
	for item in profile.bag:
		best = maxi(best, item.rarity)
	check(best >= ItemDB.Rarity.RARE, "con una pieza Rara como mínimo (%d)" % best)


func _fishing() -> void:
	var tally := {}
	for i in 4000:
		var got := FishDB.roll(&"island", false, 0.0)
		tally[got.id] = tally.get(got.id, 0) + 1
	check(tally.get(&"fish_silver", 0) > tally.get(&"fish_moon", 0) and tally.get(&"fish_moon", 0) > tally.get(&"fish_gold", 0), "los peces raros son raros %s" % tally)
	check(&"tide" not in ItemDB.base_runes(), "la Runa de Marea solo se pesca")
	main.arena.travel(&"sunken")
	await wait(3.0)
	main.arena.run.spawning = false
	me = PlayerController.local(self)
	var spots := main.arena.run.find_children("*", "FishingSpot", true, false)
	if spots.is_empty():
		spots = main.arena.run.get_children().filter(func(node: Node) -> bool: return node is FishingSpot)
	check(spots.size() == 4, "el Santuario tiene cuatro charcos")
	var spot: FishingSpot = spots[0]
	me.server_teleport(spot.global_position + Vector2(0, 14))
	await wait(0.2)
	var game := main.ui.fishing
	game.start(spot)
	check(game.active() and main.ui.busy(), "se lanza la caña")
	for i in 600:
		if game.step == FishingGame.Step.BITE:
			break
		await get_tree().process_frame
	check(game.step == FishingGame.Step.BITE, "pica")
	var before := _fished()
	game.pull()
	check(game.step == FishingGame.Step.FIGHT and _fished() == before, "al tirar a tiempo empieza la pelea, sin premio aún")
	var stood := me.global_position
	for i in 900:
		if game.step != FishingGame.Step.FIGHT:
			break
		for action: StringName in [&"move_left", &"move_right"]:
			if (action == &"move_right") == (game._fight.side > 0.0):
				Input.action_press(action)
			else:
				Input.action_release(action)
		await get_tree().process_frame
	check(_fished() == before + 1 and spot.catches == FishDB.SPOT_CATCHES - 1, "tirar al lado contrario del pez da el premio")
	check(me.global_position.distance_to(stood) < 1.0, "sin moverse del sitio")
	await wait(0.1)
	check(game.active(), "y seguir pulsando no cierra la pesca")
	Input.action_release(&"move_left")
	Input.action_release(&"move_right")
	await wait(0.1)
	var lazy := FishFight.begin(0, false)
	var wrong := FishFight.begin(0, false)
	var spent := [0.0, 0.0]
	for i in 600:
		lazy.tick(1.0 / 60.0, 0.0)
		wrong.tick(1.0 / 60.0, -wrong.side)
		for k in 2:
			spent[k] += 1.0 / 60.0 if [lazy, wrong][k].state == FishFight.State.ON else 0.0
	check(lazy.state == FishFight.State.LOST and wrong.state == FishFight.State.LOST and spent[1] < spent[0], "sin tirar se escapa; al revés, antes (%.1f y %.1f s)" % spent)
	# Con el dedo: apoyarlo tira hacia ese lado y arrastrarlo un poco cambia de lado sin levantarlo.
	game.step = FishingGame.Step.FIGHT
	game._fight = FishFight.begin(0, false)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(120, 150)
	game._gui_input(press)
	var hands: Array[float] = [game._hand()]
	for x: float in [134.0, 124.0]:
		var slide := InputEventMouseMotion.new()
		slide.position = Vector2(x, 150)
		game._gui_input(slide)
		hands.append(game._hand())
	press.pressed = false
	game._gui_input(press)
	hands.append(game._hand())
	check(hands == ([-1.0, 1.0, -1.0, 0.0] as Array[float]), "con el dedo se tira a un lado y a otro %s" % [hands])
	game.stop()
	check(not main.ui.busy(), "se puede dejar")


func _fished() -> int:
	var total := 0
	for id in FishDB.SELL:
		total += int(profile.materials.get(id, 0))
	for id: StringName in profile.runes:
		total += int(profile.runes[id])
	for id: StringName in profile.eggs:
		total += int(profile.eggs[id])
	return total


func _solar() -> void:
	var home := HomeState.new()
	var slow := home.crop_time(&"wheat")
	for id: StringName in [&"farm", &"craft", &"pen"]:
		while not home.next_level(id).is_empty():
			var cost: Dictionary = home.next_level(id).cost
			home.levels[id] += 1
			if home.next_level(id).is_empty():
				check(cost.has(&"solar"), "la última mejora de %s pide Cristal Solar" % id)
	check(home.crop_time(&"wheat") < slow and home.bed_count() == 6 and home.forge_off() == 0.2 and home.gift_cap() == HomeState.SOLAR_GIFT_CAP, "y todas sirven: cultivos, mini-forja y corral")


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["OK   " if ok else "FALLA", what])
	fails += 0 if ok else 1
