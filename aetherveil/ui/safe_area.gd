class_name SafeArea
extends RefCounted
## Bordes del teléfono que no se deben usar (muesca, esquinas redondas, barra de inicio): los env(safe-area-inset-*) de la
## página, pasados a píxeles del juego. Fuera del navegador se le preguntan al sistema.

## Cada cuánto se vuelve a mirar: solo cambia al girar el teléfono.
const EVERY: float = 1.0

static var left: float = 0.0
static var top: float = 0.0
static var right: float = 0.0
static var bottom: float = 0.0
static var _wait: float = 0.0


## `screen`: tamaño del juego (480x270 o más ancho).
static func update(screen: Vector2, delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or not TouchControls.active:
		return
	_wait = EVERY
	var part := WebShell.safe_area()
	if part == Vector4.ZERO and OS.has_feature("mobile"):
		var window := Vector2(DisplayServer.window_get_size())
		var free := Rect2(DisplayServer.get_display_safe_area())
		if window.x > 0.0 and free.has_area():
			part = Vector4(free.position.x / window.x, free.position.y / window.y, 1.0 - free.end.x / window.x, 1.0 - free.end.y / window.y)
	put(screen, part)


## Partes de la pantalla (0 a 1): izquierda, arriba, derecha y abajo. Nunca más de un sexto: un dato raro no descoloca nada.
static func put(screen: Vector2, part: Vector4) -> void:
	part = part.clamp(Vector4.ZERO, Vector4.ONE * 0.16)
	left = ceilf(part.x * screen.x)
	top = ceilf(part.y * screen.y)
	right = ceilf(part.z * screen.x)
	bottom = ceilf(part.w * screen.y)


## Encoge un control de pantalla completa a la zona segura.
static func fit(control: Control) -> void:
	control.offset_left = left
	control.offset_top = top
	control.offset_right = -right
	control.offset_bottom = -bottom
