class_name HomeGround
extends Node2D
## Lo construido en la Isla del Nexo: edificios, bancales, corral y el interior de la cabaña. Pinta HomeLink.view, sea la
## propia o la de un amigo; lo que se puede tocar (plantar, cosechar, guardar) solo aparece en la propia.

## El interior está lejos del terreno, en el mismo mapa: se entra y se sale por la puerta sin cambiar de escena.
const ROOM_AT := Vector2(0, -1600)
## Suelo de cada nivel, igual que SIZES en tools/world/build_house.py.
const ROOMS: Array[Vector2] = [Vector2(220, 124), Vector2(440, 184), Vector2(560, 216)]
## Alto de la pared del fondo.
const WALL: float = 76.0
const PICTURE_CENTER := Vector2(360, 230)
## Muebles por nivel: objeto y sitio respecto al centro del suelo. La chimenea manda y los asientos la miran; lo alto va contra la pared,
## cada zona (dormir, leer, cocinar) en su lado, y entre dos cosas siempre se pasa (lo comprueba la prueba v103).
const FURNITURE: Array[Array] = [
	[[&"fireplace", Vector2(0, -48)], [&"home_bed", Vector2(-80, -12)], [&"coffer", Vector2(80, -42)], [&"table", Vector2(-60, 44)], [&"plant", Vector2(96, 54)]],
	[[&"fireplace", Vector2(0, -78)], [&"home_bed", Vector2(-192, -42)], [&"bookshelf", Vector2(-133, -78)], [&"coffer", Vector2(-80, -72)], [&"counter", Vector2(152, -78)], [&"table", Vector2(150, -8)], [&"stand", Vector2(-188, -2)], [&"plant", Vector2(88, -74)]],
	[[&"fireplace", Vector2(0, -94)], [&"home_bed", Vector2(-250, -58)], [&"coffer", Vector2(-250, -14)], [&"stand", Vector2(-194, -82)], [&"bookshelf", Vector2(-138, -94)], [&"desk", Vector2(-170, 6)], [&"counter", Vector2(222, -94)], [&"table", Vector2(196, 2)], [&"plant", Vector2(264, 24)], [&"plant", Vector2(-264, 30)]],
]
## Trofeos: una fila frente a la puerta; en la casa grande, el de Maitehk va aparte, junto al fuego, y los que faltan dejan su pedestal vacío.
const TROPHIES: Array[Array] = [
	[],
	[Vector2(-58, 84), Vector2(58, 84), Vector2(-114, 84), Vector2(114, 84), Vector2(-170, 84), Vector2(170, 84)],
	[Vector2(-64, 100), Vector2(64, 100), Vector2(-120, 100), Vector2(120, 100), Vector2(-176, 100), Vector2(176, 100), Vector2(-234, 100), Vector2(234, 100), Vector2(142, -86)],
]
const BARN := Vector2(-500, -18)
const TROUGH := Vector2(-452, 6)
const NEST := Vector2(-340, -14)
const MILL := Vector2(606, -128)
const DAIS := Vector2(-176, 26)
## Boca de la chimenea en cada nivel, desde la base de la cabaña.
const CHIMNEYS: Array[Vector2] = [Vector2(46, -128), Vector2(73, -146), Vector2(38, -172)]
const TROPHY_ORDER: Array[String] = ["grove", "cinder", "dunes", "sunken", "quartz", "eclipse", "mire", "peaks", "court"]

var _link: HomeLink
var _arena: Arena
var _shown: Dictionary = {}
var _made: Dictionary[StringName, Node2D] = {}
var _beds: Array[Node2D] = []
var _sails: Node2D
var _room: Node2D
var _decor: Node2D
var _relic: Node2D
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


func _read_mail(player: PlayerController) -> void:
	if not _link.is_mine():
		player.notice.emit("Isla de %s · Felicidad %d" % [_link.view.get("name", ""), _link.view.get("happy", 0)])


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
		if before.is_empty() or level != int(before.levels[String(id)]) or (id == &"pen" and (before.pets != _shown.pets or before.trough != _shown.trough or before.nest != _shown.nest)):
			_build(id, level)
	if before.is_empty() or before.decor != _shown.decor:
		_decorate(before)
	if before.is_empty():
		_use(Vector2(62, -58), "Tu isla" if _link.is_mine() else "Buzón", &"home_island" if _link.is_mine() else &"", self, _read_mail, 26.0)
	if before.is_empty() or before.relic != _shown.relic or before.theme != _shown.theme:
		_raise_relic()
		DayCycle.place = HomeState.THEMES[StringName(_shown.theme)].hour
	_plant()
	if _shown.levels.cabin > 0 and (before.is_empty() or before.levels.cabin == 0 or before.worker != _shown.worker):
		_place_helper(StringName(_shown.worker))
	if before.is_empty() or before.levels.cabin != _shown.levels.cabin or before.mannequin != _shown.mannequin or before.trophies != _shown.trophies or before.room != _shown.room:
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
			root.add_child(ChimneySmoke.create(plot.at + CHIMNEYS[level - 1]))
			_use(plot.at + Vector2(0, 12), "Entrar", &"", root, func(player: PlayerController) -> void: _walk(player, true), 30.0)
		&"farm":
			_beds.clear()
			for i in HomeState.BED_COUNT[level]:
				_beds.append(_bed(i, root, mine))
			_prop(&"well", Vector2(600, -30), root)
			if level > 1:
				_prop(&"mill", MILL, root)
				_sails = MillSails.new()
				_sails.position = MILL + Vector2(0, 0.5)
				root.add_child(_sails)
			if level > 2:
				for x: float in [269.0, 391.0]:
					_prop(&"prism_lamp", Vector2(x, -226), root)
			if mine:
				_use(Vector2(146, -112), "Huerta", &"home_farm", root, Callable(), 28.0)
			else:
				_use(Vector2(146, -112), "Regar su huerta", &"", root, _help, 34.0, 0.6)
		&"craft":
			_prop(&"furnace", plot.at + Vector2(-86, -32), root)
			_prop(&"oven", plot.at + Vector2(-16, -42), root)
			_prop(&"alembic", plot.at + Vector2(64, -42), root)
			_prop(&"anvil", plot.at + Vector2(4, 12), root)
			_prop(&"workbench", plot.at + Vector2(84, 18), root)
			if level > 1:
				_prop(&"crystal_solar", plot.at + Vector2(122, -38), root)
				_prop(&"prism_lamp", plot.at + Vector2(-44, 34), root)
			_use(plot.at + Vector2(0, 4), "Taller", &"home_craft", root, Callable(), 50.0)
		&"pen":
			_prop(StringName("barn_%d" % level), BARN, root)
			_prop(&"trough_full" if _shown.trough else &"trough", TROUGH, root)
			if level > 1:
				_prop(&"prism_lamp", Vector2(-316, -48), root)
			if _shown.nest != "":
				root.add_child(EchoNest.create(NEST, StringName(_shown.nest), mine))
			for i in _shown.pets.size():
				var entry: Array = _shown.pets[i]
				var animal := HomePet.create(StringName(entry[0]), entry[2], i)
				root.add_child(animal)
				if mine:
					_use(Vector2.ZERO, "Acariciar a %s" % PetDB.ALL[StringName(entry[0])].name, &"", animal, func(player: PlayerController) -> void: _caress(player, animal), 22.0)
			if mine:
				_use(TROUGH + Vector2(0, 14), "Establo", &"home_pen", root, Callable(), 34.0)
				_use(Vector2(-378, -84), "Establo", &"home_pen", root, Callable(), 30.0)


## Pedestal de Trofeos Vivos: la reliquia de un jefe flota en la plazuela. Tocarla le arranca unas palabras.
func _raise_relic() -> void:
	if is_instance_valid(_relic):
		_relic.queue_free()
	_relic = Node2D.new()
	_relic.position = DAIS
	_relic.y_sort_enabled = true
	add_child(_relic)
	_prop(&"relic_dais", Vector2.ZERO, _relic)
	if _shown.relic != "":
		_relic.add_child(FloatingRelic.create(StringName(_shown.relic)))
		_use(Vector2(0, 26), "Tocar la reliquia", &"", _relic, _listen, 30.0)
	elif _link.is_mine():
		_use(Vector2(0, 26), "Pedestal de reliquias", &"home_island", _relic, Callable(), 30.0)


func _listen(player: PlayerController) -> void:
	var zone := StringName(_shown.relic)
	Fx.pulse(self, PulseFx.Kind.RING, DAIS - Vector2(0, 30), 50.0, Biomes.ALL[zone].color, 0.9, null, true)
	Sfx.play(&"rare", -4.0, DAIS)
	player.visual.play_action(&"use")
	player.notice.emit("%s: «%s»" % [String(Biomes.ALL[zone].boss_name).get_slice(",", 0), VoiceLines.text(StringName("boss_%s_fall" % zone))])


## Una visita riega la huerta del dueño.
func _help(player: PlayerController) -> void:
	_link.help()
	player.visual.play_action(&"use")
	for bed in _beds:
		if is_instance_valid(bed):
			_pour(bed.global_position)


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
	var wet := ColorRect.new()
	wet.name = "Wet"
	wet.color = Color(0.05, 0.04, 0.16, 0.42)
	wet.position = Vector2(-50, -46)
	wet.size = Vector2(100, 92)
	wet.z_index = -1
	wet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wet.hide()
	bed.add_child(wet)
	for row in CropRow.ROWS:
		bed.add_child(CropRow.create(row))
	var gauge := BedGauge.new()
	gauge.name = "Gauge"
	gauge.position = Vector2(0, 46)
	gauge.z_index = 1
	bed.add_child(gauge)
	if mine:
		var spot := _use(Vector2(0, 0), "Plantar", &"", bed, _tend.bind(i), 54.0)
		spot.name = "Spot"
	return bed


func _plant() -> void:
	for i in _beds.size():
		if not is_instance_valid(_beds[i]):
			continue
		var crop: Array = _shown.beds[i] if i < _shown.beds.size() else []
		(_beds[i].get_node(^"Wet") as ColorRect).visible = not crop.is_empty() and crop[2]
		var gauge := _beds[i].get_node(^"Gauge") as BedGauge
		gauge.wet = not crop.is_empty() and crop[2]
		gauge.rich = not crop.is_empty() and crop[3]
		gauge.stage = -1 if crop.is_empty() else crop[1]
		gauge.queue_redraw()
		for node in _beds[i].get_children():
			if node is CropRow and (node as CropRow).show_crop("" if crop.is_empty() else crop[0], 0 if crop.is_empty() else crop[1]):
				Fx.debris(self, node.global_position, &"leaf", 4, Vector2.ZERO, 0.6, 10.0)


# --- Huerta -------------------------------------------------------------------------------------------

func _tend(player: PlayerController, i: int) -> void:
	var home := SaveManager.profile.home
	match home.left(i):
		-1:
			FarmWindow.bed = i
			get_tree().call_group(&"service_listener", &"open_service", &"home_farm", _beds[i])
		0:
			var got := home.harvest(i, _sky())
			player.visual.play_action(&"use")
			SaveManager.profile.add_material(got.crop, got.amount)
			SaveManager.profile.track(&"harvest")
			var info := EconomyManager.info(got.crop)
			if got.golden:
				_shine(_beds[i].global_position)
				player.notice.emit("¡Cosecha Dorada! El doble de %s" % info.name)
			if got.has("seed"):
				SaveManager.profile.add_material(got.seed, 1)
				_shine(_beds[i].global_position)
				player.notice.emit("¡Ha mutado! Encuentras: %s" % EconomyManager.info(got.seed).name)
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


## Qué cielo cuenta para las mutaciones: el de verdad, aunque la isla tenga la luz parada.
func _sky() -> StringName:
	return &"rain" if WeatherManager.profile.rain > 0.0 else &"night" if DayCycle.moon_is_up() else &"day"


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

func _caress(player: PlayerController, animal: HomePet) -> void:
	var counted := SaveManager.profile.caress(animal.id)
	player.visual.play_action(&"use")
	animal.love()
	Sfx.play(&"pet", 0.0, animal.global_position)
	if counted:
		player.notice.emit("%s te quiere un poco más" % PetDB.ALL[animal.id].name)
	else:
		player.notice.emit("Le encanta. La afinidad de hoy ya está; dale una golosina")


func _place_helper(who: StringName) -> void:
	if is_instance_valid(_helper):
		_helper.queue_free()
	_helper = Helper.create(who, HomeState.PLOTS[&"cabin"].at + Vector2(-68, 30), _link.is_mine())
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
		if profile.home.bed_potion():
			profile.add_consumable(&"potion")
			player.notice.emit("Bien Descansado: +10% de experiencia, y una poción de regalo")
		else:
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
	if _shown.room[0] == "":
		var rug := Sprite2D.new()
		rug.texture = load("res://assets/world/house_rug_%d.png" % level)
		rug.position = Decor.ROOM_SPOTS[level - 1][0]
		rug.z_index = -1
		_room.add_child(rug)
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
			_use(item[1] + Vector2(38 if level == 1 else 36, -16), "Descansar", &"", _room, _sleep, 30.0)
		elif item[0] == (&"table" if level == 1 else &"counter"):
			_use(item[1] + Vector2(0, 12), "Cocinar", &"home_kitchen", _room, Callable(), 30.0)
		elif item[0] == &"fireplace":
			_room.add_child(HearthSparks.at(item[1] + Vector2(0, -12)))
	_hang(level, half)
	var spots: Array = TROPHIES[level - 1]
	var won := TROPHY_ORDER.filter(func(id: String) -> bool: return id in _shown.trophies)
	if level == 3:
		for i in spots.size():
			_prop(StringName("trophy_" + (TROPHY_ORDER[i] if TROPHY_ORDER[i] in won else "empty")), spots[i], _room)
	else:
		won = won.slice(-spots.size()) if not spots.is_empty() else []
		for i in won.size():
			_prop(StringName("trophy_" + won[i]), spots[i], _room)
	_use(Vector2(0, half.y - 4), "Salir", &"", _room, func(player: PlayerController) -> void: _walk(player, false), 22.0)
	if _link.is_mine():
		_use(Vector2(0, -half.y + 30), "Mejorar la cabaña", &"build_cabin", _room, Callable(), 24.0)


## Alfombra, paredes y suelo de dentro: lo puesto o, en la propia, la marca de un rincón libre.
func _hang(level: int, _half: Vector2) -> void:
	for i in Decor.OPEN[level]:
		var id: String = _shown.room[i]
		var at: Vector2 = Decor.ROOM_SPOTS[level - 1][i]
		if id != "":
			var piece := _prop(StringName(id), at, _room)
			if Decor.ROOM[i] == &"rug":
				piece.z_index = -1
				piece.position.y += 38.0
			elif Decor.ROOM[i] == &"wall":
				piece.z_index = -1
			elif int(Decor.ALL[StringName(id)].get("slots", 0)) > 0 and _link.is_mine():
				_use(at + Vector2(0, 12), "Arcón", &"home_chest", _room, Callable(), 22.0)
		elif _link.is_mine() and Decor.ROOM[i] != &"rug":
			_room.add_child(DecorSpot.create(at))
		if _link.is_mine():
			var feet := Vector2(at.x + 30.0 * signf(at.x), -_half.y + 34.0) if Decor.ROOM[i] == &"wall" else at + Vector2(0, 30 if int(Decor.ALL[StringName(id)].get("slots", 0) if id != "" else 0) > 0 else 8)
			_use(feet, {&"rug": "Alfombra", &"wall": "Pared", &"floor": "Mueble"}[Decor.ROOM[i]], &"home_room", _room, func(_player: PlayerController) -> void: DecorWindow.spot = i, 20.0)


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
	# Si el cuarto cabe, la cámara se queda quieta en su centro; si no, acompaña sin salirse de él.
	var view := camera.get_viewport_rect().size / camera.zoom
	var room := Rect2(ROOM_AT - ROOMS[_shown.levels.cabin - 1] * 0.5 - Vector2(18, WALL + 14), ROOMS[_shown.levels.cabin - 1] + Vector2(36, WALL + 62))
	var size := room.size.max(view)
	var corner := room.get_center() - size * 0.5
	camera.limit_left = floori(corner.x)
	camera.limit_top = floori(corner.y)
	camera.limit_right = ceili(corner.x + size.x)
	camera.limit_bottom = ceili(corner.y + size.y)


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


## Una fila de plantas de un bancal. Cada fila se ordena por su altura: se puede andar entre ellas.
class CropRow extends Node2D:
	const ROWS: int = 3
	const ACROSS: int = 4
	const GAP := Vector2(24, 24)
	var _picture: Texture2D
	var _time: float = randf() * 9.0
	var _tick: float = 0.0

	static func create(row: int) -> CropRow:
		var node := CropRow.new()
		node.position = Vector2(0, -14 + row * GAP.y)
		return node

	## Devuelve si ha crecido.
	func show_crop(crop: String, stage: int) -> bool:
		var old := _picture
		_picture = null if crop == "" else load("res://assets/world/props/crop_%s_%d.png" % [crop, stage])
		set_process(_picture != null)
		if old != _picture:
			queue_redraw()
		return old != null and _picture != null and old != _picture

	func _process(delta: float) -> void:
		_time += delta
		_tick -= delta
		if _tick <= 0.0 and is_visible_in_tree():
			_tick = 0.16
			queue_redraw()

	## Se mecen por filas de píxeles enteros: la punta se mueve, el pie no.
	func _draw() -> void:
		if _picture == null:
			return
		var size := _picture.get_size()
		var head := size.y - WorldProp.BELOW
		for i in ACROSS:
			var at := Vector2((i - (ACROSS - 1) * 0.5) * GAP.x - size.x * 0.5, -head).round()
			var sway := roundf(sin(_time * 1.7 + i * 0.9 + position.y) * (0.6 + absf(WeatherManager.wind)))
			var half := floorf(head * 0.5)
			draw_texture_rect_region(_picture, Rect2(at + Vector2(sway, 0), Vector2(size.x, half)), Rect2(0, 0, size.x, half))
			draw_texture_rect_region(_picture, Rect2(at + Vector2(0, half), Vector2(size.x, head - half)), Rect2(0, half, size.x, head - half))


## La reliquia del pedestal: sube, baja y suelta motas del color de su zona.
class FloatingRelic extends Node2D:
	var _zone: StringName
	var _time: float = 0.0
	var _sprite: Sprite2D

	static func create(zone: StringName) -> FloatingRelic:
		var node := FloatingRelic.new()
		node._zone = zone
		node.position.y = 2.0
		return node

	func _ready() -> void:
		var glow := Sprite2D.new()
		glow.texture = WorldProp.GLOW
		glow.material = WorldProp.GLOW_MATERIAL
		glow.modulate = Biomes.ALL[_zone].color
		glow.position.y = -34.0
		add_child(glow)
		_sprite = Sprite2D.new()
		_sprite.texture = load(WorldProp.FOLDER % ("trophy_%s" % _zone))
		_sprite.offset.y = WorldProp.BELOW - _sprite.texture.get_height() * 0.5
		add_child(_sprite)

	func _process(delta: float) -> void:
		_time += delta
		_sprite.position.y = roundf(-14.0 + sin(_time * 1.6) * 3.0)
		queue_redraw()

	func _draw() -> void:
		for i in 6:
			var life := fposmod(_time * 0.3 + i / 6.0, 1.0)
			draw_rect(Rect2(Vector2(sin(i * 2.1 + _time) * 20.0, -8.0 - life * 50.0).round(), Vector2(2, 2)), Color(Biomes.ALL[_zone].color, 1.0 - life))


## El Huevo de Eco en su nido de paja: late más deprisa cuanto menos le falta.
class EchoNest extends Node2D:
	var _mine: bool
	var _time: float = 0.0
	var _egg: Sprite2D

	static func create(at: Vector2, id: StringName, mine: bool) -> EchoNest:
		var node := EchoNest.new()
		node.position = at
		node._mine = mine
		node._egg = Sprite2D.new()
		node._egg.texture = ItemDB.icon(PetDB.ALL[id].egg)
		node._egg.position.y = -9.0
		node.add_child(node._egg)
		return node

	func _process(delta: float) -> void:
		var ready := _mine and SaveManager.profile.home.nest_left() == 0
		_time += delta * (3.0 if ready else 1.0)
		_egg.rotation = sin(_time * 9.0) * 0.14 * (1.0 if ready or fposmod(_time, 4.0) < 0.5 else 0.0)

	func _draw() -> void:
		for i in 22:
			var turn := i * 2.4
			var at := Vector2(cos(turn) * 13.0, sin(turn) * 5.0)
			draw_line(at - Vector2(5, 1), at + Vector2(5, 1 - (i % 3)), [Color("#8a5a24"), Color("#dcae48"), Color("#f4d574")][i % 3], 2.0)
