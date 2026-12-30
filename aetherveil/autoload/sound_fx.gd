class_name SoundFx
extends RefCounted
## Sintetizador de efectos: fabrica los sonidos con ondas, ruido y envolventes en vez de descargarlos. Cada uno pesa unos
## kilobytes de memoria y cero de descarga. Los reproduce Sfx, que ya reparte voces, mide distancias y evita que saturen.
##
## Una receta es una lista de capas { wave, from, to, time, volume, attack, delay, cut }:
##   wave: "sine" | "square" | "saw" | "triangle" | "noise"     from, to: tono en Hz al empezar y al acabar
##   attack: s hasta el volumen máximo     delay: s de espera      cut: filtro paso bajo, 0..1 (1 = abierto)

const RATE: int = 22050

const RECIPES: Dictionary[StringName, Array] = {
	&"punch": [
		{ "wave": "sine", "from": 190.0, "to": 55.0, "time": 0.11, "volume": 0.9 },
		{ "wave": "noise", "time": 0.05, "volume": 0.45, "cut": 0.35 },
		{ "wave": "square", "from": 880.0, "to": 240.0, "time": 0.04, "volume": 0.10 }],
	&"crit": [
		{ "wave": "sine", "from": 240.0, "to": 48.0, "time": 0.18, "volume": 0.8 },
		{ "wave": "square", "from": 1560.0, "to": 520.0, "time": 0.10, "volume": 0.16 },
		{ "wave": "noise", "time": 0.09, "volume": 0.4, "cut": 0.7 },
		{ "wave": "triangle", "from": 1960.0, "to": 1960.0, "time": 0.24, "volume": 0.22, "delay": 0.03 }],
	&"dash": [{ "wave": "noise", "time": 0.20, "volume": 0.55, "attack": 0.05, "cut": 0.22 }, { "wave": "sine", "from": 260.0, "to": 620.0, "time": 0.14, "volume": 0.14, "attack": 0.03 }],
	&"swap": [{ "wave": "triangle", "from": 520.0, "to": 520.0, "time": 0.05, "volume": 0.4 }, { "wave": "triangle", "from": 780.0, "to": 780.0, "time": 0.09, "volume": 0.4, "delay": 0.05 }, { "wave": "noise", "time": 0.04, "volume": 0.2, "cut": 0.8 }],
	&"money": [{ "wave": "square", "from": 988.0, "to": 988.0, "time": 0.06, "volume": 0.18 }, { "wave": "square", "from": 1319.0, "to": 1319.0, "time": 0.22, "volume": 0.18, "delay": 0.06 }, { "wave": "sine", "from": 2637.0, "to": 2637.0, "time": 0.2, "volume": 0.12, "delay": 0.06 }],
	&"anvil": [{ "wave": "square", "from": 1180.0, "to": 1160.0, "time": 0.35, "volume": 0.16 }, { "wave": "sine", "from": 2350.0, "to": 2310.0, "time": 0.5, "volume": 0.3 }, { "wave": "sine", "from": 3710.0, "to": 3700.0, "time": 0.3, "volume": 0.18 }, { "wave": "noise", "time": 0.05, "volume": 0.6, "cut": 0.6 }, { "wave": "sine", "from": 120.0, "to": 60.0, "time": 0.12, "volume": 0.6 }],
	&"alert": [{ "wave": "saw", "from": 98.0, "to": 92.0, "time": 1.1, "volume": 0.45, "attack": 0.08, "cut": 0.25 }, { "wave": "saw", "from": 147.0, "to": 138.0, "time": 1.1, "volume": 0.3, "attack": 0.1, "cut": 0.25 }, { "wave": "sine", "from": 49.0, "to": 41.0, "time": 1.2, "volume": 0.7, "attack": 0.02 }],
	&"warn": [{ "wave": "square", "from": 740.0, "to": 740.0, "time": 0.09, "volume": 0.18 }, { "wave": "square", "from": 740.0, "to": 740.0, "time": 0.12, "volume": 0.18, "delay": 0.14 }],
	&"thunder": [{ "wave": "noise", "time": 0.09, "volume": 0.8, "cut": 0.95 }, { "wave": "noise", "time": 0.55, "volume": 0.6, "delay": 0.03, "cut": 0.10 }, { "wave": "saw", "from": 1400.0, "to": 90.0, "time": 0.14, "volume": 0.25 }, { "wave": "sine", "from": 80.0, "to": 34.0, "time": 0.5, "volume": 0.6 }],
	&"splash": [{ "wave": "noise", "time": 0.32, "volume": 0.6, "attack": 0.015, "cut": 0.30 }, { "wave": "sine", "from": 420.0, "to": 130.0, "time": 0.13, "volume": 0.3 }, { "wave": "sine", "from": 640.0, "to": 900.0, "time": 0.06, "volume": 0.16, "delay": 0.13 }],
	&"click": [{ "wave": "triangle", "from": 720.0, "to": 540.0, "time": 0.045, "volume": 0.5 }, { "wave": "noise", "time": 0.012, "volume": 0.25, "cut": 0.8 }],
	&"chop": [{ "wave": "noise", "time": 0.07, "volume": 0.7, "cut": 0.30 }, { "wave": "triangle", "from": 210.0, "to": 120.0, "time": 0.10, "volume": 0.7 }],
	&"mine": [{ "wave": "noise", "time": 0.05, "volume": 0.5, "cut": 0.8 }, { "wave": "sine", "from": 1720.0, "to": 1690.0, "time": 0.14, "volume": 0.3 }, { "wave": "triangle", "from": 170.0, "to": 100.0, "time": 0.08, "volume": 0.5 }],
	&"pluck": [{ "wave": "noise", "time": 0.10, "volume": 0.35, "attack": 0.02, "cut": 0.55 }, { "wave": "sine", "from": 380.0, "to": 760.0, "time": 0.09, "volume": 0.4 }],
	&"fanfare": [
		{ "wave": "square", "from": 523.0, "to": 523.0, "time": 0.12, "volume": 0.16 }, { "wave": "square", "from": 659.0, "to": 659.0, "time": 0.12, "volume": 0.16, "delay": 0.11 },
		{ "wave": "square", "from": 784.0, "to": 784.0, "time": 0.12, "volume": 0.16, "delay": 0.22 }, { "wave": "square", "from": 1047.0, "to": 1047.0, "time": 0.45, "volume": 0.18, "delay": 0.33 },
		{ "wave": "triangle", "from": 523.0, "to": 523.0, "time": 0.45, "volume": 0.3, "delay": 0.33 }],
	&"logo": [
		{ "wave": "sine", "from": 65.0, "to": 65.0, "time": 1.7, "volume": 0.5, "attack": 0.25 },
		{ "wave": "triangle", "from": 392.0, "to": 392.0, "time": 0.7, "volume": 0.24, "delay": 0.25 }, { "wave": "triangle", "from": 587.0, "to": 587.0, "time": 0.8, "volume": 0.24, "delay": 0.43 },
		{ "wave": "triangle", "from": 880.0, "to": 880.0, "time": 1.1, "volume": 0.28, "delay": 0.61 }, { "wave": "sine", "from": 1760.0, "to": 1760.0, "time": 1.0, "volume": 0.12, "delay": 0.63 },
		{ "wave": "noise", "time": 0.6, "volume": 0.10, "attack": 0.3, "delay": 0.1, "cut": 0.5 }],
}

static var _made: Dictionary[StringName, AudioStreamWAV] = {}


static func has(id: StringName) -> bool:
	return RECIPES.has(id)


## Se fabrica al pedirlo por primera vez y se guarda.
static func stream(id: StringName) -> AudioStreamWAV:
	if not _made.has(id):
		_made[id] = _render(RECIPES[id])
	return _made[id]


## Los prepara de uno en uno durante la presentación: ninguno causa un tirón en plena pelea.
static func warm_up(tree: SceneTree) -> void:
	for id in RECIPES:
		if not _made.has(id):
			stream(id)
			await tree.process_frame


static func _render(layers: Array) -> AudioStreamWAV:
	var total := 0.0
	for layer: Dictionary in layers:
		total = maxf(total, float(layer.get("delay", 0.0)) + float(layer.time))
	var mix := PackedFloat32Array()
	mix.resize(int(total * RATE) + 1)
	for layer: Dictionary in layers:
		_add(mix, layer)
	var bytes := PackedByteArray()
	bytes.resize(mix.size() * 2)
	for i in mix.size():
		# Saturación suave: las capas se suman sin chasquidos.
		bytes.encode_s16(i * 2, int(tanh(mix[i]) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav


static func _add(mix: PackedFloat32Array, layer: Dictionary) -> void:
	var length: float = layer.time
	var start := int(float(layer.get("delay", 0.0)) * RATE)
	var attack := maxf(0.002, float(layer.get("attack", 0.002)))
	var volume: float = layer.volume
	var from: float = layer.get("from", 100.0)
	var slide: float = float(layer.get("to", from)) - from
	var cut: float = layer.get("cut", 1.0)
	var wave: String = layer.wave
	var phase := 0.0
	var last := 0.0
	for i in int(length * RATE):
		var t := float(i) / RATE
		var u := t / length
		phase = fmod(phase + (from + slide * u) / RATE, 1.0)
		var value := 0.0
		match wave:
			"sine": value = sin(phase * TAU)
			"square": value = 1.0 if phase < 0.5 else -1.0
			"saw": value = phase * 2.0 - 1.0
			"triangle": value = 4.0 * absf(phase - 0.5) - 1.0
			_: value = randf() * 2.0 - 1.0
		if cut < 1.0:
			last += (value - last) * cut
			value = last
		var fade := (1.0 - u) * (1.0 - u)
		mix[start + i] += value * volume * fade * minf(1.0, t / attack)
