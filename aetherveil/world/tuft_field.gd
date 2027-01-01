class_name TuftField
extends Resource
## Dónde crece la hierba de un mapa. Lo escribe tools/world/build_tufts.py a partir de la imagen del suelo.

@export var spots: PackedVector2Array
## El color del suelo en ese punto, algo más claro: así la hierba es siempre de su sitio.
@export var tones: PackedColorArray
## Qué mata de assets/world/tufts.png.
@export var kinds: PackedByteArray
