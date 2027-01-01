class_name RelicSystem
extends Node
## Nivel de reliquias del escuadrón y efectos de las cartas. El servidor cuenta la XP y aplica los efectos; qué carta elige cada
## uno es cosa suya (vive en su perfil y viaja con el loadout, como las bendiciones).

## Cambió la barra, las cartas por elegir o las que se tienen.
signal changed
## Este jugador tiene cartas nuevas por elegir.
signal offered

const GROUP: StringName = &"relic_system"
const STORM_REACH: float = 120.0
const STORM_WAIT: float = 0.35
const FLAME_WAIT: float = 0.35
## Conjunto Alba Solar: el rayo de luz de los críticos y lo que tarda el siguiente.
const DAWN_REACH: float = 110.0
const DAWN_DAMAGE: float = 0.25
const DAWN_WAIT: float = 0.4
## Nexo del Fénix: vida con la que se renace.
const PHOENIX: float = 0.30
const ALONE: float = 0.5
## Hasta dónde aparta a los enemigos y cuánto dura a salvo.
const ALONE_REACH: float = 120.0
const ALONE_SAFE: float = 2.5

# --- Compartido.
var level: int = 0
var xp: int = 0

# --- De este jugador.
## Las tres a la vista; vacío si no hay nada que elegir.
var cards: Array[StringName] = []
var pending: int = 0
var rerolls: int = 0
var _giant_left: float = 0.0
## Nivel cuyas cartas ya se han repartido aquí.
var _seen: int = 0

# --- Servidor.
var _breath_spent: Dictionary[int, bool] = {}
var _alone_spent: bool = false
var _phoenix_spent: Dictionary[int, bool] = {}
var _dawn_at: Dictionary[int, int] = {}
var _storm_at: Dictionary[int, int] = {}
var _flame_at: Dictionary[int, int] = {}
var _aegis_left: float = Relics.AEGIS_EVERY


static func of(context: Node) -> RelicSystem:
	return context.get_tree().get_first_node_in_group(GROUP) as RelicSystem if context.is_inside_tree() else null


func _ready() -> void:
	add_to_group(GROUP)


## Todos los peers, al cargar un mapa.
func reset() -> void:
	level = 0
	xp = 0
	cards = []
	pending = 0
	rerolls = 0
	_seen = 0
	_giant_left = 0.0
	_breath_spent.clear()
	_phoenix_spent.clear()
	_alone_spent = false
	_aegis_left = Relics.AEGIS_EVERY
	SaveManager.profile.relics.clear()
	SaveManager.profile.brews.clear()
	SaveManager.profile.changed.emit()
	changed.emit()


# --- Subir de nivel ---------------------------------------------------------------------------------

## Servidor.
func earn(amount: int) -> void:
	if not multiplayer.is_server() or amount <= 0 or level >= Relics.MAX_LEVEL:
		return
	xp += amount
	while level < Relics.MAX_LEVEL and xp >= Relics.need(level):
		xp -= Relics.need(level)
		level += 1
	_sync.rpc(level, xp)


## Servidor: un enemigo ha caído.
func enemy_fell(enemy: Enemy) -> void:
	# La primera noche la primera carta la da el monolito, no un enemigo cualquiera.
	if RunDirector.of(self).dreaming():
		return
	earn(Relics.ORBS[clampi(enemy.data.tier, 0, 3)] * (2 if enemy.elite else 1))


func send_to(peer: int) -> void:
	_sync.rpc_id(peer, level, xp)


@rpc("authority", "call_local", "reliable")
func _sync(p_level: int, p_xp: int) -> void:
	var gained := maxi(0, p_level - _seen)
	level = clampi(p_level, 0, Relics.MAX_LEVEL)
	_seen = level
	xp = p_xp
	pending += gained
	if gained > 0:
		if cards.is_empty():
			_deal()
		offered.emit()
	changed.emit()


func _deal() -> void:
	cards = Relics.offer(SaveManager.profile.relics) if pending > 0 else ([] as Array[StringName])


func choose(index: int) -> void:
	if index < 0 or index >= cards.size():
		return
	var id := cards[index]
	var owned := SaveManager.profile.relics
	owned[id] = mini(int(owned.get(id, 0)) + 1, Relics.ALL[id].tiers)
	if id == &"giant":
		_giant_left = Relics.ALL[id].seconds
	pending -= 1
	_deal()
	SaveManager.profile.changed.emit()
	changed.emit()


## Otras tres por ámbar. Devuelve false si no alcanza.
func reroll() -> bool:
	if cards.is_empty() or not EconomyManager.spend({ EconomyManager.AMBER: Relics.reroll_price(rerolls) }):
		return false
	rerolls += 1
	_deal()
	changed.emit()
	return true


## Segundos que le quedan a una reliquia que caduca, o 0.
func time_left(id: StringName) -> float:
	return _giant_left if id == &"giant" else 0.0


func _process(delta: float) -> void:
	if _giant_left > 0.0:
		_giant_left -= delta
		if _giant_left <= 0.0:
			SaveManager.profile.relics.erase(&"giant")
			SaveManager.profile.changed.emit()
			changed.emit()
	if not multiplayer.is_server():
		return
	_aegis_left -= delta
	if _aegis_left <= 0.0:
		_aegis_left = Relics.AEGIS_EVERY
		for player: PlayerController in get_tree().get_nodes_in_group(&"players"):
			var tier := player.relic(&"aegis")
			if tier > 0:
				player.add_shield(player.max_health() * Relics.AEGIS[tier - 1], Relics.AEGIS_EVERY * 0.7)


# --- Efectos (servidor) -----------------------------------------------------------------------------

## Tormenta de Eco: un crítico salta a los dos enemigos más cercanos. El rayo no puede ser crítico, así que no se encadena.
func critical(source: PlayerController, from: Enemy, amount: float) -> void:
	_storm(source, from, amount)
	_dawn(source, from, amount)


func _storm(source: PlayerController, from: Enemy, amount: float) -> void:
	var tier := source.relic(&"storm")
	var now := Time.get_ticks_msec()
	if tier == 0 or now - _storm_at.get(source.peer_id, -10000) < STORM_WAIT * 1000.0:
		return
	_storm_at[source.peer_id] = now
	for other in _near(from, STORM_REACH, 2):
		_arc.rpc(from.body_center(), other.body_center())
		_spark(other, source, from.global_position, amount * Relics.STORM[tier - 1], &"electric")


## Alba Solar: un rayito de luz al enemigo más cercano; si está solo, cae sobre él mismo.
func _dawn(source: PlayerController, from: Enemy, amount: float) -> void:
	var now := Time.get_ticks_msec()
	if source.stat(&"dawn") < 1.0 or now - _dawn_at.get(source.peer_id, -10000) < DAWN_WAIT * 1000.0:
		return
	_dawn_at[source.peer_id] = now
	var near := _near(from, DAWN_REACH, 1)
	var other: Enemy = from if near.is_empty() else near[0]
	if other.is_alive():
		_ray.rpc(other.body_center() + Vector2(24, -90) if other == from else from.body_center(), other.body_center())
		_spark(other, source, from.global_position, amount * DAWN_DAMAGE, &"")


## Los enemigos vivos más cercanos a uno, sin contarlo.
func _near(from: Enemy, reach: float, most: int) -> Array[Enemy]:
	var near: Array[Enemy] = []
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as Enemy
		if other != null and other != from and other.is_alive() and not other.buried() and other.global_position.distance_to(from.global_position) < reach:
			near.append(other)
	near.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_squared_to(from.global_position) < b.global_position.distance_squared_to(from.global_position))
	return near.slice(0, most)


func _spark(other: Enemy, source: PlayerController, origin: Vector2, damage: float, element: StringName) -> void:
	var hit := HitInfo.new()
	hit.damage = damage
	hit.type = HitInfo.DamageType.ELEMENTAL
	hit.element = element
	hit.origin = origin
	hit.source_peer = source.peer_id
	other.receive_hit(hit)


@rpc("authority", "call_local", "unreliable")
func _ray(from: Vector2, to: Vector2) -> void:
	StormArc.spawn(self, from, to, true)
	Sfx.play(&"fx_flash", -3.0, to, 1.3)


@rpc("authority", "call_local", "unreliable")
func _arc(from: Vector2, to: Vector2) -> void:
	StormArc.spawn(self, from, to)
	Sfx.play(&"hit_electric", -2.0, to, 1.2)


## Estela Ardiente: la pide el dueño al esquivar.
func dashed(player: PlayerController, at: Vector2) -> void:
	if player.relic(&"flame") > 0:
		_flame.rpc_id(1, at)


@rpc("any_peer", "call_local", "reliable")
func _flame(at: Vector2) -> void:
	var player := PlayerController.find(self, multiplayer.get_remote_sender_id())
	if not multiplayer.is_server() or player == null or player.life_state != PlayerController.LifeState.ALIVE:
		return
	var tier := player.relic(&"flame")
	var now := Time.get_ticks_msec()
	if tier == 0 or now - _flame_at.get(player.peer_id, -10000) < FLAME_WAIT * 1000.0 or at.distance_to(player.global_position) > 130.0:
		return
	_flame_at[player.peer_id] = now
	var params := TelegraphParams.new()
	params.shape = TelegraphParams.Shape.CIRCLE
	params.target_mask = PhysicsLayers.ENEMIES
	params.damage_type = HitInfo.DamageType.ELEMENTAL
	params.element = &"fire"
	params.position = at
	params.radius = 44.0
	params.windup = 0.18
	params.damage = Relics.FLAME[tier - 1] * (1.0 + player.stat(&"power"))
	params.knockback = 110.0
	params.source_peer = player.peer_id
	params.fx = &"flame"
	params.show_area = false
	AttackRelay.of(self).fire(params)


## ¿Algo salva este golpe? Último Aliento, el Nexo del Fénix y, a solas en Normal (nadie puede levantarte), un segundo aliento: una
## vez cada uno por incursión. Devuelve la parte de vida
## con la que se sigue, o 0.
func spare(player: PlayerController) -> float:
	if player.relic(&"breath") > 0 and not _breath_spent.has(player.peer_id):
		_breath_spent[player.peer_id] = true
		return Relics.BREATH
	if player.stat(&"phoenix") >= 1.0 and not _phoenix_spent.has(player.peer_id):
		_phoenix_spent[player.peer_id] = true
		return PHOENIX
	var run := RunDirector.of(self)
	if run != null and run.active and run.difficulty == 0 and not _alone_spent and get_tree().get_nodes_in_group(&"players").size() == 1:
		_alone_spent = true
		return ALONE
	return 0.0
