class_name DebrisField
extends Node2D
## Partículas con física de verdad en una vista cenital: cada trozo tiene posición en el suelo y altura (z), cae con
## gravedad, rebota, se frena y, si es sólido, se queda un rato en el suelo. Un solo nodo dibuja las de toda la partida.

const GROUP: StringName = &"debris_field"
const MAX_PARTICLES: int = 900
const GRAVITY: float = 520.0
const SHATTER_STEP: int = 2

## colors: tonos al azar. size: píxeles. gravity: 1 pesa, <0 flota. bounce: 0 no rebota. stay: s en el suelo.
## speed: empuje. up: impulso vertical. life: s en el aire (los que flotan). glow: brilla en la oscuridad.
const MATERIALS: Dictionary[StringName, Dictionary] = {
	&"moss": { "colors": ["#3b7158", "#56905f", "#7db56c", "#2b5a52"], "size": [1, 3], "bounce": 0.25, "stay": 2.5, "speed": 90.0, "up": 130.0 },
	&"bark": { "colors": ["#4b3843", "#63504f", "#806459", "#38293b"], "size": [2, 3], "bounce": 0.45, "stay": 3.5, "speed": 100.0, "up": 150.0 },
	&"quartz": { "colors": ["#b08cf4", "#ece0ff", "#7a55c8", "#9ff0f4", "#ffe07a"], "size": [2, 3], "bounce": 0.62, "stay": 2.4, "speed": 125.0, "up": 175.0, "glow": true },
	&"marble": { "colors": ["#e8dcd4", "#c4b4b4", "#8e7c88", "#d9a445"], "size": [2, 4], "bounce": 0.42, "stay": 3.0, "speed": 105.0, "up": 165.0 },
	&"ice": { "colors": ["#8ff5e4", "#d8fbff", "#5ab4d6", "#ffffff"], "size": [1, 3], "bounce": 0.6, "stay": 2.0, "speed": 120.0, "up": 150.0, "glow": true },
	&"stone": { "colors": ["#424a63", "#68748a", "#8a96a5"], "size": [2, 4], "bounce": 0.4, "stay": 3.0, "speed": 105.0, "up": 170.0 },
	&"sand": { "colors": ["#e5b979", "#f5d79a", "#c18a4e", "#fff0c4"], "size": [1, 3], "bounce": 0.1, "stay": 1.2, "speed": 95.0, "up": 150.0 },
	&"lava": { "colors": ["#ffb23c", "#f2701f", "#ffeb94", "#c9391a"], "size": [2, 3], "bounce": 0.15, "stay": 1.6, "speed": 95.0, "up": 180.0, "glow": true },
	&"ash": { "colors": ["#6a5c63", "#8f7f80", "#3a3039"], "size": [2, 4], "gravity": -0.03, "speed": 50.0, "up": 20.0, "life": 0.9, "drag": 3.0, "shrink": true },
	&"bronze": { "colors": ["#a4642d", "#d99a45", "#ffdf8c", "#6a3b22"], "size": [2, 3], "bounce": 0.55, "stay": 3.0, "speed": 110.0, "up": 160.0 },
	&"straw": { "colors": ["#e6c878", "#c79a4b", "#f4e2a4"], "size": [1, 2], "bounce": 0.2, "stay": 3.0, "speed": 80.0, "up": 120.0 },
	&"spore": { "colors": ["#f29bc8", "#ffd0e6", "#c25fa8"], "size": [1, 2], "gravity": -0.05, "speed": 60.0, "up": 26.0, "life": 1.1, "glow": true, "drag": 3.0 },
	&"spark": { "colors": ["#ffffff", "#fff2b8", "#ffd45e"], "size": [1, 2], "gravity": 0.35, "speed": 230.0, "up": 60.0, "life": 0.28, "glow": true, "drag": 5.0, "streak": true },
	&"ember": { "colors": ["#ffd45e", "#ff9a3d", "#ff5a3c"], "size": [1, 2], "gravity": -0.10, "speed": 70.0, "up": 40.0, "life": 0.8, "glow": true, "drag": 2.5 },
	&"frost": { "colors": ["#d8fbff", "#8ff5e4", "#ffffff"], "size": [1, 2], "gravity": 0.06, "speed": 70.0, "up": 30.0, "life": 0.8, "glow": true, "drag": 3.0 },
	&"ether": { "colors": ["#8ff5e4", "#7f6be0", "#d9ccff", "#5a48b8"], "size": [1, 2], "gravity": -0.08, "speed": 90.0, "up": 40.0, "life": 0.7, "glow": true, "drag": 3.5 },
	&"shadow": { "colors": ["#5a48b8", "#3a2f86", "#b968ec"], "size": [2, 3], "gravity": -0.06, "speed": 60.0, "up": 20.0, "life": 0.6, "drag": 3.0 },
	&"heal": { "colors": ["#8dffa0", "#d6ffd0", "#4fd884"], "size": [1, 2], "gravity": -0.10, "speed": 26.0, "up": 34.0, "life": 0.9, "glow": true, "drag": 2.0 },
	&"gold": { "colors": ["#ffc84a", "#ffe27a", "#fff6c8"], "size": [1, 2], "gravity": 0.7, "bounce": 0.4, "stay": 0.4, "speed": 80.0, "up": 170.0, "glow": true },
	&"blood": { "colors": ["#ff6b6b", "#c9324a", "#8f1d3a"], "size": [1, 2], "bounce": 0.0, "stay": 2.5, "speed": 90.0, "up": 100.0 },
	&"dust": { "colors": ["#c9bda6", "#a3957f", "#ddd3bf"], "size": [2, 4], "gravity": -0.02, "speed": 38.0, "up": 10.0, "life": 0.38, "drag": 4.0, "shrink": true },
	&"water": { "colors": ["#8ff5e4", "#5ab4d6", "#d8fbff"], "size": [1, 2], "bounce": 0.0, "stay": 0.1, "speed": 70.0, "up": 120.0 },
	&"steam": { "colors": ["#ffffff", "#d8e4ee", "#b7c6d6"], "size": [3, 5], "gravity": -0.05, "speed": 60.0, "up": 26.0, "life": 1.3, "drag": 2.5, "shrink": true },
	&"coral": { "colors": ["#e0607a", "#ff9a92", "#1f8290", "#ffd6c0"], "size": [2, 3], "bounce": 0.45, "stay": 3.0, "speed": 105.0, "up": 160.0 },
	&"bone": { "colors": ["#b8b0a0", "#ece4cc", "#827c78", "#8c1f2c"], "size": [2, 3], "bounce": 0.45, "stay": 3.2, "speed": 105.0, "up": 165.0 },
	&"thread": { "colors": ["#ff4a54", "#c4243c", "#ffc4b4", "#fff4e0"], "size": [1, 3], "gravity": 0.07, "speed": 110.0, "up": 70.0, "life": 1.5, "drag": 2.6, "glow": true, "streak": true },
	&"porcelain": { "colors": ["#fffaf0", "#e2d4da", "#aa98b4", "#d8a04c"], "size": [1, 4], "bounce": 0.5, "stay": 3.0, "speed": 120.0, "up": 170.0 },
	&"wax": { "colors": ["#f4dca0", "#fff6d4", "#c89858", "#ffb13d"], "size": [1, 3], "bounce": 0.05, "stay": 2.6, "speed": 75.0, "up": 110.0 },
	&"reed": { "colors": ["#8a9a5c", "#5c7048", "#c8c890", "#3c4c3c"], "size": [1, 3], "gravity": 0.2, "speed": 75.0, "up": 90.0, "life": 1.4, "drag": 2.0 },
	&"salt": { "colors": ["#effbff", "#c4e2ec", "#46b8b4", "#ffffff"], "size": [2, 3], "bounce": 0.5, "stay": 2.6, "speed": 115.0, "up": 170.0, "glow": true },
	&"leaf": { "colors": ["#56905f", "#7db56c", "#e0796b"], "size": [1, 2], "gravity": 0.12, "speed": 60.0, "up": 60.0, "life": 1.2, "drag": 2.5 },
}

class Bit:
	var at: Vector2
	var velocity: Vector2
	var z: float
	var vz: float
	var gravity: float
	var bounce: float
	var drag: float
	var size: float
	var color: Color
	var life: float
	var total: float
	var stay: float
	var grounded: bool
	var shrink: bool
	var streak: bool
	## Imán: el trozo vuela hacia este nodo (éter que se absorbe, curación).
	var target: Node2D

var _bits: Array[Bit] = []


static func of(context: Node) -> DebrisField:
	return context.get_tree().get_first_node_in_group(GROUP) as DebrisField if context.is_inside_tree() else null


func _ready() -> void:
	add_to_group(GROUP)


func count() -> int:
	return _bits.size()


## Salpica `amount` trozos desde `at`, a `height` px del suelo, sobre todo hacia `direction` (cero = todas partes).
func burst(at: Vector2, material: StringName, amount: int, direction: Vector2 = Vector2.ZERO, force: float = 1.0, height: float = 12.0) -> void:
	var data := MATERIALS[material]
	var colors: Array = data.colors
	for i in maxi(1, ceili(amount * lerpf(0.3, 1.0, Settings.density))):
		var angle := randf() * TAU
		if direction != Vector2.ZERO:
			angle = direction.angle() + randfn(0.0, 0.5)
		var bit := Bit.new()
		bit.at = at + Vector2.from_angle(randf() * TAU) * randf() * 4.0
		bit.velocity = Vector2.from_angle(angle) * float(data.speed) * randf_range(0.25, 1.15) * force
		bit.z = height * randf_range(0.6, 1.2)
		bit.vz = float(data.up) * randf_range(0.4, 1.1) * minf(force, 1.5)
		bit.gravity = GRAVITY * float(data.get("gravity", 1.0))
		bit.bounce = data.get("bounce", 0.0)
		bit.drag = data.get("drag", 0.6)
		bit.size = randi_range(data.size[0], data.size[1])
		bit.color = Color(colors.pick_random())
		bit.total = float(data.get("life", 3.0)) * randf_range(0.6, 1.2)
		bit.life = bit.total
		bit.stay = data.get("stay", 0.0)
		bit.shrink = data.get("shrink", false)
		bit.streak = data.get("streak", false)
		_push(bit)


## Trozos que nacen en un anillo y vuelan hacia `target`: robo de vida, éter absorbido, carga de un golpe.
func gather(target: Node2D, from: Vector2, material: StringName, amount: int, spread: float = 26.0) -> void:
	var colors: Array = MATERIALS[material].colors
	for i in amount:
		var bit := Bit.new()
		var side := Vector2.from_angle(randf() * TAU)
		bit.at = from + side * randf() * spread
		bit.velocity = side * randf_range(30.0, 90.0)
		bit.z = randf_range(6.0, 18.0)
		bit.size = randi_range(1, 2)
		bit.color = Color(colors.pick_random())
		bit.total = 0.9
		bit.life = 0.9
		bit.drag = 1.5
		bit.target = target
		_push(bit)


## Rompe un dibujo en sus propios píxeles: la muerte del enemigo. `small` es su hoja reducida (tools/characters/build_enemies.py
## y build_bosses.py): leer la grande desde la tarjeta gráfica daba tirones y llenaba la memoria. `cut`: esquina en la hoja
## reducida y tamaño real del dibujo. `offset`: de los pies a su esquina.
func shatter(ground: Vector2, small: Image, cut: Rect2i, offset: Vector2, flip: bool, direction: Vector2, force: float = 1.0, step: int = 3) -> void:
	if small == null:
		return
	if Settings.light:
		step *= 2
	for y in range(0, cut.size.y, step):
		for x in range(0, cut.size.x, step):
			var color := small.get_pixel(cut.position.x + x / SHATTER_STEP, cut.position.y + y / SHATTER_STEP)
			if color.a < 0.5 or _bits.size() >= _limit():
				continue
			var local := Vector2(x, y) + offset
			if flip:
				local.x = -local.x
			var bit := Bit.new()
			bit.at = ground + Vector2(local.x, randf_range(-3.0, 3.0))
			bit.z = maxf(0.0, -local.y)
			bit.velocity = (direction * randf_range(20.0, 130.0) + Vector2(local.x * 3.0, randf_range(-40.0, 40.0))) * force
			bit.vz = randf_range(20.0, 170.0) * force
			bit.gravity = GRAVITY
			bit.bounce = 0.35
			bit.drag = 0.8
			bit.size = randi_range(2, step)
			bit.color = color
			bit.total = 4.0
			bit.life = 4.0
			bit.stay = randf_range(0.6, 2.2)
			_push(bit)


func _limit() -> int:
	return [280, 560, MAX_PARTICLES][Settings.tier]


func _push(bit: Bit) -> void:
	if _bits.size() >= _limit():
		# Se recicla uno cualquiera: quitar el primero movería la lista entera.
		_bits[randi() % _bits.size()] = bit
		return
	_bits.append(bit)


func _process(delta: float) -> void:
	if _bits.is_empty():
		return
	for i in range(_bits.size() - 1, -1, -1):
		var bit := _bits[i]
		bit.life -= delta
		if bit.life <= 0.0 or not _step(bit, delta):
			_bits[i] = _bits[-1]
			_bits.pop_back()
	queue_redraw()


## Devuelve false cuando el trozo ya no debe existir.
func _step(bit: Bit, delta: float) -> bool:
	if bit.grounded:
		return true
	if bit.target != null:
		if not is_instance_valid(bit.target):
			bit.target = null
			return false
		var goal := bit.target.global_position
		bit.velocity = bit.velocity.lerp(bit.at.direction_to(goal) * 260.0, 1.0 - exp(-7.0 * delta))
		bit.at += bit.velocity * delta
		return bit.at.distance_squared_to(goal) > 36.0
	bit.velocity *= exp(-bit.drag * delta)
	bit.at += bit.velocity * delta
	bit.vz -= bit.gravity * delta
	bit.z += bit.vz * delta
	if bit.gravity > 0.0 and bit.z <= 0.0:
		bit.z = 0.0
		if bit.bounce > 0.0 and bit.vz < -45.0:
			bit.vz = -bit.vz * bit.bounce
			bit.velocity *= 0.6
		else:
			bit.grounded = true
			bit.total = maxf(bit.stay, 0.02)
			bit.life = bit.total
	return true


func _draw() -> void:
	# Lo que brilla no se oscurece con la tormenta: se deshace el tinte del CanvasModulate en el propio nodo.
	for bit in _bits:
		var fade := bit.life / bit.total
		var color := bit.color
		color.a *= clampf(fade * 2.5, 0.0, 1.0)
		var size := bit.size if not bit.shrink else maxf(1.0, bit.size * fade)
		var at := bit.at - Vector2(0.0, bit.z)
		if bit.gravity > 200.0 and bit.z > 2.0:
			draw_rect(Rect2(bit.at.floor(), Vector2(size, 1.0)), Color(0.03, 0.03, 0.08, 0.25 * color.a))
		if bit.streak and bit.velocity.length_squared() > 900.0:
			draw_line(at, at - bit.velocity * 0.035, color, 1.0)
		draw_rect(Rect2(at.floor(), Vector2(size, size)), color)
