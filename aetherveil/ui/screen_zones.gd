class_name ScreenZones
extends RefCounted
## Partes de la pantalla que ya ocupa la interfaz. Lo que se escribe en el suelo (nombres del botín) las consulta para no
## quedar debajo.

static var taken: Array[Rect2] = []


static func covers(area: Rect2) -> bool:
	return taken.any(func(zone: Rect2) -> bool: return zone.intersects(area))
