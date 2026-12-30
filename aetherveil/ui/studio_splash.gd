class_name StudioSplash
extends Control
## Presentación del estudio: dos segundos de logo pixel que se arma solo, con su acorde. Un toque la salta.
## Debajo ya está el menú cargado, así que no alarga el arranque: lo tapa mientras se preparan los sonidos.

## Cámbialo por el nombre de tu estudio.
const STUDIO_NAME: String = "RAÍZ FLOTANTE"
const LENGTH: float = 2.2
## Un cristal con raíces: cada letra es un color; el punto, vacío.
const LOGO: PackedStringArray = [
	".......w.......",
	"......wlv......",
	"......wlv......",
	".....wwlvv.....",
	".....wllvv.....",
	"..c..wllvp..c..",
	".cb.wwllvvp.cb.",
	".cb.wlllvvp.cb.",
	".cbbwlllvvpcbb.",
	"..cbwlllvvpcb..",
	"...bbllvvppb...",
	"....ggggggg....",
	"...gmgggmggg...",
	".tttrtrrtrttt..",
	"...r.tr.r.tr...",
	"...t..r.t..r...",
	"......t...t....",
]
const INKS: Dictionary[String, Color] = {
	"w": Color("#f4ecff"), "l": Color("#cbb2ff"), "v": Color("#9a72ea"), "p": Color("#6a46b8"), "c": Color("#c9fff4"), "b": Color("#5ad6c8"),
	"g": Color("#7db56c"), "m": Color("#b6e08a"), "t": Color("#8a5f45"), "r": Color("#5f3f38"),
}
const DOT: float = 5.0

var _time: float = 0.0
var _dots: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	z_index = 50
	for y in LOGO.size():
		for x in LOGO[y].length():
			var ink := LOGO[y][x]
			if ink != ".":
				_dots.append({ "to": Vector2(x - 7.5, y - 9.0) * DOT, "from": Vector2.from_angle(randf() * TAU) * randf_range(120.0, 260.0), "wait": (LOGO.size() - y) * 0.022 + randf() * 0.12, "color": INKS[ink] })
	Sfx.play(&"logo", 0.0)
	SoundFx.warm_up(get_tree())


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed or event is InputEventScreenTouch and event.pressed:
		_time = maxf(_time, LENGTH - 0.3)


func _process(delta: float) -> void:
	# Un tirón de carga no se come la animación.
	_time += minf(delta, 0.05)
	modulate.a = clampf((LENGTH - _time) / 0.3, 0.0, 1.0)
	if _time >= LENGTH:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#120b1f"))
	var center := (size * 0.5 - Vector2(0, 26)).round()
	var bloom := clampf((_time - 0.6) / 0.25, 0.0, 1.0) * (1.0 - clampf((_time - 0.85) / 0.7, 0.0, 1.0))
	for i in 3:
		draw_circle(center, 40.0 + i * 26.0, Color("#9a72ea", 0.05 + bloom * 0.12))
	for dot in _dots:
		var step := clampf((_time - float(dot.wait)) / 0.42, 0.0, 1.0)
		var at: Vector2 = (dot.from as Vector2).lerp(dot.to, 1.0 - pow(1.0 - step, 3.0))
		var color: Color = dot.color
		# Brillo que cruza el cristal en diagonal cuando ya está armado.
		var sweep: float = absf((dot.to.x + dot.to.y) - lerpf(-110.0, 110.0, (_time - 0.75) / 0.5))
		if _time > 0.75 and sweep < 12.0:
			color = color.lerp(Color.WHITE, 0.8)
		draw_rect(Rect2((center + at).round(), Vector2(DOT, DOT)), Color(color, minf(1.0, step * 3.0)))
	var font := UiKit.TITLE_FONT
	var wide := font.get_string_size(STUDIO_NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	var x := size.x * 0.5 - wide * 0.5
	for i in STUDIO_NAME.length():
		var step := clampf((_time - 0.62 - i * 0.03) / 0.16, 0.0, 1.0)
		var letter := STUDIO_NAME[i]
		draw_string(font, Vector2(roundf(x), roundf(center.y + 82.0 - sin(step * PI) * 7.0)), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("#ffe2a0", step))
		x += font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	var small := "presenta"
	var end := clampf((_time - 1.15) / 0.2, 0.0, 1.0)
	draw_string(UiKit.FONT, Vector2(roundf(size.x * 0.5 - UiKit.FONT.get_string_size(small, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x * 0.5), center.y + 98.0), small, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#8d7bd8", end))
