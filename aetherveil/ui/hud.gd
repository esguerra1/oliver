class_name Hud
extends Control
## HUD de pruebas. Solo escucha señales del jugador local; el gameplay no sabe que existe.

const STATE_TEXT: Dictionary[PlayerController.LifeState, String] = {
	PlayerController.LifeState.ALIVE: "",
	PlayerController.LifeState.DOWNED: "INCAPACITADO: un aliado puede reanimarte con [E]",
	PlayerController.LifeState.DEAD: "Has caído",
}

@onready var health_bar: ProgressBar = $Bars/Health
@onready var ultimate_bar: ProgressBar = $Bars/Ultimate
@onready var weapon_label: Label = $Bars/Weapon
@onready var state_label: Label = $State
@onready var weather_label: Label = $Weather


func _ready() -> void:
	WeatherManager.weather_changed.connect(_on_weather_changed)
	_on_weather_changed(WeatherManager.current)


func bind(player: PlayerController) -> void:
	player.health_changed.connect(_on_health_changed)
	player.ultimate_changed.connect(_on_ultimate_changed)
	player.weapon_swapped.connect(_on_weapon_swapped)
	player.life_state_changed.connect(_on_life_state_changed)
	_on_health_changed(player.health, player.max_health())
	_on_ultimate_changed(player.ultimate_charge, PlayerController.MAX_ULTIMATE)
	_on_weapon_swapped(player.weapon_index, player.current_weapon())
	_on_life_state_changed(player.life_state)


func _on_health_changed(current: float, maximum: float) -> void:
	health_bar.max_value = maximum
	health_bar.value = current


func _on_ultimate_changed(charge: float, maximum: float) -> void:
	ultimate_bar.max_value = maximum
	ultimate_bar.value = charge


func _on_weapon_swapped(_index: int, weapon: WeaponData) -> void:
	weapon_label.text = weapon.display_name if weapon != null else ""


func _on_life_state_changed(state: PlayerController.LifeState) -> void:
	state_label.text = STATE_TEXT[state]


func _on_weather_changed(_weather: WeatherManager.WeatherType) -> void:
	weather_label.text = WeatherManager.profile.display_name
