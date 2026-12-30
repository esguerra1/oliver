class_name Arena
extends Node2D
## Partida en curso: une el mapa, los efectos, los personajes y el clima.

@onready var map: GameMap = $Map
@onready var spawner: PlayerSpawner = $PlayerSpawner


func _ready() -> void:
	spawner.local_player_spawned.connect(func(player: PlayerController) -> void: map.limit_camera(player.camera))
