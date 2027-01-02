class_name HomeGuest
extends Interactable
## Visita del día: un vecino de la ciudad se pasa por la casa en la que se está a gusto, opina de cómo la tienes y deja un detalle.

## Felicidad desde la que alguien se anima a venir.
const HAPPY: int = 45
const WHO: Array[String] = ["Mira", "Bram", "Kaelen", "Lyra", "Tork", "Vespera"]
## Lo que trae cada uno, una vez al día.
const GIFTS: Dictionary[String, Dictionary] = {
	"Mira": { &"seed_glow": 2 }, "Bram": { &"wood": 4 }, "Kaelen": { &"ore": 4 }, "Lyra": { &"ambar_savia": 90 }, "Tork": { &"fiber": 4 }, "Vespera": { &"seed_salt": 1 },
}
const HELLO: Dictionary[String, String] = {
	"Mira": "He olido la chimenea desde la plaza. ¿Hay algo al fuego?", "Bram": "Tierra firme. Más o menos. Me siento un rato, si no te importa.", "Kaelen": "Buena lumbre. El que enciende bien el fuego, trabaja bien.",
	"Lyra": "Vengo a tomar nota. Las casas también cuentan cosas.", "Tork": "Busqué por dónde entraría un enemigo. Por ningún sitio. Bien.", "Vespera": "Qué casa. Ya casi no parece que flotemos sobre la nada.",
}
## Lo que dicen de la casa según cómo sea.
const ABOUT_HOUSE: Dictionary[String, String] = {
	"frame": "Cal y vigas. Así eran todas, antes de la caída.", "north": "Con este tejado, la nieve ni se entera de que hay casa.", "shroom": "¿De verdad vives dentro de una seta? Me gusta.", "arcane": "Desde la ciudad se ven tus torres. Lo sabes, ¿verdad?",
}
const ABOUT_MANY: String = "Tienes la casa llena de cosas. Se nota que aquí vive alguien."
const ABOUT_TROPHIES: String = "No me acostumbro a que esas cabezas me miren mientras hablo."
const ABOUT_PET: String = "Ese bicho junto al fuego vive mejor que yo."

var who: String
var _lines: Array[String] = []
var _next: int = 0
var _mine: bool = false
var _visual: CharacterVisual
var _fidget: float = 3.0


## El hueco que necesita para estar de pie.
static func seat() -> HomeLayout.Piece:
	var place := HomeLayout.Piece.new()
	place.key = "guest"
	place.kind = &"plant"
	return place


static func create(view: Dictionary, mine: bool) -> HomeGuest:
	var node := HomeGuest.new()
	node.who = WHO[Contracts.today() % WHO.size()]
	node._mine = mine
	node.reach = 28.0
	node.prompt = "Hablar con %s" % node.who
	node._lines = [HELLO[node.who], ABOUT_HOUSE.get(view.style.get("house", "frame"), ABOUT_MANY)]
	if (view.trophies as Array).size() > 2:
		node._lines.append(ABOUT_TROPHIES)
	if not (view.pets as Array).is_empty():
		node._lines.append(ABOUT_PET)
	if (view.room as Array).filter(func(id: String) -> bool: return id != "").size() >= 6:
		node._lines.append(ABOUT_MANY)
	return node


func _ready() -> void:
	super()
	_visual = CharacterVisual.portrait(RaceDB.DEFAULT)
	add_child(_visual)
	_visual.set_person(Speakers.ALL[who].body)
	used.connect(_talk)


func _process(delta: float) -> void:
	_fidget -= delta
	var player := PlayerController.local(self)
	var near := player != null and player.global_position.distance_to(global_position) < 64.0
	_visual.facing = global_position.direction_to(player.global_position) if near else Vector2.DOWN
	if _fidget <= 0.0:
		_fidget = randf_range(4.0, 8.0)
		_visual.play_action(&"wave" if near else [&"use", &"drink"].pick_random())


func _talk(player: PlayerController) -> void:
	player.notice.emit("%s: «%s»" % [who, _lines[_next % _lines.size()]])
	_next += 1
	if _mine and SaveManager.profile.home.guest_gift():
		for id: StringName in GIFTS[who]:
			EconomyManager.add(id, GIFTS[who][id])
			player.notice.emit("%s te ha traído algo: %s x%d" % [who, EconomyManager.info(id).name, GIFTS[who][id]])
		Sfx.play(&"rare", -8.0)
