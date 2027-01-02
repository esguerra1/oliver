class_name CloudDoc
extends RefCounted
## Traduce la partida (PlayerProfile.to_dict) al documento users/{uid} de la nube y de vuelta. Es solo un cambio de forma:
## quien valida lo que llega sigue siendo PlayerProfile.load_dict.

## Sección del documento -> { campo de la nube: campo de la partida }.
const SECTIONS: Dictionary[String, Dictionary] = {
	"profile": { "nombre": "name", "raza": "race", "nivel": "level", "xp": "xp", "talentos": "talents", "capitulo": "chapter", "capitulo_avance": "chapter_count", "capitulo_ultimo": "story_last", "capitulo_orden": "story_order", "recuerdos": "memories", "escenas": "scenes", "dicho": "said", "appearance": "appearance", "appearances": "appearances" },
	"equipment": { "equipado": "gear", "inventario": "bag", "mochila": "bag_more", "rachas": "droughts", "runas": "runes", "consumibles": "consumables", "atajos": "quick", "descansado": "rested", "comida": "food", "rastro": "remnant", "apariencia": "look", "transfiguracion": "guise", "cosmeticos": "cosmetics" },
	"pets": { "lista": "pets", "activa": "pet", "huevos": "eggs", "golosinas": "treats", "afinidad": "bonds", "caricias": "caressed" },
	"stats": { "dailyReward": "daily", "records_grietas": "rift_best", "grietas_cerradas": "rifts_won", "hazanas": "feats", "titulos": "titles", "titulo": "title", "mazmorras_completadas": "runs_won", "mazmorras": "cleared", "mejor_tiempo": "best_time", "contratos": "contracts", "seenGuides": "seenGuides", "despertar": "wake", "saveVersion": "version" },
}
const COINS: Array[String] = ["ambar_savia", "lagrimas_eter", "fragmentos_cromaticos"]


static func from_save(save: Dictionary, settings: Dictionary, created: float) -> Dictionary:
	var doc := {}
	for section in SECTIONS:
		doc[section] = {}
		for field: String in SECTIONS[section]:
			doc[section][field] = save.get(SECTIONS[section][field])
	var social: Dictionary = save.get("social", {})
	doc.profile.merge({ "tag": social.get("tag", ""), "creacion": created, "ultimoAcceso": Time.get_unix_time_from_system() })
	doc["economy"] = {}
	for coin in COINS:
		doc.economy[coin] = save.get("currencies", {}).get(coin, save.get("currencies", {}).get(StringName(coin), 0))
	var home: Dictionary = save.get("home", {})
	doc["island"] = { "parcelas": home.get("levels", {}), "bancales": (home.get("beds", []) as Array).map(func(bed: Dictionary) -> Dictionary: return {} if bed.is_empty() else { "cultivo": bed.crop, "plantedAt": bed.planted, "watered": bed.get("watered", 0), "fertilized": bed.get("fertilized", false) }),
			"cofre": home.get("chest", []), "maniqui": home.get("mannequin", {}), "corral_desde": home.get("pen_since", 0), "materiales": save.get("materials", {}),
			"cofre_runas": home.get("runes", {}), "cofre_ampliado": home.get("chest_more", 0), "worker": home.get("worker", {}), "adornos": home.get("decor", []), "adornos_propios": home.get("owned_decor", []), "mas": home.get("more", {}) }
	# Las conversaciones se quedan en el aparato: no hacen falta para seguir jugando.
	doc["social"] = { "amigos": social.get("friends", {}), "solicitudes": social.get("requests", {}), "enviadas": social.get("sent", {}), "config": settings }
	doc["updatedAt"] = save.get("saved_at", 0.0)
	return doc


static func to_save(doc: Dictionary) -> Dictionary:
	var save := {}
	for section in SECTIONS:
		var part := _part(doc, section)
		for field: String in SECTIONS[section]:
			if part.get(field) != null:
				save[SECTIONS[section][field]] = part[field]
	save["currencies"] = _part(doc, "economy")
	var island := _part(doc, "island")
	var beds: Array = []
	if island.get("bancales") is Array:
		for bed: Variant in island.bancales:
			beds.append({ "crop": bed.get("cultivo"), "planted": bed.get("plantedAt", 0), "watered": bed.get("watered", 0), "fertilized": bed.get("fertilized", false) } if bed is Dictionary and bed.has("cultivo") else {})
	save["home"] = { "levels": island.get("parcelas", {}), "beds": beds, "chest": island.get("cofre", []), "mannequin": island.get("maniqui", {}), "pen_since": island.get("corral_desde", 0), "decor": island.get("adornos", []), "owned_decor": island.get("adornos_propios", []),
			"runes": island.get("cofre_runas", {}), "chest_more": island.get("cofre_ampliado", 0), "worker": island.get("worker", {}), "more": island.get("mas", {}) }
	save["materials"] = island.get("materiales", {})
	var social := _part(doc, "social")
	save["social"] = { "tag": _part(doc, "profile").get("tag", ""), "friends": social.get("amigos", {}), "requests": social.get("solicitudes", {}), "sent": social.get("enviadas", {}) }
	save["saved_at"] = doc.get("updatedAt", 0.0)
	return save


## Huella de lo que importa: si no cambia, no hay nada que subir.
static func mark(doc: Dictionary) -> String:
	var core := doc.duplicate(true)
	core.erase("updatedAt")
	core.profile.erase("ultimoAcceso")
	# Pasa por JSON para que 5 y 5.0 o las claves de otro tipo no parezcan cambios.
	return JSON.stringify(_flat(JSON.parse_string(JSON.stringify(core)))).md5_text()


static func _flat(value: Variant) -> Variant:
	if value is Dictionary:
		var out := {}
		for key: Variant in value:
			out[str(key)] = _flat(value[key])
		return out
	if value is Array:
		return value.map(_flat)
	return float(value) if value is int else value


static func _part(doc: Dictionary, key: String) -> Dictionary:
	return doc[key] if doc.get(key) is Dictionary else {}
