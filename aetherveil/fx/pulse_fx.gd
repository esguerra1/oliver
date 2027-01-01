class_name PulseFx
extends Node2D
## Efectos dibujados por código, en píxeles: anillos, columnas de luz, cruces de curación, escudos, grietas, chispazos.
## Pueden seguir a un personaje. Los crea Fx.

enum Kind { RING, DOTTED_RING, HEAL, LEVEL_UP, REVIVE, SHIELD, CRACKS, IMPACT_STAR, CONVERGE, TAUNT, BUFF, BEAM, SWIRL, SPLASH, GLYPH }

var kind: Kind = Kind.RING
var duration: float = 0.4
var radius: float = 30.0
var color: Color = Color.WHITE
var follow: Node2D
## Semilla: cada copia dibuja otras grietas y otras cruces.
var variant: float = 0.0
## Final de un BEAM, relativo al nodo.
var tip: Vector2 = Vector2.ZERO

## Hacia dónde empuja un IMPACT_STAR. Sin dirección, estalla por igual.
var aim: Vector2 = Vector2.ZERO

var _time: float = 0.0


func _ready() -> void:
	variant = randf() * 100.0


func _process(delta: float) -> void:
	_time += delta
	if _time >= duration:
		queue_free()
		return
	if follow != null:
		if is_instance_valid(follow):
			global_position = follow.global_position
		else:
			queue_free()
	queue_redraw()


func _draw() -> void:
	var t := clampf(_time / duration, 0.0, 1.0)
	var out := 1.0 - pow(1.0 - t, 3.0)
	var fade := 1.0 - t
	match kind:
		Kind.RING:
			_ellipse(radius * out, Color(color, fade), maxf(1.0, 4.0 * fade))
			_ellipse(radius * out * 0.82, Color(1, 1, 1, fade * 0.5), 1.0)
		Kind.DOTTED_RING:
			_dots(radius * out, 22, Color(color, 1.0 if t < 0.7 else fade * 3.0), 2.0)
		Kind.HEAL:
			_heal(t, fade)
		Kind.LEVEL_UP:
			_column(t, 15.0)
			for i in 3:
				var step := fposmod(t * 2.0 + i / 3.0, 1.0)
				_ellipse_at(Vector2(0, -step * 62.0), 20.0 * (1.0 - step * 0.4), Color(color, (1.0 - step) * minf(1.0, fade * 3.0)), 2.0)
			_dots(radius * out, 28, Color(color, fade), 2.0)
		Kind.REVIVE:
			_column(t, 11.0)
			for i in 8:
				var angle := TAU * i / 8.0 + t * 5.0
				var reach := 26.0 * (1.0 - t)
				_px(Vector2(cos(angle) * reach, sin(angle) * reach * 0.45 - 50.0 * t), Color(color, fade * 1.5), 3.0)
		Kind.SHIELD:
			_shield(t)
		Kind.CRACKS:
			_cracks(t)
		Kind.IMPACT_STAR:
			_star(t)
		Kind.CONVERGE:
			for i in 10:
				var angle := variant + TAU * i / 10.0
				var from := radius * (1.0 - t) + 4.0
				draw_line(_flat(angle, from), _flat(angle, from + 7.0 * (1.0 - t)), Color(color, 0.3 + 0.7 * t), 1.0)
			_ellipse(radius * (1.0 - t), Color(color, t), 1.0)
		Kind.TAUNT:
			for i in 3:
				var step := clampf(t * 1.8 - i * 0.22, 0.0, 1.0)
				if step > 0.0 and step < 1.0:
					_ellipse(radius * step, Color(color, 1.0 - step), 3.0 * (1.0 - step) + 1.0)
			_mark(Vector2(0, -58.0 - 6.0 * sin(minf(1.0, t * 5.0) * PI * 0.5)), Color(color, minf(1.0, fade * 4.0)))
		Kind.BUFF:
			for i in 6:
				var step := fposmod(t * 1.6 + i / 6.0, 1.0)
				var x := sin(variant + i * 2.4) * 11.0
				_chevron(Vector2(x, 2.0 - step * 44.0), Color(color, sin(step * PI) * minf(1.0, fade * 3.0)))
			_ellipse(14.0, Color(color, fade * 0.7), 1.0)
		Kind.BEAM:
			_beam(t)
		Kind.SWIRL:
			for arm in 3:
				for i in 14:
					var step := i / 14.0
					var angle := arm * TAU / 3.0 + t * 9.0 + step * 2.6
					_px(_flat(angle, radius * step * (1.0 - t * 0.7)), Color(color, fade * (0.35 + step * 0.65)), 2.0)
		Kind.SPLASH:
			for i in 12:
				var angle := variant + TAU * i / 12.0
				var reach := radius * out * (0.7 + 0.3 * sin(i * 5.3))
				var hop := sin(t * PI) * 12.0
				_px(_flat(angle, reach) - Vector2(0, hop), Color(color, fade * 1.4), 2.0)
		Kind.GLYPH:
			var spin := t * 1.4
			var show := minf(1.0, t * 5.0) * minf(1.0, fade * 4.0)
			_ellipse(radius, Color(color, show * 0.9), 1.0)
			_ellipse(radius * 0.72, Color(color, show * 0.6), 1.0)
			var points := PackedVector2Array()
			for i in 7:
				points.append(_flat(spin + TAU * i * 2.0 / 6.0 + (PI / 6.0 if i > 2 else 0.0), radius * 0.72))
			draw_polyline(points, Color(color, show * 0.7), 1.0)
			for i in 8:
				_px(_flat(-spin * 1.5 + TAU * i / 8.0, radius * 0.86), Color(1, 1, 1, show), 2.0)


# --- Piezas -----------------------------------------------------------------------------------------

## El suelo se ve casi de frente: los círculos planos se achatan un poco.
func _flat(angle: float, reach: float) -> Vector2:
	return Vector2(cos(angle), sin(angle) * 0.8) * reach


func _px(at: Vector2, tint: Color, size: float) -> void:
	draw_rect(Rect2(at.floor() - Vector2.ONE * floorf(size * 0.5), Vector2(size, size)), Color(tint, clampf(tint.a, 0.0, 1.0)))


func _ellipse(reach: float, tint: Color, wide: float) -> void:
	_ellipse_at(Vector2.ZERO, reach, tint, wide)


func _ellipse_at(center: Vector2, reach: float, tint: Color, wide: float) -> void:
	var points := PackedVector2Array()
	for i in 33:
		points.append(center + _flat(TAU * i / 32.0, reach))
	draw_polyline(points, Color(tint, clampf(tint.a, 0.0, 1.0)), wide)


func _dots(reach: float, amount: int, tint: Color, size: float) -> void:
	for i in amount:
		if i % 5 != 0:
			_px(_flat(TAU * i / amount + variant, reach), tint, size)


func _cross(at: Vector2, size: float, tint: Color) -> void:
	at = at.floor()
	draw_rect(Rect2(at - Vector2(1.0, size), Vector2(2.0, size * 2.0)), tint)
	draw_rect(Rect2(at - Vector2(size, 1.0), Vector2(size * 2.0, 2.0)), tint)


func _heal(t: float, fade: float) -> void:
	# Dos cintas de luz trepan en espiral y sueltan cruces.
	for ribbon in 2:
		for i in 16:
			var step := i / 16.0
			var up := clampf(t * 1.7 - step * 0.45, 0.0, 1.0)
			if up <= 0.0 or up >= 1.0:
				continue
			var angle := ribbon * PI + up * 9.0
			_px(Vector2(cos(angle) * 15.0, sin(angle) * 5.0 - up * 46.0), Color(color, (1.0 - step) * minf(1.0, fade * 3.0)), 2.0)
	for i in 5:
		var up := clampf(t * 1.5 - i * 0.12, 0.0, 1.0)
		if up > 0.0 and up < 1.0:
			_cross(Vector2(sin(variant + i * 2.1) * 14.0, -8.0 - up * 38.0), 3.0 if i % 2 == 0 else 2.0, Color(color.lightened(0.35), sin(up * PI)))
	_ellipse(18.0 * minf(1.0, t * 4.0), Color(color, fade * 0.8), 2.0)


func _column(t: float, wide: float) -> void:
	var open := sin(minf(1.0, t * 1.15) * PI)
	for band: Array in [[1.0, 0.22], [0.62, 0.35], [0.26, 0.8]]:
		var w := maxf(1.0, wide * band[0] * open)
		draw_rect(Rect2(-w, -170.0, w * 2.0, 172.0), Color(color.lerp(Color.WHITE, 1.0 - band[0]), band[1] * open))


func _shield(t: float) -> void:
	var pop := 1.0 + 0.35 * maxf(0.0, 1.0 - _time * 7.0)
	var blink := 1.0 if t < 0.8 else 0.45 + 0.55 * float(fmod(_time, 0.16) < 0.08)
	var points := PackedVector2Array()
	for i in 7:
		points.append(Vector2(cos(TAU * i / 6.0 + PI / 6.0) * 20.0, sin(TAU * i / 6.0 + PI / 6.0) * 27.0) * pop + Vector2(0, -22))
	draw_colored_polygon(points.slice(0, 6), Color(color, 0.13 * blink))
	draw_polyline(points, Color(color, 0.95 * blink), 2.0)
	# Un reflejo recorre el cristal.
	var glint := fposmod(_time * 0.9, 1.6)
	if glint < 1.0:
		var x := lerpf(-15.0, 15.0, glint)
		draw_line(Vector2(x - 4.0, -36.0), Vector2(x + 3.0, -10.0), Color(1, 1, 1, 0.6 * blink), 2.0)


func _cracks(t: float) -> void:
	var tint := Color(0.05, 0.04, 0.10, 0.75 * minf(1.0, (1.0 - t) * 2.0))
	var hot := Color(color, maxf(0.0, 1.0 - t * 2.2))
	for i in 9:
		var angle := variant + TAU * i / 9.0 + sin(variant * 3.0 + i) * 0.3
		var reach := radius * minf(1.0, _time * 11.0) * (0.55 + 0.45 * absf(sin(variant + i * 4.7)))
		var at := Vector2.ZERO
		for part in 4:
			var bend := sin(variant * 7.0 + i * 3.1 + part * 5.0) * 0.55
			var next := at + _flat(angle + bend, reach / 4.0)
			draw_line(at, next, tint, 3.0 - part * 0.6)
			if hot.a > 0.0:
				draw_line(at, next, hot, 1.0)
			at = next


## Destello de golpe: puntas macizas que salen de una vez y se afilan a saltos. Con dirección, la punta larga dice hacia dónde fue.
func _star(t: float) -> void:
	var step := SlashArc.stepped(t)
	var sharp := 1.0 - step * 0.8
	var lead := aim.angle() if aim != Vector2.ZERO else variant
	var longs := [1.45, 0.45, 0.8, 0.4, 0.6, 0.4, 0.8, 0.45] if aim != Vector2.ZERO else [1.0, 0.45, 1.0, 0.45, 1.0, 0.45, 1.0, 0.45]
	for pass_ in 2:
		# Primero el color; encima, el corazón claro, que se apaga antes.
		if pass_ == 1 and step >= 0.5:
			return
		for i in 8:
			var way := Vector2.from_angle(lead + TAU * i / 8.0)
			var long: float = radius * longs[i] * (1.0 if pass_ == 0 else 0.6)
			var wide := maxf(0.8, radius * 0.17 * sharp * (1.0 if pass_ == 0 else 0.6))
			var near := long * step * 0.9
			draw_colored_polygon(PackedVector2Array([way * near, way * lerpf(near, long, 0.3) + way.orthogonal() * wide, way * long, way * lerpf(near, long, 0.3) - way.orthogonal() * wide]),
				color if pass_ == 0 else color.lerp(Color.WHITE, 0.8))


func _mark(at: Vector2, tint: Color) -> void:
	draw_rect(Rect2(at + Vector2(-3, -9), Vector2(6, 11)), Color(0.08, 0.05, 0.12, tint.a))
	draw_rect(Rect2(at + Vector2(-3, 4), Vector2(6, 5)), Color(0.08, 0.05, 0.12, tint.a))
	draw_rect(Rect2(at + Vector2(-2, -8), Vector2(4, 9)), tint)
	draw_rect(Rect2(at + Vector2(-2, 5), Vector2(4, 3)), tint)


func _chevron(at: Vector2, tint: Color) -> void:
	at = at.floor()
	for i in 3:
		draw_rect(Rect2(at + Vector2(-i - 1, i), Vector2(2, 2)), tint)
		draw_rect(Rect2(at + Vector2(i, i), Vector2(2, 2)), tint)


func _beam(t: float) -> void:
	var points := PackedVector2Array()
	var side := tip.orthogonal().normalized()
	for i in 13:
		var step := i / 12.0
		var sway := sin(step * 9.0 + _time * 18.0) * 5.0 * sin(step * PI) + randf_range(-1.0, 1.0)
		points.append(tip * step + side * sway)
	draw_polyline(points, Color(color, 0.45 * (1.0 - t)), 5.0)
	draw_polyline(points, Color(color.lightened(0.5), 1.0 - t), 2.0)
