class_name BossIntro
extends RefCounted
## Datos de la presentación de un jefe para BossCinema.play_boss_intro(). Salen de Biomes; un jefe nuevo es otra entrada allí.

## Lo que flota: spores (motas), embers (brasas que suben), mist (bruma que se arrastra), shards (esquirlas que giran).
const KINDS: Array[StringName] = [&"spores", &"embers", &"mist", &"shards"]

var title: String
var subtitle: String
## Color del nombre y del adorno.
var tone: Color
var music: StringName
var kind: StringName = &"spores"
## Partículas a la vez, con gráficos en Alto.
var amount: int = 40
var colors: Array[Color] = []
## Materiales de DebrisField que salen disparados con el rugido, y el que salta del suelo antes.
var burst: Array[StringName] = []
var rubble: StringName = &"stone"
## Fogonazo del núcleo y los ojos.
var glow: Color = Color.WHITE
## Presagio al abrirse su puerta, antes de verlo.
var omen: String
## Cuánto se acerca la cámara.
var zoom: float = 1.13


static func of(boss: StringName) -> BossIntro:
	var intro := BossIntro.new()
	for id: StringName in Biomes.ALL:
		var info: Dictionary = Biomes.ALL[id]
		if info.boss != boss:
			continue
		intro.title = info.boss_name.get_slice(",", 0)
		intro.subtitle = info.epithet
		intro.tone = info.color
		intro.music = StringName("boss_%s" % id)
		var look: Dictionary = info.intro
		intro.omen = look.omen
		intro.kind = look.kind
		intro.amount = look.amount
		intro.colors.assign(look.colors.map(func(code: String) -> Color: return Color(code)))
		intro.burst.assign(look.burst)
		intro.rubble = look.rubble
		intro.glow = look.glow
		intro.zoom = look.get("zoom", intro.zoom)
	return intro
