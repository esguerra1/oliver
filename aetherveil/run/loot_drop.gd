class_name LootDrop
extends Node2D
## Botín en el suelo, visible solo para este jugador. Salta, rebota, espera un instante y vuela hacia quien se acerca.

const GRAVITY: float = 480.0
const REACH: float = 44.0
const COIN_REACH: float = 130.0
## Abanico: lo que cae a la vez del mismo sitio se reparte en corros, de dentro afuera. Lo valioso cae más separado.
const FAN_REACH := Vector2(30.0, 26.0)
const FAN_MOST: float = 92.0
const FAN_TURN: float = 2.4
## Nombre en el suelo: más pequeño que el resto de la letra y de una palabra.
const LABEL_WIDE: float = 70.0
const LABEL_TALL: float = 11.0
const LABEL_Z: int = 3
## Aire alrededor de cada nombre y alturas que prueba, desde los pies del objeto.
const LABEL_GAP: float = 3.0
const LABEL_TRIES: Array[float] = [4.0, -34.0, 18.0, -48.0, 32.0, -62.0, 46.0, 60.0, 74.0, 88.0]
const DROPS: StringName = &"loot_drops"
const LABELS: StringName = &"loot_labels"

static var _fan_at: Vector2
static var _fan_frame: int = -1
static var _fan_count: int = 0
## Ya se avisó de que la mochila está llena; se olvida al hacer sitio.
static var _told: bool = false

var drop: Dictionary
## Lo soltó el jugador: no vuelve solo a la mochila, hay que pedirlo.
var tossed: bool = false

var _velocity: Vector2
var _z: float = 8.0
var _vz: float = 0.0
var _age: float = 0.0
var _pull: float = 0.0
var _color: Color = Color.WHITE
var _icon: Texture2D
var _label: String = ""
var _label_box: Rect2
var _plate: Node2D


static func spawn(context: Node, at: Vector2, p_drop: Dictionary, p_tossed: bool = false) -> void:
	var layer := context.get_tree().get_first_node_in_group(&"loot_layer")
	if layer == null:
		return
	var loot := LootDrop.new()
	loot.drop = p_drop
	loot.tossed = p_tossed
	loot.position = at
	loot._vz = randf_range(130.0, 190.0)
	loot._velocity = _fan(context, at, p_drop.kind) / _flight(loot._vz, loot._z)
	layer.add_child(loot)


## Saca una pieza de la bolsa y la deja en el suelo. Ahí se queda, por si fue un error, hasta cambiar de mapa.
static func toss(player: PlayerController, item: ItemInstance) -> bool:
	if player == null or item not in SaveManager.profile.bag or player.get_tree().get_first_node_in_group(&"loot_layer") == null:
		return false
	SaveManager.profile.remove_item(item)
	spawn(player, player.global_position, { "kind": &"item", "item": item }, true)
	return true


## A dónde le toca caer, contado desde el centro.
static func _fan(context: Node, at: Vector2, kind: StringName) -> Vector2:
	if kind in [&"amber", &"tears", &"orb"]:
		return Vector2.from_angle(randf() * TAU) * randf_range(8.0, 46.0)
	var frame := Engine.get_process_frames()
	if frame != _fan_frame or at.distance_to(_fan_at) > 4.0:
		_fan_frame = frame
		_fan_at = at
		_fan_count = 0
	var way := Vector2.from_angle(_fan_count * FAN_TURN + PI * 0.5)
	var spot := way * Vector2(1.25, 1.0) * minf(FAN_REACH.x + FAN_REACH.y * sqrt(_fan_count), FAN_MOST)
	_fan_count += 1
	# Contra un muro cae más cerca.
	var nav := NavGrid.of(context)
	while nav != null and nav.is_ready() and spot.length() > 14.0 and not nav.is_clear(at, at + spot):
		spot *= 0.7
	return spot


## Segundos que avanza hasta pararse, contando los botes: cada uno le quita impulso.
static func _flight(up: float, height: float) -> float:
	var fall := sqrt(up * up + 2.0 * GRAVITY * height)
	var total := (up + fall) / GRAVITY
	var pace := 1.0
	while fall > 60.0:
		fall *= 0.5
		pace *= 0.55
		total += pace * 2.0 * fall / GRAVITY
	return total


## El objeto que tienes delante y no viene solo, porque no cabe o porque lo soltaste; o null.
static func stuck(context: Node) -> LootDrop:
	var full := SaveManager.profile.bag_full()
	if not full:
		_told = false
	var player := PlayerController.local(context)
	if player == null:
		return null
	for loot: LootDrop in context.get_tree().get_nodes_in_group(LABELS):
		if (full or loot.tossed) and loot.global_position.distance_to(player.global_position) < REACH:
			return loot
	return null


func _ready() -> void:
	add_to_group(DROPS)
	match drop.kind:
		&"amber":
			_icon = ItemDB.icon(&"coin", true)
			_color = Color("#ffc84a")
		&"tears":
			_icon = ItemDB.icon(&"tears", true)
			_color = Color("#7fb4ff")
		&"orb":
			_icon = ItemDB.icon(&"orb", true)
			_color = Color("#b9a4ff")
		&"treat":
			_icon = ItemDB.icon(&"treat", true)
			_color = Color("#b07cf0")
		&"rune":
			_icon = ItemDB.icon(ItemDB.RUNES[drop.rune].icon, true)
			_color = ItemDB.RUNES[drop.rune].color
		&"item":
			_icon = ItemDB.icon((drop.item as ItemInstance).data().icon, true)
			_color = (drop.item as ItemInstance).color()
		&"material":
			_icon = ItemDB.icon(EconomyManager.info(drop.id).iconKey, true)
			_color = EconomyManager.info(drop.id).color
		_:
			_icon = ItemDB.icon(ItemDB.CONSUMABLES[drop.kind].iconKey, true)
			_color = Color("#ff8fa0")


func _physics_process(delta: float) -> void:
	_age += delta
	var player := PlayerController.local(self)
	var near := player != null and player.life_state == PlayerController.LifeState.ALIVE and _age > 0.55 \
			and player.global_position.distance_to(global_position) < (INF if drop.kind == &"orb" else (1.0 + player.stat(&"magnet")) * (COIN_REACH if _age > 1.2 and drop.kind in [&"amber", &"tears"] else REACH))
	var pet: Pet = _carrier(player) if not near and _age > 0.55 else null
	if pet != null:
		_pull = minf(_pull + delta * 700.0, 360.0)
		var gap := pet.global_position - global_position
		_velocity = gap.normalized() * _pull
		_z = lerpf(_z, 8.0, 0.2)
		if gap.length() < 10.0:
			pet.hop()
			_collect(player)
			return
	elif near and not tossed and not (drop.kind == &"item" and SaveManager.profile.bag_full()):
		_pull = minf(_pull + delta * 900.0, 420.0)
		var gap := player.global_position - global_position
		_velocity = gap.normalized() * _pull
		_z = lerpf(_z, 14.0, 0.2)
		if gap.length() < 12.0:
			_collect(player)
			return
	else:
		# Solo se avisa si intenta cogerlo a mano, y una vez.
		if near and Input.is_action_just_pressed(&"interact") and not SaveManager.profile.bag_full():
			tossed = false
		elif near and not _told and Input.is_action_just_pressed(&"interact"):
			_told = true
			get_tree().call_group(&"service_listener", &"corner", "Mochila llena")
		_pull = 0.0
		_vz -= GRAVITY * delta
		_z += _vz * delta
		if _z <= 0.0:
			_z = 0.0
			if _vz < -60.0:
				_vz *= -0.5
				_velocity *= 0.55
				if drop.kind == &"amber":
					Sfx.play(&"coin", -16.0, global_position, 1.4)
			else:
				_vz = 0.0
				_velocity = Vector2.ZERO
	if _label == "" and drop.kind == &"item" and _age > 0.8 and _z <= 0.0:
		_settle_label()
	if _plate != null:
		_mind_screen(delta)
	global_position += _velocity * delta
	queue_redraw()


## Honguito Recolector: se encarga solo de lo menudo.
func _carrier(player: PlayerController) -> Pet:
	if player == null or player.life_state != PlayerController.LifeState.ALIVE or drop.kind in [&"item", &"rune"]:
		return null
	var pet := Pet.mine(self, &"pet_spore")
	return pet if pet != null and pet.global_position.distance_to(global_position) < PetDB.reach(pet.level, pet.bond) else null


func _collect(player: PlayerController) -> void:
	var profile := SaveManager.profile
	match drop.kind:
		&"amber":
			EconomyManager.add(EconomyManager.AMBER, drop.amount)
			RunTally.amber += drop.amount
			Sfx.play(&"coin", -8.0)
		&"tears":
			EconomyManager.add(EconomyManager.TEARS, drop.amount)
			Sfx.play(&"gem", -6.0)
		&"orb":
			# La XP ya la contó el servidor: el orbe solo enseña adónde va.
			Sfx.play(&"orb", 0.0, Vector2.INF, randf_range(0.95, 1.15))
		&"treat":
			profile.treats += 1
			profile.changed.emit()
			if Awakening.is_open(profile, &"pets"):
				player.notice.emit("Golosina de éter para tu mascota")
			Sfx.play(&"pick", 0.0, Vector2.INF, 1.3)
		&"rune":
			profile.add_rune(drop.rune)
			player.notice.emit("Has encontrado: %s" % ItemDB.RUNES[drop.rune].display_name)
			Sfx.play(&"rune")
		&"item":
			var item: ItemInstance = drop.item
			if not profile.add_item(item):
				return
			FloatingText.spawn(player, player.global_position - Vector2(0, 56), item.title(), FloatingText.Style.INFO, item.color())
			Sfx.play(&"pick", 0.0)
			if item.rarity >= ItemDB.Rarity.EPIC:
				Fx.buff(player, item.color())
				Sfx.play(&"rare")
		&"material":
			profile.add_material(drop.id, drop.amount)
			FloatingText.spawn(player, player.global_position - Vector2(0, 56), "+%d %s" % [drop.amount, EconomyManager.info(drop.id).name], FloatingText.Style.INFO, _color)
			Sfx.play(&"pick", -4.0, Vector2.INF, 1.2)
		_:
			profile.add_consumable(drop.kind)
			Sfx.play(&"pick", -4.0)
	var field := DebrisField.of(self)
	if field != null:
		field.burst(global_position, &"gold" if drop.kind == &"amber" else &"spark", 3, Vector2.ZERO, 0.5, 18.0)
	queue_free()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 5.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var small: bool = drop.kind in [&"amber", &"tears", &"orb"]
	if not small and _z <= 1.0:
		# Haz de luz con el color de la rareza: se ve de lejos qué merece la pena.
		var tall := 26.0 + 8.0 * sin(_age * 3.0)
		if drop.kind == &"item":
			tall += 14.0 * (drop.item as ItemInstance).rarity
		for i in 4:
			draw_rect(Rect2(-4 + i, -tall * (1.0 - i * 0.12), 8 - i * 2, tall * (1.0 - i * 0.12)), Color(_color, 0.13))
	var bob := sin(_age * 3.2) * 2.0 if _z <= 1.0 else 0.0
	var at := Vector2(-10, -20.0 - _z - bob).round()
	if small:
		draw_texture_rect(_icon, Rect2(Vector2(-6, -12.0 - _z).round(), Vector2(12, 12)), false)
	else:
		draw_texture(_icon, at)


## Fondo tenue y filo del color de la rareza: se lee sin tapar el suelo.
func _draw_label() -> void:
	_plate.draw_rect(_label_box, Color(UiKit.INK, 0.62))
	_plate.draw_rect(Rect2(_label_box.position.x, _label_box.end.y - 1.0, _label_box.size.x, 1.0), Color(_color, 0.9))
	CrispText.small(_plate, _label_box.position + Vector2(4, 8), _label, _color)


## Pone el nombre bajo el objeto; si ahí ya hay otro nombre u otro objeto, prueba encima y más abajo hasta que cabe solo.
func _settle_label() -> void:
	# En el suelo basta con qué es (Coraza, Nexo…); lo buena que es lo dice el color.
	_label = (drop.item as ItemInstance).title().get_slice(" ", 0)
	while CrispText.small_width(_label) > LABEL_WIDE:
		_label = _label.left(-1)
	var wide := CrispText.small_width(_label) + 8.0
	var busy: Array[Rect2] = []
	for other: LootDrop in get_tree().get_nodes_in_group(DROPS):
		if other == self:
			continue
		busy.append(Rect2(other.global_position + Vector2(-9, -19), Vector2(18, 20)))
		if other._label != "":
			busy.append(Rect2(other._label_box.position + other.global_position, other._label_box.size).grow(LABEL_GAP))
	for y in LABEL_TRIES:
		_label_box = Rect2(-roundf(wide * 0.5), y, wide, LABEL_TALL)
		var here := Rect2(_label_box.position + global_position, _label_box.size)
		if not busy.any(func(area: Rect2) -> bool: return area.intersects(here)):
			break
	add_to_group(LABELS)
	# Por encima de árboles, columnas y otros objetos.
	_plate = Node2D.new()
	_plate.z_index = LABEL_Z
	_plate.draw.connect(_draw_label)
	add_child(_plate)


## Debajo de un botón o del minimapa no se lee: ahí se esconde, y el haz de color sigue diciendo dónde está.
func _mind_screen(delta: float) -> void:
	var here := get_global_transform_with_canvas()
	var clear := not ScreenZones.covers(Rect2(here * _label_box.position, _label_box.size))
	_plate.modulate.a = move_toward(_plate.modulate.a, 1.0 if clear and _pull <= 0.0 else 0.0, delta * 8.0)
