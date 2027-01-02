class_name TelegraphedAttack
extends Node2D
## Indicador en el suelo que crece durante el aviso (windup) y golpea al llenarse.
##
## Sirve para jefes, enemigos y habilidades de área. Uso local:
##     var attack := TelegraphedAttack.spawn(self, params)
##     attack.impacted.connect(_on_impact)
##
## En red: cada peer crea su propia copia (el jefe la reparte con un RPC y params.to_dict()) y nada
## se sincroniza cuadro a cuadro. En el impacto todos buscan objetivos, pero cada objetivo solo
## recibe el golpe en el peer que tiene su autoridad:
##   - Jugador: decide su propio cliente. Lo que esquivas en tu pantalla cuenta como esquivado.
##   - Enemigo: decide el servidor.

## targets: todos los cuerpos dentro de la zona, en este peer.
signal impacted(targets: Array[Node2D])
signal cancelled

const FX_LAYER_GROUP: StringName = &"fx_layer"
const MAX_TARGETS: int = 64
const FLASH_TIME: float = 0.18
const WARN_FLASH: float = 0.09
const ARC_POINTS: int = 40
## El borde de lo que lanzan los enemigos va por encima de cualquier efecto de los jugadores (FxOver está en 5).
const RIM_Z: int = 6
## El fogonazo, ahí arriba, es más suave: no puede tapar a quien tiene que esquivar.
const RIM_FLASH: float = 0.22

var params: TelegraphParams
## Si se indica, la zona acompaña a este nodo hasta el impacto (giros, cargas).
var follow: Node2D

var _elapsed: float = 0.0
var _resolved: bool = false
var _rim: Node2D


## Crea el ataque en la capa de efectos (grupo "fx_layer"), que se dibuja por debajo de los personajes.
static func spawn(context: Node, attack_params: TelegraphParams) -> TelegraphedAttack:
	var attack := TelegraphedAttack.new()
	attack.params = attack_params
	attack.position = attack_params.position
	attack.rotation = attack_params.rotation
	var layer := context.get_tree().get_first_node_in_group(FX_LAYER_GROUP)
	assert(layer != null, "Falta un nodo en el grupo 'fx_layer'.")
	layer.add_child(attack)
	if attack_params.source_peer != 0:
		layer.move_child(attack, 0) # lo de los enemigos se lee por encima
	return attack


## 0 al aparecer, 1 en el impacto.
func progress() -> float:
	return 1.0 if params.windup <= 0.0 else clampf(_elapsed / params.windup, 0.0, 1.0)


## Corta el ataque antes del impacto (jefe interrumpido o muerto).
func cancel() -> void:
	if _resolved:
		return
	_resolved = true
	cancelled.emit()
	queue_free()


func _ready() -> void:
	if params.source_peer == 0 and params.show_area:
		_rim = Node2D.new()
		_rim.z_index = RIM_Z
		_rim.draw.connect(_draw_rim)
		add_child(_rim)
	_cancel_ambient_tint()


func _physics_process(delta: float) -> void:
	_cancel_ambient_tint()
	_elapsed += delta
	if follow != null and is_instance_valid(follow) and not _resolved:
		position = follow.global_position
		params.position = position
	if not _resolved and _elapsed >= params.windup:
		_resolve()
	elif _resolved and _elapsed >= params.windup + FLASH_TIME:
		queue_free()
	queue_redraw()
	if _rim != null:
		_rim.queue_redraw()


func _resolve() -> void:
	_resolved = true
	var targets := _find_targets()
	var hit := params.to_hit()
	for target in targets:
		if target.is_multiplayer_authority() and target.has_method(&"receive_hit"):
			target.call(&"receive_hit", hit)
		# Reacción inmediata en todas las pantallas; la vida y los números llegan del servidor.
		if target.has_method(&"preview_hit"):
			target.call(&"preview_hit", hit)
	if params.fx != &"":
		Fx.as_caster(params.source_peer, func() -> void: Fx.impact(self, params.fx, global_position, params.radius, rotation, params.length))
	if params.source_peer != 0 or params.damage >= 20.0:
		get_tree().call_group(WorldProp.REACTIVE_GROUP, &"react_to", self) # cajas y vasijas
		var map := GameMap.of(self)
		if map != null:
			map.ruffle(self)
	impacted.emit(targets)


## ¿Toca la zona un punto con cierto radio? Para lo que no tiene cuerpo físico: arbustos, cajas.
func covers(at: Vector2, reach: float) -> bool:
	var local := to_local(at)
	if params.shape == TelegraphParams.Shape.LINE:
		return local.x > -reach and local.x < params.length + reach and absf(local.y) < params.width * 0.5 + reach
	if local.length() > params.radius + reach:
		return false
	if params.inner > 0.0 and local.length() < params.inner - reach:
		return false
	return params.shape == TelegraphParams.Shape.CIRCLE or absf(local.angle()) <= deg_to_rad(params.angle_degrees) * 0.5 + 0.2


func _find_targets() -> Array[Node2D]:
	var query := PhysicsShapeQueryParameters2D.new()
	query.collision_mask = params.target_mask
	query.transform = global_transform
	if params.shape == TelegraphParams.Shape.LINE:
		var box := RectangleShape2D.new()
		box.size = Vector2(params.length, params.width)
		query.shape = box
		query.transform = global_transform.translated_local(Vector2(params.length * 0.5, 0.0))
	else:
		var circle := CircleShape2D.new()
		circle.radius = params.radius
		query.shape = circle

	var targets: Array[Node2D] = []
	for result in get_world_2d().direct_space_state.intersect_shape(query, MAX_TARGETS):
		var body := result.collider as Node2D
		if body != null and body not in targets and _inside_cone(body):
			targets.append(body)
	return targets


func _inside_cone(body: Node2D) -> bool:
	if params.inner > 0.0:
		# En un anillo cuentan los pies: pisar el hueco es estar a salvo.
		var gap := to_local(body.global_position).length()
		return gap >= params.inner and gap <= params.radius
	if params.shape != TelegraphParams.Shape.CONE:
		return true
	var local := to_local(body.global_position)
	return local.length() < 4.0 or absf(local.angle()) <= deg_to_rad(params.angle_degrees) * 0.5


## Deshace el tinte del CanvasModulate: el aviso conserva su color con tormenta o de noche.
func _cancel_ambient_tint() -> void:
	var tint := WeatherManager.tint * WeatherManager.ambient_tint
	modulate = Color(1.0 / maxf(tint.r, 0.1), 1.0 / maxf(tint.g, 0.1), 1.0 / maxf(tint.b, 0.1), Fx.presence(self, params.source_peer))


# --- Dibujo -----------------------------------------------------------------------------------------

func _draw() -> void:
	if not params.show_area:
		return
	if _resolved:
		var fade := 1.0 - clampf((_elapsed - params.windup) / FLASH_TIME, 0.0, 1.0)
		_draw_shape(1.0, Color(1.0, 0.95, 0.85, 0.75 * fade))
		return
	var fill := progress()
	# Base tenue con la zona completa, relleno que crece y un borde que parpadea al final.
	_draw_shape(1.0, Color(params.color, 0.16))
	_draw_shape(fill, Color(params.color, 0.26 + 0.24 * fill))
	# Justo antes de caer, un fogonazo blanco: ahora.
	if _about_to_land():
		_draw_shape(1.0, Color(1, 1, 1, 0.62))
	if _rim == null:
		_draw_outline(self, _edge_color())


## Lo que no puede taparse: hasta dónde llega el golpe y cuándo cae.
func _draw_rim() -> void:
	if _resolved:
		return
	if _about_to_land():
		_draw_shape(1.0, Color(1, 1, 1, RIM_FLASH), _rim)
	_draw_outline(_rim, _edge_color())


func _about_to_land() -> bool:
	return params.source_peer == 0 and params.windup - _elapsed < WARN_FLASH and CharacterVisual.flashes


func _edge_color() -> Color:
	return Color.WHITE if progress() > 0.75 and fmod(_elapsed, 0.12) < 0.06 else Color(params.color, 0.95)


func _draw_shape(amount: float, color: Color, canvas: CanvasItem = self) -> void:
	if amount <= 0.0:
		return
	match params.shape:
		TelegraphParams.Shape.CIRCLE:
			if params.inner > 0.0:
				var band := (params.radius - params.inner) * amount
				canvas.draw_arc(Vector2.ZERO, params.inner + band * 0.5, 0.0, TAU, ARC_POINTS, color, band)
			else:
				canvas.draw_circle(Vector2.ZERO, params.radius * amount, color)
		TelegraphParams.Shape.LINE:
			canvas.draw_rect(Rect2(0.0, -params.width * 0.5, params.length * amount, params.width), color)
		TelegraphParams.Shape.CONE:
			canvas.draw_colored_polygon(_cone_points(params.radius * amount), color)


func _draw_outline(canvas: CanvasItem, color: Color) -> void:
	match params.shape:
		TelegraphParams.Shape.CIRCLE:
			canvas.draw_arc(Vector2.ZERO, params.radius, 0.0, TAU, ARC_POINTS, color, 1.0)
			if params.inner > 0.0:
				canvas.draw_arc(Vector2.ZERO, params.inner, 0.0, TAU, ARC_POINTS, color, 1.0)
		TelegraphParams.Shape.LINE:
			canvas.draw_rect(Rect2(0.0, -params.width * 0.5, params.length, params.width), color, false, 1.0)
		TelegraphParams.Shape.CONE:
			var points := _cone_points(params.radius)
			points.append(points[0])
			canvas.draw_polyline(points, color, 1.0)


func _cone_points(reach: float) -> PackedVector2Array:
	var half := deg_to_rad(params.angle_degrees) * 0.5
	var points := PackedVector2Array([Vector2.ZERO])
	for i in ARC_POINTS + 1:
		points.append(Vector2.from_angle(lerpf(-half, half, float(i) / ARC_POINTS)) * reach)
	return points
