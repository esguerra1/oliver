class_name AreaSkill
extends SkillData
## Habilidad por piezas: una zona de golpe a la que se le añaden movimiento, repeticiones, apoyo y terreno elemental.
## Casi todas las habilidades son un .tres de esta clase con otras opciones.

enum Motion { NONE, LEAP, DASH }

@export var telegraph: TelegraphParams
## Pasos de un ataque básico encadenado. Vacío = siempre `telegraph`.
@export var combo: Array[TelegraphParams] = []

@export_group("Animación")
## Clip de CharacterVisual. En un combo se elige según el paso.
@export var action: StringName = &"cast"
@export var action_speed: float = 1.0
## Clips propios para cada paso del combo. Vacío = los tajos de siempre.
@export var combo_clips: Array[StringName] = []
## Un tajo en media luna acompaña al golpe.
@export var slash: bool = false
## Un proyectil vuela hasta el objetivo durante el aviso.
@export var bolt: bool = false
@export var bolt_arch: float = 0.0
@export var bolt_material: StringName = &"ether"
@export var sound: StringName = &"swing"

@export_group("Movimiento")
@export var motion: Motion = Motion.NONE
@export var leap_height: float = 46.0
## Paso adelante de cada golpe básico (px/s).
@export var step_force: float = 0.0

@export_group("Repetición")
@export var repeats: int = 1
@export var interval: float = 0.12
## Radio en el que caen al azar los golpes repetidos.
@export var scatter: float = 0.0
@export var follows_caster: bool = false
## Grados entre un golpe repetido y el siguiente, en abanico.
@export var fan: float = 0.0
## Cuánto crece cada golpe repetido respecto del primero (0.5 = +50%).
@export var grow: float = 0.0

@export_group("Apoyo")
@export var heal: float = 0.0
@export var shield: float = 0.0
@export var shield_time: float = 5.0
@export var support_radius: float = 0.0
@export var taunt_time: float = 0.0
## Levanta también a los aliados caídos.
@export var revives: bool = false
## Hongos que se plantan y disparan solos.
@export var sprouts: int = 0
## Segundos invisible para los enemigos.
@export var veil_time: float = 0.0
@export var sure_crit: bool = false
## Aparece a la espalda del enemigo más cercano al punto elegido.
@export var seek: bool = false

## Carga de Ultimate de regalo si el primer golpe acierta a alguien.
@export var ultimate_gain: float = 0.0

@export_group("Terreno")
@export var zone_element: StringName = &""
@export var zone_time: float = 0.0
@export var zone_radius: float = 50.0
## El terreno se reparte por el camino recorrido.
@export var trail_zones: int = 0

const COMBO_ACTIONS: Array[StringName] = [&"attack", &"attack_b", &"attack_c"]


func steps() -> int:
	return maxi(3, combo.size())


func pick_target(caster: PlayerController, target: Vector2) -> Vector2:
	if not seek:
		return target
	var best: Enemy = null
	var closest := 95.0
	for node in caster.get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and enemy.is_alive() and enemy.global_position.distance_to(target) < closest \
				and enemy.global_position.distance_to(caster.global_position) < cast_range + 30.0:
			closest = enemy.global_position.distance_to(target)
			best = enemy
	if best == null:
		return target
	return best.global_position + caster.global_position.direction_to(best.global_position) * (best.data.radius + 14.0)


func execute(caster: PlayerController, origin: Vector2, target: Vector2, cast: SkillCast) -> void:
	var base := telegraph if combo.is_empty() else combo[cast.step % combo.size()]
	var angle := origin.angle_to_point(target)
	_animate(caster, base, angle, origin, target, cast)
	if motion == Motion.LEAP:
		caster.begin_leap(target, base.windup, leap_height)
	elif motion == Motion.DASH:
		caster.begin_charge(target, maxf(base.windup, 0.08))
	elif step_force > 0.0:
		caster.push(Vector2.from_angle(angle) * step_force * (1.6 if cast.finisher else 1.0))
	# La misma semilla en todos los peers: las agujas caen en el mismo sitio en todas las pantallas.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([origin.round(), target.round(), id])
	for i in repeats:
		# Una línea sale siempre del lanzador; lo demás cae donde se apunta.
		var at := target if cast_range > 0.0 and base.shape != TelegraphParams.Shape.LINE else origin
		if scatter > 0.0:
			at += Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * scatter
		var way := angle + deg_to_rad(fan) * (i - (repeats - 1) * 0.5)
		if i == 0:
			_strike(caster, base, at, way, cast)
		else:
			_later(caster, i * interval, _strike.bind(caster, base, at, way, cast, 1.0 + grow * i))
	if veil_time > 0.0:
		caster.veil(veil_time)
	for i in sprouts:
		var spot := (target if cast_range > 0.0 else origin) + Vector2.from_angle(angle + PI * 0.5 + TAU * i / sprouts) * (22.0 if cast_range > 0.0 else 60.0)
		_later(caster, base.windup + i * 0.08, func() -> void: Sprout.plant(caster, spot, _scaled(caster, base, cast)))
	if cast.finisher and caster.race.finisher_zone != &"":
		_later(caster, base.windup, func() -> void:
			var spot := target if cast_range > 0.0 else caster.global_position + Vector2.from_angle(angle) * base.radius * 0.6
			ElementalZone.create(caster, caster.race.finisher_zone, spot, 28.0, 2.2, caster.peer_id, true))
	if _is_support() or zone_element != &"":
		_later(caster, base.windup, _support.bind(caster, target if cast_range > 0.0 else origin, origin))


func _animate(caster: PlayerController, base: TelegraphParams, angle: float, origin: Vector2, target: Vector2, cast: SkillCast) -> void:
	var clip := action if combo.is_empty() else COMBO_ACTIONS[2 if cast.finisher else cast.step % 2]
	if not combo_clips.is_empty():
		clip = combo_clips[cast.step % combo_clips.size()]
	var thrust := not combo.is_empty() and base.shape == TelegraphParams.Shape.LINE
	if thrust:
		clip = &"thrust"
	if motion != Motion.LEAP:
		caster.visual.play_action(clip, action_speed)
	if not combo.is_empty() or slash:
		caster.visual.light_up(cast.color())
	if thrust:
		Sfx.play(sound, -6.0, caster.global_position)
		caster.last_arc = Fx.thrust(caster, angle, base.length * (1.0 + caster.stat(&"area")), cast.color())
	elif slash:
		var heavy := cast.finisher or cast.slot != WeaponData.Slot.BASIC
		var side := -1.0 if cast.step % 2 == 1 else 1.0
		var degrees := base.angle_degrees + 30.0 if base.shape == TelegraphParams.Shape.CONE else 330.0 if cast_range <= 0.0 else 150.0
		var reach := base.radius + (18.0 if cast_range > 0.0 else 0.0)
		for i in repeats:
			_later(caster, i * interval, func() -> void:
				var arc := Fx.slash(caster, caster, angle + i * 0.9 * side, reach * (1.0 + caster.stat(&"area")), degrees, cast.color(), side if i % 2 == 0 else -side, heavy)
				caster.last_arc = arc
				Sfx.play(sound, -6.0, caster.global_position, 0.82 if cast.finisher else 1.0))
	else:
		Sfx.play(sound, -5.0, caster.global_position)
	if bolt:
		var way := Vector2.from_angle(angle)
		if fan > 0.0:
			for i in repeats:
				var ray := Vector2.from_angle(angle + deg_to_rad(fan) * (i - (repeats - 1) * 0.5))
				Fx.bolt(caster, origin + ray * 14.0, origin + ray * base.length, base.windup + 0.08, cast.color(), 2.0, 0.0, bolt_material)
		else:
			Fx.bolt(caster, origin + way * 14.0, target, base.windup, cast.color(), 5.0 if cast.finisher else 3.0, bolt_arch, bolt_material)
		Fx.light(caster, origin + way * 16.0 - Vector2(0, 16), cast.color(), 0.6, 0.15)


func _strike(caster: PlayerController, base: TelegraphParams, at: Vector2, angle: float, cast: SkillCast, size: float = 1.0) -> void:
	var params := _scaled(caster, base, cast)
	params.radius *= size
	params.position = caster.global_position if follows_caster else at
	params.rotation = angle
	if cast.slot == WeaponData.Slot.ULTIMATE:
		params.interrupts = true
	var attack := TelegraphedAttack.spawn(caster, params)
	if follows_caster or motion == Motion.LEAP:
		attack.follow = caster
	attack.impacted.connect(func(targets: Array[Node2D]) -> void:
		if is_instance_valid(caster):
			caster.on_attack_landed(targets, params, cast)
			if ultimate_gain > 0.0 and not cast.rewarded and not targets.is_empty():
				cast.rewarded = true
				caster.add_ultimate_charge(ultimate_gain))


## Copia del golpe con las bonificaciones del lanzador.
func _scaled(caster: PlayerController, base: TelegraphParams, cast: SkillCast) -> TelegraphParams:
	var params: TelegraphParams = base.duplicate()
	params.source_peer = caster.peer_id
	params.damage *= 1.0 + caster.stat(&"power")
	if params.damage_type == HitInfo.DamageType.ELEMENTAL:
		params.damage *= 1.0 + caster.stat(&"element")
	params.radius *= 1.0 + caster.stat(&"area")
	params.width *= 1.0 + caster.stat(&"area")
	params.crit_chance = 1.0 if cast.focused or sure_crit or (cast.finisher and caster.race.finisher_crit) else caster.stat(&"crit")
	params.crit_bonus = 0.5 + caster.stat(&"crit_damage")
	params.backstab = caster.race.backstab_crit_bonus
	params.execute = caster.stat(&"execute")
	params.lifesteal = caster.stat(&"lifesteal")
	params.echo = caster.rune(&"echo")
	if caster.rune(&"gravity") > 0.0 and cast.slot != WeaponData.Slot.BASIC and params.knockback == 0.0:
		params.knockback = -140.0
	return params


func _is_support() -> bool:
	return revives or heal > 0.0 or shield > 0.0 or taunt_time > 0.0


func _support(caster: PlayerController, at: Vector2, origin: Vector2) -> void:
	if motion != Motion.NONE:
		at = caster.global_position
	if taunt_time > 0.0:
		Fx.pulse(caster, PulseFx.Kind.TAUNT, caster.global_position, maxf(support_radius, 60.0), Color("#ff7a5c"), 0.9, caster)
		CameraShake.shake(caster, 0.25, caster.global_position, 320.0)
	for i in trail_zones:
		ElementalZone.create(caster, zone_element, origin.lerp(at, float(i) / maxi(1, trail_zones - 1)), zone_radius, zone_time, caster.peer_id)
	if zone_element != &"" and trail_zones == 0:
		ElementalZone.create(caster, zone_element, at, zone_radius, zone_time, caster.peer_id)
	if not _is_support():
		return
	for node in caster.get_tree().get_nodes_in_group(&"players"):
		var ally := node as PlayerController
		if revives and ally.life_state == PlayerController.LifeState.DOWNED and ally.global_position.distance_to(at) <= support_radius:
			ally.server_revive(0.5)
		if ally.global_position.distance_to(at) > support_radius or ally.life_state != PlayerController.LifeState.ALIVE:
			continue
		if ally != caster and heal > 0.0:
			var beam := Fx.pulse(caster, PulseFx.Kind.BEAM, caster.global_position - Vector2(0, 20), 0.0, Color("#7bf08c"), 0.5)
			if beam != null:
				beam.tip = ally.global_position - caster.global_position
		if caster.multiplayer.is_server():
			if heal > 0.0:
				ally.heal(heal * (1.0 + caster.stat(&"healing")))
				if caster.stat(&"tide") > 0.0:
					ally.server_hasten(caster.stat(&"tide"), 4.0)
			if shield > 0.0:
				ally.add_shield(shield * (1.0 + caster.stat(&"health")), shield_time)
	if taunt_time > 0.0 and caster.multiplayer.is_server():
		for enemy in caster.get_tree().get_nodes_in_group(&"enemies"):
			if enemy.has_method(&"taunt") and (enemy as Node2D).global_position.distance_to(at) <= support_radius:
				enemy.call(&"taunt", caster, taunt_time)


static func _later(caster: PlayerController, seconds: float, action_call: Callable) -> void:
	if seconds <= 0.0:
		action_call.call()
		return
	caster.get_tree().create_timer(seconds, false, true).timeout.connect(func() -> void:
		if is_instance_valid(caster) and caster.is_inside_tree() and caster.life_state == PlayerController.LifeState.ALIVE:
			action_call.call())
