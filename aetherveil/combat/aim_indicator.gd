class_name AimIndicator
extends Node2D
## Dibuja en el suelo por dónde irá y dónde caerá la habilidad que se está apuntando. Solo existe en la pantalla de quien
## apunta: no viaja por la red ni toca nada.

const DOTS: int = 11
const CANCEL := Color("#8a8598")

var _shape: AimSystem.Shape
var _cancelled: bool = false
var _age: float = 0.0


## Llamar cada fotograma mientras se apunta; null lo esconde.
func aim(shape: AimSystem.Shape, cancelled: bool = false) -> void:
	_shape = shape
	_cancelled = cancelled
	visible = shape != null
	if shape == null:
		_age = 0.0


func _process(delta: float) -> void:
	if _shape == null:
		return
	_age += delta
	# El tinte de la noche o la tormenta no apaga el aviso (igual que TelegraphedAttack).
	var tint := WeatherManager.tint * WeatherManager.ambient_tint
	modulate = Color(1.0 / maxf(tint.r, 0.1), 1.0 / maxf(tint.g, 0.1), 1.0 / maxf(tint.b, 0.1), minf(1.0, _age * 8.0))
	queue_redraw()


func _draw() -> void:
	if _shape == null:
		return
	var hot := not _shape.targets.is_empty() and not _cancelled
	var color := CANCEL if _cancelled else _shape.color
	var fill := Color(color, 0.12 if _cancelled else 0.30 if hot else 0.20)
	var edge := Color(color.lightened(0.35) if hot else color, 0.45 if _cancelled else 1.0 if hot else 0.8)
	var thick := 2.5 + sin(_age * 12.0) * 0.7 if hot else 1.5
	if _shape.reach > 0.0:
		_ring(_shape.origin, _shape.reach, Color(color, 0.16), 1.0)
	match _shape.kind:
		AimSystem.Kind.LOB: _lob(fill, edge, thick)
		AimSystem.Kind.LINE: _lines(fill, edge, thick)
		AimSystem.Kind.CONE: _cone(fill, edge, thick)
		AimSystem.Kind.SELF: _zone(_shape.origin, fill, edge, thick)
	if not _cancelled:
		for body in _shape.targets:
			if is_instance_valid(body):
				_target(body)


## Zona de caída: relleno, borde y cuatro muescas que giran.
func _zone(at: Vector2, fill: Color, edge: Color, thick: float) -> void:
	draw_circle(at, _shape.radius, fill)
	_ring(at, _shape.radius, edge, thick)
	for i in 4:
		var from := _age * 1.4 + TAU * i / 4.0
		draw_arc(at, _shape.radius - 5.0, from, from + 0.5, 8, Color(edge, edge.a * 0.6), 1.5)


func _lob(fill: Color, edge: Color, thick: float) -> void:
	_zone(_shape.at, fill, edge, thick)
	# Trayectoria: puntos que avanzan por una parábola del jugador al punto de caída.
	var from := _shape.origin - Vector2(0, 16)
	var arch := clampf(from.distance_to(_shape.at) * 0.45, 12.0, 70.0)
	var flow := fmod(_age * 1.6, 1.0)
	for i in DOTS:
		var u := (i + flow) / DOTS
		var spot := from.lerp(_shape.at, u) - Vector2(0, sin(u * PI) * arch)
		draw_circle(from.lerp(_shape.at, u) + Vector2(0, 16.0 * (1.0 - u)), 1.2, Color(0, 0, 0, 0.22))
		draw_circle(spot.round(), 1.3 + u * 1.2, Color(edge, edge.a * (0.45 + 0.55 * u)))
	draw_circle(_shape.at, 2.0, edge)


func _lines(fill: Color, edge: Color, thick: float) -> void:
	var half := _shape.width * 0.5
	for ray in _shape.rays:
		draw_set_transform(_shape.origin, _shape.angle + ray)
		var tip := minf(half + 6.0, _shape.length * 0.35)
		var arrow := PackedVector2Array([Vector2(8, -half), Vector2(_shape.length - tip, -half), Vector2(_shape.length, 0), Vector2(_shape.length - tip, half), Vector2(8, half)])
		if _shape.length > tip + 10.0:
			draw_colored_polygon(arrow, fill)
			arrow.append(arrow[0])
			draw_polyline(arrow, edge, thick)
		# Galones que corren hacia delante: la dirección se lee sin pensar.
		var step := 22.0
		var x := 12.0 + fmod(_age * 60.0, step)
		while x < _shape.length - tip:
			draw_polyline([Vector2(x - 4, -half * 0.5), Vector2(x + 2, 0), Vector2(x - 4, half * 0.5)], Color(edge, edge.a * 0.45), 1.0)
			x += step
	draw_set_transform(Vector2.ZERO)
	if _shape.radius > 0.0:
		_zone(_shape.at, Color(fill, fill.a * 0.6), Color(edge, edge.a * 0.8), thick)
	if _shape.dash:
		draw_arc(_shape.at, 9.0, 0, TAU, 18, edge, 1.5)
		draw_circle(_shape.at, 3.0, edge)


func _cone(fill: Color, edge: Color, thick: float) -> void:
	var half := deg_to_rad(_shape.degrees) * 0.5
	var points := PackedVector2Array([_shape.origin])
	for i in 25:
		points.append(_shape.origin + Vector2.from_angle(_shape.angle + lerpf(-half, half, i / 24.0)) * _shape.radius)
	draw_colored_polygon(points, fill)
	points.append(_shape.origin)
	draw_polyline(points, edge, thick)
	var sweep := fmod(_age * 1.5, 1.0)
	draw_arc(_shape.origin, _shape.radius * sweep, _shape.angle - half, _shape.angle + half, 20, Color(edge, edge.a * (1.0 - sweep) * 0.7), 1.5)


func _ring(at: Vector2, radius: float, color: Color, thick: float) -> void:
	draw_arc(at, radius, 0, TAU, 48, color, thick)


## Aro rojo bajo los pies de quien va a recibirlo.
func _target(body: Node2D) -> void:
	var enemy := body as Enemy
	var radius := (enemy.data.radius if enemy != null else 9.0) * 1.5 + 3.0 + sin(_age * 9.0)
	draw_set_transform(body.global_position, 0.0, Vector2(1, 0.55))
	for i in 4:
		var from := _age * 2.0 + TAU * i / 4.0
		draw_arc(Vector2.ZERO, radius, from, from + 1.1, 10, Color("#ff3a52"), 2.5)
	draw_set_transform(Vector2.ZERO)
