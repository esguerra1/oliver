class_name CharacterPages
extends RefCounted
## Las pestañas de lectura de la ficha: conjuntos, habilidades y títulos. Cada una devuelve su lista ya hecha; no guardan nada.

const ACTIVE := Color("#ffd98a")


static func _card(inside: Control, lit: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override(&"panel", UiKit.box("button_hover" if lit else "box", 4, 5))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	inside.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(inside)
	return card


static func _column() -> VBoxContainer:
	var list := VBoxContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_theme_constant_override(&"separation", 2)
	return list


# --- Conjuntos --------------------------------------------------------------------------------------

## Lo que llevas puesto primero; de cada uno, sus piezas (apagada la que no has visto), lo que da y dónde sale.
static func sets(profile: PlayerProfile, width: float) -> Control:
	var list := _column()
	list.add_child(UiKit.paragraph("Dos piezas del mismo conjunto ya dan algo; con cuatro se despierta su poder. Cada pieza sube de Tier con su Poder: II desde %d, III desde %d, IV desde %d y V desde %d." % Outfit.TIERS.slice(1), width))
	var counts := profile.set_counts()
	var order: Array = ItemDB.SETS.keys()
	order.sort_custom(func(a: StringName, b: StringName) -> bool: return counts.get(a, 0) > counts.get(b, 0) or counts.get(a, 0) == counts.get(b, 0) and ItemDB.SETS.keys().find(a) < ItemDB.SETS.keys().find(b))
	var worn := profile.gear.values().filter(func(item: ItemInstance) -> bool: return item != null).map(func(item: ItemInstance) -> StringName: return item.base_id)
	for id: StringName in order:
		var info: Dictionary = ItemDB.SETS[id]
		var count: int = counts.get(id, 0)
		var box := _column()
		box.add_child(UiKit.row([UiKit.label("%s  %d/4" % [info.name, mini(4, count)], ACTIVE if count >= 2 else UiKit.TEXT), UiKit.space(), UiKit.label(_where(id), UiKit.DIM)]))
		var pieces := HBoxContainer.new()
		pieces.add_theme_constant_override(&"separation", 1)
		for piece: StringName in ItemDB.ITEMS:
			if ItemDB.ITEMS[piece].set_id == id:
				var icon := UiKit.icon(ItemDB.ITEMS[piece].icon)
				icon.modulate = Color.WHITE if piece in worn else Color(0.62, 0.6, 0.72) if profile.found.has(piece) else Color(0.16, 0.14, 0.24)
				pieces.add_child(icon)
		box.add_child(pieces)
		box.add_child(UiKit.paragraph("2 piezas: %s" % Stats.describe_all(info.stats, ", "), width - 12.0, ACTIVE if count >= 2 else UiKit.DIM))
		box.add_child(UiKit.paragraph("4 piezas: %s" % Stats.describe_all(info.four, ", "), width - 12.0, ACTIVE if count >= 4 else UiKit.DIM))
		list.add_child(_card(box, count >= 2))
	return list


static func _where(set_id: StringName) -> String:
	var biome := Biomes.with_set(set_id)
	if biome != &"":
		return String(Biomes.ALL[biome].name)
	for id: StringName in ItemDB.ITEMS:
		if ItemDB.ITEMS[id].set_id == set_id:
			var source := ItemDB.ITEMS[id].source
			return String(Biomes.ALL[source].name) if Biomes.ALL.has(source) else "Forja especial de Kaelen"
	return ""


# --- Habilidades ------------------------------------------------------------------------------------

static func skills(profile: PlayerProfile, width: float) -> Control:
	var list := _column()
	var race := RaceDB.get_race(profile.race)
	var box := _column()
	box.add_child(UiKit.label("%s · %s" % [race.display_name, race.role], race.color))
	box.add_child(UiKit.paragraph(race.passive_description, width - 12.0, UiKit.TEXT))
	list.add_child(_card(box, false))
	for skill: SkillData in [race.active_skill, race.ultimate]:
		if skill != null:
			list.add_child(_skill(skill, "Ultimate" if skill == race.ultimate else "De tu raza", race.color, width))
	for slot: StringName in [&"weapon_1", &"weapon_2"]:
		var weapon := ItemDB.WEAPONS[profile.gear[slot].data().weapon_id]
		list.add_child(UiKit.label("%s: %s" % [PlayerProfile.SLOT_NAMES[slot], weapon.display_name], weapon.color))
		list.add_child(_skill(weapon.basic_attack, "Básico", weapon.color, width))
		list.add_child(_skill(weapon.skill_1, "Habilidad", weapon.color, width))
		list.add_child(_skill(weapon.focus_skill, "Con Foco", weapon.color, width))
	return list


static func _skill(skill: SkillData, kind: String, color: Color, width: float) -> Control:
	var words := _column()
	words.add_theme_constant_override(&"separation", 0)
	words.add_child(UiKit.row([UiKit.label(skill.display_name, color), UiKit.label(kind, UiKit.GOLD), UiKit.space(), UiKit.label("%s s" % String.num(skill.cooldown, 1).trim_suffix(".0"), UiKit.DIM)]))
	words.add_child(UiKit.paragraph(skill.description, width - 46.0, UiKit.TEXT))
	var line := UiKit.row([UiKit.icon(skill.icon), words])
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return _card(line, false)


# --- Títulos ----------------------------------------------------------------------------------------

## `wear`: se llama con el título elegido, o vacío para quitárselo.
static func titles(profile: PlayerProfile, width: float, wear: Callable) -> Control:
	var list := _column()
	list.add_child(UiKit.paragraph("Se lee bajo tu nombre y lo ven los demás. Llevas %d de %d." % [profile.titles.size(), Titles.ALL.size()], width))
	for id: StringName in Titles.ALL:
		var info: Dictionary = Titles.ALL[id]
		var done := profile.titles.has(id)
		var words := _column()
		words.add_theme_constant_override(&"separation", 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(UiKit.label("«%s»" % info.name, info.color if done else UiKit.DIM))
		var text: String = info.text
		if info.has("gift"):
			text += ". Trae: %s" % Cosmetics.ALL[info.gift].name
		words.add_child(UiKit.paragraph(text, width - 90.0, UiKit.TEXT if done else UiKit.DIM))
		var worn := profile.title == id
		var end: Control = UiKit.big_button("Quitar" if worn else "Llevar", wear.bind(&"" if worn else id)) if done else UiKit.label("%d/%d" % [Titles.progress(profile, id), info.need], UiKit.GOLD)
		end.custom_minimum_size.x = 56
		list.add_child(_card(UiKit.row([words, end]), worn))
	return list
