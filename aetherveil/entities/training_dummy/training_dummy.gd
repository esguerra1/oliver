class_name TrainingDummy
extends StaticBody2D
## Muñeco de paja. Autoridad: servidor. Cumple el contrato de todo objetivo: receive_hit() en el servidor y
## preview_hit() en cada pantalla. Se balancea con el golpe como un péndulo.

## Los que ofrece Tork: vida, reducción de daño y si se mueve.
const KINDS: Array[Dictionary] = [
	{ "name": "Paja", "text": "Daño puro", "icon": &"dummy", "color": Color("#e6c878"), "health": 300.0, "armor": 0.0, "moves": false, "straw": Color("#e6c878"), "band": Color("#b98a45") },
	{ "name": "Acorazado", "text": "Aguanta un 40%", "icon": &"t_armor", "color": Color("#8a96a5"), "health": 900.0, "armor": 0.4, "moves": false, "straw": Color("#8a96a5"), "band": Color("#535d75") },
	{ "name": "Escurridizo", "text": "Se mueve", "icon": &"t_dash", "color": Color("#8ff5e4"), "health": 300.0, "armor": 0.0, "moves": true, "straw": Color("#7dcfc4"), "band": Color("#3b7a86") },
	{ "name": "Malherido", "text": "Siempre al 25%", "icon": &"t_execute", "color": Color("#ff6b6b"), "health": 300.0, "armor": 0.0, "moves": false, "hurt": true, "straw": Color("#d98a7a"), "band": Color("#8f4a4a") },
]
static var current: int = 0

@export var max_health: float = 300.0
@export var ultimate_per_hit: float = 8.0

var health: float = 300.0:
	set(value):
		if value < health:
			_flash = 0.09
		health = value
		queue_redraw()

var _flash: float = 0.0
var _kind: Dictionary = KINDS[0]
var _sway: float = 0.0
var _offset: float = 0.0
## Péndulo: inclinación (px en la cabeza) y su velocidad.
var _lean: Vector2 = Vector2.ZERO
var _lean_speed: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group(&"enemies")
	add_to_group(&"dummies")
	_apply(0)


## Servidor: Tork cambia los muñecos para todos.
func change(kind: int) -> void:
	if multiplayer.is_server():
		_show_kind.rpc(kind)


@rpc("authority", "call_local", "reliable")
func _show_kind(kind: int) -> void:
	_apply(clampi(kind, 0, KINDS.size() - 1))
	Fx.debris(self, global_position, &"straw", 14, Vector2.ZERO, 1.2, 14.0)
	Sfx.play(&"wood", -4.0, global_position)


func _apply(kind: int) -> void:
	current = kind
	_kind = KINDS[kind]
	max_health = _kind.health
	health = max_health * (0.25 if _kind.has("hurt") else 1.0)
	_sway = 0.0


func _process(delta: float) -> void:
	# Todos los peers lo mueven igual: sale del reloj de la partida, no de la red.
	if _kind.moves:
		_sway += delta
		var step := sin(_sway * 1.7) * 26.0
		position.x += step - _offset
		_offset = step
	_flash -= delta
	_lean_speed += -_lean * 260.0 * delta
	_lean_speed *= exp(-4.0 * delta)
	_lean += _lean_speed * delta
	if _flash > -0.1 or _lean.length_squared() > 0.05:
		queue_redraw()


func preview_hit(hit: HitInfo) -> void:
	var away := hit.push_direction(global_position)
	_flash = 0.09
	_lean_speed += away * (70.0 + absf(hit.knockback) * 0.35)
	Fx.hit(self, global_position - Vector2(0, 16), away, hit.element, &"straw")


## Solo se llama en el servidor (ver TelegraphedAttack).
func receive_hit(hit: HitInfo) -> void:
	var result := Damage.resolve(hit, global_position, health / max_health)
	var damage: float = result.amount * (1.0 - float(_kind.armor))
	if not _kind.has("hurt"):
		health = health - damage if health > damage else max_health
	_show_damage.rpc(damage, result.crit, hit.element, hit.source_peer)
	Damage.credit(self, hit, damage, ultimate_per_hit)
	Damage.try_echo(self, hit)


@rpc("authority", "call_local", "unreliable")
func _show_damage(amount: float, crit: bool, element: StringName, source: int) -> void:
	DamageNumbers.show_on(self, 34.0, amount, crit, element, source)
	if crit:
		Fx.critical(self, global_position - Vector2(0, 16))


func _draw() -> void:
	var straw := Color.WHITE if _flash > 0.0 else (_kind.straw as Color)
	var dark := Color.WHITE if _flash > 0.0 else (_kind.band as Color)
	var outline := Color("#2a1d2e")
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 12.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	# Poste, brazos, cuerpo y cabeza: cuanto más alto, más se inclina.
	var tip := func(height: float) -> Vector2: return (Vector2(0, -height) + _lean * height / 34.0).round()
	draw_line(Vector2.ZERO, tip.call(12.0), outline, 5.0)
	draw_line(Vector2.ZERO, tip.call(12.0), Color("#6b5150"), 3.0)
	var arm: Vector2 = tip.call(21.0)
	draw_line(arm - Vector2(14, 0), arm + Vector2(14, 0), outline, 6.0)
	draw_line(arm - Vector2(13, 0), arm + Vector2(13, 0), dark, 4.0)
	for i in 5:
		var at: Vector2 = tip.call(9.0 + i * 4.0)
		draw_rect(Rect2(at - Vector2(9, 3), Vector2(18, 6)), outline)
	for i in 5:
		var at: Vector2 = tip.call(9.0 + i * 4.0)
		draw_rect(Rect2(at - Vector2(8, 2), Vector2(16, 4)), straw if i % 2 == 0 else dark)
	var head: Vector2 = tip.call(33.0)
	draw_circle(head, 8.0, outline)
	draw_circle(head, 7.0, straw)
	draw_rect(Rect2(head + Vector2(-4, -2), Vector2(2, 3)), outline)
	draw_rect(Rect2(head + Vector2(2, -2), Vector2(2, 3)), outline)
	draw_rect(Rect2(head + Vector2(-3, 3), Vector2(6, 1)), outline)
	draw_circle(tip.call(17.0), 4.0, Color("#c9324a") if _flash <= 0.0 else Color.WHITE)
	draw_circle(tip.call(17.0), 2.0, Color("#fff2c8"))
