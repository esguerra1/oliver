class_name StormLightning
extends Node
## Rayos telegráficos durante STORM: cada 8 s el servidor marca un punto al azar del mapa.
## Reutiliza TelegraphedAttack, que golpea a jugadores y enemigos por igual.

@export var controller: WeatherController
@export var bolt: TelegraphParams
@export var bolt_fx: PackedScene
@export var interval: float = 8.0
## Zona del mapa donde pueden caer.
@export var strike_area: Rect2 = Rect2(-300, -180, 600, 360)
## Relámpagos lejanos sin daño, solo ambiente (mínimo, máximo).
@export var ambient_flash_interval: Vector2 = Vector2(5.0, 12.0)

var _strike_left: float = 0.0
var _ambient_left: float = 0.0


func _ready() -> void:
	WeatherManager.weather_changed.connect(_on_weather_changed)
	_reset_timers()


func _physics_process(delta: float) -> void:
	if WeatherManager.current != WeatherManager.WeatherType.STORM:
		return
	_ambient_left -= delta
	if _ambient_left <= 0.0:
		_ambient_left = randf_range(ambient_flash_interval.x, ambient_flash_interval.y)
		controller.flash_lightning(0.2)
	if not multiplayer.is_server():
		return
	_strike_left -= delta
	if _strike_left <= 0.0:
		_strike_left = interval
		strike(strike_area.position + Vector2(randf(), randf()) * strike_area.size)


## Solo servidor. También sirve para dirigir un rayo a un punto concreto.
func strike(at: Vector2) -> void:
	var params: TelegraphParams = bolt.duplicate()
	params.position = at.round()
	params.target_mask = PhysicsLayers.PLAYERS | PhysicsLayers.ENEMIES
	_spawn_bolt.rpc(params.to_dict())


@rpc("authority", "call_local", "reliable")
func _spawn_bolt(data: Dictionary) -> void:
	var attack := TelegraphedAttack.spawn(self, TelegraphParams.from_dict(data))
	attack.impacted.connect(_on_impact.bind(attack))


func _on_impact(_targets: Array[Node2D], attack: TelegraphedAttack) -> void:
	controller.flash_lightning(0.6, attack.global_position, 420.0)
	if bolt_fx != null:
		var fx: Node2D = bolt_fx.instantiate()
		fx.position = attack.position
		attack.get_parent().add_child(fx)


func _on_weather_changed(_weather: WeatherManager.WeatherType) -> void:
	_reset_timers()


func _reset_timers() -> void:
	_strike_left = interval
	_ambient_left = randf_range(1.0, 3.0)
