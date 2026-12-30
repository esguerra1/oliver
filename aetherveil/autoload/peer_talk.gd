class_name PeerTalk
extends RefCounted
## Mensajes con la forma exacta de la librería PeerJS: su servidor público valida cada campo y corta a quien no la cumpla.
## Lo propio del juego va en «metadata», que es para eso.


static func connection_id() -> String:
	return "dc_%x%x" % [randi(), randi()]


static func offer(sdp: String, id: String, metadata: Dictionary) -> Dictionary:
	return { "sdp": { "type": "offer", "sdp": sdp }, "type": "data", "connectionId": id, "label": id, "reliable": true, "serialization": "raw", "metadata": metadata }


static func answer(sdp: String, id: String, metadata: Dictionary = {}) -> Dictionary:
	return { "sdp": { "type": "answer", "sdp": sdp }, "type": "data", "connectionId": id, "metadata": metadata }


static func candidate(media: String, index: int, title: String, id: String) -> Dictionary:
	return { "candidate": { "candidate": title, "sdpMid": media, "sdpMLineIndex": index }, "type": "data", "connectionId": id }


static func envelope(type: String, to: String, payload: Dictionary) -> String:
	return JSON.stringify({ "type": type, "payload": payload, "dst": to })


## { type, src, id, sdp, meta, candidate, media, index } con cada campo del tipo esperado; vacío si no se entiende.
static func read(text: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(text) != OK or not parser.data is Dictionary:
		return {}
	var raw: Dictionary = parser.data
	var payload := _dict(raw, "payload")
	var ice := _dict(payload, "candidate")
	return { "type": str(raw.get("type", "")), "src": str(raw.get("src", "")), "id": str(payload.get("connectionId", "")).left(64),
			"sdp": str(_dict(payload, "sdp").get("sdp", "")), "meta": _dict(payload, "metadata"),
			"candidate": str(ice.get("candidate", "")), "media": str(ice.get("sdpMid", "0")), "index": int(ice.get("sdpMLineIndex", 0)) if ice.get("sdpMLineIndex", 0) is float else 0 }


static func _dict(from: Dictionary, key: String) -> Dictionary:
	return from[key] if from.get(key) is Dictionary else {}
