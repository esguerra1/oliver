class_name EnemyData
extends RefCounted
## Bestiario. Un enemigo nuevo es una entrada más en DB y su hoja en assets/enemies.

const CIRCLE := TelegraphParams.Shape.CIRCLE
const LINE := TelegraphParams.Shape.LINE
const CONE := TelegraphParams.Shape.CONE
const ELEMENTAL := HitInfo.DamageType.ELEMENTAL

var id: StringName
var title: String
var cell: int = 64
var foot: int = 52
var health: float = 50.0
var speed: float = 60.0
var radius: float = 8.0
## Peso: divide el retroceso. 1 = Esporín.
var mass: float = 1.0
## Guardia: al vaciarla queda aturdido y recibe más daño.
var poise: float = 40.0
var armor: float = 0.0
var flies: bool = false
var keep_away: float = 0.0
var material: StringName = &"moss"
var tier: int = 0
var amber: int = 5
var xp: int = 8
var ultimate: float = 5.0
var attacks: Array[EnemyAttack] = []
var bar_height: float = 34.0
var cry: StringName = &"cry_sporeling"
## Escudo: por delante casi no recibe daño, salvo al atacar, aturdido o recién gastado.
var shield: bool = false
## Al morir deja una carga que estalla: radio de la explosión.
var explodes: float = 0.0
## Se mueve bajo tierra: ahí ni recibe golpes ni choca. Sale para atacar y queda expuesto un rato.
var burrows: bool = false
## Embestida ciega: si acaba contra un muro, se aturde solo.
var rams: bool = false
## Lo que hace además de pegar (EnemyQuirk).
var quirk: StringName = &""
## Cuánto queda expuesto tras golpear.
var recover: float = 0.5

static var DB: Dictionary[StringName, EnemyData] = _build()


static func _make(p_id: StringName, p_title: String, values: Dictionary, p_attacks: Array[EnemyAttack]) -> EnemyData:
	var data := EnemyData.new()
	data.id = p_id
	data.title = p_title
	data.attacks = p_attacks
	for key: String in values:
		data.set(key, values[key])
	return data


static func _build() -> Dictionary[StringName, EnemyData]:
	var pink := Color("#ff6fae")
	var ice := Color("#58c8f0")
	var fire := Color("#ff2f55")
	var sand := Color("#ff3a52")
	var volt := Color("#ffd23a")
	# Rojo intenso: sobre arena dorada y cristal violeta es lo único que salta a la vista.
	var glass := Color("#ff2448")
	# Sobre hierba vino y mármol claro, un rojo casi naranja.
	var dusk := Color("#ff4a2e")
	# Rosa de tinta sobre agua negra; sangre sobre nieve; y el hilo, que en la Corte es lo único rojo.
	var ink := Color("#ff3f94")
	var blood := Color("#ff1f44")
	var thread := Color("#ff3a34")
	var list: Array[EnemyData] = [
		_make(&"sporeling", "Esporín", { "cry": &"cry_sporeling", "cell": 64, "foot": 52, "health": 46.0, "speed": 66.0, "radius": 7.0, "poise": 26.0, "amber": 5, "xp": 9, "ultimate": 4.0, "material": &"spore", "bar_height": 34.0 }, [
			EnemyAttack.make(CIRCLE, 0.55, 9.0, { "radius": 26.0, "far": 62.0, "cooldown": 1.9, "lunge": 34.0, "leap": 22.0, "knockback": 130.0, "fx": &"spore", "element": &"spore" }),
		]),
		_make(&"sapro_beast", "Sapro-Bestia", { "cell": 80, "foot": 62, "health": 95.0, "speed": 98.0, "radius": 10.0, "mass": 1.7, "poise": 55.0, "amber": 9, "xp": 18, "ultimate": 6.0, "material": &"moss", "bar_height": 38.0, "cry": &"cry_sapro_beast" }, [
			EnemyAttack.make(CONE, 0.42, 13.0, { "radius": 46.0, "angle_degrees": 100.0, "far": 42.0, "cooldown": 1.5, "knockback": 170.0, "fx": &"claw", "lunge": 14.0 }),
			EnemyAttack.make(LINE, 0.62, 19.0, { "length": 132.0, "width": 28.0, "near": 58.0, "far": 128.0, "cooldown": 4.2, "knockback": 260.0, "fx": &"claw", "lunge": 124.0, "leap": 12.0 }),
		]),
		_make(&"thorn_shaman", "Chamán Espinoso", { "cell": 80, "foot": 68, "health": 74.0, "speed": 54.0, "radius": 9.0, "mass": 1.2, "poise": 34.0, "keep_away": 118.0, "amber": 11, "xp": 20, "ultimate": 6.0, "material": &"bark", "bar_height": 56.0, "cry": &"cry_thorn_shaman" }, [
			EnemyAttack.make(CIRCLE, 0.85, 14.0, { "radius": 27.0, "far": 205.0, "cooldown": 2.6, "ranged": true, "at_target": true, "arch": 56.0, "small": true, "fx": &"spore", "element": &"spore", "damage_type": ELEMENTAL, "color": pink }),
			EnemyAttack.make(CIRCLE, 1.05, 17.0, { "radius": 25.0, "far": 190.0, "cooldown": 7.0, "ranged": true, "at_target": true, "count": 4, "spread": 46.0, "fx": &"roots", "color": pink, "clip": &"roar" }),
		]),
		_make(&"frost_golem", "Gólem Gálido", { "cell": 112, "foot": 88, "health": 260.0, "speed": 40.0, "radius": 15.0, "mass": 4.5, "poise": 130.0, "armor": 0.12, "tier": 1, "amber": 24, "xp": 46, "ultimate": 8.0, "material": &"ice", "bar_height": 70.0, "cry": &"cry_frost_golem" }, [
			EnemyAttack.make(CIRCLE, 0.95, 26.0, { "radius": 60.0, "far": 58.0, "cooldown": 2.8, "knockback": 300.0, "fx": &"slam", "color": ice }),
			EnemyAttack.make(LINE, 1.0, 20.0, { "length": 190.0, "width": 26.0, "near": 40.0, "far": 175.0, "cooldown": 5.5, "count": 3, "spread": 22.0, "fx": &"frost", "element": &"ice", "damage_type": ELEMENTAL, "color": ice, "clip": &"roar" }),
		]),
		_make(&"ether_moth", "Polilla de Éter", { "cell": 96, "foot": 70, "health": 40.0, "speed": 88.0, "radius": 7.0, "mass": 0.7, "poise": 18.0, "flies": true, "keep_away": 84.0, "amber": 7, "xp": 13, "ultimate": 4.0, "material": &"ether", "bar_height": 54.0, "cry": &"cry_ether_moth" }, [
			EnemyAttack.make(CIRCLE, 0.55, 9.0, { "radius": 18.0, "far": 165.0, "cooldown": 1.9, "ranged": true, "at_target": true, "arch": 0.0, "small": true, "fx": &"flash", "damage_type": ELEMENTAL, "color": Color("#a98bff") }),
			EnemyAttack.make(LINE, 0.5, 13.0, { "length": 150.0, "width": 20.0, "near": 50.0, "far": 140.0, "cooldown": 5.0, "lunge": 145.0, "fx": &"claw", "color": Color("#a98bff") }),
		]),
		_make(&"moss_colossus", "Coloso de Musgo", { "cell": 192, "foot": 152, "health": 1700.0, "speed": 30.0, "radius": 30.0, "mass": 60.0, "poise": 420.0, "armor": 0.10, "tier": 3, "amber": 160, "xp": 420, "ultimate": 3.0, "material": &"moss", "bar_height": 112.0, "cry": &"moss_colossus_cry" }, []),
		# --- Páramo de Ceniza
		_make(&"ember_salamander", "Salamandra de Brasa", { "cell": 80, "foot": 60, "health": 82.0, "speed": 84.0, "radius": 9.0, "mass": 1.3, "poise": 36.0, "keep_away": 96.0, "amber": 11, "xp": 21, "ultimate": 6.0, "material": &"lava", "bar_height": 32.0, "cry": &"cry_ember_salamander" }, [
			EnemyAttack.make(CONE, 0.45, 12.0, { "radius": 44.0, "angle_degrees": 90.0, "far": 40.0, "cooldown": 2.0, "knockback": 150.0, "fx": &"claw", "element": &"fire", "color": fire }),
			EnemyAttack.make(LINE, 0.75, 15.0, { "length": 200.0, "width": 18.0, "far": 185.0, "cooldown": 2.7, "ranged": true, "arch": 0.0, "small": true, "fx": &"lava_line", "element": &"fire", "damage_type": ELEMENTAL, "color": fire }),
		]),
		_make(&"bronze_guard", "Guardia de Bronce", { "cell": 80, "foot": 69, "health": 135.0, "speed": 58.0, "radius": 11.0, "mass": 2.6, "poise": 80.0, "armor": 0.08, "shield": true, "recover": 1.0, "amber": 14, "xp": 28, "ultimate": 7.0, "material": &"bronze", "bar_height": 52.0, "cry": &"cry_bronze_guard" }, [
			EnemyAttack.make(CONE, 0.6, 18.0, { "radius": 52.0, "angle_degrees": 110.0, "far": 46.0, "cooldown": 2.2, "knockback": 240.0, "fx": &"claw", "lunge": 12.0 }),
			EnemyAttack.make(LINE, 0.75, 20.0, { "length": 112.0, "width": 24.0, "near": 50.0, "far": 108.0, "cooldown": 5.0, "knockback": 300.0, "fx": &"claw", "lunge": 96.0 }),
		]),
		_make(&"magma_golem", "Gólem de Magma", { "cell": 112, "foot": 88, "health": 290.0, "speed": 38.0, "radius": 15.0, "mass": 4.8, "poise": 135.0, "armor": 0.12, "tier": 1, "explodes": 74.0, "amber": 28, "xp": 54, "ultimate": 8.0, "material": &"lava", "bar_height": 62.0, "cry": &"cry_magma_golem" }, [
			EnemyAttack.make(CIRCLE, 0.95, 28.0, { "radius": 60.0, "far": 58.0, "cooldown": 2.8, "knockback": 300.0, "fx": &"magma", "element": &"fire", "color": fire }),
			EnemyAttack.make(CIRCLE, 1.1, 17.0, { "radius": 28.0, "near": 40.0, "far": 190.0, "cooldown": 5.5, "at_target": true, "ranged": true, "count": 3, "spread": 48.0, "arch": 70.0, "fx": &"geyser", "element": &"fire", "damage_type": ELEMENTAL, "color": fire, "clip": &"roar" }),
		]),
		_make(&"vulcanor", "Vulcanor", { "cell": 176, "foot": 142, "health": 2300.0, "speed": 34.0, "radius": 28.0, "mass": 60.0, "poise": 460.0, "armor": 0.12, "tier": 3, "amber": 210, "xp": 560, "ultimate": 3.0, "material": &"lava", "bar_height": 108.0, "cry": &"vulcanor_cry" }, []),
		# --- Dunas del Olvido
		_make(&"dune_scorpion", "Escorpión de Dunas", { "cell": 112, "foot": 74, "health": 88.0, "speed": 92.0, "radius": 10.0, "mass": 1.6, "poise": 48.0, "armor": 0.06, "amber": 11, "xp": 21, "ultimate": 6.0, "material": &"stone", "bar_height": 49.0, "cry": &"cry_dune_scorpion" }, [
			EnemyAttack.make(CONE, 0.42, 13.0, { "radius": 44.0, "angle_degrees": 110.0, "far": 40.0, "cooldown": 1.7, "knockback": 150.0, "fx": &"claw", "lunge": 12.0, "color": sand }),
			EnemyAttack.make(LINE, 0.62, 20.0, { "length": 88.0, "width": 16.0, "near": 34.0, "far": 82.0, "cooldown": 3.8, "knockback": 200.0, "fx": &"sand", "lunge": 40.0, "color": sand, "clip": &"roar" }),
		]),
		_make(&"sand_djinn", "Djinn de Arena", { "cell": 80, "foot": 66, "health": 80.0, "speed": 66.0, "radius": 9.0, "mass": 1.0, "poise": 34.0, "keep_away": 112.0, "flies": true, "amber": 13, "xp": 24, "ultimate": 6.0, "material": &"sand", "bar_height": 54.0, "cry": &"cry_sand_djinn" }, [
			EnemyAttack.make(CIRCLE, 0.9, 15.0, { "radius": 28.0, "far": 205.0, "cooldown": 2.7, "ranged": true, "at_target": true, "arch": 40.0, "small": true, "fx": &"sand", "damage_type": ELEMENTAL, "color": sand }),
			EnemyAttack.make(LINE, 1.0, 17.0, { "length": 190.0, "width": 24.0, "far": 175.0, "cooldown": 6.5, "ranged": true, "count": 3, "spread": 26.0, "arch": 0.0, "fx": &"sand", "damage_type": ELEMENTAL, "color": sand, "clip": &"roar" }),
		]),
		_make(&"sand_worm", "Gusano de Arena", { "cell": 96, "foot": 74, "health": 150.0, "speed": 112.0, "radius": 11.0, "mass": 5.0, "poise": 90.0, "burrows": true, "recover": 2.1, "amber": 17, "xp": 32, "ultimate": 7.0, "material": &"sand", "bar_height": 55.0, "cry": &"cry_sand_worm" }, [
			EnemyAttack.make(CIRCLE, 0.85, 21.0, { "radius": 42.0, "far": 34.0, "cooldown": 1.2, "knockback": 270.0, "fx": &"sand_burst", "color": sand }),
		]),
		_make(&"dune_devourer", "Shar-Khet", { "cell": 176, "foot": 136, "health": 2450.0, "speed": 0.0, "radius": 28.0, "mass": 90.0, "poise": 440.0, "armor": 0.08, "tier": 3, "burrows": true, "amber": 210, "xp": 560, "ultimate": 3.0, "material": &"sand", "bar_height": 112.0, "cry": &"dune_devourer_cry" }, []),
		# --- Santuario Hundido
		_make(&"coral_sentinel", "Centinela de Coral", { "cell": 96, "foot": 76, "health": 150.0, "speed": 50.0, "radius": 12.0, "mass": 3.0, "poise": 84.0, "armor": 0.10, "recover": 0.9, "amber": 16, "xp": 31, "ultimate": 7.0, "material": &"coral", "bar_height": 58.0, "cry": &"cry_coral_sentinel" }, [
			EnemyAttack.make(CIRCLE, 0.7, 18.0, { "radius": 46.0, "far": 44.0, "cooldown": 2.4, "knockback": 240.0, "fx": &"splash", "color": volt }),
			EnemyAttack.make(LINE, 1.0, 16.0, { "length": 200.0, "width": 20.0, "far": 185.0, "cooldown": 4.6, "ranged": true, "count": 4, "spread": 90.0, "arch": 0.0, "fx": &"volt_line", "element": &"electric", "damage_type": ELEMENTAL, "color": volt, "clip": &"roar" }),
		]),
		_make(&"ether_medusa", "Medusa de Éter", { "cell": 80, "foot": 66, "health": 72.0, "speed": 58.0, "radius": 9.0, "mass": 0.8, "poise": 26.0, "flies": true, "keep_away": 74.0, "amber": 13, "xp": 25, "ultimate": 6.0, "material": &"ether", "bar_height": 56.0, "cry": &"cry_ether_medusa" }, [
			EnemyAttack.make(CIRCLE, 0.95, 12.0, { "radius": 46.0, "far": 62.0, "cooldown": 4.4, "stun": 0.55, "fx": &"volt", "element": &"electric", "damage_type": ELEMENTAL, "color": volt, "clip": &"roar" }),
			EnemyAttack.make(CIRCLE, 0.8, 11.0, { "radius": 20.0, "near": 40.0, "far": 170.0, "cooldown": 2.6, "ranged": true, "at_target": true, "arch": 18.0, "small": true, "stun": 0.25, "fx": &"flash", "element": &"electric", "damage_type": ELEMENTAL, "color": volt }),
		]),
		# --- Desierto de Cristal
		_make(&"quartz_scorpion", "Escorpión de Cuarzo", { "cell": 112, "foot": 76, "health": 145.0, "speed": 74.0, "radius": 12.0, "mass": 2.8, "poise": 78.0, "armor": 0.12, "recover": 1.0, "rams": true, "amber": 17, "xp": 33, "ultimate": 7.0, "material": &"quartz", "bar_height": 44.0, "cry": &"cry_quartz_scorpion" }, [
			EnemyAttack.make(CIRCLE, 0.6, 17.0, { "radius": 44.0, "far": 42.0, "cooldown": 2.4, "knockback": 220.0, "fx": &"shard", "color": glass }),
			EnemyAttack.make(LINE, 0.85, 25.0, { "length": 225.0, "width": 32.0, "near": 50.0, "far": 215.0, "cooldown": 3.6, "knockback": 360.0, "fx": &"claw", "lunge": 215.0, "color": glass, "clip": &"windup" }),
		]),
		_make(&"prism_golem", "Gólem de Prisma", { "cell": 112, "foot": 88, "health": 250.0, "speed": 36.0, "radius": 15.0, "mass": 4.4, "poise": 120.0, "armor": 0.10, "tier": 1, "keep_away": 86.0, "amber": 29, "xp": 56, "ultimate": 8.0, "material": &"quartz", "bar_height": 68.0, "cry": &"cry_prism_golem" }, [
			EnemyAttack.make(CIRCLE, 0.9, 24.0, { "radius": 58.0, "far": 54.0, "cooldown": 3.0, "knockback": 300.0, "fx": &"shard", "color": glass }),
			EnemyAttack.make(LINE, 1.05, 18.0, { "length": 170.0, "width": 18.0, "far": 200.0, "cooldown": 3.4, "ranged": true, "bounces": 2, "fx": &"prism_line", "element": &"prismatic", "damage_type": ELEMENTAL, "color": glass, "clip": &"roar" }),
		]),
		_make(&"glass_wasp", "Avispa de Cristal", { "cell": 96, "foot": 70, "health": 62.0, "speed": 104.0, "radius": 8.0, "mass": 0.7, "poise": 22.0, "flies": true, "keep_away": 92.0, "amber": 13, "xp": 25, "ultimate": 5.0, "material": &"quartz", "bar_height": 60.0, "cry": &"cry_glass_wasp" }, [
			EnemyAttack.make(LINE, 0.55, 15.0, { "length": 140.0, "width": 18.0, "near": 40.0, "far": 135.0, "cooldown": 3.2, "lunge": 135.0, "fx": &"claw", "color": glass }),
			EnemyAttack.make(CIRCLE, 0.75, 9.0, { "radius": 17.0, "far": 175.0, "cooldown": 4.4, "ranged": true, "at_target": true, "count": 3, "spread": 34.0, "arch": 26.0, "small": true, "fx": &"shard", "damage_type": ELEMENTAL, "color": glass }),
		]),
		_make(&"sun_beetle", "Escarabajo Solar", { "cell": 80, "foot": 60, "health": 115.0, "speed": 60.0, "radius": 11.0, "mass": 2.2, "poise": 60.0, "armor": 0.08, "recover": 1.3, "explodes": 58.0, "amber": 16, "xp": 30, "ultimate": 7.0, "material": &"gold", "bar_height": 42.0, "cry": &"cry_sun_beetle" }, [
			EnemyAttack.make(LINE, 0.9, 19.0, { "length": 150.0, "width": 28.0, "far": 190.0, "cooldown": 3.4, "knockback": 260.0, "bounces": 2, "beat": 0.42, "lunge": 1.0, "fx": &"slam", "color": glass }),
		]),
		_make(&"crystal_oracle", "Oráculo de Cristal", { "cell": 208, "foot": 162, "health": 3000.0, "speed": 0.0, "radius": 40.0, "mass": 90.0, "poise": 480.0, "armor": 0.10, "tier": 3, "amber": 270, "xp": 740, "ultimate": 3.0, "material": &"quartz", "bar_height": 132.0, "cry": &"crystal_oracle_cry" }, []),
		_make(&"ekkarion", "Ekkarion", { "cell": 360, "foot": 280, "health": 4050.0, "speed": 38.0, "radius": 34.0, "mass": 90.0, "poise": 560.0, "armor": 0.12, "tier": 3, "amber": 340, "xp": 980, "ultimate": 3.0, "material": &"ember", "bar_height": 150.0, "cry": &"ekkarion_cry" }, []),
		_make(&"naerun", "Naerun", { "cell": 400, "foot": 310, "health": 4450.0, "speed": 40.0, "radius": 32.0, "mass": 90.0, "poise": 580.0, "armor": 0.12, "tier": 3, "amber": 380, "xp": 1120, "ultimate": 3.0, "material": &"ether", "bar_height": 150.0, "cry": &"naerun_cry" }, []),
		_make(&"morvath", "Morvath", { "cell": 440, "foot": 350, "health": 4950.0, "speed": 36.0, "radius": 36.0, "mass": 120.0, "poise": 640.0, "armor": 0.14, "tier": 3, "amber": 430, "xp": 1300, "ultimate": 3.0, "material": &"bone", "bar_height": 160.0, "cry": &"morvath_cry" }, []),
		_make(&"maitehk", "Maitehk", { "cell": 440, "foot": 330, "health": 5400.0, "speed": 62.0, "radius": 26.0, "mass": 90.0, "poise": 560.0, "armor": 0.10, "tier": 3, "amber": 600, "xp": 1800, "ultimate": 3.0, "material": &"thread", "bar_height": 140.0, "cry": &"maitehk_cry" }, []),
		_make(&"salt_leviathan", "Leviatán de Sal", { "cell": 192, "foot": 146, "health": 2700.0, "speed": 24.0, "radius": 28.0, "mass": 90.0, "poise": 470.0, "armor": 0.10, "tier": 3, "amber": 250, "xp": 680, "ultimate": 3.0, "material": &"salt", "bar_height": 122.0, "cry": &"salt_leviathan_cry" }, []),
		# --- Ruinas del Eclipse: los mismos avisos de siempre, con menos respiro entre ellos
		_make(&"dusk_hound", "Can de Penumbra", { "cell": 248, "foot": 176, "health": 128.0, "speed": 122.0, "radius": 11.0, "mass": 1.5, "poise": 52.0, "recover": 0.6, "amber": 19, "xp": 38, "ultimate": 6.0, "material": &"shadow", "bar_height": 48.0, "cry": &"cry_sapro_beast" }, [
			EnemyAttack.make(CONE, 0.42, 17.0, { "radius": 46.0, "angle_degrees": 100.0, "far": 42.0, "cooldown": 1.5, "knockback": 150.0, "fx": &"claw", "lunge": 14.0, "color": dusk }),
			EnemyAttack.make(LINE, 0.58, 23.0, { "length": 165.0, "width": 26.0, "near": 62.0, "far": 158.0, "cooldown": 3.6, "knockback": 240.0, "fx": &"claw", "lunge": 158.0, "leap": 16.0, "color": dusk, "clip": &"roar" }),
		]),
		_make(&"gnomon_guard", "Centinela del Gnomon", { "cell": 240, "foot": 184, "health": 285.0, "speed": 46.0, "radius": 14.0, "mass": 3.6, "poise": 128.0, "armor": 0.12, "tier": 1, "shield": true, "recover": 1.0, "amber": 31, "xp": 62, "ultimate": 8.0, "material": &"marble", "bar_height": 92.0, "cry": &"cry_bronze_guard" }, [
			EnemyAttack.make(CONE, 0.65, 24.0, { "radius": 62.0, "angle_degrees": 120.0, "far": 54.0, "cooldown": 2.3, "knockback": 260.0, "fx": &"claw", "lunge": 12.0, "color": dusk }),
			EnemyAttack.make(LINE, 0.95, 26.0, { "length": 185.0, "width": 24.0, "near": 50.0, "far": 175.0, "cooldown": 5.0, "knockback": 220.0, "fx": &"quake", "color": dusk, "clip": &"roar" }),
		]),
		_make(&"dawnless_lamplighter", "Farolero sin Alba", { "cell": 248, "foot": 192, "health": 120.0, "speed": 54.0, "radius": 10.0, "mass": 1.3, "poise": 44.0, "keep_away": 120.0, "amber": 20, "xp": 39, "ultimate": 6.0, "material": &"ember", "bar_height": 88.0, "cry": &"cry_thorn_shaman" }, [
			EnemyAttack.make(CIRCLE, 0.85, 18.0, { "radius": 30.0, "far": 210.0, "cooldown": 2.8, "ranged": true, "at_target": true, "arch": 56.0, "small": true, "fx": &"fire", "element": &"fire", "damage_type": ELEMENTAL, "color": dusk }),
			EnemyAttack.make(CIRCLE, 1.1, 19.0, { "radius": 27.0, "far": 195.0, "cooldown": 6.5, "ranged": true, "at_target": true, "count": 4, "spread": 52.0, "arch": 74.0, "fx": &"fire", "element": &"fire", "damage_type": ELEMENTAL, "color": dusk, "clip": &"roar" }),
		]),
		_make(&"blind_astronomer", "Astrónomo Ciego", { "cell": 232, "foot": 176, "health": 138.0, "speed": 58.0, "radius": 10.0, "mass": 1.0, "poise": 48.0, "flies": true, "keep_away": 104.0, "amber": 23, "xp": 45, "ultimate": 6.0, "material": &"gold", "bar_height": 88.0, "cry": &"cry_sand_djinn" }, [
			EnemyAttack.make(CIRCLE, 0.75, 17.0, { "radius": 24.0, "far": 200.0, "cooldown": 2.7, "ranged": true, "at_target": true, "count": 2, "spread": 40.0, "arch": 30.0, "small": true, "fx": &"flash", "damage_type": ELEMENTAL, "color": dusk }),
			EnemyAttack.make(LINE, 1.0, 20.0, { "length": 210.0, "width": 20.0, "far": 195.0, "cooldown": 5.5, "ranged": true, "count": 3, "spread": 32.0, "arch": 0.0, "fx": &"prism_line", "element": &"prismatic", "damage_type": ELEMENTAL, "color": dusk, "clip": &"roar" }),
		]),
		# --- Pantanos de Éter Negro: acechan, arden y cantan
		_make(&"reed_heron", "Garza de Juncal", { "cell": 224, "foot": 160, "health": 128.0, "speed": 88.0, "radius": 11.0, "mass": 1.4, "poise": 50.0, "recover": 0.9, "quirk": &"wait", "amber": 21, "xp": 42, "ultimate": 6.0, "material": &"reed", "bar_height": 92.0, "cry": &"cry_glass_wasp" }, [
			EnemyAttack.make(LINE, 0.5, 22.0, { "length": 96.0, "width": 16.0, "far": 88.0, "cooldown": 2.2, "knockback": 180.0, "fx": &"needles", "lunge": 24.0, "color": ink }),
			EnemyAttack.make(CONE, 0.75, 16.0, { "radius": 74.0, "angle_degrees": 130.0, "far": 64.0, "cooldown": 5.5, "knockback": 320.0, "fx": &"claw", "color": ink, "clip": &"roar" }),
		]),
		_make(&"wax_drowned", "Ahogada de Cera", { "cell": 216, "foot": 164, "health": 158.0, "speed": 46.0, "radius": 11.0, "mass": 2.0, "poise": 62.0, "explodes": 52.0, "amber": 21, "xp": 42, "ultimate": 6.0, "material": &"wax", "bar_height": 96.0, "cry": &"cry_sand_djinn" }, [
			EnemyAttack.make(CONE, 0.6, 19.0, { "radius": 50.0, "angle_degrees": 110.0, "far": 46.0, "cooldown": 2.0, "stun": 0.3, "fx": &"claw", "lunge": 10.0, "color": ink }),
			EnemyAttack.make(CIRCLE, 0.95, 15.0, { "radius": 26.0, "near": 40.0, "far": 180.0, "cooldown": 5.0, "ranged": true, "at_target": true, "count": 3, "spread": 44.0, "arch": 50.0, "again": 0.9, "fx": &"fire", "element": &"fire", "damage_type": ELEMENTAL, "color": ink, "clip": &"roar" }),
		]),
		_make(&"ferryman", "Barquero sin Orilla", { "cell": 272, "foot": 216, "health": 330.0, "speed": 42.0, "radius": 15.0, "mass": 4.2, "poise": 134.0, "armor": 0.12, "tier": 1, "recover": 1.1, "amber": 34, "xp": 68, "ultimate": 8.0, "material": &"bark", "bar_height": 124.0, "cry": &"cry_bronze_guard" }, [
			EnemyAttack.make(CONE, 0.8, 27.0, { "radius": 78.0, "angle_degrees": 170.0, "far": 66.0, "cooldown": 2.8, "knockback": 220.0, "fx": &"reaper", "color": ink }),
			# El gancho: no empuja, trae.
			EnemyAttack.make(LINE, 0.85, 14.0, { "length": 190.0, "width": 22.0, "near": 70.0, "far": 185.0, "cooldown": 5.0, "knockback": -420.0, "stun": 0.25, "fx": &"chain", "color": ink, "clip": &"roar" }),
		]),
		_make(&"name_choir", "Coro de Nombres", { "cell": 224, "foot": 172, "health": 142.0, "speed": 50.0, "radius": 11.0, "mass": 1.1, "poise": 46.0, "flies": true, "keep_away": 96.0, "amber": 24, "xp": 48, "ultimate": 6.0, "material": &"wood", "bar_height": 106.0, "cry": &"cry_ether_medusa" }, [
			EnemyAttack.make(CIRCLE, 0.8, 15.0, { "radius": 22.0, "far": 190.0, "cooldown": 2.8, "ranged": true, "at_target": true, "count": 3, "spread": 38.0, "arch": 24.0, "small": true, "fx": &"spectral", "damage_type": ELEMENTAL, "color": ink }),
			EnemyAttack.make(CIRCLE, 1.3, 14.0, { "radius": 96.0, "inner": 34.0, "far": 120.0, "cooldown": 7.0, "stun": 0.7, "fx": &"spectral", "damage_type": ELEMENTAL, "color": ink, "clip": &"roar" }),
		]),
		# --- Cumbres Escarchadas: unos piden ayuda y otros no dejan que nadie caiga
		_make(&"bound_ones", "Los Cosidos", { "cell": 224, "foot": 168, "health": 188.0, "speed": 78.0, "radius": 12.0, "mass": 2.2, "poise": 74.0, "amber": 23, "xp": 46, "ultimate": 6.0, "material": &"bone", "bar_height": 92.0, "cry": &"cry_sapro_beast" }, [
			EnemyAttack.make(CONE, 0.5, 17.0, { "radius": 54.0, "angle_degrees": 110.0, "far": 48.0, "cooldown": 1.9, "knockback": 120.0, "again": 0.55, "fx": &"claw", "lunge": 14.0, "color": blood }),
			EnemyAttack.make(CIRCLE, 0.75, 22.0, { "radius": 40.0, "near": 56.0, "far": 130.0, "cooldown": 4.4, "knockback": 220.0, "lunge": 120.0, "leap": 20.0, "again": 0.6, "fx": &"slam", "color": blood, "clip": &"roar" }),
		]),
		_make(&"bell_warden", "Celador de la Campana", { "cell": 248, "foot": 184, "health": 370.0, "speed": 42.0, "radius": 16.0, "mass": 4.8, "poise": 145.0, "armor": 0.14, "tier": 1, "recover": 1.1, "quirk": &"rally", "amber": 37, "xp": 74, "ultimate": 8.0, "material": &"bronze", "bar_height": 100.0, "cry": &"cry_bronze_guard" }, [
			EnemyAttack.make(CIRCLE, 0.8, 29.0, { "radius": 48.0, "far": 74.0, "cooldown": 2.6, "knockback": 260.0, "lunge": 44.0, "fx": &"slam", "color": blood }),
			EnemyAttack.make(CIRCLE, 1.05, 21.0, { "radius": 104.0, "inner": 46.0, "far": 110.0, "cooldown": 5.5, "knockback": 200.0, "fx": &"quake", "color": blood, "clip": &"roar" }),
		]),
		_make(&"seamstress", "La Costurera", { "cell": 240, "foot": 184, "health": 162.0, "speed": 56.0, "radius": 10.0, "mass": 1.2, "poise": 50.0, "keep_away": 118.0, "quirk": &"mend", "amber": 26, "xp": 52, "ultimate": 6.0, "material": &"thread", "bar_height": 106.0, "cry": &"cry_thorn_shaman" }, [
			EnemyAttack.make(LINE, 0.7, 18.0, { "length": 200.0, "width": 14.0, "far": 185.0, "cooldown": 3.0, "ranged": true, "count": 3, "spread": 18.0, "arch": 0.0, "small": true, "fx": &"needles", "color": blood }),
		]),
		_make(&"snow_lure", "El Señuelo", { "cell": 216, "foot": 160, "health": 176.0, "speed": 64.0, "radius": 12.0, "mass": 2.0, "poise": 66.0, "recover": 0.9, "quirk": &"lure", "amber": 25, "xp": 50, "ultimate": 6.0, "material": &"ice", "bar_height": 90.0, "cry": &"cry_ether_moth" }, [
			EnemyAttack.make(CIRCLE, 0.6, 24.0, { "radius": 54.0, "far": 58.0, "cooldown": 2.4, "stun": 0.3, "fx": &"glacier", "element": &"ice", "damage_type": ELEMENTAL, "color": blood }),
			EnemyAttack.make(LINE, 0.9, 19.0, { "length": 175.0, "width": 24.0, "near": 50.0, "far": 165.0, "cooldown": 4.5, "fx": &"spike", "element": &"ice", "damage_type": ELEMENTAL, "color": blood, "clip": &"roar" }),
		]),
		# --- La Corte del Caos: cada uno le pidió algo a Maitehk y ella dijo que sí
		_make(&"vow_twin", "La Prometida", { "cell": 264, "foot": 200, "health": 196.0, "speed": 70.0, "radius": 12.0, "mass": 1.6, "poise": 72.0, "quirk": &"twin", "amber": 30, "xp": 62, "ultimate": 6.0, "material": &"porcelain", "bar_height": 120.0, "cry": &"cry_ether_medusa" }, [
			EnemyAttack.make(CONE, 0.5, 21.0, { "radius": 62.0, "angle_degrees": 120.0, "far": 54.0, "cooldown": 1.9, "knockback": 130.0, "fx": &"needles", "lunge": 16.0, "color": thread }),
			EnemyAttack.make(CIRCLE, 0.95, 17.0, { "radius": 24.0, "near": 50.0, "far": 185.0, "cooldown": 4.6, "ranged": true, "at_target": true, "count": 4, "spread": 40.0, "arch": 34.0, "small": true, "fx": &"needles", "color": thread, "clip": &"roar" }),
		]),
		_make(&"fencer", "El Duelista", { "cell": 272, "foot": 200, "health": 210.0, "speed": 96.0, "radius": 11.0, "mass": 1.7, "poise": 84.0, "shield": true, "recover": 0.85, "amber": 32, "xp": 66, "ultimate": 7.0, "material": &"porcelain", "bar_height": 126.0, "cry": &"cry_glass_wasp" }, [
			EnemyAttack.make(CONE, 0.42, 20.0, { "radius": 64.0, "angle_degrees": 90.0, "far": 56.0, "cooldown": 1.6, "knockback": 120.0, "fx": &"claw", "lunge": 18.0, "color": thread }),
			# La estocada deja el hilo tendido, y el hilo también corta.
			EnemyAttack.make(LINE, 0.6, 25.0, { "length": 185.0, "width": 16.0, "near": 60.0, "far": 178.0, "cooldown": 3.8, "knockback": 200.0, "lunge": 178.0, "again": 1.0, "fx": &"needles", "color": thread, "clip": &"roar" }),
		]),
		_make(&"chandelier", "El Serafín de Cera", { "cell": 288, "foot": 224, "health": 205.0, "speed": 62.0, "radius": 13.0, "mass": 1.6, "poise": 60.0, "flies": true, "keep_away": 82.0, "recover": 2.3, "quirk": &"hung", "amber": 34, "xp": 68, "ultimate": 7.0, "material": &"wax", "bar_height": 156.0, "cry": &"cry_sand_djinn" }, [
			EnemyAttack.make(CIRCLE, 0.95, 18.0, { "radius": 26.0, "near": 46.0, "far": 200.0, "cooldown": 4.2, "ranged": true, "at_target": true, "count": 5, "spread": 58.0, "arch": 64.0, "fx": &"fire", "element": &"fire", "damage_type": ELEMENTAL, "color": thread, "clip": &"roar" }),
			EnemyAttack.make(CIRCLE, 0.8, 26.0, { "radius": 52.0, "far": 130.0, "cooldown": 4.0, "knockback": 220.0, "lunge": 125.0, "fx": &"fire_ring", "element": &"fire", "color": thread }),
		]),
		_make(&"signing_hand", "La Notaria", { "cell": 288, "foot": 220, "health": 390.0, "speed": 58.0, "radius": 17.0, "mass": 4.2, "poise": 140.0, "armor": 0.12, "tier": 1, "recover": 1.0, "quirk": &"sign", "amber": 46, "xp": 92, "ultimate": 8.0, "material": &"porcelain", "bar_height": 138.0, "cry": &"cry_quartz_scorpion" }, [
			EnemyAttack.make(CIRCLE, 0.75, 24.0, { "radius": 20.0, "far": 120.0, "cooldown": 2.4, "at_target": true, "count": 4, "spread": 34.0, "again": 0.5, "fx": &"spike", "color": thread }),
			EnemyAttack.make(LINE, 0.9, 13.0, { "length": 205.0, "width": 20.0, "near": 74.0, "far": 200.0, "cooldown": 5.2, "count": 3, "spread": 24.0, "knockback": -380.0, "stun": 0.2, "fx": &"chain", "color": thread, "clip": &"roar" }),
		]),
		_make(&"patchling", "El Remendado", { "cell": 296, "foot": 216, "health": 420.0, "speed": 50.0, "radius": 18.0, "mass": 5.0, "poise": 150.0, "armor": 0.14, "tier": 1, "recover": 1.0, "quirk": &"rise", "amber": 48, "xp": 96, "ultimate": 8.0, "material": &"thread", "bar_height": 118.0, "cry": &"cry_magma_golem" }, [
			EnemyAttack.make(CONE, 0.8, 31.0, { "radius": 82.0, "angle_degrees": 150.0, "far": 70.0, "cooldown": 2.6, "knockback": 300.0, "fx": &"reaper", "lunge": 14.0, "color": thread }),
			EnemyAttack.make(LINE, 0.95, 26.0, { "length": 190.0, "width": 30.0, "near": 50.0, "far": 180.0, "cooldown": 5.0, "knockback": 240.0, "again": 0.7, "fx": &"fissure", "color": thread, "clip": &"roar" }),
		]),
		_make(&"thread_spindle", "Huso del Sí", { "cell": 160, "foot": 132, "health": 92.0, "speed": 0.0, "radius": 10.0, "mass": 90.0, "poise": 999.0, "amber": 6, "xp": 10, "ultimate": 4.0, "material": &"thread", "bar_height": 98.0, "cry": &"cry_ether_moth" }, []),
	]
	var table: Dictionary[StringName, EnemyData] = {}
	for data in list:
		table[data.id] = data
	return table
