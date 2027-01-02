class_name SocialBook
extends RefCounted
## La libreta social que se guarda con la partida y sus validaciones. Todo lo ajeno pasa por aquí antes de usarse.

const MAX_FRIENDS: int = 40
const MAX_RECENT: int = 12
const HISTORY: int = 40
const TEXT_LIMIT: int = 100


static func is_tag(text: String) -> bool:
	var cut := text.rfind("#")
	return cut >= 1 and cut <= PlayerProfile.NAME_LENGTH and text.length() == cut + 5 and text.substr(cut + 1).is_valid_int() and text.substr(cut + 1).unicode_at(0) != 45


static func tidy_tag(text: String) -> String:
	return text.strip_edges().replace(" #", "#").replace("# ", "#")


static func clean(raw: Variant, limit: int = TEXT_LIMIT) -> String:
	var out := ""
	for letter in str(raw).left(limit * 2):
		if letter.unicode_at(0) >= 32 and letter.unicode_at(0) != 127:
			out += letter
	return out.strip_edges().left(limit)


## Valida una tarjeta ajena; siempre devuelve todos los campos.
static func read_card(raw: Dictionary) -> Dictionary:
	var weapons: Array[String] = []
	if raw.get("w") is Array:
		for id: Variant in (raw.w as Array).slice(0, 2):
			if ItemDB.WEAPONS.has(StringName(str(id))):
				weapons.append(str(id))
	var look := {}
	var worn: Dictionary = raw.get("k") if raw.get("k") is Dictionary else {}
	for kind in Cosmetics.KINDS:
		look[String(kind)] = String(Cosmetics.valid(kind, worn.get(String(kind), "")))
	look.merge(PlayerProfile.plain(Suit.read(worn)))
	var pet := StringName(str(raw.get("p", "")))
	return { "n": PlayerProfile.clean_name(str(raw.get("n", ""))), "r": String(RaceDB.get_race(StringName(str(raw.get("r", "")))).id), "l": clampi(int(raw.get("l", 1)), 1, PlayerProfile.MAX_LEVEL), "s": clampi(int(raw.get("s", 0)), 0, Seals.PRIZES.size()),
			"p": String(pet) if PetDB.ALL.has(pet) else "", "t": String(raw.get("t", "")) if Titles.label(raw.get("t", "")) != "" else "", "pl": clampi(int(raw.get("pl", 1)), 1, PetDB.MAX_LEVEL), "w": weapons, "k": look, "a": Appearance.pack(Appearance.unpack(raw.get("a", ""), RaceDB.get_race(StringName(str(raw.get("r", "")))).id)), "g": clampf(float(raw.get("g", 0.0)) if raw.get("g") is float or raw.get("g") is int else 0.0, 0.0, 36000.0) }


static func card_of(player: PlayerController) -> Dictionary:
	return read_card({ "n": player.display_name, "r": String(player.race.id), "l": player.level, "p": String(player.pet_id), "pl": player.pet_level,
			"s": player.loadout.get("seals", 0), "t": String(player.title), "w": player.loadout.get("weapons", []), "k": player.loadout.get("look", {}), "a": Appearance.pack(player.appearance) })


static func blank() -> Dictionary:
	return { "tag": "", "friends": {}, "requests": {}, "sent": {}, "chats": {}, "unread": {}, "recent": [], "refused": [] }


## Rehace la libreta desde el disco quedándose solo con lo que tiene sentido.
static func restore(raw: Variant) -> Dictionary:
	var out := blank()
	if not raw is Dictionary:
		return out
	out.tag = str(raw.get("tag", "")) if is_tag(str(raw.get("tag", ""))) else ""
	for shelf: String in ["friends", "requests", "sent"]:
		var stored: Variant = raw.get(shelf)
		if stored is Dictionary:
			for other: Variant in stored:
				var entry: Variant = stored[other]
				if is_tag(str(other)) and entry is Dictionary and str(entry.get("link", "")).length() == 32 and out[shelf].size() < MAX_FRIENDS:
					out[shelf][str(other)] = { "link": str(entry.link) }
					if shelf != "sent":
						out[shelf][str(other)]["card"] = read_card(entry.get("card") if entry.get("card") is Dictionary else {})
	var chats: Variant = raw.get("chats")
	if chats is Dictionary:
		for other: Variant in chats:
			if out.friends.has(str(other)) and chats[other] is Array:
				out.chats[str(other)] = []
				for line: Variant in (chats[other] as Array).slice(-HISTORY):
					if line is Dictionary:
						out.chats[str(other)].append({ "me": bool(line.get("me", false)), "t": clean(line.get("t", "")), "id": str(line.get("id", "")).left(12), "ok": bool(line.get("ok", true)) })
	var counts: Variant = raw.get("unread")
	if counts is Dictionary:
		for other: Variant in counts:
			if out.friends.has(str(other)):
				out.unread[str(other)] = clampi(int(counts[other]), 0, 99)
	if raw.get("recent") is Array:
		for entry: Variant in (raw.recent as Array).slice(0, MAX_RECENT):
			if entry is Dictionary and is_tag(str(entry.get("tag", ""))):
				out.recent.append({ "tag": str(entry.tag), "card": read_card(entry.get("card") if entry.get("card") is Dictionary else {}) })
	if raw.get("refused") is Array:
		for other: Variant in (raw.refused as Array).slice(-60):
			out.refused.append(str(other).left(24))
	return out
