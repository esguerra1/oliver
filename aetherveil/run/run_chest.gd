class_name RunChest
extends Interactable
## Cofre propio de cada jugador: explorar tiene premio, y nadie se lo quita a nadie. El dorado (Cámara de Ritual) es más
## grande y siempre guarda una pieza de alta rareza.

## Probabilidad de que la pieza del cofre dorado sea Épica en dificultad Normal; por encima lo es siempre.
const GOLDEN_EPIC: float = 0.45

var golden: bool = false
var _sprite: Sprite2D
var _time: float = 0.0


static func create(at: Vector2, p_golden: bool = false) -> RunChest:
	var chest := RunChest.new()
	chest.position = at
	chest.golden = p_golden
	return chest


func _ready() -> void:
	super()
	prompt = "Abrir Cofre Dorado" if golden else "Abrir"
	hold_time = 0.7
	reach = 38.0 if golden else 30.0
	_sprite = Sprite2D.new()
	_sprite.texture = ItemDB.icon(&"chest_gold")
	_sprite.position = Vector2(0, -14 if golden else -10)
	_sprite.scale = _size()
	add_child(_sprite)
	set_process(golden)
	used.connect(_open)


func _size() -> Vector2:
	return Vector2.ONE * (1.5 if golden else 1.0)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if not golden:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, 26.0 + sin(_time * 3.0) * 2.0, Color(1.0, 0.82, 0.35, 0.22))
	draw_set_transform(Vector2.ZERO)
	for i in 5:
		var rise := fposmod(_time * 0.5 + i * 0.2, 1.0)
		draw_rect(Rect2(Vector2(sin(i * 2.4) * 20.0, 4.0 - rise * 44.0).floor(), Vector2.ONE * 2.0), Color(1.0, 0.92, 0.6, 1.0 - rise))


func _open(player: PlayerController) -> void:
	enabled = false
	var at := global_position
	var echo := RunDirector.of(self).echo_level()
	Fx.debris(self, at, &"gold", 60 if golden else 24, Vector2.ZERO, 2.2 if golden else 1.6, 10.0)
	Fx.light(self, at - Vector2(0, 10), Color("#ffd98a"), 4.0 if golden else 2.0, 0.6)
	Sfx.play(&"chest_gold" if golden else &"chest", 0.0, at)
	if golden:
		Sfx.play(&"fanfare", -2.0)
		CameraShake.shake(self, 0.3)
		RunRewards.treasure(self, at + Vector2(0, 16), player.level, echo)
	else:
		RunRewards.drop_loot(self, at + Vector2(0, 14), 1, 40, player.level, echo)
	if golden or randf() < 0.5:
		LootDrop.spawn(self, at + Vector2(0, 14), { "kind": &"potion", "amount": 1 })
	var tween := _sprite.create_tween()
	tween.tween_property(_sprite, ^"scale", _size() * Vector2(1.3, 0.7), 0.08)
	tween.tween_property(_sprite, ^"scale", _size() * Vector2(0.9, 1.1), 0.1)
	tween.tween_property(self, ^"modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)
