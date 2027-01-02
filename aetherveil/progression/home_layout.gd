class_name HomeLayout
extends RefCounted
## Dónde está cada cosa de la casa y de la isla. Todo tiene su sitio de serie y el dueño puede moverlo: lo movido se guarda como
## { clave: [x, y, seña] } y aquí se resuelve la lista completa, igual para el dueño, para una visita, para el modo decorar y para las pruebas.

## Señas: mirar al otro lado, y guardado (solo lo que venía con la isla).
const FLIP: int = 1
const STORED: int = 2
## A qué se ajusta lo que se mueve.
const STEP: float = 4.0
const MOST: int = 260

## Suelo de cada nivel, igual que SIZES en tools/world/build_house.py, y alto de la pared del fondo.
const ROOMS: Array[Vector2] = [Vector2(220, 124), Vector2(440, 184), Vector2(560, 216)]
const WALL: float = 76.0
## Ventanas, desde el centro (WINDOWS en build_house.py), y su tamaño.
const WINDOWS: Array[Array] = [[-80.0], [-192.0], [-250.0, -200.0]]
const GLASS := Vector2(32, 26)
## La puerta queda libre.
const DOOR := Vector2(48, 26)
## Muebles por nivel: objeto y sitio respecto al centro del suelo. La chimenea manda y los asientos la miran; lo alto va contra la pared,
## cada zona (dormir, leer, cocinar) en su lado.
const FURNITURE: Array[Array] = [
	[[&"fireplace", Vector2(0, -48)], [&"home_bed", Vector2(-78, -12)], [&"coffer", Vector2(80, -42)], [&"table", Vector2(-66, 44)], [&"plant", Vector2(92, 52)]],
	[[&"fireplace", Vector2(0, -78)], [&"home_bed", Vector2(-188, -42)], [&"bookshelf", Vector2(-130, -78)], [&"coffer", Vector2(-76, -72)], [&"counter", Vector2(156, -72)], [&"table", Vector2(150, -8)], [&"stand", Vector2(-184, -2)], [&"plant", Vector2(84, -74)]],
	[[&"fireplace", Vector2(0, -94)], [&"home_bed", Vector2(-246, -58)], [&"coffer", Vector2(-246, -14)], [&"stand", Vector2(-190, -80)], [&"bookshelf", Vector2(-134, -94)], [&"desk", Vector2(-170, 6)], [&"counter", Vector2(228, -88)], [&"table", Vector2(196, 2)], [&"plant", Vector2(262, 30)], [&"plant", Vector2(-262, 30)]],
]
## Trofeos: una fila frente a la puerta; en la casa grande, el de Maitehk va aparte, junto al fuego, y los que faltan dejan su pedestal vacío.
const TROPHIES: Array[Array] = [
	[],
	[Vector2(-58, 84), Vector2(58, 84), Vector2(-114, 84), Vector2(114, 84), Vector2(-170, 84), Vector2(170, 84)],
	[Vector2(-64, 100), Vector2(64, 100), Vector2(-120, 100), Vector2(120, 100), Vector2(-176, 100), Vector2(176, 100), Vector2(-234, 100), Vector2(234, 100), Vector2(146, -84)],
]
const TROPHY_ORDER: Array[String] = ["grove", "cinder", "dunes", "sunken", "quartz", "eclipse", "mire", "peaks", "court"]
## Lo que se usa: hay que poder llegar hasta ello.
const USEFUL: Array[StringName] = [&"fireplace", &"home_bed", &"coffer", &"counter", &"table", &"stand", &"arcon", &"arcon_gold"]
const NAMES: Dictionary[StringName, String] = {
	&"fireplace": "Chimenea", &"home_bed": "Cama", &"coffer": "Cofre", &"counter": "Cocina", &"table": "Mesa", &"stand": "Maniquí", &"bookshelf": "Librería", &"desk": "Escritorio", &"plant": "Maceta", &"relic_dais": "Pedestal",
}
const BODY: float = 8.0
const CELL: float = 8.0


class Piece:
	var key: String
	var kind: StringName
	## Para qué sirve, lleve el dibujo que lleve: &"home_bed", &"fireplace"...
	var role: StringName
	## &"floor", &"wall" o &"rug"; en la isla, &"yard".
	var place: StringName = &"floor"
	var at: Vector2
	var home: Vector2
	var flip: bool = false
	var fixed: bool = true

	## Lo que pisa, en las coordenadas de `at`.
	func foot() -> Rect2:
		return HomeLayout.foot(kind, at)


## Base de un objeto: su caja, su círculo o, si se atraviesa, una mata pequeña.
static func foot(kind: StringName, at: Vector2) -> Rect2:
	var data := WorldProp.KINDS[kind]
	var size: Vector2 = data.get("box", Vector2.ZERO)
	if size == Vector2.ZERO:
		var radius: float = maxf(data.get("radius", 0.0), 5.0)
		size = Vector2((radius + float(data.get("length", 0.0))) * 2.0, radius * 2.0)
	return Rect2(at - Vector2(size.x * 0.5, size.y), size)


## Solo números con sentido. `keys` vacío: cualquiera (el disco); los de más se pierden.
static func read(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for key: Variant in raw:
			var spot: Variant = raw[key]
			if out.size() >= MOST or str(key).length() > 48 or not spot is Array or (spot as Array).size() < 2:
				continue
			if (spot as Array).all(func(n: Variant) -> bool: return (n is int or n is float) and is_finite(n)):
				out[str(key)] = [clampi(int(spot[0]), -900, 900), clampi(int(spot[1]), -700, 700), clampi(int(spot[2]), 0, 3) if spot.size() > 2 else 0]
	return out


static func _place(piece: Piece, moved: Dictionary) -> Piece:
	piece.home = piece.at
	if moved.has(piece.key):
		piece.at = Vector2(moved[piece.key][0], moved[piece.key][1])
		piece.flip = (int(moved[piece.key][2]) & FLIP) != 0
	return piece


static func _piece(key: String, kind: StringName, at: Vector2, place: StringName = &"floor", fixed: bool = true) -> Piece:
	var out := Piece.new()
	out.key = key
	out.kind = kind
	out.role = kind
	out.at = at
	out.place = place
	out.fixed = fixed
	return out


## Todo lo que hay dentro de la casa. `decor`: lo puesto (HomeState.room). Una pieza nueva sin sitio busca el primer hueco.
static func room(level: int, style: Dictionary, trophies: Array, decor: Array, moved: Dictionary) -> Array[Piece]:
	var out: Array[Piece] = []
	if level <= 0:
		return out
	for i in FURNITURE[level - 1].size():
		var piece := _place(_piece("f%d" % i, FURNITURE[level - 1][i][0], FURNITURE[level - 1][i][1]), moved)
		piece.kind = HomeStyle.furniture(style, piece.role)
		out.append(piece)
	var won := TROPHY_ORDER.filter(func(id: String) -> bool: return id in trophies)
	var spots: Array = TROPHIES[level - 1]
	var row: Array = TROPHY_ORDER if level == 3 else won.slice(-spots.size()) if not spots.is_empty() else []
	for i in row.size():
		out.append(_place(_piece("t%d" % i, StringName("trophy_" + (row[i] if row[i] in won else "empty")), spots[i]), moved))
	var homeless: Array[Piece] = []
	for i in mini(decor.size(), Decor.OPEN[level]):
		if decor[i] == "":
			continue
		var at: Variant = Decor.ROOM_SPOTS[level - 1][i] if i < Decor.ROOM_SPOTS[level - 1].size() else null
		var piece := _place(_piece("d%d" % i, StringName(decor[i]), at if at != null else Vector2.ZERO, Decor.ROOM[i], false), moved)
		# Sin sitio de serie, o con una pieza que ahí no cabe, busca hueco.
		if not moved.has(piece.key) and (at == null or problem(out, piece, piece.at, level) != ""):
			homeless.append(piece)
		else:
			out.append(piece)
	for piece in homeless:
		piece.at = free_spot(out, piece, level)
		if piece.at != Vector2.INF:
			out.append(piece)
	return out


## El primer hueco donde cabe, del fondo a la puerta: con aire alrededor si se puede. INF si no hay.
static func free_spot(pieces: Array[Piece], piece: Piece, level: int) -> Vector2:
	var half := ROOMS[level - 1] * 0.5
	var from := Vector2(-half.x + 8, -half.y + 20)
	var to := half
	if piece.place == &"wall":
		from.y = -half.y - 36
		to.y = -half.y
	elif piece.place == &"rug":
		from = Vector2(-half.x + 72, -half.y + 28)
	for airy: bool in [true, false] if piece.place == &"floor" else [false]:
		for y in range(int(from.y), int(to.y), 12):
			for x in range(int(from.x), int(to.x), 12):
				var at := Vector2(x, y)
				if (piece.place != &"floor" or _airy(pieces, piece.kind, at, 8.0 if airy else 0.0)) and problem(pieces, piece, at, level) == "":
					return at
	return Vector2.INF


## ¿Queda aire alrededor y no tapa, tampoco con su altura, lo que se usa?
static func _airy(pieces: Array[Piece], kind: StringName, at: Vector2, air: float) -> bool:
	var base := foot(kind, at)
	var tall := clampf(WorldProp.art_rect(kind).size.y - 20.0, 24.0, 80.0)
	return pieces.all(func(other: Piece) -> bool:
		return other.place != &"floor" or not (other.foot().grow_individual(0, 0, 0, tall) if other.role in USEFUL else other.foot().grow(air)).intersects(base))


static func snap(at: Vector2) -> Vector2:
	return (at / STEP).round() * STEP


## Por qué una pieza no puede ir ahí dentro; vacío si puede.
static func problem(pieces: Array[Piece], piece: Piece, at: Vector2, level: int) -> String:
	var half := ROOMS[level - 1] * 0.5
	if piece.place == &"wall":
		var art := WorldProp.art_rect(piece.kind)
		art.position += at
		if art.position.x < -half.x or art.end.x > half.x or art.position.y < -half.y - WALL or art.end.y > -half.y + 2.0:
			return "Va colgado en la pared"
		for other in pieces:
			if other.key != piece.key and other.place == &"wall":
				var taken := WorldProp.art_rect(other.kind)
				taken.position += other.at
				if taken.intersects(art):
					return "Choca con lo que ya cuelga"
		for x: float in WINDOWS[level - 1]:
			if Rect2(Vector2(x - GLASS.x * 0.5, -half.y - WALL + 15.0), GLASS).intersects(art):
				return "Taparía la ventana"
		return ""
	if piece.place == &"rug":
		return "" if Rect2(-half, half * 2.0).grow(6.0).encloses(Rect2(at - Vector2(70, 26), Vector2(140, 52))) else "No cabe entera"
	var base := foot(piece.kind, at)
	if not Rect2(-half + Vector2(2, 0), half * 2.0 - Vector2(4, 2)).encloses(base):
		return "Se sale del suelo"
	if Rect2(Vector2(-DOOR.x * 0.5, half.y - DOOR.y), DOOR).intersects(base):
		return "Taparía la puerta"
	var solid: Array[Rect2] = [base]
	for other in pieces:
		if other.key == piece.key or other.place != &"floor":
			continue
		if other.foot().intersects(base):
			return "Choca con otra cosa"
		solid.append(other.foot())
	for other in pieces:
		if other.key != piece.key and other.role in USEFUL and not _reaches(solid, other.foot(), half):
			return "No se podría llegar a todo"
	return "" if piece.role not in USEFUL or _reaches(solid, base, half) else "No se podría llegar a ello"


## ¿Se llega andando desde la puerta hasta tocar esa base?
static func _reaches(solid: Array[Rect2], goal: Rect2, half: Vector2) -> bool:
	return _walkable(solid, half).keys().any(func(cell: Vector2i) -> bool: return goal.grow(BODY + 7.0).has_point(Vector2(cell) * CELL))


static var _last_solid: Array[Rect2] = []
static var _last_walk: Dictionary[Vector2i, bool] = {}


## Casillas a las que llega un cuerpo desde la puerta. Se guarda la última cuenta: al comprobar una pieza se pregunta por cada mueble.
static func _walkable(solid: Array[Rect2], half: Vector2) -> Dictionary[Vector2i, bool]:
	if solid == _last_solid and not _last_walk.is_empty():
		return _last_walk
	var blocks := solid.map(func(rect: Rect2) -> Rect2: return rect.grow(BODY - 1.0))
	var inside := Rect2(-half, half * 2.0).grow(-BODY)
	var seen: Dictionary[Vector2i, bool] = {}
	var todo: Array[Vector2i] = [Vector2i(0, floori((half.y - BODY) / CELL))]
	while not todo.is_empty():
		var cell: Vector2i = todo.pop_back()
		var at := Vector2(cell) * CELL
		if seen.has(cell) or not inside.has_point(at) or blocks.any(func(rect: Rect2) -> bool: return rect.has_point(at)):
			continue
		seen[cell] = true
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			todo.append(cell + step)
	_last_solid = solid.duplicate()
	_last_walk = seen
	return seen
