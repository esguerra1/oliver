class_name AimSystem
extends RefCounted
## Traduce «esta habilidad, apuntada aquí» a la forma exacta que tendrá en el suelo. No decide daño ni la lanza: lo usan el
## indicador (AimIndicator) y los controles, y sale de los mismos datos que el golpe, así nunca engaña.

enum Kind { LOB, LINE, CONE, SELF }

const HEAL := Color("#7bf08c")
const ATTACK := Color("#bff6ff")
const SPORE := Color("#b8f07a")
const ULTIMATE := Color("#ffd45e")

## Lo que dibuja AimIndicator.
class Shape:
	var kind: Kind = Kind.SELF
	var color: Color = ATTACK
	var origin: Vector2
	## Punto de caída (LOB, CONE y golpes a distancia) o final de la carga.
	var at: Vector2
	var angle: float = 0.0
	var radius: float = 0.0
	var length: float = 0.0
	var width: float = 0.0
	var degrees: float = 0.0
	## Rayos de un abanico, en radianes respecto de `angle`.
	var rays: Array[float] = [0.0]
	## Alcance máximo, para el aro tenue. 0 = no se dibuja.
	var reach: float = 0.0
	var dash: bool = false
	var targets: Array[Node2D] = []


## Alcance útil al arrastrar: a dónde llega el dedo en el borde de su recorrido.
static func reach_of(skill: SkillData) -> float:
	return skill.cast_range if skill.cast_range > 0.0 else 90.0


static func shape(player: PlayerController, slot: WeaponData.Slot, point: Vector2) -> Shape:
	var skill := player.get_skill(player.current_weapon(), slot, player.is_focused()) as AreaSkill
	if skill == null:
		return null
	var base := skill.telegraph if skill.combo.is_empty() else skill.combo[0]
	var grow := 1.0 + player.stat(&"area")
	var out := Shape.new()
	out.origin = player.global_position
	out.at = skill.pick_target(player, out.origin + (point - out.origin).limit_length(maxf(skill.cast_range, 1.0)))
	out.angle = out.origin.angle_to_point(point)
	out.dash = skill.motion == AreaSkill.Motion.DASH
	var largest := 1.0 + maxf(0.0, skill.grow) * (skill.repeats - 1)
	if out.dash or base.shape == TelegraphParams.Shape.LINE:
		out.kind = Kind.LINE
		out.width = (base.width if base.shape == TelegraphParams.Shape.LINE else base.radius * 2.0) * grow
		out.length = base.length if base.shape == TelegraphParams.Shape.LINE else out.origin.distance_to(out.at)
		out.radius = base.radius * grow if base.shape != TelegraphParams.Shape.LINE else 0.0
		if skill.fan > 0.0 and skill.repeats > 1:
			out.rays.clear()
			for i in skill.repeats:
				out.rays.append(deg_to_rad(skill.fan) * (i - (skill.repeats - 1) * 0.5))
	elif base.shape == TelegraphParams.Shape.CONE:
		out.kind = Kind.CONE
		out.radius = base.radius * grow
		out.degrees = base.angle_degrees
	elif skill.cast_range > 0.0:
		out.kind = Kind.LOB
		out.radius = maxf(base.radius * grow * largest + skill.scatter, skill.support_radius)
		out.reach = skill.cast_range
	else:
		out.kind = Kind.SELF
		out.radius = maxf(base.radius * grow * largest, skill.support_radius)
		out.at = out.origin
	var weapon_color := player.current_weapon().color.lerp(ATTACK, 0.55)
	out.color = ULTIMATE if slot == WeaponData.Slot.ULTIMATE else HEAL if skill.heal > 0.0 else weapon_color
	_mark(player, out)
	return out


## Dónde cae un frasco lanzado hacia ese punto.
static func throw_spot(player: PlayerController, id: StringName, point: Vector2) -> Vector2:
	return player.global_position + (point - player.global_position).limit_length(ItemDB.CONSUMABLES[id].throw.range)


static func throw_shape(player: PlayerController, id: StringName, point: Vector2) -> Shape:
	var out := Shape.new()
	out.kind = Kind.LOB
	out.origin = player.global_position
	out.at = throw_spot(player, id, point)
	out.angle = out.origin.angle_to_point(point)
	out.radius = ItemDB.CONSUMABLES[id].throw.radius
	out.reach = ItemDB.CONSUMABLES[id].throw.range
	out.color = SPORE
	_mark(player, out)
	return out


## A quién alcanzaría ahora mismo.
static func _mark(player: PlayerController, out: Shape) -> void:
	for node in player.get_tree().get_nodes_in_group(&"enemies"):
		var body := node as Node2D
		var enemy := body as Enemy
		if body == null or (enemy != null and (not enemy.is_alive() or enemy.buried())):
			continue
		if touches(out, body.global_position, enemy.data.radius if enemy != null else 8.0):
			out.targets.append(body)


static func touches(out: Shape, spot: Vector2, body: float) -> bool:
	match out.kind:
		Kind.LINE:
			for ray in out.rays:
				var local := (spot - out.origin).rotated(-out.angle - ray)
				if local.x > -body and local.x < out.length + body and absf(local.y) < out.width * 0.5 + body:
					return true
			return out.radius > 0.0 and spot.distance_to(out.at) < out.radius + body
		Kind.CONE:
			var gap := spot - out.origin
			return gap.length() < out.radius + body and absf(angle_difference(gap.angle(), out.angle)) <= deg_to_rad(out.degrees) * 0.5 + 0.12
	return spot.distance_to(out.at) < out.radius + body
