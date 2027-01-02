extends SceneTree
## Saca del juego lo que necesita la página de revisar dibujos: nombres y animaciones. Lo llama build_review.py.
##   godot --headless --path . --script res://tools/review/export.gd -- salida.json carpeta_de_cabezas

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	# Se cargan aquí, y no arriba, porque necesitan los autoloads ya en marcha.
	var db: GDScript = load("res://entities/enemies/enemy_data.gd")
	var visual: GDScript = load("res://entities/enemies/enemy_visual.gd")
	var body: GDScript = load("res://entities/player/character_visual.gd")
	var races: GDScript = load("res://races/race_db.gd")
	var look: GDScript = load("res://entities/player/appearance.gd")
	var anchors: GDScript = load("res://entities/player/head_anchors.gd")
	var out := {
		"version": ProjectSettings.get_setting("application/config/version"),
		"enemies": {}, "pets": {}, "bosses": {}, "races": {}, "weapons": {}, "icons": {},
		"enemy_clips": {}, "sheets": load("res://fx/sheet_fx.gd").SHEETS, "body_clips": {}, "at": Array(anchors.AT), "eyes": {},
		"body_frames": { "count": body.COLUMNS, "cell": anchors.CELL, "foot": anchors.FOOT, "at": {} }, "people": {},
	}
	for list: Dictionary in [load("res://entities/player/character_frames.gd").AT, load("res://entities/npc/people_frames.gd").AT]:
		for id: StringName in list:
			out.body_frames.at[id] = Array(list[id])
	var folk: Dictionary = load("res://lore/speakers.gd").ALL
	for who: String in folk:
		out.people[folk[who].body] = who
	var foes: GDScript = load("res://entities/enemies/enemy_frames.gd")
	for id: StringName in visual.SPEEDS:
		out.enemy_clips[id] = foes.CLIPS[visual.SAME.get(id, id)] + visual.SPEEDS[id]
	out.enemy_frames = { "count": foes.COUNT, "at": {} }
	for id: StringName in foes.PACKED:
		out.enemy_frames.at[id] = [db.DB[id].cell, db.DB[id].foot] + Array(foes.of(id))
	# Los jefes tienen hoja propia, recortada, y cinco ataques con nombre.
	var frames: GDScript = load("res://entities/enemies/boss_frames.gd")
	var pace: Dictionary = load("res://entities/enemies/boss_visual.gd").PACE
	out.boss_clips = {}
	for id: StringName in frames.CLIPS:
		out.boss_clips[id] = [frames.CLIPS[id][0], frames.CLIPS[id][1], pace[id][0], pace[id][1]]
	out.boss_frames = { "count": frames.COUNT, "cell": frames.CELL, "foot": frames.FOOT, "first": frames.FIRST, "act": frames.READY + frames.HIT + frames.REST, "acts": frames.ACTS, "sizes": frames.SIZES, "at": {} }
	# Las criaturas guardan el número de cada tono; la página les pone el color.
	out.inks = frames.INK.merged(foes.INK)
	for id: StringName in frames.AT:
		out.boss_frames.at[id] = Array(frames.AT[id])
	for id: StringName in db.DB:
		out.enemies[id] = db.DB[id].title
	for biome: Dictionary in load("res://run/biomes.gd").ALL.values():
		out.bosses[biome.boss] = biome.boss_name
		var grown := StringName("%s_2" % biome.boss)
		if frames.AT.has(grown):
			out.bosses[grown] = "%s, transformado" % biome.boss_name
	var pets: Dictionary = load("res://entities/pet/pet_db.gd").ALL
	out.pet_forms = load("res://entities/pet/pet_db.gd").FORM_NAMES
	for id: StringName in pets:
		out.pets[id] = pets[id].name
	for id: StringName in body.CLIPS:
		var clip: RefCounted = body.CLIPS[id]
		out.body_clips[id] = [clip.first, clip.count, clip.fps, clip.loop]
	for id: StringName in races.RACES:
		out.races[id] = races.RACES[id].display_name
		out.eyes[id] = Array(anchors.EYES[id])
		(look.head_sheet(look.default_for(id)) as Texture2D).get_image().save_png("%s/%s.png" % [args[1], id])
	var weapons: Dictionary = load("res://items/item_db.gd").WEAPONS
	for id: StringName in weapons:
		out.weapons[weapons[id].sheet.resource_path.get_file().get_basename()] = weapons[id].display_name
	for entry: Dictionary in load("res://items/item_catalog.gd").ALL.values():
		if not out.icons.has(entry.iconKey):
			out.icons[entry.iconKey] = entry.name
	for branch: Dictionary in load("res://progression/talents.gd").BRANCHES.values():
		for node: Dictionary in branch.nodes:
			out.icons[node.icon] = node.name
	FileAccess.open(args[0], FileAccess.WRITE).store_string(JSON.stringify(out))
	quit()
