class_name EnemyFlair
extends Node2D
## Lo que distingue a cada especie además de su dibujo: lo que se le cae estando quieta, la luz que junta al avisar, lo que
## suelta al golpear, cómo pisa y cómo se deshace. Solo se ve: no decide nada. Mira a EnemyVisual y le pone los efectos.

## core: de los pies a su punto de luz (hacia delante, hacia arriba). bits: lo que suelta (DebrisField). drip: cada cuántos
## segundos se le cae uno (0 = nada). heavy: sus pisadas pesan. farewell: figura al morir.
const LOOKS: Dictionary[StringName, Dictionary] = {
	&"sporeling": { "core": Vector2(5, 14), "color": "#d6f05a", "bits": &"spore", "drip": 0.7, "farewell": PulseFx.Kind.SPLASH },
	&"sapro_beast": { "core": Vector2(16, 15), "color": "#ffd45e", "bits": &"leaf", "drip": 1.3, "farewell": PulseFx.Kind.SPLASH },
	&"thorn_shaman": { "core": Vector2(9, 17), "color": "#cbe04a", "bits": &"leaf", "drip": 0.8, "farewell": PulseFx.Kind.GLYPH },
	&"frost_golem": { "core": Vector2(8, 32), "color": "#8ff5e4", "bits": &"frost", "drip": 0.45, "heavy": true, "farewell": PulseFx.Kind.CRACKS },
	&"ether_moth": { "core": Vector2(4, 28), "color": "#8ff5e4", "bits": &"ether", "drip": 0.3, "farewell": PulseFx.Kind.SWIRL },
	&"ember_salamander": { "core": Vector2(14, 12), "color": "#ffb13d", "bits": &"ember", "drip": 0.28, "farewell": PulseFx.Kind.SPLASH },
	&"bronze_guard": { "core": Vector2(8, 22), "color": "#ff9a3d", "bits": &"ember", "drip": 0.6, "heavy": true, "farewell": PulseFx.Kind.DOTTED_RING },
	&"magma_golem": { "core": Vector2(8, 26), "color": "#ff7a2c", "bits": &"ember", "drip": 0.25, "heavy": true, "farewell": PulseFx.Kind.CRACKS },
	&"dune_scorpion": { "core": Vector2(-3, 38), "color": "#8ff5e4", "bits": &"sand", "drip": 0.0, "farewell": PulseFx.Kind.SPLASH },
	&"sand_djinn": { "core": Vector2(5, 26), "color": "#8ff5e4", "bits": &"sand", "drip": 0.16, "farewell": PulseFx.Kind.SWIRL },
	&"sand_worm": { "core": Vector2(6, 12), "color": "#ff6a5a", "bits": &"sand", "drip": 0.0, "farewell": PulseFx.Kind.SPLASH },
	&"coral_sentinel": { "core": Vector2(11, 20), "color": "#f4d036", "bits": &"water", "drip": 0.5, "heavy": true, "farewell": PulseFx.Kind.SPLASH },
	&"ether_medusa": { "core": Vector2(5, 32), "color": "#9fd8ff", "bits": &"ether", "drip": 0.4, "farewell": PulseFx.Kind.SWIRL },
	&"quartz_scorpion": { "core": Vector2(10, 20), "color": "#c9a8ff", "bits": &"frost", "drip": 0.9, "heavy": true, "farewell": PulseFx.Kind.CRACKS },
	&"prism_golem": { "core": Vector2(12, 34), "color": "#ffd45e", "bits": &"frost", "drip": 0.5, "farewell": PulseFx.Kind.GLYPH },
	&"glass_wasp": { "core": Vector2(4, 10), "color": "#8ff5e4", "bits": &"frost", "drip": 0.6, "farewell": PulseFx.Kind.DOTTED_RING },
	&"sun_beetle": { "core": Vector2(0, 14), "color": "#ffd45e", "bits": &"ember", "drip": 0.8, "farewell": PulseFx.Kind.GLYPH },
	&"dusk_hound": { "core": Vector2(20, 30), "color": "#ffb84a", "bits": &"shadow", "drip": 0.2, "farewell": PulseFx.Kind.SWIRL },
	&"gnomon_guard": { "core": Vector2(6, 46), "color": "#ffd45e", "bits": &"gold", "drip": 0.9, "heavy": true, "farewell": PulseFx.Kind.DOTTED_RING },
	&"dawnless_lamplighter": { "core": Vector2(18, 34), "color": "#ffb84a", "bits": &"ember", "drip": 0.35, "farewell": PulseFx.Kind.SWIRL },
	&"blind_astronomer": { "core": Vector2(0, 44), "color": "#c9b4ff", "bits": &"ether", "drip": 0.4, "farewell": PulseFx.Kind.GLYPH },
}
## Chispas que corren hacia el punto de luz.
const MOTES: int = 7

var _visual: EnemyVisual
var _look: Dictionary
var _tone: Color
var _heavy: bool = false
var _drip_left: float = randf()
## Aviso en curso: lo que lleva y lo que dura.
var _time: float = 0.0
var _seconds: float = 0.0
var _drawn: bool = false


## Le pone los suyos a un enemigo. Los jefes no están en LOOKS: tienen los propios.
static func attach(visual: EnemyVisual, data: EnemyData) -> EnemyFlair:
	if not LOOKS.has(data.id):
		return null
	var flair := EnemyFlair.new()
	flair._visual = visual
	flair._look = LOOKS[data.id]
	flair._tone = Color(flair._look.color)
	flair._heavy = flair._look.get("heavy", false)
	flair.material = Fx.GLOW_MATERIAL
	visual.tint = flair._tone
	visual.stepped.connect(flair._on_step)
	visual.add_child(flair)
	return flair


## Empieza a avisar: junta luz durante `seconds`.
func charge(seconds: float) -> void:
	_time = 0.0
	_seconds = maxf(seconds, 0.1)


## Suelta el golpe. `attack` es null si quien lo recibe por la red no sabe cuál es.
func release(attack: EnemyAttack) -> void:
	_seconds = 0.0
	var way := _visual.facing
	Fx.light(self, _core_at(), _tone, 0.9, 0.22)
	if attack == null:
		return
	Fx.debris(self, _visual.global_position + way * 6.0, _look.bits, 9, way, 1.3, _look.core.y)
	if attack.ranged:
		Fx.pulse(self, PulseFx.Kind.IMPACT_STAR, _core_at(), 16.0, _tone, 0.16)
	elif attack.params.shape == TelegraphParams.Shape.CONE:
		Fx.slash(self, _visual, way.angle(), attack.params.radius * 0.8, attack.params.angle_degrees, _tone, [-1.0, 1.0].pick_random(), _heavy)


## Se deshace a su manera.
func farewell(push: Vector2) -> void:
	Fx.debris(self, _visual.global_position, _look.bits, 16, push.normalized(), 1.4, _look.core.y)
	Fx.pulse(self, _look.farewell, _visual.global_position, 34.0 if _heavy else 24.0, _tone, 1.0 if _look.farewell == PulseFx.Kind.CRACKS else 0.5, null, true)
	Fx.light(self, _core_at(), _tone, 1.4 if _heavy else 1.0, 0.35)


func _process(delta: float) -> void:
	_time += delta
	var showing := _seconds > 0.0 and _visual.readying()
	if showing or _drawn:
		queue_redraw()
	_drawn = showing
	# De espaldas, el cuerpo tapa la luz.
	show_behind_parent = _visual.facing.y < -0.4
	_drip_left -= delta
	if _drip_left > 0.0 or _look.drip <= 0.0:
		return
	_drip_left = _look.drip * randf_range(0.7, 1.3)
	if not Settings.light and is_visible_in_tree() and get_viewport_rect().grow(24.0).has_point(get_global_transform_with_canvas().origin):
		Fx.debris(self, _visual.global_position + Vector2(randf_range(-9.0, 9.0), 0.0), _look.bits, 1, Vector2.ZERO, 0.3, _look.core.y)


func _core() -> Vector2:
	var core: Vector2 = _look.core
	return _visual.sprite.position + Vector2(_visual.facing.x * core.x, _visual.facing.y * core.x * 0.5 - core.y)


func _core_at() -> Vector2:
	return _visual.to_global(_core())


func _on_step() -> void:
	if not is_visible_in_tree() or _visual.flies:
		return
	Fx.debris(self, _visual.global_position, &"dust", 3 if _heavy else 1, -_visual.facing, 0.9 if _heavy else 0.5, 1.0)
	if _heavy:
		_visual.squash(Vector2(1.05, 0.95))
		Sfx.play(&"step", -9.0, _visual.global_position, 0.6)


## Cuanto más cerca del golpe, más luz y más rápido entran las chispas; al final, un destello en cruz.
func _draw() -> void:
	if not _drawn:
		return
	var at := _core().round()
	var full := clampf(_time / _seconds, 0.0, 1.0)
	var soft := 1.0 if CharacterVisual.flashes else 0.5
	var half := lerpf(5.0, 19.0 if _heavy else 15.0, full * full) + sin(_time * 34.0) * full
	draw_texture_rect(Fx.GLOW, Rect2(at - Vector2.ONE * half, Vector2.ONE * half * 2.0), false, Color(_tone, (0.15 + 0.65 * full) * soft))
	for i in MOTES:
		var run := fposmod(_time * (1.2 + full) + i * 0.37, 1.0)
		var spot := at + Vector2.from_angle(i * 2.4 + _time * 1.5) * (26.0 * (1.0 - run) + 2.0)
		draw_rect(Rect2(spot.round(), Vector2.ONE * (2.0 if run > 0.45 else 1.0)), Color(_tone.lightened(0.3), run))
	if full > 0.72:
		var reach := roundf(sin((full - 0.72) / 0.28 * PI) * (7.0 if _heavy else 5.0))
		draw_rect(Rect2(at - Vector2(reach, 0), Vector2(reach * 2.0 + 1.0, 1)), Color(_tone.lightened(0.6), soft))
		draw_rect(Rect2(at - Vector2(0, reach), Vector2(1, reach * 2.0 + 1.0)), Color(_tone.lightened(0.6), soft))
