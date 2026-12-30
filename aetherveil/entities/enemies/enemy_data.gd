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
var cry: StringName = &"slime"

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
	var list: Array[EnemyData] = [
		_make(&"sporeling", "Esporín", { "cell": 64, "foot": 52, "health": 46.0, "speed": 66.0, "radius": 7.0, "poise": 26.0, "amber": 5, "xp": 9, "ultimate": 4.0, "material": &"spore", "bar_height": 32.0 }, [
			EnemyAttack.make(CIRCLE, 0.55, 9.0, { "radius": 26.0, "far": 62.0, "cooldown": 1.9, "lunge": 34.0, "leap": 22.0, "knockback": 130.0, "fx": &"spore", "element": &"spore" }),
		]),
		_make(&"sapro_beast", "Sapro-Bestia", { "cell": 80, "foot": 62, "health": 95.0, "speed": 98.0, "radius": 10.0, "mass": 1.7, "poise": 55.0, "amber": 9, "xp": 18, "ultimate": 6.0, "material": &"moss", "bar_height": 38.0, "cry": &"growl" }, [
			EnemyAttack.make(CONE, 0.42, 13.0, { "radius": 46.0, "angle_degrees": 100.0, "far": 42.0, "cooldown": 1.5, "knockback": 170.0, "fx": &"claw", "lunge": 14.0 }),
			EnemyAttack.make(LINE, 0.62, 19.0, { "length": 132.0, "width": 28.0, "near": 58.0, "far": 128.0, "cooldown": 4.2, "knockback": 260.0, "fx": &"claw", "lunge": 124.0, "leap": 12.0 }),
		]),
		_make(&"thorn_shaman", "Chamán Espinoso", { "cell": 80, "foot": 68, "health": 74.0, "speed": 54.0, "radius": 9.0, "mass": 1.2, "poise": 34.0, "keep_away": 118.0, "amber": 11, "xp": 20, "ultimate": 6.0, "material": &"bark", "bar_height": 48.0, "cry": &"wood" }, [
			EnemyAttack.make(CIRCLE, 0.85, 14.0, { "radius": 27.0, "far": 205.0, "cooldown": 2.6, "ranged": true, "at_target": true, "arch": 56.0, "small": true, "fx": &"spore", "element": &"spore", "damage_type": ELEMENTAL, "color": pink }),
			EnemyAttack.make(CIRCLE, 1.05, 17.0, { "radius": 25.0, "far": 190.0, "cooldown": 7.0, "ranged": true, "at_target": true, "count": 4, "spread": 46.0, "fx": &"roots", "color": pink, "clip": &"roar" }),
		]),
		_make(&"frost_golem", "Gólem Gálido", { "cell": 112, "foot": 88, "health": 260.0, "speed": 40.0, "radius": 15.0, "mass": 4.5, "poise": 130.0, "armor": 0.12, "tier": 1, "amber": 24, "xp": 46, "ultimate": 8.0, "material": &"ice", "bar_height": 62.0, "cry": &"stone" }, [
			EnemyAttack.make(CIRCLE, 0.95, 26.0, { "radius": 60.0, "far": 58.0, "cooldown": 2.8, "knockback": 300.0, "fx": &"slam", "color": ice }),
			EnemyAttack.make(LINE, 1.0, 20.0, { "length": 190.0, "width": 26.0, "near": 40.0, "far": 175.0, "cooldown": 5.5, "count": 3, "spread": 22.0, "fx": &"frost", "element": &"ice", "damage_type": ELEMENTAL, "color": ice, "clip": &"roar" }),
		]),
		_make(&"ether_moth", "Polilla de Éter", { "cell": 80, "foot": 62, "health": 40.0, "speed": 88.0, "radius": 7.0, "mass": 0.7, "poise": 18.0, "flies": true, "keep_away": 84.0, "amber": 7, "xp": 13, "ultimate": 4.0, "material": &"ether", "bar_height": 50.0, "cry": &"spell" }, [
			EnemyAttack.make(CIRCLE, 0.55, 9.0, { "radius": 18.0, "far": 165.0, "cooldown": 1.9, "ranged": true, "at_target": true, "arch": 0.0, "small": true, "fx": &"flash", "damage_type": ELEMENTAL, "color": Color("#a98bff") }),
			EnemyAttack.make(LINE, 0.5, 13.0, { "length": 150.0, "width": 20.0, "near": 50.0, "far": 140.0, "cooldown": 5.0, "lunge": 145.0, "fx": &"claw", "color": Color("#a98bff") }),
		]),
		_make(&"moss_colossus", "Coloso de Musgo", { "cell": 192, "foot": 152, "health": 1700.0, "speed": 30.0, "radius": 30.0, "mass": 60.0, "poise": 420.0, "armor": 0.10, "tier": 3, "amber": 160, "xp": 420, "ultimate": 3.0, "material": &"moss", "bar_height": 112.0, "cry": &"roar" }, []),
	]
	var table: Dictionary[StringName, EnemyData] = {}
	for data in list:
		table[data.id] = data
	return table
