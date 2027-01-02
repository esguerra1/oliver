class_name ItemData
extends Resource
## Base de un objeto: lo que comparten todas sus copias. La rareza, la mejora y las runas van en ItemInstance.

enum Slot { WEAPON, CHEST, CAPE, NEXUS, HELM, SHOULDERS, GLOVES, BOOTS, AMULET, RING }
const SLOT_NAMES: Array[String] = ["Arma", "Pecho", "Capa", "Reliquia", "Casco", "Hombreras", "Guantes", "Botas", "Amuleto", "Anillo"]
## Cuánto vale una pieza pequeña (yelmo, botas, anillo…) al lado de una grande.
const SMALL_SHARE: float = 0.5

@export var id: StringName
@export var display_name: String
@export var slot: Slot = Slot.CHEST
@export var icon: StringName
## Bonificaciones en rareza Común y sin mejorar.
@export var stats: Dictionary = {}
@export var set_id: StringName
## Efectos propios que no crecen con la rareza ni con las mejoras.
@export var traits: Dictionary = {}
## De dónde sale: vacío, de cualquier parte; un bioma, solo de su botín; "forge", solo de la forja; "rare", de la
## forja o del botín Épico o mejor.
@export var source: StringName
## Solo armas.
@export var weapon_id: StringName


static func make(p_id: StringName, p_name: String, p_slot: Slot, p_icon: StringName, p_stats: Dictionary, p_set: StringName = &"") -> ItemData:
	var item := ItemData.new()
	item.id = p_id
	item.display_name = p_name
	item.slot = p_slot
	item.icon = p_icon
	item.stats = p_stats
	item.set_id = p_set
	return item


## Yelmo, hombreras, guantes, botas, amuleto o anillo: cuesta y vale menos, y no lleva runas.
func small() -> bool:
	return slot >= Slot.HELM


func share() -> float:
	return SMALL_SHARE if small() else 1.0


## Para encadenar tras make() en los objetos especiales.
func special(p_source: StringName, p_traits: Dictionary = {}) -> ItemData:
	source = p_source
	traits = p_traits
	return self
