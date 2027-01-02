extends Node
## v10.2: doce huecos, conjuntos de 2 y 4, ficha de personaje, transfiguración, títulos y poder aconsejado.
##   godot --path . res://tests/v102_smoke.tscn -- --no-save --touch

var main: Node
var fails: int = 0


func _ready() -> void:
	_pieces()
	_sets()
	_guise()
	_old_saves()
	_titles()
	StoryScene.auto = false
	main = preload("res://main.tscn").instantiate()
	add_child(main)
	await _window()
	await _powers()
	print("salida ", fails)
	get_tree().quit(1 if fails > 0 else 0)


func check(good: bool, what: String) -> void:
	print("  OK  " if good else "  FALLA  ", what)
	fails += 0 if good else 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _make(id: StringName, rarity: ItemDB.Rarity = ItemDB.Rarity.RARE, level: int = 8) -> ItemInstance:
	var item := ItemInstance.create(id, rarity, level)
	item.curse = &""
	return item


func _wear(profile: PlayerProfile, id: StringName, rarity: ItemDB.Rarity = ItemDB.Rarity.RARE) -> ItemInstance:
	var item := _make(id, rarity)
	profile.add_item(item)
	profile.equip(item)
	return item


func _pieces() -> void:
	var bad := ItemDB.ITEMS.keys().filter(func(id: StringName) -> bool: return Lore.item(id) == "" or not ResourceLoader.exists("res://assets/icons/%s.png" % ItemDB.ITEMS[id].icon) or not ResourceLoader.exists("res://assets/icons/small/%s.png" % ItemDB.ITEMS[id].icon))
	check(bad.is_empty(), "cada pieza tiene su dibujo y su frase %s" % [bad])
	for id: StringName in ItemDB.SETS:
		var slots := {}
		for piece: StringName in ItemDB.ITEMS:
			if ItemDB.ITEMS[piece].set_id == id:
				slots[ItemDB.ITEMS[piece].slot] = true
		check(slots.size() >= 6 and ArmorFrames.LOOKS.has(id), "%s: %d huecos distintos y sus colores" % [ItemDB.SETS[id].name, slots.size()])
	check(Biomes.ALL.keys().all(func(id: StringName) -> bool: return ItemDB.ITEMS.has(StringName("ring_%s" % id)) and Biomes.power(id, 2) > Biomes.power(id, 1) and Biomes.power(id, 1) > Biomes.power(id, 0)), "cada zona tiene su anillo y su poder aconsejado")
	var big := _make(&"chest_ash")
	var small := _make(&"helm_ash")
	check(small.runes.is_empty() and not big.runes.is_empty() and small.upgrade_cost() < big.upgrade_cost() and small.sell_price() < big.sell_price(), "las pequeñas cuestan la mitad y no llevan runas")
	check(small.power() == big.power() and small.tier() >= 1, "el poder mide la calidad, no el hueco")
	var profile := PlayerProfile.new()
	_wear(profile, &"ring_grove")
	_wear(profile, &"ring_cinder")
	check(profile.gear[&"ring_1"] != null and profile.gear[&"ring_2"] != null, "el segundo anillo va al dedo libre")
	_wear(profile, &"ring_court", ItemDB.Rarity.MYTHIC)
	check(profile.gear[&"ring_1"].base_id == &"ring_court" or profile.gear[&"ring_2"].base_id == &"ring_court", "y uno mejor, en lugar del peor")
	check(profile.bag.size() == 1, "el otro vuelve a la bolsa")


func _sets() -> void:
	var profile := PlayerProfile.new()
	var plain := profile.total_stats()
	for id: StringName in [&"helm_eclipse", &"shoulders_eclipse", &"gloves_eclipse"]:
		_wear(profile, id)
	check(profile.total_stats().get(&"flare", 0.0) < 1.0 and profile.set_counts()[&"eclipse"] == 3, "con tres, solo el bono de dos")
	_wear(profile, &"boots_eclipse")
	check(profile.total_stats().get(&"flare", 0.0) >= 1.0 and profile.titles.has(&"complete"), "con cuatro, su poder y un título")
	for slot: StringName in PlayerProfile.GEAR.slice(2):
		profile.unequip(slot)
	check(Outfit.worth(profile.total_stats()) - Outfit.worth(plain) < 0.01, "al quitarlas no queda nada")
	# Lo mejor cuenta los conjuntos y termina enseguida aunque la bolsa esté llena.
	while not profile.bag_full():
		profile.add_item(_make(ItemDB.ITEMS.keys().pick_random(), ItemDB.Rarity.COMMON))
	var from := Time.get_ticks_msec()
	Outfit.equip_best(profile)
	var took := Time.get_ticks_msec() - from
	check(took < 400 and profile.gear[&"helm"] != null, "ponerse lo mejor: %d ms" % took)
	var before := Outfit.worth(profile.total_stats())
	Outfit.equip_best(profile)
	check(Outfit.worth(profile.total_stats()) >= before - 0.01, "repetirlo no empeora")


func _guise() -> void:
	var profile := PlayerProfile.new()
	_wear(profile, &"helm_bark")
	var stats := profile.total_stats()
	check(not profile.disguise(&"helm", &"helm_court"), "no se copia lo que no se ha tenido")
	profile.add_item(_make(&"helm_court"))
	check(profile.disguise(&"helm", &"helm_court") and profile.outfit()[&"helm"] == &"helm_court" and profile.total_stats() == stats, "el aspecto cambia y las cifras no")
	check(not profile.disguise(&"chest", &"helm_court") and not profile.disguise(&"ring_1", Suit.HIDDEN), "cada cosa en su hueco")
	check(profile.disguise(&"helm", Suit.HIDDEN) and not profile.outfit().has(&"helm"), "el casco se puede ocultar")
	var copy := PlayerProfile.new()
	copy.load_dict(CloudDoc.to_save(JSON.parse_string(JSON.stringify(CloudDoc.from_save(profile.to_dict(), {}, 0.0)))))
	check(copy.guise == profile.guise and copy.gear[&"helm"].base_id == &"helm_bark", "y vuelve igual de la nube")
	var odd := Suit.read({ "helm": "helm_court", "boots": "helm_court", "chest": "../nada", "mantle": "cape_ash", "gloves": 7 })
	check(odd.size() == 2 and odd[&"helm"] == &"helm_court" and not Suit.mantle(odd).is_empty(), "lo que llega de otros se valida")
	check(SocialBook.read_card({ "k": { "helm": "helm_ash", "boots": "x" }, "t": "rey" }).k.get("helm") == "helm_ash" and SocialBook.read_card({ "t": "rey" }).t == "", "también en la tarjeta de un amigo")


func _old_saves() -> void:
	var old := PlayerProfile.new()
	old.load_dict({ "version": 2, "level": 12, "gear": { "weapon_1": { "id": "axe", "r": 2, "u": 4, "l": 7 }, "weapon_2": { "id": "scythe" }, "chest": {} } })
	check(old.gear[&"helm"] != null and old.gear[&"ring_2"] != null and old.gear[&"chest"] == null, "a quien ya jugaba, Kaelen le deja las piezas nuevas")
	check(old.gear[&"boots"].item_level == 12 and old.gear[&"boots"].rarity == ItemDB.Rarity.RARE, "de su nivel")
	old.unequip(&"helm")
	var again := PlayerProfile.new()
	again.load_dict(JSON.parse_string(JSON.stringify(old.to_dict())))
	check(again.gear[&"helm"] == null, "una sola vez")
	var fresh := PlayerProfile.new()
	fresh.load_dict({ "version": 2, "level": 1, "gear": { "weapon_2": { "id": "scythe" } } })
	check(fresh.gear[&"helm"] == null, "quien empieza las encuentra jugando")


func _titles() -> void:
	var profile := PlayerProfile.new()
	check(Titles.grant(profile).is_empty(), "al empezar, ningún título")
	var told: Array[StringName] = []
	profile.title_won.connect(func(id: StringName) -> void: told.append(id))
	profile.track(&"rank_s", 5)
	check(told.size() == 1 and told[0] == &"star" and &"aura_rank" in profile.cosmetics, "cinco rangos S: título y aureola")
	profile.title = &"star"
	var copy := PlayerProfile.new()
	copy.load_dict(JSON.parse_string(JSON.stringify(profile.to_dict())))
	check(copy.title == &"star" and copy.titles.has(&"star") and copy.feats[&"rank_s"] == 5, "se guarda")
	copy.load_dict({ "version": 2, "title": "star", "titles": { "star": 1, "x": 2 }, "feats": { "rank_s": -4 } })
	check(copy.title == &"", "y no se puede escribir a mano")


func _window() -> void:
	var profile := SaveManager.profile
	profile.wake = Awakening.Stage.ALL
	profile.seen_guides = {}
	for id: StringName in Guides.ALL:
		profile.seen_guides[id] = true
	main._host(&"hub")
	await wait(1.5)
	_wear(profile, &"helm_ash")
	profile.add_item(_make(&"helm_salt", ItemDB.Rarity.EPIC))
	main.ui.open_service(&"character", null)
	await wait(0.3)
	var window := main.ui._window as CharacterWindow
	check(window != null and window.find_children("*", "GearRow", true, false).size() == 13, "la ficha enseña doce huecos y la mascota")
	window._slot = &"helm"
	window._go_to(CharacterWindow.Mode.SWAP)
	await wait(0.1)
	check(window._trying != null and window._preview()[&"helm"] == window._trying.base_id, "lo que se prueba se ve puesto")
	profile.equip(window._trying, &"helm")
	check(profile.gear[&"helm"].base_id == &"helm_salt", "y se equipa")
	for page: int in CharacterWindow.Page.values():
		CharacterWindow.page = page
		window.refresh()
		await wait(0.05)
		check(window._body.get_child_count() > 0 and window.size.y <= get_viewport().get_visible_rect().size.y, "la pestaña %s cabe" % CharacterWindow.TABS[page])
	CharacterWindow.page = 0
	main.ui.close()
	await wait(0.2)
	var me: PlayerController = main.ui.player
	check(me.visual._suits.size() > 0 and me.visual._worn.has(&"helm"), "y se ve en el mapa")


func _powers() -> void:
	var me: PlayerController = main.ui.player
	me.life_state = PlayerController.LifeState.ALIVE
	for power: StringName in [&"ward", &"thirst", &"rally"]:
		me.stats[power] = 1.0
	me.shield = 0.0
	var stamp := SetPowers.dodged(me, -100000)
	check(is_equal_approx(me.shield, me.max_health() * SetPowers.WARD), "la esquiva perfecta da escudo")
	check(SetPowers.dodged(me, stamp) == stamp, "pero no sin parar")
	me.health = me.max_health() * 0.3
	var before := me.health
	SetPowers.ultimate(me, me.global_position)
	check(me.health > before, "la Ultimate devuelve vida")
	await wait(0.2)
	check(me._hasten > 0.0, "y acelera al grupo")
