extends Node
## Una RelayLine sobre un relevo malo (pierde, repite y desordena) entrega todo lo fiable, entero y en orden.

var fails: int = 0


func _ready() -> void:
	seed(7)
	var a := RelayLine.new(2)
	var b := RelayLine.new(1)
	var air: Array[Array] = []
	a.out.connect(func(frame: PackedByteArray) -> void: air.append([b, Envelope.cover("x", frame)]))
	b.out.connect(func(frame: PackedByteArray) -> void: air.append([a, Envelope.cover("x", frame)]))
	var sent: Array[PackedByteArray] = []
	for i in 150:
		var bytes := PackedByteArray()
		bytes.resize([0, 9, 700, 2400, 2401, 9000][i % 6])
		bytes.fill(i % 251)
		sent.append(bytes)
	var got: Array[PackedByteArray] = []
	var loose := [0]
	var biggest := 0
	for step in 3000:
		if step < 150:
			a.push(sent[step], MultiplayerPeer.TRANSFER_MODE_RELIABLE, 0)
			a.push(PackedByteArray([step]), MultiplayerPeer.TRANSFER_MODE_UNRELIABLE, 0)
		a.tick(1.0 / 30.0)
		b.tick(1.0 / 30.0)
		air.shuffle()
		for i in air.size() / 2 + air.size() % 2:
			var entry: Array = air.pop_back()
			biggest = maxi(biggest, entry[1].size())
			for copy in (0 if randf() < 0.2 else 1 + randi() % 2):
				entry[0].take(Envelope.uncover("x", entry[1]), 0)
		for packet in b.inbox:
			if packet[1] == MultiplayerPeer.TRANSFER_MODE_RELIABLE:
				got.append(packet[0])
			else:
				loose[0] += 1
		b.inbox.clear()
	check(got == sent, "llega todo lo fiable, en orden (%d de %d)" % [got.size(), sent.size()])
	check(loose[0] > 40 and loose[0] <= 150, "lo rápido llega una vez como mucho (%d de 150)" % loose[0])
	check(biggest < MqttLink.MAX_PACKET - 64, "ningún mensaje es demasiado grande (%d)" % biggest)
	check(Envelope.uncover("y", Envelope.cover("x", PackedByteArray([1]))).is_empty(), "con otra clave no se abre")
	for i in 400:
		var junk := PackedByteArray([1])
		for j in randi() % 60:
			junk.append(randi() % 256)
		RelayLine.new(3).take(junk, 0)
	check(true, "la basura no rompe nada")
	for i in 200:
		b.tick(0.25)
	check(b.is_dead, "si el otro calla, se da por perdido")
	get_tree().quit(1 if fails > 0 else 0)


func check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["OK   " if ok else "FALLA", what])
	fails += 0 if ok else 1
