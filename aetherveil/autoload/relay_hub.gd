class_name RelayHub
extends Node
## Lleva las RelayLine de una sala por los relevos MQTT públicos, cifradas con una clave que solo conocen los dos.
## Solo se conecta mientras hay alguna línea que pueda hacer falta.

## Una línea que nadie usó en este tiempo ya no hace falta.
const UNUSED: float = 80.0
## Uno más que los de los amigos, por el puerto normal de las páginas web: hay redes que cierran los demás.
const SPARE: String = "wss://mqtt.eclipseprojects.io:443/mqtt"

var _links: Array[MqttLink] = []
var _lines: Dictionary[String, RelayLine] = {}
var _secrets: Dictionary[String, String] = {}
var _born: Dictionary[String, int] = {}


## `hosting`: de qué lado se está; cada sentido tiene su canal y su clave.
func add_line(id: int, secret: String, hosting: bool) -> RelayLine:
	var line := RelayLine.new(id)
	var mine := secret + (":a" if hosting else ":i")
	var theirs := secret + (":i" if hosting else ":a")
	var topic := Envelope.topic(mine)
	_lines[topic] = line
	_secrets[topic] = mine
	_born[topic] = Time.get_ticks_msec()
	line.out.connect(_send.bind(line.get_instance_id(), theirs))
	if _links.is_empty():
		_open()
	for link in _links:
		link.subscribe(topic)
	return line


func is_online() -> bool:
	return _links.any(func(link: MqttLink) -> bool: return link.online)


## Al volver de otra app las conexiones pueden estar muertas sin saberlo.
func renew() -> void:
	if not _links.is_empty():
		clear_links()
		_open()


func clear_links() -> void:
	for link in _links:
		link.queue_free()
	_links.clear()


func _open() -> void:
	var urls := MqttLink.relays().duplicate()
	if urls == MqttLink.RELAYS:
		urls.append(SPARE)
	for url: String in urls:
		var link := MqttLink.new(url)
		link.received.connect(_receive.bind(_links.size()))
		for topic in _lines:
			link.subscribe(topic)
		_links.append(link)
		add_child(link)


func _process(_delta: float) -> void:
	for topic: String in _lines.keys():
		var line := _lines[topic]
		if line.is_dead or (not line.is_open and Time.get_ticks_msec() - _born[topic] > UNUSED * 1000.0):
			_lines.erase(topic)
			_secrets.erase(topic)
			_born.erase(topic)
			for link in _links:
				link.unsubscribe(topic)
	if _lines.is_empty() and not _links.is_empty():
		clear_links()


func _send(frame: PackedByteArray, line_id: int, secret: String) -> void:
	var line := instance_from_id(line_id) as RelayLine
	var body := Envelope.cover(secret, frame)
	var topic := Envelope.topic(secret)
	# Mientras se oye bien por uno basta con ese; si calla, se prueba por todos.
	if line.via >= 0 and line.via < _links.size() and line.silence < 3.0 and _links[line.via].publish(topic, body):
		return
	for link in _links:
		link.publish(topic, body)


func _receive(topic: String, body: PackedByteArray, from: int) -> void:
	if _lines.has(topic):
		_lines[topic].take(Envelope.uncover(_secrets[topic], body), from)
