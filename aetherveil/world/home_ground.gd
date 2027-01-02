class_name HomeGround
extends Node2D
## Lo construido en la Isla del Nexo: edificios, bancales, corral y el interior de la cabaña. Pinta HomeLink.view, sea la
## propia o la de un amigo; lo que se puede tocar (plantar, cosechar, guardar) solo aparece en la propia.

## El interior está lejos del terreno, en el mismo mapa: se entra y se sale por la puerta sin cambiar de escena.
const ROOM_AT := Vector2(0, -1600)
## Suelo de cada nivel, igual que SIZES en tools/world/build_house.py.
const ROOMS: Array[Vector2] = [Vector2(200, 116), Vector2(276, 140), Vector2(356, 168)]
const WALL: float = 62.0
const PICTURE_CENTER := Vector2(360, 230)
## Muebles por nivel: objeto, sitio respecto al centro del suelo. Los niveles se suman a lo que cambia de sitio.
const FURNITURE: Array[Array] = [
	[[&"fireplace", Vector2(0, -50)], [&"home_bed", Vector2(-76, -34)], [&"coffer", Vector2(72, -44)], [&"plant", Vector2(88, 44)], [&"table", Vector2(-66, 28)]],
	[[&"fireplace", Vector2(0, -62)], [&"home_bed", Vector2(-112, -44)], [&"coffer", Vector2(58, -56)], [&"bookshelf", Vector2(-58, -62)], [&"table", Vector2(-98, 34)], [&"plant", Vector2(126, 56)], [&"plant", Vector2(-126, 58)], [&"stand", Vector2(104, -34)]],
	[[&"fireplace", Vector2(0, -76)], [&"home_bed", Vector2(-150, -56)], [&"coffer", Vector2(60, -70)], [&"bookshelf", Vector2(-60, -76)], [&"bookshelf", Vector2(-102, -76)], [&"table", Vector2(-132, 30)], [&"table", Vector2(132, 30)], [&"plant", Vector2(164, 68)], [&"plant", Vector2(-164, 68)], [&"plant", Vector2(160, -72)], [&"stand", Vector2(116, -48)], [&"lantern", Vector2(-30, 66)], [&"lantern", Vector2(30, 66)]],
]
const TROPHY_ORDER: Array[String] = ["grove", "cinder", "dunes", "sunken", "quartz", "eclipse", "mire", "peaks", "court"]

var _link: HomeLink
var _arena: Arena
var _shown: Dictionary = {}
var _made: Dictionary[StringName, Node2D] = {}
var _beds: Array[Node2D] = []
var _sails: Node2D
var _room: Node2D
var _decor: Node2D
var _inside: bool = false
var _time: float = 0.0
var _tick: float = 0.0
var _helper: Helper


func _ready() -> void:
	_arena = get_tree().get_first_node_in_group(&"arena") as Arena
	if _arena == null:
		return
	_link = _arena.home
	_link.changed.connect(_refresh)
	if not _arena.map_changed.is_connected(_on_map):
		_arena.map_changed.connect(_on_map)
	SaveManager.profile.home.built.connect(_celebrate)
	_refresh.call_deferred()


func _exit_tree() -> void:
	WeatherManager.indoors = false


func _on_map(_map: GameMap) -> void:
	_refresh()


# --- Montar lo que hay --------------------------------------------------------------------------------

func _refresh() -> void:
	if not is_inside_tree() or _link.view.is_empty() or _link.view == _shown:
		return
	var before := _shown
	_shown = _link.view.duplicate(true)
	for id in HomeState.PLOTS:
		var level: int = _shown.levels[String(id)]
		if before.is_empty() or level != int(before.levels[String(id)]) or (id == &"pen" and before.pets != _shown.pets):
			_build(id, level)
	if before.is_empty() or before.decor != _shown.decor:
		_decorate(before)
	_plant()
	if _shown.levels.cabin > 0 and (before.is_empty() or before.levels.cabin == 0 or before.worker != _shown.worker):
		_place_helper(StringName(_shown.worker))
	if before.is_empty() or before.levels.cabin != _shown.levels.cabin or before.mannequin != _shown.mannequin or before.trophies != _shown.trophies:
		_furnish(_shown.levels.cabin)
	GameMap.of(self).recollect()


func _prop(kind: StringName, at: Vector2, parent: Node = self, flip: bool = false) -> WorldProp:
	var prop := (load("res://world/props/world_prop.tscn") as PackedScene).instantiate() as WorldProp
	prop.kind = kind
	prop.flip = flip
	prop.position = at
	parent.add_child(prop)
	return prop


func _use(at: Vector2, prompt: String, service: StringName, parent: Node, action: Callable = Callable(), reach: float = 34.0, hold: float = 0.0) -> Interactable:
	var spot := Interactable.new()
	spot.position = at
	spot.prompt = prompt
	spot.service = service
	spot.reach = reach
	spot.hold_time = hold
	if action.is_valid():
		spot.used.connect(action)
	parent.add_child(spot)
	return spot


func _build(id: StringName, level: int) -> void:
	if _made.has(id):
		_made[id].queue_free()
	var root := Node2D.new()
	root.y_sort_enabled = true
	root.name = "Plot_%s_%d" % [id, Time.get_ticks_usec()]
	add_child(root)
	_made[id] = root
	var plot := HomeState.PLOTS[id]
	var mine := _link.is_mine()
	if level == 0:
		_prop(&"sign", plot.sign, root)
		if mine:
			_use(plot.sign + Vector2(0, 8), "Construir: %s" % plot.name, StringName("build_%s" % id), root)
		return
	match id:
		&"cabin":
			_prop(StringName("cabin_%d" % level), plot.at, root)
			_use(plot.at + Vector2(0, 12), "Entrar", &"", root, func(player: PlayerController) -> void: _walk(player, true), 30.0)
		&"farm":
			_beds.clear()
			for i in HomeState.BED_COUNT[level]:
				_beds.append(_bed(i, root, mine))
			for x: float in [118.0, 160.0, 202.0]:
				_prop(&"fence", Vector2(x, -136), root)
			if level > 1:
				_prop(&"mill", Vector2(258, -84), root)
				_sails = MillSails.new()
				_sails.position = Vector2(258, -83.5)
				root.add_child(_sails)
			if level > 2:
				for x: float in [104.0, 216.0]:
					_prop(&"prism_lamp", Vector2(x, -12), root)
			if mine:
				_use(Vector2(236, -40), "Huerta", &"home_farm", root, Callable(), 26.0)
		&"craft":
			_prop(&"alembic", plot.at + Vector2(-34, -16), root)
			_prop(&"furnace", plot.at + Vector2(30, -26), root)
			_prop(&"anvil", plot.at + Vector2(38, 6), root)
			_prop(&"crate", plot.at + Vector2(-62, 6), root)
			if level > 1:
				_prop(&"crystal_solar", plot.at + Vector2(-2, -44), root)
				_prop(&"prism_lamp", plot.at + Vector2(66, -14), root)
			if mine:
				_use(plot.at + Vector2(0, 4), "Taller", &"home_craft", root, Callable(), 46.0)
		&"pen":
			for x: float in [-60.0, -18.0, 24.0, 60.0]:
				_prop(&"fence", plot.at + Vector2(x, -46), root)
			for x: float in [-60.0, 60.0]:
				_prop(&"fence", plot.at + Vector2(x, 34), root)
			_prop(&"log", plot.at + Vector2(-46, -20), root)
			if level > 1:
				_prop(&"prism_lamp", plot.at + Vector2(48, -24), root)
			for entry: Array in _shown.pets:
				var animal := PenPet.create(StringName(entry[0]), entry[1], plot.at - Vector2(0, 6))
				root.add_child(animal)
				if mine:
					_use(Vector2.ZERO, "Acariciar a %s" % PetDB.ALL[StringName(entry[0])].name, &"", animal, func(player: PlayerController) -> void: _caress(player, animal), 22.0)
			if mine:
				_use(plot.at + Vector2(0, 26), "Corral", &"home_pen", root, Callable(), 40.0)


## Los rincones del prado: su adorno o, en la propia, un cartel pequeño donde poner uno.
func _decorate(before: Dictionary) -> void:
	if is_instance_valid(_decor):
		_decor.queue_free()
	_decor = Node2D.new()
	_decor.y_sort_enabled = true
	add_child(_decor)
	for i in Decor.SPOTS.size():
		var id: String = _shown.decor[i]
		var at := Decor.SPOTS[i]
		if id != "":
			_prop(StringName(id), at, _decor)
			if not before.is_empty() and before.decor[i] != id:
				_shine(at)
		if _link.is_mine() and _shown.levels.cabin > 0:
			if id == "":
				_decor.add_child(DecorSpot.create(at))
			_use(at + Vector2(0, 8), "Cambiar el adorno" if id != "" else "Poner un adorno", &"home_decor", _decor, func(_player: PlayerController) -> void: DecorWindow.spot = i, 30.0)


func _bed(i: int, root: Node2D, mine: bool) -> Node2D:
	var bed := Node2D.new()
	bed.position = HomeState.BEDS[i]
	bed.y_sort_enabled = true
	root.add_child(bed)
	var ground := _prop(&"bed", Vector2.ZERO, bed)
	ground.z_index = -1
	var plant := Sprite2D.new()
	plant.name = "Plant"
	plant.offset.y = WorldProp.BELOW
	bed.add_child(plant)
	var gauge := BedGauge.new()
	gauge.name = "Gauge"
	gauge.z_index = 1
	bed.add_child(gauge)
	if mine:
		var spot := _use(Vector2(0, -8), "Plantar", &"", bed, _tend.bind(i), 24.0)
		spot.name = "Spot"
	return bed


func _plant() -> void:
	for i in _beds.size():
		if not is_instance_valid(_beds[i]):
			continue
		var crop: Array = _shown.beds[i] if i < _shown.beds.size() else []
		var plant := _beds[i].get_node(^"Plant") as Sprite2D
		plant.visible = not crop.is_empty()
		var wet: bool = not crop.is_empty() and crop[2]
		(_beds[i].get_child(0) as Node2D).modulate = Color(0.68, 0.66, 0.82) if wet else Color.WHITE
		var gauge := _beds[i].get_node(^"Gauge") as BedGauge
		gauge.wet = wet
		gauge.rich = not crop.is_empty() and crop[3]
		gauge.stage = -1 if crop.is_empty() else crop[1]
		gauge.queue_redraw()
		if not crop.is_empty():
			var picture: Texture2D = load("res://assets/world/props/crop_%s_%d.png" % [crop[0], crop[1]])
			if plant.texture != null and plant.texture != picture and crop[1] > 0:
				Fx.debris(self, _beds[i].global_position, &"leaf", 5, Vector2.ZERO, 0.6, 10.0)
			plant.texture = picture
			plant.offset.y = WorldProp.BELOW - picture.get_height() / 2.0


# --- Huerta -------------------------------------------------------------------------------------------

func _tend(player: PlayerController, i: int) -> void:
	var home := SaveManager.profile.home
	match home.left(i):
		-1:
			FarmWindow.bed = i
			get_tree().call_group(&"service_listener", &"open_service", &"home_farm", _beds[i])
		0:
			var got := home.harvest(i)
			player.visual.play_action(&"use")
			SaveManager.profile.add_material(got.crop, got.amount)
			SaveManager.profile.track(&"harvest")
			var info := EconomyManager.info(got.crop)
			if got.golden:
				_shine(_beds[i].global_position)
				player.notice.emit("¡Cosecha Dorada! El doble de %s" % info.name)
			FloatingText.spawn(player, _beds[i].global_position - Vector2(0, 30), "+%d %s" % [got.amount, info.name], FloatingText.Style.INFO, info.color)
			Fx.debris(self, _beds[i].global_position, &"leaf", 12, Vector2.ZERO, 1.1, 14.0)
			Sfx.play(&"pluck", 0.0, _beds[i].global_position)
		var left:
			var compost := HomeState.compost()
			if home.water(i):
				player.visual.play_action(&"use")
				_pour(_beds[i].global_position)
			elif home.can_fertilize(i) and compost != &"" and EconomyManager.spend({ compost: 1 }):
				home.fertilize(i)
				player.visual.play_action(&"use")
				Fx.debris(self, _beds[i].global_position, &"spore" if compost == &"dust" else &"dust", 16, Vector2.ZERO, 0.8, 16.0)
				Fx.pulse(self, PulseFx.Kind.SWIRL, _beds[i].global_position, 26.0, EconomyManager.info(compost).color, 0.7, null, true)
				Sfx.play(&"pluck", -4.0, _beds[i].global_position, 0.7)
				player.notice.emit("Abonado: dará más, y quizá una Cosecha Dorada")
			else:
				player.notice.emit("%s: faltan %s" % [HomeState.CROPS[home.beds[i].crop].name, FarmWindow.clock(left)])


func _pour(at: Vector2) -> void:
	Fx.debris(self, at, &"water", 22, Vector2.ZERO, 0.9, 26.0)
	Fx.pulse(self, PulseFx.Kind.SPLASH, at, 26.0, Color("#8fd8ff"), 0.5, null, true)
	Sfx.play(&"water_pour", 0.0, at)


func _shine(at: Vector2) -> void:
	Fx.pulse(self, PulseFx.Kind.RING, at, 46.0, Color("#ffd84a"), 0.6, null, true)
	Fx.debris(self, at, &"gold", 28, Vector2.ZERO, 1.5, 20.0)
	Fx.light(self, at, Color("#ffd84a"), 1.8, 0.6)
	Sfx.play(&"rare", -2.0, at)


# --- Compañía -----------------------------------------------------------------------------------------

func _caress(player: PlayerController, animal: PenPet) -> void:
	var counted := SaveManager.profile.caress(animal._id)
	player.visual.play_action(&"use")
	animal.love()
	Sfx.play(&"pet", 0.0, animal.global_position)
	if counted:
		player.notice.emit("%s te quiere un poco más" % PetDB.ALL[animal._id].name)
	else:
		player.notice.emit("Le encanta. La afinidad de hoy ya está; dale una golosina")


func _place_helper(who: StringName) -> void:
	if is_instance_valid(_helper):
		_helper.queue_free()
	_helper = Helper.create(who, HomeState.PLOTS[&"cabin"].at + Vector2(66, 34), _link.is_mine())
	add_child(_helper)


## Cama: funde a negro un instante y se despierta descansado.
func _sleep(player: PlayerController) -> void:
	var profile := SaveManager.profile
	if profile.rested:
		player.notice.emit("Ya estás Bien Descansado: +10% de experiencia en la próxima incursión")
		return
	Sfx.play(&"sleep")
	get_tree().call_group(&"service_listener", &"pass_through", func() -> void:
		if not is_instance_valid(player):
			return
		profile.rested = true
		profile.changed.emit()
		SaveManager.mark_dirty()
		player.show_buff.rpc(Color("#b9a4ff"))
		player.notice.emit("Bien Descansado: +10% de experiencia en la próxima incursión"))

# --- Cabaña por dentro --------------------------------------------------------------------------------

func _furnish(level: int) -> void:
	if is_instance_valid(_room):
		_room.queue_free()
	_room = null
	if level == 0:
		return
	var size := ROOMS[level - 1]
	_room = Node2D.new()
	_room.position = ROOM_AT
	_room.y_sort_enabled = true
	add_child(_room)
	var picture := Sprite2D.new()
	picture.texture = load("res://assets/world/house_%d.png" % level)
	picture.centered = false
	picture.position = -PICTURE_CENTER
	picture.z_index = -2
	_room.add_child(picture)
	var walls := StaticBody2D.new()
	walls.collision_layer = PhysicsLayers.WORLD
	walls.collision_mask = 0
	_room.add_child(walls)
	var half := size * 0.5
	for wall: Rect2 in [Rect2(-half.x - 40, -half.y - 60, size.x + 80, 68), Rect2(-half.x - 40, half.y, size.x + 80, 40), Rect2(-half.x - 40, -half.y - 60, 44, size.y + 100), Rect2(half.x - 4, -half.y - 60, 44, size.y + 100)]:
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = wall.size
		shape.shape = box
		shape.position = wall.get_center()
		walls.add_child(shape)
	NavGrid.of(self).rooms.assign([Rect2(ROOM_AT - half, size)])
	for item: Array in FURNITURE[level - 1]:
		_prop(item[0], item[1], _room)
		if item[0] == &"coffer" and _link.is_mine():
			_use(item[1] + Vector2(0, 14), "Cofre personal", &"home_chest", _room, Callable(), 30.0)
		elif item[0] == &"stand":
			_dress(item[1])
		elif item[0] == &"home_bed" and _link.is_mine():
			_use(item[1] + Vector2(0, 14), "Descansar", &"", _room, _sleep, 30.0)
		elif item[0] == &"table" and _link.is_mine():
			_use(item[1] + Vector2(0, 12), "Cocinar", &"home_kitchen", _room, Callable(), 30.0)
		elif item[0] == &"fireplace":
			_room.add_child(HearthSparks.at(item[1] + Vector2(0, -6)))
	var won := TROPHY_ORDER.filter(func(id: String) -> bool: return id in _shown.trophies)
	if level > 1:
		for i in won.size():
			_prop(StringName("trophy_" + won[i]), Vector2(-half.x + 22 + i * 24.0, half.y - 8) if i < 2 else Vector2(half.x - 20 - (i - 2) * 20.0, half.y - 8) if i < 5 else Vector2((half.x - 14) * (1 if i % 2 else -1), half.y - 34 - 26 * ((i - 5) / 2)), _room)
	_use(Vector2(0, half.y - 4), "Salir", &"", _room, func(player: PlayerController) -> void: _walk(player, false), 22.0)
	if _link.is_mine():
		_use(Vector2(0, -half.y + 26), "Mejorar la cabaña", &"build_cabin", _room, Callable(), 24.0)


func _dress(at: Vector2) -> void:
	var shown: Dictionary = _shown.mannequin
	if not shown.is_empty():
		var figure := CharacterVisual.portrait(StringName(shown.race), StringName(shown.weapon), Appearance.unpack(shown.a, StringName(shown.race)))
		figure.position = at + Vector2(0, 1) # detrás queda la peana
		figure.lift = 8.0
		figure.modulate = Color(0.86, 0.8, 0.94)
		_room.add_child(figure)
		var worn := {}
		for kind: String in shown.look:
			worn[StringName(kind)] = shown.look[kind]
		figure.dress(worn)
	if _link.is_mine():
		_use(at + Vector2(0, 16), "Maniquí", &"home_chest", _room, Callable(), 26.0)


func _walk(player: PlayerController, enter: bool) -> void:
	if not is_instance_valid(_room):
		return
	Sfx.play(&"door_open" if enter else &"door_close")
	get_tree().call_group(&"service_listener", &"pass_through", func() -> void:
		if not is_instance_valid(player) or not is_instance_valid(_room):
			return
		_inside = enter
		WeatherManager.indoors = enter
		player.step_through(ROOM_AT + Vector2(0, ROOMS[_shown.levels.cabin - 1].y * 0.5 - 18) if enter else HomeState.PLOTS[&"cabin"].at + Vector2(0, 24))
		_frame(player.camera)
		player.camera.settle())


func _frame(camera: Camera2D) -> void:
	if not _inside:
		GameMap.of(self).limit_camera(camera)
		return
	# La habitación entera cabe en pantalla: la cámara se queda quieta, centrada en ella.
	var view := camera.get_viewport_rect().size / camera.zoom
	var corner := ROOM_AT - Vector2(0, WALL * 0.5) - view * 0.5
	camera.limit_left = floori(corner.x)
	camera.limit_top = floori(corner.y)
	camera.limit_right = ceili(corner.x + view.x)
	camera.limit_bottom = ceili(corner.y + view.y)


# --- Vida ---------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_tick -= delta
	if _tick > 0.0 or _link == null or not _link.is_mine():
		return
	_tick = 0.5
	# El aviso de cada bancal dice cuánto falta.
	var home := SaveManager.profile.home
	if WeatherManager.profile.rain > 0.0 and home.rain() > 0:
		get_tree().call_group(&"service_listener", &"notice", "La Lluvia de Éter riega tu huerta", Color("#8fd8ff"))
	for i in _beds.size():
		var spot := _beds[i].get_node_or_null(^"Spot") as Interactable if is_instance_valid(_beds[i]) else null
		if spot != null:
			var left := home.left(i)
			spot.prompt = "Plantar" if left < 0 else "Cosechar" if left == 0 else "Regar" if home.can_water(i) \
					else "Abonar" if home.can_fertilize(i) and HomeState.compost() != &"" else "Faltan %s" % FarmWindow.clock(left)
			var gauge := _beds[i].get_node(^"Gauge") as BedGauge
			gauge.ratio = home.progress(i)
			gauge.queue_redraw()
	if is_instance_valid(_helper):
		_helper.tell(home)


func _celebrate(id: StringName, _level: int) -> void:
	if not is_inside_tree():
		return
	var at: Vector2 = HomeState.PLOTS[id].at
	Fx.pulse(self, PulseFx.Kind.RING, at, 90.0, Color("#ffd98a"), 0.8, null, true)
	Fx.debris(self, at, &"bark", 26, Vector2.ZERO, 1.6, 30.0)
	Fx.debris(self, at, &"dust", 22, Vector2.ZERO, 1.8, 6.0)
	Fx.debris(self, at, &"gold", 18, Vector2.ZERO, 1.7, 40.0)
	Fx.light(self, at - Vector2(0, 30), Color("#ffd98a"), 3.2, 0.9)
	CameraShake.shake(self, 0.35, at, 500.0)
	Sfx.play(&"fanfare", 0.0)
	SaveManager.profile.track(&"build")


## Encima de cada bancal: cuánto le falta (solo en la isla propia), si está regado y si está abonado. Lo maduro brilla.
class BedGauge extends Node2D:
	const WIDE: float = 30.0
	var ratio: float = -1.0
	var stage: int = -1
	var wet: bool = false
	var rich: bool = false
	var _time: float = randf() * 5.0

	func _process(delta: float) -> void:
		if stage == 2:
			_time += delta
			queue_redraw()

	func _draw() -> void:
		if stage < 0:
			return
		if stage == 2:
			var bob := sin(_time * 4.0) * 1.5
			draw_colored_polygon([Vector2(-5, -39 + bob), Vector2(5, -39 + bob), Vector2(0, -32 + bob)], Color("#17101f"))
			draw_colored_polygon([Vector2(-3, -38 + bob), Vector2(3, -38 + bob), Vector2(0, -34 + bob)], Color("#ffd84a"))
			for i in 3:
				var life := fposmod(_time * 0.6 + i * 0.33, 1.0)
				draw_rect(Rect2((Vector2(-12 + i * 12, -8 - life * 20.0)).round(), Vector2.ONE), Color(1.0, 0.9, 0.5, 1.0 - life))
			return
		if ratio >= 0.0:
			var bar := Rect2(-WIDE * 0.5, -36, WIDE, 5)
			draw_rect(bar, Color("#17101f"))
			draw_rect(bar.grow(-1), Color("#3a3154"))
			draw_rect(Rect2(bar.position + Vector2.ONE, Vector2(roundf((WIDE - 2) * ratio), 3)), Color("#7fc8ff") if wet else Color("#8df0a0"))
		var x := WIDE * 0.5 + 3.0 if ratio >= 0.0 else -4.0
		if wet:
			draw_circle(Vector2(x + 2, -33), 3.0, Color("#17101f"))
			draw_circle(Vector2(x + 2, -33), 2.0, Color("#7fc8ff"))
			draw_rect(Rect2(x + 1, -37, 2, 2), Color("#7fc8ff"))
			x += 8.0
		if rich:
			draw_circle(Vector2(x + 2, -33), 3.0, Color("#17101f"))
			draw_circle(Vector2(x + 2, -33), 2.0, Color("#b8f07a"))


## Ayudante contratado: espera junto a la cabaña. De encargo no se le ve; queda su farol.
class Helper extends Interactable:
	var _visual: CharacterVisual
	var _who: StringName
	var _fidget: float = 3.0
	var _done: bool = false
	var _time: float = 0.0

	static func create(who: StringName, at: Vector2, mine: bool) -> Helper:
		var node := Helper.new()
		node._who = who
		node.position = at
		node.reach = 30.0
		node.service = &"home_worker" if mine else &""
		node.enabled = mine
		node.prompt = "Ayudante"
		return node

	func _ready() -> void:
		super()
		if _who != &"":
			_visual = CharacterVisual.portrait(_who, &"", Appearance.default_for(_who))
			add_child(_visual)
		else:
			var lamp := (load("res://world/props/world_prop.tscn") as PackedScene).instantiate() as WorldProp
			lamp.kind = &"lantern"
			add_child(lamp)

	func _process(delta: float) -> void:
		_time += delta
		if _visual == null:
			return
		_fidget -= delta
		var player := PlayerController.local(self)
		var near := player != null and player.global_position.distance_to(global_position) < 70.0
		_visual.facing = global_position.direction_to(player.global_position) if near else Vector2.DOWN
		if _fidget <= 0.0:
			_fidget = randf_range(3.0, 7.0)
			_visual.play_action(&"wave" if near or _done else &"use")
		if _done:
			queue_redraw()

	## Lo que dice el aviso según el encargo.
	func tell(home: HomeState) -> void:
		var left := Workers.left(home)
		_done = left == 0
		prompt = "Contratar ayudante" if left < 0 else "Recoger lo que trae" if _done else "Vuelve en %s" % FarmWindow.clock(left)

	func _draw() -> void:
		if _done:
			var at := Vector2(0, -56 + sin(_time * 4.0) * 2.0).round()
			draw_rect(Rect2(at - Vector2(2, 0), Vector2(4, 12)), Color("#17101f"))
			draw_rect(Rect2(at - Vector2(1, -1), Vector2(2, 6)), Color("#ffd84a"))
			draw_rect(Rect2(at + Vector2(-1, 9), Vector2(2, 2)), Color("#ffd84a"))


## Aspas del molino: giran más deprisa cuanto más viento hace.
class MillSails extends Node2D:
	var _angle: float = 0.0

	func _process(delta: float) -> void:
		_angle += delta * (0.7 + absf(WeatherManager.wind) * 4.0)
		queue_redraw()

	func _draw() -> void:
		var hub := Vector2(0, -71)
		for i in 4:
			var way := Vector2.from_angle(_angle + i * PI / 2.0)
			var side := way.orthogonal()
			draw_line(hub, hub + way * 37.0, Color("#17101f"), 4.0)
			draw_line(hub, hub + way * 36.0, Color("#82584a"), 2.0)
			var cloth := PackedVector2Array([hub + way * 9.0 + side, hub + way * 35.0 + side, hub + way * 35.0 + side * 10.0, hub + way * 9.0 + side * 8.0])
			draw_colored_polygon(cloth, Color("#7f6be0") if i % 2 else Color("#ece0c8"))
			cloth.append(cloth[0])
			draw_polyline(cloth, Color("#17101f"), 1.0)
		draw_circle(hub, 4.0, Color("#17101f"))
		draw_circle(hub, 3.0, Color("#ffc84a"))


## Chispas que suben de la chimenea.
class HearthSparks extends Node2D:
	var _time: float = 0.0

	static func at(spot: Vector2) -> HearthSparks:
		var node := HearthSparks.new()
		node.position = spot
		node.z_index = 1
		return node

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		for i in 7:
			var life := fposmod(_time * (0.5 + 0.07 * i) + i * 0.37, 1.0)
			var spot := Vector2(sin(i * 2.4 + _time * 2.0) * (4.0 + life * 7.0), -4.0 - life * 26.0)
			draw_rect(Rect2(spot.round(), Vector2.ONE * (2.0 if life < 0.4 else 1.0)), Color(1.0, 0.85 - life * 0.5, 0.35, 1.0 - life))


## Mascota suelta en el corral: pasea, se para, se sienta y salta si te acercas.
class PenPet extends Node2D:
	var _id: StringName
	var _home: Vector2
	var _goal: Vector2
	var _rest: float = 0.0
	var _time: float = randf() * 9.0
	var _hop: float = 0.0
	var _love: float = 0.0
	var _sprite: Sprite2D

	static func create(id: StringName, level: int, center: Vector2) -> PenPet:
		var pet := PenPet.new()
		pet._id = id
		pet._home = center
		pet.position = center + Vector2(randf_range(-50, 50), randf_range(-24, 24))
		pet._goal = pet.position
		pet._sprite = Pet.portrait(id)
		pet._sprite.scale = Vector2.ONE * (1.0 + 0.09 * (level - 1))
		pet.add_child(pet._sprite)
		return pet

	## Una caricia: se para, salta y suelta corazones.
	func love() -> void:
		_rest = 2.0
		_goal = position
		_hop = 1.0
		_love = 1.0

	func _process(delta: float) -> void:
		_time += delta
		_rest -= delta
		if _love > 0.0:
			_love = maxf(0.0, _love - delta * 0.7)
			queue_redraw()
		_hop = maxf(0.0, _hop - delta * 2.6)
		var gap := _goal - position
		var moving := gap.length() > 2.0 and _rest <= 0.0
		if moving:
			position += gap.normalized() * 22.0 * delta
		elif _rest < -0.1:
			_rest = randf_range(1.0, 4.0)
			_goal = _home + Vector2(randf_range(-54, 54), randf_range(-26, 26))
		var player := PlayerController.local(self)
		if player != null and _hop <= 0.0 and player.global_position.distance_to(global_position) < 34.0 and randf() < delta * 1.4:
			_hop = 1.0
			Fx.debris(self, global_position, &"spark", 3, Vector2.ZERO, 0.5, 20.0)
		var octant := posmod(roundi(gap.angle() / (PI / 4.0)), 8) if moving else 2
		_sprite.frame_coords = Pet.pose(_time * 0.7, moving, octant)
		_sprite.flip_h = octant in [3, 4, 5]
		_sprite.position.y = -float(PetDB.ALL[_id].float) - sin(_time * 3.0) * (2.0 if PetDB.ALL[_id].float > 0.0 else 0.0) - sin(_hop * PI) * 9.0

	func _draw() -> void:
		draw_texture_rect(WorldProp.SHADOW, Rect2(-8, -3, 16, 7), false, Color(0, 0, 0.05, 0.34))
		if _love > 0.0:
			for i in 3:
				var rise := (1.0 - _love) * (22.0 + i * 6.0)
				draw_texture(UiKit.heart(true), Vector2(-14 + i * 10 + sin(rise * 0.3 + i) * 2.0, -26 - rise).round(), Color(1, 1, 1, minf(1.0, _love * 2.0)))
