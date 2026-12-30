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
const TROPHY_ORDER: Array[String] = ["grove", "cinder", "dunes", "sunken", "quartz"]

var _link: HomeLink
var _arena: Arena
var _shown: Dictionary = {}
var _made: Dictionary[StringName, Node2D] = {}
var _beds: Array[Node2D] = []
var _sails: Node2D
var _room: Node2D
var _inside: bool = false
var _time: float = 0.0
var _tick: float = 0.0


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
	_plant()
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
				root.add_child(PenPet.create(StringName(entry[0]), entry[1], plot.at - Vector2(0, 6)))
			if mine:
				_use(plot.at + Vector2(0, 26), "Corral", &"home_pen", root, Callable(), 40.0)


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
			FloatingText.spawn(player, _beds[i].global_position - Vector2(0, 30), "+%d %s" % [got.amount, info.name], FloatingText.Style.INFO, info.color)
			Fx.debris(self, _beds[i].global_position, &"leaf", 12, Vector2.ZERO, 1.1, 14.0)
			Sfx.play(&"pluck", 0.0, _beds[i].global_position)
		var left:
			player.notice.emit("%s: faltan %s" % [HomeState.CROPS[home.beds[i].crop].name, FarmWindow.clock(left)])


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
		elif item[0] == &"fireplace":
			_room.add_child(HearthSparks.at(item[1] + Vector2(0, -6)))
	var won := TROPHY_ORDER.filter(func(id: String) -> bool: return id in _shown.trophies)
	if level > 1:
		for i in won.size():
			_prop(StringName("trophy_" + won[i]), Vector2(-half.x + 22 + i * 24.0, half.y - 8) if i < 2 else Vector2(half.x - 20 - (i - 2) * 20.0, half.y - 8), _room)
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
	Sfx.play(&"open" if enter else &"close", -2.0)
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
	for i in _beds.size():
		var spot := _beds[i].get_node_or_null(^"Spot") as Interactable if is_instance_valid(_beds[i]) else null
		if spot != null:
			var left := home.left(i)
			spot.prompt = "Plantar" if left < 0 else "Cosechar" if left == 0 else "Faltan %s" % FarmWindow.clock(left)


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

	func _process(delta: float) -> void:
		_time += delta
		_rest -= delta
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
		_sprite.frame_coords = Vector2i(int(_time * 9.0) % 8 if moving else 8 + int(_time * 4.0) % 4, CharacterVisual.OCTANT_ROW[octant])
		_sprite.flip_h = octant in [3, 4, 5]
		_sprite.position.y = -float(PetDB.ALL[_id].float) - sin(_time * 3.0) * (2.0 if PetDB.ALL[_id].float > 0.0 else 0.0) - sin(_hop * PI) * 9.0

	func _draw() -> void:
		draw_texture_rect(WorldProp.SHADOW, Rect2(-8, -3, 16, 7), false, Color(0, 0, 0.05, 0.34))
