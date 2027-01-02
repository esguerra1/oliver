class_name MapEvents
extends Node2D
## El terreno también juega: cada incursión tiene un fenómeno propio que estalla de vez en cuando (Biomes.ALL[...].event).
## Siempre avisa, y hiere igual a jugadores y a enemigos: llevarlos a la zona es una buena jugada.
## Decide el servidor; el resto llega por AttackRelay y por los avisos de aquí.

const FIRST: float = 28.0
const EVERY := Vector2(34.0, 52.0)
## Nombre y color del aviso de cada fenómeno.
const NAMES: Dictionary[StringName, Array] = {
	&"bloom": ["¡Florecen las esporas!", Color("#f29bc8")], &"eruption": ["¡La tierra entra en erupción!", Color("#ff9a3d")],
	&"devils": ["¡Remolinos de arena!", Color("#ffd98a")], &"tide": ["¡Sube la marea!", Color("#7fe6f5")], &"prisms": ["¡Caen prismas del cielo!", Color("#c9a0ff")],
	&"noon": ["¡Dan las doce: fuera del sol!", Color("#ffd76a")], &"names": ["¡Alguien te llama desde abajo!", Color("#ff9cc4")],
	&"avalanche": ["¡Alud! Busca el hueco", Color("#aadcee")], &"stitch": ["¡El mundo se cose!", Color("#f0604c")],
}
const BOTH: int = PhysicsLayers.PLAYERS | PhysicsLayers.ENEMIES

var _left: float = FIRST
@onready var _run: RunDirector = get_node(^"../Run")


func reset() -> void:
	_left = FIRST
	for node in get_children():
		node.queue_free()


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or not _run.active or not _run.spawning or _run.dreaming() or _run.won or _run.boss != null or RitualArena.of(self).busy():
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = randf_range(EVERY.x, EVERY.y) * (1.0 - 0.08 * _run.echo_level()) * (0.5 if _run.has_mod(&"unrest") else 1.0)
	var players := get_tree().get_nodes_in_group(&"players").filter(func(player: PlayerController) -> bool: return player.life_state == PlayerController.LifeState.ALIVE)
	if not players.is_empty():
		play(_run.biome.get("event", &"bloom"), (players.pick_random() as Node2D).global_position)


## Servidor. También lo llaman las pruebas y las Grietas.
func play(event: StringName, at: Vector2) -> void:
	_announce.rpc(event)
	match event:
		&"bloom":
			# Una mancha que se abre desde el centro hacia fuera.
			for i in 11:
				var spot := at + Vector2.from_angle(i * 2.4) * (26.0 * sqrt(float(i)) + (0.0 if i == 0 else 24.0))
				strike(TelegraphParams.Shape.CIRCLE, spot, 1.6 + 0.16 * i, 15.0, { "radius": 30.0, "fx": &"spore", "element": &"spore", "color": Color("#ff6fae"), "knockback": 90.0 })
		&"eruption":
			for i in 12:
				var spot := at + Vector2.from_angle(randf() * TAU) * randf_range(0.0 if i < 2 else 46.0, 190.0)
				var wait := 1.6 + 0.2 * i
				strike(TelegraphParams.Shape.CIRCLE, spot, wait, 20.0, { "radius": 28.0, "fx": &"geyser", "element": &"fire", "color": Color("#ff2f55"), "knockback": 150.0 })
				AttackRelay.of(self).bolt(spot + Vector2(randf_range(-90, 90), -230), spot, wait, Color("#ff9a3d"), 30.0, &"lava")
		&"devils":
			for i in 3:
				var side := 1.0 if i % 2 == 0 else -1.0
				_devil.rpc(at + Vector2(-230.0 * side, -80.0 + 80.0 * i), Vector2(64.0 * side, randf_range(-12.0, 12.0)), 7.5)
		&"prisms":
			# Cuatro prismas se clavan alrededor y luego se unen con rayos: lo seguro es salir del cuadro o pegarse al centro.
			var turn := randf() * TAU
			var corners: Array[Vector2] = []
			for i in 4:
				corners.append(at + Vector2.from_angle(turn + TAU * i / 4.0) * randf_range(84.0, 112.0))
				strike(TelegraphParams.Shape.CIRCLE, corners[i], 1.5 + 0.15 * i, 20.0, { "radius": 30.0, "fx": &"shard", "color": Color("#ff2448"), "knockback": 160.0 })
				AttackRelay.of(self).bolt(corners[i] + Vector2(60, -230), corners[i], 1.5 + 0.15 * i, Color("#c9a0ff"), 20.0, &"quartz")
			for i in 4:
				var way := corners[(i + 1) % 4] - corners[i]
				strike(TelegraphParams.Shape.LINE, corners[i], 3.0, 18.0, { "length": way.length(), "width": 20.0, "rotation": way.angle(), "fx": &"prism_line", "element": &"prismatic", "color": Color("#ff2448") })
		&"noon":
			# La aguja de un reloj gira sobre la plaza: doce horas, una detrás de otra. Se anda con ella, no contra ella.
			var from := randf() * TAU
			for hour in 12:
				strike(TelegraphParams.Shape.LINE, at, 1.5 + 0.26 * hour, 19.0, { "length": 210.0, "width": 30.0, "rotation": from + TAU * hour / 12.0, "fx": &"prism_line", "element": &"fire", "color": Color("#ff5a3c"), "knockback": 120.0 })
		&"names":
			# Manos que buscan a cada uno donde estaba hace un momento: quien se queda quieto, se queda.
			for player: PlayerController in get_tree().get_nodes_in_group(&"players"):
				for step in 5:
					get_tree().create_timer(0.55 * step).timeout.connect(_hand.bind(player.peer_id))
		&"avalanche":
			# Dos frentes que bajan de la montaña, cada uno con su hueco en otro sitio.
			var open := randi_range(0, 2)
			for front in 2:
				for lane in 7:
					if lane == open + 3 * front or lane == open + 3 * front + 1:
						continue
					strike(TelegraphParams.Shape.LINE, at + Vector2(-180.0 + 60.0 * lane, -210.0), 1.8 + 1.5 * front, 20.0, { "length": 400.0, "width": 54.0, "rotation": PI / 2.0, "fx": &"glacier", "element": &"ice", "color": Color("#ff3a4c"), "knockback": 230.0 })
		&"stitch":
			# Un punto de cruz enorme: primero un lado, luego el otro.
			var lean := randf_range(-0.25, 0.25)
			for side in 2:
				for row in 3:
					var way := Vector2.from_angle(lean + PI / 4.0 + side * PI / 2.0)
					strike(TelegraphParams.Shape.LINE, at - way * 210.0 + way.orthogonal() * (row - 1) * 92.0, 1.5 + 1.1 * side + 0.16 * row, 20.0, { "length": 420.0, "width": 26.0, "rotation": way.angle(), "fx": &"needles", "color": Color("#ff3a3a"), "knockback": 140.0 })
		&"tide":
			# Tres olas que cruzan la zona, con un hueco cada una.
			var way := -1.0 if randf() < 0.5 else 1.0
			for wave in 3:
				var gap := randi_range(1, 4)
				for lane in 6:
					if lane == gap or lane == gap - 1:
						continue
					strike(TelegraphParams.Shape.LINE, at + Vector2(-190.0 * way, -125.0 + 50.0 * lane), 1.7 + 1.1 * wave, 17.0, { "length": 380.0, "width": 44.0,
							"rotation": 0.0 if way > 0.0 else PI, "fx": &"water_line", "element": &"water", "color": Color("#ff4f72"), "knockback": 240.0 })


func _hand(peer: int) -> void:
	var player := PlayerController.find(self, peer)
	if player != null and player.life_state == PlayerController.LifeState.ALIVE and not _run.won and _run.boss == null:
		strike(TelegraphParams.Shape.CIRCLE, player.global_position, 1.15, 17.0, { "radius": 32.0, "fx": &"roots", "element": &"water", "color": Color("#ff4f72"), "stun": 0.5 })


## Servidor: una zona avisada que hiere a los dos bandos.
func strike(shape: TelegraphParams.Shape, at: Vector2, windup: float, damage: float, options: Dictionary) -> void:
	var hard: Dictionary = Biomes.DIFFICULTIES[_run.difficulty]
	var params := EnemyAttack.make(shape, windup, damage * float(hard.damage), options).params
	params.position = at
	params.target_mask = BOTH
	params.damage_type = HitInfo.DamageType.ELEMENTAL
	AttackRelay.of(self).fire(params)


@rpc("authority", "call_local", "reliable")
func _announce(event: StringName) -> void:
	if not NAMES.has(event):
		return
	get_tree().call_group(&"service_listener", &"warn", NAMES[event][0], NAMES[event][1])
	CameraShake.shake(self, 0.3)
	Sfx.play(&"warn", -2.0)
	Sfx.play(&"rumble")


@rpc("authority", "call_local", "reliable")
func _devil(at: Vector2, speed: Vector2, seconds: float) -> void:
	var devil := DustDevil.new()
	devil.position = at
	devil.speed = speed
	devil.left = clampf(seconds, 1.0, 12.0)
	add_child(devil)
