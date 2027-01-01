extends Node
## Autoload "WeatherManager": decide, sincroniza y mezcla el clima.
##
## - El servidor elige (por temporizador o evento) y lo anuncia con un RPC. Los clientes solo obedecen.
## - Cada peer hace la misma transición en local: `tint`, `fog_density`, `rain`... pasan suavemente al
##   perfil nuevo y WeatherController los lee para pintar. Aquí no hay nodos visuales.
## - Los modificadores de juego cambian al instante con el clima; el resto del juego los consulta
##   (speed_multiplier(), healing_multiplier()...) o escucha weather_changed.

## Este jugador está bajo techo: ni lluvia ni niebla en su pantalla.
var indoors: bool = false

signal weather_changed(new_weather: WeatherType)

enum WeatherType { CLEAR, RAIN, SNOW, SPORE_FOG, STORM, SANDSTORM, ASHFALL, PRISM_RAIN, DRIZZLE }

const PROFILES: Dictionary[WeatherType, WeatherProfile] = {
	WeatherType.CLEAR: preload("res://weather/profiles/clear.tres"),
	WeatherType.RAIN: preload("res://weather/profiles/rain.tres"),
	WeatherType.SNOW: preload("res://weather/profiles/snow.tres"),
	WeatherType.SPORE_FOG: preload("res://weather/profiles/spore_fog.tres"),
	WeatherType.STORM: preload("res://weather/profiles/storm.tres"),
	WeatherType.SANDSTORM: preload("res://weather/profiles/sandstorm.tres"),
	WeatherType.ASHFALL: preload("res://weather/profiles/ashfall.tres"),
	WeatherType.PRISM_RAIN: preload("res://weather/profiles/prism_rain.tres"),
	WeatherType.DRIZZLE: preload("res://weather/profiles/drizzle.tres"),
}
const TRANSITION_TIME: float = 4.0
## Propiedades que se interpolan; se llaman igual aquí y en WeatherProfile.
const _BLENDED: Array[StringName] = [
	&"tint", &"fog_color", &"fog_density", &"rain", &"snow", &"spores", &"sand", &"ash", &"prism", &"wind",
	&"rain_volume", &"wind_volume",
]

## Duración de cada clima en la rotación, en segundos (mínimo, máximo).
var duration_range: Vector2 = Vector2(60.0, 110.0)
var auto_rotation: bool = true

var current: WeatherType = WeatherType.CLEAR
var profile: WeatherProfile = PROFILES[WeatherType.CLEAR]

# --- Valores visuales mezclados. Los lee WeatherController; no los escribas desde fuera.
var tint: Color = Color.WHITE
var fog_color: Color = Color.WHITE
var fog_density: float = 0.0
var rain: float = 0.0
var snow: float = 0.0
var spores: float = 0.0
var sand: float = 0.0
var ash: float = 0.0
var prism: float = 0.0
var wind: float = 0.0
var rain_volume: float = 0.0
var wind_volume: float = 0.0

## Color ajeno al clima (p. ej. la hora del día). Se multiplica con `tint` para que no se pisen.
var ambient_tint: Color = Color.WHITE

## Pesos propios del mapa actual { tipo: peso }; vacío = los de cada perfil.
var _pool: Dictionary = {}
var _running: bool = false
var _time_left: float = 0.0
var _tween: Tween


func _ready() -> void:
	_transition(0.0)
	NetworkManager.session_started.connect(_on_session_started)
	NetworkManager.session_ended.connect(_on_session_ended)
	multiplayer.peer_connected.connect(_on_peer_connected)


func _process(delta: float) -> void:
	if not _running or not auto_rotation:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		change_weather(_pick_next())


# ====================================================================================================
# Servidor: decidir
# ====================================================================================================

## Cambia el clima para todos. Solo tiene efecto en el servidor; en un cliente se ignora.
## duration <= 0 usa una duración al azar; al terminar, sigue la rotación.
## Ejemplo, al entrar el jefe en Fase 3:
##     WeatherManager.change_weather(WeatherManager.WeatherType.SPORE_FOG, 60.0)
func change_weather(type: WeatherType, duration: float = 0.0) -> void:
	if not multiplayer.is_server():
		push_warning("Solo el servidor puede cambiar el clima.")
		return
	_time_left = duration if duration > 0.0 else randf_range(duration_range.x, duration_range.y)
	_sync_weather.rpc(type, TRANSITION_TIME)


func time_left() -> float:
	return _time_left


## Al cambiar de mapa: qué climas puede tener. Si el vigente no es de aquí, el servidor lo cambia.
func set_pool(pool: Dictionary) -> void:
	_pool = pool
	if _running and auto_rotation and _weight(current) <= 0.0:
		change_weather(_pick_next())


func _weight(type: WeatherType) -> float:
	return PROFILES[type].weight if _pool.is_empty() else float(_pool.get(int(type), 0.0))


## Empujón del viento al caminar: a favor se avanza más, en contra cuesta.
func push() -> Vector2:
	return Vector2(22.0 * wind, 0.0) if sand > 0.5 else Vector2.ZERO


## Sorteo con pesos, sin repetir el clima actual.
func _pick_next() -> WeatherType:
	var total := 0.0
	for type: WeatherType in PROFILES:
		if type != current:
			total += _weight(type)
	if total <= 0.0:
		return current # un mapa con un solo clima propio
	var roll := randf() * total
	for type: WeatherType in PROFILES:
		if type == current or _weight(type) <= 0.0:
			continue
		roll -= _weight(type)
		if roll <= 0.0:
			return type
	return WeatherType.CLEAR


func _on_session_started() -> void:
	_running = multiplayer.is_server()
	if _running:
		change_weather(_weather_from_arguments())


func _on_session_ended(_reason: String) -> void:
	_running = false
	_apply(WeatherType.CLEAR, 0.0)


## Quien entra a mitad de partida recibe el clima vigente, ya asentado.
func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server():
		_sync_weather.rpc_id(id, current, 0.0)


# ====================================================================================================
# Todos los peers: aplicar
# ====================================================================================================

@rpc("authority", "call_local", "reliable")
func _sync_weather(type: WeatherType, transition: float) -> void:
	if PROFILES.has(type):
		_apply(type, transition)


func _apply(type: WeatherType, transition: float) -> void:
	var changed := type != current
	current = type
	profile = PROFILES[type]
	_transition(transition)
	if changed:
		weather_changed.emit(type)


## Parte siempre del valor visible, así un cambio a mitad de otra transición no da saltos.
func _transition(seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	if seconds <= 0.0:
		for property in _BLENDED:
			set(property, profile.get(property))
		return
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for property in _BLENDED:
		_tween.tween_property(self, NodePath(property), profile.get(property), seconds)


# ====================================================================================================
# Consultas de juego
# ====================================================================================================

func speed_multiplier(race_id: StringName = &"") -> float:
	return 1.0 if race_id in profile.speed_immune_races else profile.speed_multiplier


func healing_multiplier(race_id: StringName) -> float:
	return profile.healing_by_race.get(race_id, 1.0)


func enemy_damage_multiplier(element: StringName) -> float:
	return profile.enemy_damage_by_element.get(element, 1.0)


func duration_multiplier(element: StringName) -> float:
	return profile.duration_by_element.get(element, 1.0)


func reaction_multiplier(reaction: StringName) -> float:
	return profile.reaction_power.get(reaction, 1.0)


func symbiosis_multiplier() -> float:
	return profile.symbiosis_multiplier


func ether_echo_rate() -> float:
	return profile.ether_echo_rate


func vision_multiplier() -> float:
	return profile.vision_multiplier


## Para pruebas: -- --host --weather=storm
func _weather_from_arguments() -> WeatherType:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--weather="):
			var key := arg.trim_prefix("--weather=").to_upper()
			if WeatherType.has(key):
				return WeatherType[key]
	return WeatherType.CLEAR
