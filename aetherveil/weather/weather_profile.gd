class_name WeatherProfile
extends Resource
## Todo lo que define un clima: aspecto, sonido y modificadores de juego. Se ajusta en el inspector.

@export var display_name: String
## Peso en la rotación automática. 0 = solo aparece por evento.
@export_range(0.0, 10.0, 0.1) var weight: float = 1.0

@export_group("Visual")
## Se multiplica en el CanvasModulate. Mantenlo claro: los telegráficos deben leerse siempre.
@export var tint: Color = Color.WHITE
@export var fog_color: Color = Color.WHITE
@export_range(0.0, 1.0, 0.01) var fog_density: float = 0.0
@export_range(0.0, 1.0, 0.01) var rain: float = 0.0
@export_range(0.0, 1.0, 0.01) var snow: float = 0.0
@export_range(0.0, 1.0, 0.01) var spores: float = 0.0
@export_range(0.0, 1.0, 0.01) var sand: float = 0.0
@export_range(0.0, 1.0, 0.01) var ash: float = 0.0
## Esquirlas de cristal que caen girando y destellan.
@export_range(0.0, 1.0, 0.01) var prism: float = 0.0
@export_range(-1.0, 1.0, 0.05) var wind: float = 0.1

@export_group("Sonido (volumen 0 a 1)")
@export_range(0.0, 1.0, 0.01) var forest_volume: float = 0.0
@export_range(0.0, 1.0, 0.01) var rain_volume: float = 0.0
@export_range(0.0, 1.0, 0.01) var wind_volume: float = 0.0

@export_group("Movimiento y visión")
@export_range(0.1, 2.0, 0.01) var speed_multiplier: float = 1.0
@export var speed_immune_races: Array[StringName] = []
## Para la distancia a la que se ven o aparecen los enemigos.
@export_range(0.1, 2.0, 0.01) var vision_multiplier: float = 1.0

@export_group("Combate")
## Raza -> multiplicador de la curación que recibe.
@export var healing_by_race: Dictionary[StringName, float] = {}
## Elemento -> multiplicador del daño que reciben los enemigos.
@export var enemy_damage_by_element: Dictionary[StringName, float] = {}
## Elemento -> multiplicador de cuánto duran sus zonas y estados.
@export var duration_by_element: Dictionary[StringName, float] = {}
## Reacción -> multiplicador de potencia (p. ej. &"steam").
@export var reaction_power: Dictionary[StringName, float] = {}
@export_range(0.0, 5.0, 0.05) var symbiosis_multiplier: float = 1.0
@export_range(0.0, 5.0, 0.05) var ether_echo_rate: float = 1.0
