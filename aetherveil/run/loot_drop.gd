class_name LootDrop
extends Node2D
## Botín en el suelo, visible solo para este jugador. Salta, rebota, espera un instante y vuela hacia quien se acerca.

const FONT: FontFile = preload("res://assets/fonts/tiny5.ttf")
const GRAVITY: float = 480.0
const REACH: float = 44.0
const COIN_REACH: float = 130.0

var drop: Dictionary

var _velocity: Vector2
var _z: float = 8.0
var _vz: float = 0.0
var _age: float = 0.0
var _pull: float = 0.0
var _color: Color = Color.WHITE
var _icon: Texture2D
var _full_notice: float = 0.0


static func spawn(context: Node, at: Vector2, p_drop: Dictionary) -> void:
	var layer := context.get_tree().get_first_node_in_group(&"loot_layer")
	if layer == null:
		return
	var loot := LootDrop.new()
	loot.drop = p_drop
	loot.position = at
	loot._velocity = Vector2.from_angle(randf() * TAU) * randf_range(20.0, 85.0)
	loot._vz = randf_range(110.0, 190.0)
	layer.add_child(loot)


func _ready() -> void:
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
			_icon = ItemDB.icon(EconomyManager.info(drop.id).icon, true)
			_color = EconomyManager.info(drop.id).color
		_:
			_icon = ItemDB.icon(ItemDB.CONSUMABLES[drop.kind].icon, true)
			_color = Color("#ff8fa0")


func _physics_process(delta: float) -> void:
	_age += delta
	_full_notice -= delta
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
	elif near and not (drop.kind == &"item" and SaveManager.profile.bag_full()):
		_pull = minf(_pull + delta * 900.0, 420.0)
		var gap := player.global_position - global_position
		_velocity = gap.normalized() * _pull
		_z = lerpf(_z, 14.0, 0.2)
		if gap.length() < 12.0:
			_collect(player)
			return
	else:
		if near and _full_notice <= 0.0:
			_full_notice = 4.0
			player.notice.emit("Bolsa llena: vende o equipa algo")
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
			Sfx.play(&"coin", -8.0)
		&"tears":
			EconomyManager.add(EconomyManager.TEARS, drop.amount)
			Sfx.play(&"gem", -6.0)
		&"orb":
			# La XP ya la contó el servidor: el orbe solo enseña adónde va.
			Sfx.play(&"gem", -14.0, Vector2.INF, randf_range(1.5, 1.8))
		&"treat":
			profile.treats += 1
			profile.changed.emit()
			player.notice.emit("Golosina de éter para tu mascota")
			Sfx.play(&"pick", 0.0, Vector2.INF, 1.3)
		&"rune":
			profile.add_rune(drop.rune)
			player.notice.emit("Has encontrado: %s" % ItemDB.RUNES[drop.rune].display_name)
			Sfx.play(&"gem_2", -3.0)
		&"item":
			var item: ItemInstance = drop.item
			if not profile.add_item(item):
				return
			FloatingText.spawn(player, player.global_position - Vector2(0, 56), item.title(), FloatingText.Style.INFO, item.color())
			Sfx.play(&"pick", 0.0)
			if item.rarity >= ItemDB.Rarity.EPIC:
				Fx.buff(player, item.color())
				Sfx.play(&"gem_2", 0.0, Vector2.INF, 0.8)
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
	if drop.kind == &"item" and _z <= 1.0 and _age > 0.8:
		var text := (drop.item as ItemInstance).title()
		var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		draw_string_outline(FONT, Vector2(-roundf(width / 2), 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color("#17101f"))
		draw_string(FONT, Vector2(-roundf(width / 2), 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, _color)
