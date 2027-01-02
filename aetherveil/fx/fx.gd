class_name Fx
extends RefCounted
## Puerta única a los efectos. Quien juega dice QUÉ pasa (tajo, impacto, curación); aquí se decide cómo se ve y suena.
## Todo es local y sin autoridad: cada peer pinta lo suyo a partir del mismo golpe.

const OVER_GROUP: StringName = &"fx_over"
const GLOW: Texture2D = preload("res://assets/world/glow.png")
const GLOW_MATERIAL: CanvasItemMaterial = preload("res://world/shaders/glow.tres")
const ELEMENT_COLORS: Dictionary[StringName, Color] = {
	&"": Color("#fff2b8"), &"fire": Color("#ff9a3d"), &"water": Color("#7ff0ff"), &"ice": Color("#bff6ff"), &"spore": Color("#f29bc8"),
	&"prismatic": Color("#c9a6ff"), &"shadow": Color("#8d63e8"), &"earth": Color("#ffb35c"), &"electric": Color("#fff27a"), &"light": Color("#fff6d8"),
}
const ELEMENT_DEBRIS: Dictionary[StringName, StringName] = {
	&"": &"spark", &"fire": &"ember", &"water": &"water", &"ice": &"frost", &"spore": &"spore", &"prismatic": &"ether",
	&"shadow": &"shadow", &"earth": &"stone", &"electric": &"spark", &"light": &"spark",
}

## Materiales que suenan a piedra al golpearlos.
const HARD: Array[StringName] = [&"stone", &"ice", &"lava", &"quartz", &"bronze", &"gold", &"coral", &"salt", &"marble", &"bone", &"porcelain"]
const ELEMENT_SOUNDS: Dictionary[StringName, StringName] = {
	&"fire": &"hit_fire", &"ice": &"hit_ice", &"water": &"hit_ice", &"spore": &"hit_spore", &"shadow": &"hit_shadow", &"electric": &"hit_electric", &"prismatic": &"hit_light", &"light": &"hit_light",
}


## Con cuatro a la vez el jefe tiene que seguir viéndose: lo de los compañeros va tenue y las áreas grandes de quien juega, al suelo.
const ALLY: float = 0.42
## Una hoja de efecto se ve bien hasta este tamaño; más grande son cuadros. Lo mayor se cubre con varias.
const SHEET_MOST: float = 1.9
const SHEET_REACH: float = 34.0
## De quién es lo que se está pintando: 0, de nadie o de un enemigo.
static var caster: int = 0


## Pinta algo de un jugador concreto: `paint` no puede esperar a nada (await).
static func as_caster(peer: int, paint: Callable) -> void:
	var before := caster
	caster = peer
	paint.call()
	caster = before


## Cuánto se ve lo de ese jugador en esta pantalla.
static func presence(context: Node, peer: int) -> float:
	return ALLY if peer != 0 and context.is_inside_tree() and context.multiplayer.has_multiplayer_peer() and peer != context.multiplayer.get_unique_id() else 1.0


## Lo que un golpe deja para un momento después, siempre que la zona siga abierta; recuerda de quién era.
static func _soon(context: Node, seconds: float, paint: Callable) -> void:
	var peer := caster
	context.get_tree().create_timer(seconds).timeout.connect(func() -> void:
		if is_instance_valid(context) and context.is_inside_tree():
			as_caster(peer, paint))


## Hoja que llena un área: una o varias sin estirarlas.
static func burst(context: Node, id: StringName, at: Vector2, size: float, tint: Color = Color.WHITE, speed: float = 70.0) -> void:
	var one := minf(size, SHEET_MOST)
	sheet(context, id, at, one, tint, speed)
	if size <= SHEET_MOST:
		return
	var ring := (size - one) * SHEET_REACH
	var copies := clampi(int(TAU * ring / (one * SHEET_REACH * 1.5)), 3, 7)
	for i in copies:
		sheet(context, id, at + Vector2.from_angle(TAU * i / copies + 0.4) * ring, one, tint, speed * (0.85 + 0.1 * (i % 4)))


## Capa por debajo de los personajes (suelo) y por encima. null si quien la pide ya no está en escena (cambio de mapa).
static func under(context: Node) -> Node2D:
	return context.get_tree().get_first_node_in_group(TelegraphedAttack.FX_LAYER_GROUP) as Node2D if context.is_inside_tree() else null


static func over(context: Node) -> Node2D:
	return context.get_tree().get_first_node_in_group(OVER_GROUP) as Node2D if context.is_inside_tree() else null


static func debris(context: Node, at: Vector2, material: StringName, amount: int, direction: Vector2 = Vector2.ZERO, force: float = 1.0, height: float = 12.0) -> void:
	var field := DebrisField.of(context)
	if field != null:
		field.burst(at, material, ceili(amount * presence(context, caster)), direction, force, height)


static func pulse(context: Node, kind: PulseFx.Kind, at: Vector2, radius: float, color: Color, duration: float = 0.4, follow: Node2D = null, on_ground: bool = false) -> PulseFx:
	var layer := under(context) if on_ground else over(context)
	if layer == null:
		return null
	var fx := PulseFx.new()
	fx.kind = kind
	fx.position = at
	fx.radius = radius
	fx.color = color
	fx.duration = duration
	fx.follow = follow
	fx.modulate.a = presence(context, caster)
	layer.add_child(fx)
	return fx


static func sheet(context: Node, id: StringName, at: Vector2, size: float = 1.0, tint: Color = Color.WHITE, speed: float = 70.0, on_ground: bool = false) -> SheetFx:
	# Solo las chispas pequeñas de un golpe se pintan por delante de la gente.
	on_ground = on_ground or (caster != 0 and size >= 0.65)
	var layer := under(context) if on_ground else over(context)
	if layer == null:
		return null
	var fx := SheetFx.create(id, speed, size, tint)
	fx.position = at
	fx.modulate.a *= presence(context, caster)
	layer.add_child(fx)
	if on_ground:
		layer.move_child(fx, 0) # los avisos del enemigo, siempre encima
	return fx


## Fogonazo de luz aditivo: ilumina el suelo y a quien esté cerca.
static func light(context: Node, at: Vector2, color: Color, size: float = 1.0, duration: float = 0.25) -> void:
	var layer := over(context)
	if layer == null:
		return
	var glow := Sprite2D.new()
	glow.texture = GLOW
	glow.material = GLOW_MATERIAL
	glow.position = at
	# Muchos impactos a la vez se reparten la luz: sumados quemarían la pantalla en blanco.
	var crowd := context.get_tree().get_node_count_in_group(&"fx_lights")
	glow.add_to_group(&"fx_lights")
	glow.modulate = Color(color, (0.85 if CharacterVisual.flashes else 0.25) / (1.0 + crowd * 0.8) * presence(context, caster))
	glow.scale = Vector2.ONE * size
	layer.add_child(glow)
	var tween := glow.create_tween().set_parallel()
	tween.tween_property(glow, ^"modulate:a", 0.0, duration)
	tween.tween_property(glow, ^"scale", glow.scale * 1.35, duration)
	tween.chain().tween_callback(glow.queue_free)


# ====================================================================================================
# Golpear
# ====================================================================================================

static func slash(context: Node, who: Node2D, angle: float, radius: float, degrees: float, color: Color, side: float = 1.0, heavy: bool = false) -> SlashArc:
	var layer := over(context)
	if layer == null:
		return null
	var arc := SlashArc.new()
	arc.follow = who
	arc.position = who.global_position - Vector2(0.0, 14.0)
	arc.rotation = angle
	arc.radius = radius
	arc.arc = deg_to_rad(degrees)
	arc.side = side
	arc.color = color
	arc.thickness = 22.0 if heavy else 14.0
	arc.tier = (who as PlayerController).blade_tier() if who is PlayerController else 0
	arc.sweep_time = 0.12 if heavy else 0.09
	arc.fade_time = 0.2 if heavy else 0.14
	arc.modulate.a = _of(who)
	layer.add_child(arc)
	return arc


## Presencia de lo que hace un personaje.
static func _of(who: Node) -> float:
	return presence(who, (who as PlayerController).peer_id) if who is PlayerController else presence(who, caster)


## Estocada: una punta de luz que sale disparada y se afila.
static func thrust(who: Node2D, angle: float, length: float, color: Color) -> ThrustFx:
	var layer := over(who)
	if layer == null:
		return null
	var fx := ThrustFx.new()
	fx.follow = who
	fx.position = who.global_position - Vector2(0, 14)
	fx.rotation = angle
	fx.radius = length
	fx.color = color
	fx.modulate.a = _of(who)
	layer.add_child(fx)
	debris(who, who.global_position + Vector2.from_angle(angle) * length * 0.8, &"spark", 4, Vector2.from_angle(angle), 0.8, 12.0)
	return fx


static func bolt(context: Node, from: Vector2, to: Vector2, duration: float, color: Color, size: float = 3.0, arch: float = 0.0, material: StringName = &"ether") -> void:
	var layer := over(context)
	if layer == null:
		return
	var fx := BoltFx.new()
	fx.from = from
	fx.to = to
	fx.duration = duration
	fx.color = color
	fx.size = size
	fx.arch = arch
	fx.material_id = material
	fx.modulate.a = _of(context)
	layer.add_child(fx)


## Un golpe que acierta: destello y chispas hacia donde empuja, trozos del material del objetivo y luz.
static func hit(context: Node, at: Vector2, direction: Vector2, element: StringName, material: StringName, strength: float = 1.0) -> void:
	var color := ELEMENT_COLORS.get(element, Color.WHITE) as Color
	var star := pulse(context, PulseFx.Kind.IMPACT_STAR, at, 19.0 * strength, color, 0.15 * strength)
	if star != null:
		star.aim = direction
	debris(context, at + Vector2(0, 12), &"spark", 5, direction, 0.9)
	debris(context, at + Vector2(0, 12), material, int(6 * strength), direction, 1.0)
	if element != &"":
		debris(context, at + Vector2(0, 12), ELEMENT_DEBRIS.get(element, &"spark"), 5, direction, 1.0)
	light(context, at, color, 0.45, 0.16)
	Sfx.play(&"hit_hard" if material in HARD else &"hit", -7.0, at, 1.05)
	if ELEMENT_SOUNDS.has(element):
		Sfx.play(ELEMENT_SOUNDS[element], -4.0, at)
	Sfx.play(&"punch", -9.0, at, 0.8 if strength > 1.1 else 1.0) # cuerpo grave: el golpe pesa


## El golpe salió crítico: una cruz dorada, un anillo y un chasquido encima del impacto normal.
static func critical(context: Node, at: Vector2) -> void:
	pulse(context, PulseFx.Kind.IMPACT_STAR, at, 24.0, Color("#ffd93d"), 0.2)
	pulse(context, PulseFx.Kind.DOTTED_RING, at, 28.0, Color("#ffd93d"), 0.28)
	debris(context, at + Vector2(0, 12), &"spark", 5, Vector2.ZERO, 1.2)
	Sfx.play(&"punch", -5.0, at, 0.75)


## Impacto de una habilidad en el suelo, por estilo.
static func impact(context: Node, style: StringName, at: Vector2, radius: float, angle: float = 0.0, length: float = 0.0) -> void:
	# Quien golpea puede desaparecer antes de que acabe el efecto: los trozos tardíos cuelgan de la capa.
	var layer := context.get_tree().get_first_node_in_group(&"fx_layer")
	context = layer if layer != null else context
	match style:
		&"slam":
			pulse(context, PulseFx.Kind.CRACKS, at, radius, Color("#ffb35c"), 1.6, null, true)
			pulse(context, PulseFx.Kind.RING, at, radius * 1.15, Color("#ffd9a0"), 0.35, null, true)
			debris(context, at, &"stone", int(radius * 0.35), Vector2.ZERO, 1.25, 2.0)
			debris(context, at, &"dust", 14, Vector2.ZERO, 2.4, 2.0)
			light(context, at, Color("#ff9a3d"), radius / 38.0, 0.3)
			CameraShake.shake(context, 0.5, at, 420.0)
			Sfx.play(&"fx_slam", 0.0, at)
		&"fissure":
			var way := Vector2.from_angle(angle)
			for i in 7:
				var spot := at + way * length * (i + 0.5) / 7.0
				_soon(context, i * 0.045, func() -> void:
					pulse(context, PulseFx.Kind.CRACKS, spot, 34.0, Color("#ffd45e"), 2.0, null, true)
					sheet(context, &"flame", spot - Vector2(0, 22), 1.0, Color("#ffcf8a"), 80.0)
					debris(context, spot, &"stone", 9, Vector2.ZERO, 1.4, 2.0)
					debris(context, spot, &"ember", 5, Vector2.ZERO, 1.3, 4.0)
					CameraShake.shake(context, 0.18, spot, 420.0)
					Sfx.play(&"fx_fissure", 0.0, spot))
		&"harvest":
			pulse(context, PulseFx.Kind.SWIRL, at, radius, Color("#7ff0e0"), 0.45, null, true)
			pulse(context, PulseFx.Kind.CONVERGE, at, radius, Color("#b9fff4"), 0.3, null, true)
			debris(context, at, &"ether", 18, Vector2.ZERO, 1.6)
			light(context, at, Color("#4ad8c8"), 1.6, 0.35)
			Sfx.play(&"fx_harvest", 0.0, at)
		&"spectral":
			var way := Vector2.from_angle(angle)
			for i in 5:
				debris(context, at + way * length * i / 5.0, &"shadow", 4, way, 0.8)
			debris(context, at + way * length, &"ether", 10, way, 1.2)
			Sfx.play(&"fx_spectral", 0.0, at)
		&"reaper":
			burst(context, &"midnight", at - Vector2(0, 20), radius / 34.0, Color("#b7a4ff"), 75.0)
			pulse(context, PulseFx.Kind.RING, at, radius * 1.1, Color("#8d63e8"), 0.5, null, true)
			pulse(context, PulseFx.Kind.GLYPH, at, radius * 0.9, Color("#8ff5e4"), 0.8, null, true)
			debris(context, at, &"shadow", 40, Vector2.ZERO, 3.0)
			debris(context, at, &"ether", 30, Vector2.ZERO, 2.4)
			light(context, at, Color("#8d63e8"), 3.4, 0.6)
			CameraShake.shake(context, 0.7, at, 500.0)
			Sfx.play(&"fx_reaper", 0.0, at)
		&"needles":
			for i in 3:
				var spot := at + Vector2.from_angle(randf() * TAU) * randf() * 9.0
				bolt(context, spot + Vector2(-26, -130), spot, 0.09, Color("#d9ccff"), 2.0)
			pulse(context, PulseFx.Kind.SPLASH, at, 18.0, Color("#c9a6ff"), 0.3)
			debris(context, at, &"ether", 5, Vector2.ZERO, 0.9, 2.0)
			light(context, at, Color("#a07bff"), 0.6, 0.2)
			Sfx.play(&"fx_needles", 0.0, at)
		&"flash":
			sheet(context, &"magic", at - Vector2(0, 8), 0.62, Color.WHITE, 95.0)
			debris(context, at, &"ether", 6, Vector2.ZERO, 0.9, 8.0)
			light(context, at, Color("#a07bff"), 0.7, 0.2)
			Sfx.play(&"fx_flash", 0.0, at)
		&"prism":
			burst(context, &"nebula", at - Vector2(0, 16), radius / 32.0, Color.WHITE, 70.0)
			for i in 6:
				var fx := pulse(context, PulseFx.Kind.BEAM, at, radius, Color.from_hsv(i / 6.0, 0.45, 1.0), 0.55)
				if fx != null:
					fx.tip = Vector2.from_angle(TAU * i / 6.0) * radius
			pulse(context, PulseFx.Kind.RING, at, radius * 1.15, Color("#fff6d8"), 0.5, null, true)
			debris(context, at, &"ether", 40, Vector2.ZERO, 2.6)
			debris(context, at, &"spark", 20, Vector2.ZERO, 1.6)
			light(context, at, Color("#d9ccff"), 3.4, 0.6)
			CameraShake.shake(context, 0.7, at, 500.0)
			Sfx.play(&"fx_prism", 0.0, at)
		&"fire":
			burst(context, &"fire", at - Vector2(0, 14), radius / 30.0, Color.WHITE, 90.0)
			pulse(context, PulseFx.Kind.RING, at, radius, Color("#ff9a3d"), 0.4, null, true)
			debris(context, at, &"ember", 22, Vector2.ZERO, 2.0)
			light(context, at, Color("#ff7a2e"), radius / 32.0, 0.4)
			CameraShake.shake(context, 0.3, at, 340.0)
			Sfx.play(&"fx_fire", 0.0, at)
		&"frost":
			burst(context, &"frost", at - Vector2(0, 14), radius / 38.0, Color.WHITE, 110.0)
			pulse(context, PulseFx.Kind.SPLASH, at, radius, Color("#bff6ff"), 0.5)
			debris(context, at, &"ice", 16, Vector2.ZERO, 1.2, 4.0)
			debris(context, at, &"water", 10, Vector2.ZERO, 1.2, 4.0)
			light(context, at, Color("#5ad8e8"), radius / 34.0, 0.4)
			Sfx.play(&"fx_frost", 0.0, at)
		&"spore":
			burst(context, &"spore", at - Vector2(0, 12), radius / 34.0, Color(1, 1, 1, 0.55), 170.0)
			debris(context, at, &"spore", 22, Vector2.ZERO, 1.6)
			light(context, at, Color("#c25fa8"), radius / 34.0, 0.4)
			Sfx.play(&"fx_spore", 0.0, at)
		&"bloom":
			impact(context, &"spore", at, radius * 0.45)
			pulse(context, PulseFx.Kind.GLYPH, at, radius * 0.8, Color("#8df0a0"), 1.0, null, true)
			pulse(context, PulseFx.Kind.RING, at, radius * 1.1, Color("#f29bc8"), 0.6, null, true)
			for i in 12:
				debris(context, at + Vector2.from_angle(TAU * i / 12.0) * radius * randf_range(0.4, 0.95), [&"moss", &"heal", &"spore"][i % 3], 5, Vector2.ZERO, 1.3, 2.0)
			CameraShake.shake(context, 0.4, at, 420.0)
			Sfx.play(&"fx_bloom", 0.0, at)
		&"spike":
			var way := Vector2.from_angle(angle)
			for i in 6:
				var spot := at + way * length * (i + 0.6) / 6.0
				_soon(context, i * 0.03, func() -> void:
					sheet(context, &"frost", spot - Vector2(0, 12), 0.7, Color.WHITE, 130.0)
					debris(context, spot, &"ice", 6, way, 1.1, 4.0)
					Sfx.play(&"fx_spike", 0.0, spot))
			light(context, at + way * length * 0.5, Color("#5ad8e8"), 2.0, 0.4)
			CameraShake.shake(context, 0.2, at, 340.0)
		&"glacier":
			impact(context, &"frost", at, radius * 0.35)
			for i in 10:
				var spot := at + Vector2.from_angle(TAU * i / 10.0) * radius * (0.45 if i % 2 == 0 else 0.85)
				sheet(context, &"frost", spot - Vector2(0, 10), 0.9, Color.WHITE, 90.0)
				debris(context, spot, &"ice", 7, Vector2.ZERO, 1.5, 4.0)
			pulse(context, PulseFx.Kind.RING, at, radius * 1.1, Color("#d8fbff"), 0.6, null, true)
			pulse(context, PulseFx.Kind.GLYPH, at, radius * 0.8, Color("#8ff5e4"), 1.0, null, true)
			CameraShake.shake(context, 0.7, at, 500.0)
			Sfx.play(&"fx_glacier", 0.0, at)
		&"claw":
			for i in 3:
				var fx := pulse(context, PulseFx.Kind.IMPACT_STAR, at + Vector2((i - 1) * 9, -12 + (i - 1) * 3), 12.0, Color("#ffd0d0"), 0.16)
				if fx != null:
					fx.rotation = 0.7
			debris(context, at, &"dust", 6, Vector2.ZERO, 1.6, 2.0)
			Sfx.play(&"fx_claw", 0.0, at)
		&"roots":
			for i in 5:
				debris(context, at + Vector2.from_angle(angle + randf_range(-0.6, 0.6)) * radius * randf_range(0.3, 1.0), &"bark", 6, Vector2.ZERO, 1.2, 2.0)
				debris(context, at + Vector2.from_angle(angle + randf_range(-0.6, 0.6)) * radius * randf_range(0.3, 1.0), &"moss", 5, Vector2.ZERO, 1.2, 2.0)
			pulse(context, PulseFx.Kind.CRACKS, at + Vector2.from_angle(angle) * radius * 0.5, radius * 0.5, Color("#7be07a"), 1.4, null, true)
			CameraShake.shake(context, 0.35, at, 420.0)
			Sfx.play(&"fx_roots", 0.0, at)
		&"quake":
			impact(context, &"slam", at, radius)
			for i in 8:
				debris(context, at + Vector2.from_angle(TAU * i / 8.0) * radius * 0.7, &"bark", 4, Vector2.ZERO, 1.4, 2.0)
				debris(context, at + Vector2.from_angle(TAU * i / 8.0 + 0.4) * radius * 0.8, &"dust", 3, Vector2.ZERO, 1.6, 2.0)
			CameraShake.shake(context, 0.6, at, 520.0)
			Sfx.play(&"fx_quake", 0.0, at)
		&"dust_ring":
			# Onda de un salto: polvo por todo el anillo.
			for i in 14:
				var way := Vector2.from_angle(TAU * i / 14.0)
				debris(context, at + way * radius * 0.88, &"dust", 3, way, 1.6, 2.0)
				debris(context, at + way * radius * 0.88, &"stone", 1, way, 0.9, 2.0)
			pulse(context, PulseFx.Kind.RING, at, radius, Color("#ffe0b0"), 0.3, null, true)
			CameraShake.shake(context, 0.32, at, 320.0)
			Sfx.play(&"fx_slam", -7.0, at, 1.3)
		&"magma":
			impact(context, &"slam", at, radius)
			burst(context, &"fire", at - Vector2(0, 14), radius / 34.0, Color.WHITE, 80.0)
			debris(context, at, &"lava", 26, Vector2.ZERO, 1.7, 4.0)
			debris(context, at, &"ash", 14, Vector2.ZERO, 2.2, 4.0)
			light(context, at, Color("#ff7a2e"), radius / 28.0, 0.5)
			Sfx.play(&"fx_magma", 0.0, at)
		&"fire_ring":
			for i in 12:
				var spot := at + Vector2.from_angle(TAU * i / 12.0) * maxf(6.0, radius - 17.0)
				if i % 2 == 0:
					sheet(context, &"flame", spot - Vector2(0, 16), 0.75, Color("#ffcf8a"), 90.0)
				debris(context, spot, &"ember", 3, Vector2.ZERO, 1.2, 4.0)
			light(context, at, Color("#ff7a2e"), radius / 36.0, 0.35)
			Sfx.play(&"fx_fire_ring", 0.0, at)
		&"lava_wave", &"lava_line":
			var way := Vector2.from_angle(angle)
			for i in 6:
				var spot := at + way * length * (i + 0.5) / 6.0
				if i % 2 == 0:
					sheet(context, &"flame", spot - Vector2(0, 16), 0.8, Color("#ffcf8a"), 95.0)
				debris(context, spot, &"lava", 4, Vector2.ZERO, 1.0, 2.0)
			light(context, at + way * length * 0.5, Color("#ff7a2e"), 1.8, 0.25)
			Sfx.play(&"fx_lava", 0.0, at)
		&"geyser":
			sheet(context, &"flame", at - Vector2(0, 26), 1.3, Color("#ffcf8a"), 80.0)
			debris(context, at, &"lava", 14, Vector2.ZERO, 0.8, 30.0)
			debris(context, at, &"ash", 5, Vector2.ZERO, 1.4, 20.0)
			light(context, at, Color("#ff7a2e"), 1.3, 0.35)
			Sfx.play(&"fx_geyser", 0.0, at)
		&"sand":
			debris(context, at, &"sand", 20, Vector2.ZERO, 1.2, 3.0)
			debris(context, at, &"dust", 7, Vector2.ZERO, 1.8, 2.0)
			pulse(context, PulseFx.Kind.RING, at, radius, Color("#ffe1a0"), 0.3, null, true)
			Sfx.play(&"fx_sand", 0.0, at)
		&"sand_burst":
			pulse(context, PulseFx.Kind.CRACKS, at, radius, Color("#e5b979"), 1.4, null, true)
			pulse(context, PulseFx.Kind.RING, at, radius * 1.15, Color("#fff0c4"), 0.4, null, true)
			for i in 8:
				debris(context, at + Vector2.from_angle(TAU * i / 8.0) * radius * 0.35, &"sand", 8, Vector2.from_angle(TAU * i / 8.0), 1.7, 6.0)
			debris(context, at, &"dust", 18, Vector2.ZERO, 2.8, 4.0)
			CameraShake.shake(context, 0.45, at, 440.0)
			Sfx.play(&"fx_sand_burst", 0.0, at)
		&"jab":
			var spot := at + Vector2.from_angle(angle) * radius * 0.72 - Vector2(0, 14)
			pulse(context, PulseFx.Kind.IMPACT_STAR, spot, 11.0, Color("#bff6ff"), 0.12)
			debris(context, spot + Vector2(0, 14), &"spark", 4, Vector2.from_angle(angle), 0.9, 14.0)
		&"volt":
			var spot := at + Vector2.from_angle(angle) * radius * 0.5
			for i in 5:
				ArcFx.strike(context, spot - Vector2(0, 10), spot + Vector2.from_angle(TAU * i / 5.0 + randf()) * radius * 0.8, Color("#7fe9ff"), 0.24)
			pulse(context, PulseFx.Kind.RING, spot, radius * 0.9, Color("#bff6ff"), 0.3, null, true)
			debris(context, spot, &"spark", 16, Vector2.ZERO, 1.4, 10.0)
			light(context, spot, Color("#7fe9ff"), radius / 30.0, 0.3)
			CameraShake.shake(context, 0.22, spot, 320.0)
			Sfx.play(&"fx_volt", 0.0, spot)
		&"shard":
			# Un cristal brota del suelo, se parte y sus trozos rebotan.
			pulse(context, PulseFx.Kind.CRACKS, at, radius, Color("#7a55c8"), 0.6, null, true)
			for i in 5:
				var tip := Vector2.from_angle(TAU * i / 5.0 + 0.4) * radius * 0.55
				var spike := pulse(context, PulseFx.Kind.BEAM, at + tip, radius * 0.4, [Color("#ece0ff"), Color("#9ff0f4")][i % 2], 0.28)
				if spike != null:
					spike.tip = tip * 0.3 - Vector2(0, radius * 0.9)
			debris(context, at, &"quartz", clampi(int(radius * 0.5), 10, 30), Vector2.ZERO, 1.4, 4.0)
			light(context, at, Color("#b08cf4"), radius / 26.0, 0.35)
			CameraShake.shake(context, 0.22, at, 320.0)
			Sfx.play(&"fx_shard", 0.0, at)
		&"prism_line":
			# Rayo de luz: violeta, cian y blanco a la vez.
			var way := Vector2.from_angle(angle)
			for i in 3:
				var ray := pulse(context, PulseFx.Kind.BEAM, at + way.orthogonal() * (i - 1) * 3.0, 20.0, [Color("#b08cf4"), Color.WHITE, Color("#7ff0ff")][i], 0.32)
				if ray != null:
					ray.tip = way * length
			for i in 4:
				debris(context, at + way * length * (i + 0.5) / 4.0, &"quartz", 3, way, 0.9, 6.0)
			pulse(context, PulseFx.Kind.IMPACT_STAR, at + way * length, 22.0, Color.WHITE, 0.2)
			light(context, at + way * length * 0.5, Color("#c9a8ff"), 2.2, 0.3)
			CameraShake.shake(context, 0.18, at, 380.0)
			Sfx.play(&"fx_prism_line", 0.0, at)
		&"zenith":
			# Todo el suelo estalla menos el refugio.
			for i in 16:
				var spot := at + Vector2.from_angle(i * 2.4) * (70.0 + 13.0 * i)
				debris(context, spot, &"quartz", 6, Vector2.ZERO, 1.5, 3.0)
				if i % 3 == 0:
					pulse(context, PulseFx.Kind.CRACKS, spot, 40.0, Color("#b08cf4"), 0.6, null, true)
			pulse(context, PulseFx.Kind.RING, at, 210.0, Color("#ffe07a"), 0.6, null, true)
			light(context, at, Color("#ffe9b0"), 7.0, 0.4)
			CameraShake.shake(context, 0.6)
			Sfx.play(&"fx_zenith", 0.0, at)
		&"volt_line":
			var way := Vector2.from_angle(angle)
			for i in 3:
				ArcFx.strike(context, at - Vector2(0, 12), at + way * length + Vector2(0, -12 + (i - 1) * 9), Color("#7fe9ff"), 0.3, 2.5)
			for i in 5:
				debris(context, at + way * length * (i + 0.5) / 5.0, &"spark", 5, way, 1.3, 10.0)
			pulse(context, PulseFx.Kind.IMPACT_STAR, at + way * length - Vector2(0, 14), 26.0, Color.WHITE, 0.2)
			pulse(context, PulseFx.Kind.RING, at + way * length, 34.0, Color("#bff6ff"), 0.3, null, true)
			light(context, at + way * length * 0.7, Color("#7fe9ff"), 2.4, 0.35)
			CameraShake.shake(context, 0.35, at, 420.0)
			Sfx.play(&"fx_volt_line", 0.0, at)
		&"splash":
			pulse(context, PulseFx.Kind.SPLASH, at, radius, Color("#9fe9ff"), 0.45)
			debris(context, at, &"water", clampi(int(radius * 0.45), 8, 34), Vector2.ZERO, 1.7, 4.0)
			debris(context, at, &"steam", 4, Vector2.ZERO, 0.8, 4.0)
			light(context, at, Color("#5ad8e8"), radius / 44.0, 0.25)
			Sfx.play(&"fx_splash", 0.0, at)
		&"water_line":
			var way := Vector2.from_angle(angle)
			for i in 6:
				var spot := at + way * length * (i + 0.5) / 6.0
				_soon(context, i * 0.025, func() -> void:
					pulse(context, PulseFx.Kind.SPLASH, spot, 18.0, Color("#9fe9ff"), 0.35)
					debris(context, spot, &"water", 8, way, 1.5, 4.0))
			CameraShake.shake(context, 0.18, at, 360.0)
			Sfx.play(&"fx_water_line", 0.0, at)
		&"column":
			var water := pulse(context, PulseFx.Kind.BEAM, at, 0.0, Color("#bff6ff"), 0.5)
			if water != null:
				water.tip = Vector2(0, -110)
			for i in 4:
				debris(context, at, &"water", 12, Vector2.ZERO, 1.2, 20.0 + i * 24.0)
			pulse(context, PulseFx.Kind.SPLASH, at, radius * 1.2, Color("#d8fbff"), 0.6)
			pulse(context, PulseFx.Kind.RING, at, radius * 1.3, Color("#7fe6f5"), 0.4, null, true)
			light(context, at, Color("#5ad8e8"), radius / 26.0, 0.4)
			CameraShake.shake(context, 0.28, at, 380.0)
			Sfx.play(&"fx_column", 0.0, at)
		&"steam":
			debris(context, at, &"steam", 46, Vector2.ZERO, 2.2)
			pulse(context, PulseFx.Kind.RING, at, radius, Color.WHITE, 0.5, null, true)
			light(context, at, Color("#bfe6ff"), 2.0, 0.5)
			Sfx.play(&"fx_steam", 0.0, at)
		&"chain":
			for i in 9:
				var spot := at + Vector2.from_angle(TAU * i / 8.0) * radius * (0.0 if i == 8 else 0.62)
				_soon(context, i * 0.05, func() -> void:
					sheet(context, &"fire", spot - Vector2(0, 14), 1.2, Color.WHITE, 95.0)
					debris(context, spot, &"ember", 8, Vector2.ZERO, 1.6)
					debris(context, spot, &"spore", 5, Vector2.ZERO, 1.4)
					Sfx.play(&"fx_chain", 0.0, spot))
			light(context, at, Color("#ff7a2e"), 3.0, 0.7)
			CameraShake.shake(context, 0.7, at, 500.0)
		&"rupture":
			burst(context, &"vortex", at - Vector2(0, 16), radius / 26.0, Color("#ffe9ff"), 60.0)
			for i in 4:
				_soon(context, i * 0.09, func() -> void:
					pulse(context, PulseFx.Kind.RING, at, radius * (0.6 + i * 0.25), Color.from_hsv(0.5 + i * 0.12, 0.5, 1.0), 0.5, null, true)
					CameraShake.shake(context, 0.4, at, 600.0))
			debris(context, at, &"ether", 60, Vector2.ZERO, 3.4)
			debris(context, at, &"gold", 24, Vector2.ZERO, 2.2)
			light(context, at, Color("#ffffff"), 5.0, 0.8)
			Sfx.play(&"fx_rupture", 0.0, at)


# ====================================================================================================
# Estados y mejoras del personaje
# ====================================================================================================

static func heal(who: Node2D, amount: float) -> void:
	pulse(who, PulseFx.Kind.HEAL, who.global_position, 18.0, Color("#7bf08c"), 0.9, who)
	debris(who, who.global_position, &"heal", clampi(int(amount / 3.0), 4, 14), Vector2.ZERO, 1.0, 8.0)
	light(who, who.global_position - Vector2(0, 18), Color("#4fd884"), 0.9, 0.5)
	Sfx.play(&"heal", 0.0, who.global_position)


static func ultimate_ready(who: Node2D) -> void:
	pulse(who, PulseFx.Kind.CONVERGE, who.global_position, 40.0, Color("#ffe27a"), 0.45, who)
	debris(who, who.global_position, &"gold", 8, Vector2.ZERO, 0.8)
	light(who, who.global_position - Vector2(0, 18), Color("#ffc84a"), 1.1, 0.6)
	Sfx.play(&"ult_ready", 0.0, who.global_position)


## Entrada de una Ultimate: círculo rúnico, luz que se recoge y una sacudida.
static func ultimate_cast(who: Node2D, color: Color) -> void:
	pulse(who, PulseFx.Kind.GLYPH, who.global_position, 44.0, color, 0.9, null, true)
	pulse(who, PulseFx.Kind.CONVERGE, who.global_position, 70.0, color, 0.45, who)
	sheet(who, &"casting", who.global_position - Vector2(0, 20), 1.4, color.lightened(0.3), 90.0)
	light(who, who.global_position - Vector2(0, 18), color, 2.2, 0.6)
	CameraShake.shake(who, 0.25, who.global_position, 400.0)
	Sfx.play(&"ult_cast", 0.0, who.global_position)


static func level_up(who: Node2D) -> void:
	pulse(who, PulseFx.Kind.LEVEL_UP, who.global_position, 56.0, Color("#ffd45e"), 1.5, who)
	debris(who, who.global_position, &"gold", 26, Vector2.ZERO, 1.2)
	light(who, who.global_position - Vector2(0, 20), Color("#ffc84a"), 2.4, 1.0)
	Sfx.play(&"level_up", 0.0, who.global_position)


static func revive(who: Node2D) -> void:
	pulse(who, PulseFx.Kind.REVIVE, who.global_position, 30.0, Color("#aef5c4"), 1.1, who)
	pulse(who, PulseFx.Kind.RING, who.global_position, 48.0, Color("#7bf08c"), 0.5, null, true)
	debris(who, who.global_position, &"heal", 24, Vector2.ZERO, 1.6)
	light(who, who.global_position - Vector2(0, 18), Color("#7bf08c"), 2.0, 0.8)
	Sfx.play(&"revive", 0.0, who.global_position)


static func downed(who: Node2D) -> void:
	pulse(who, PulseFx.Kind.RING, who.global_position, 40.0, Color("#ff5a6e"), 0.5, null, true)
	debris(who, who.global_position, &"blood", 14, Vector2.ZERO, 1.0)
	CameraShake.shake(who, 0.4, who.global_position, 260.0)
	Sfx.play(&"downed", 0.0, who.global_position)


static func buff(who: Node2D, color: Color) -> void:
	pulse(who, PulseFx.Kind.BUFF, who.global_position, 16.0, color, 1.1, who)
	light(who, who.global_position - Vector2(0, 18), color, 0.9, 0.5)


## Aparición: columna de luz para un jugador, humo oscuro para un enemigo.
static func arrive(who: Node2D, color: Color) -> void:
	pulse(who, PulseFx.Kind.REVIVE, who.global_position, 24.0, color, 0.8, who)
	debris(who, who.global_position, &"ether", 14, Vector2.ZERO, 1.2)
	light(who, who.global_position - Vector2(0, 18), color, 1.4, 0.5)
