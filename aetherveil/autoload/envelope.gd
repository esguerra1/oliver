class_name Envelope
extends RefCounted
## Sobre cifrado para los relevos públicos: AES-256-CBC y una firma con la misma clave.
## Quien no conozca el secreto no puede leerlo ni escribir uno que se acepte.

const LIMIT: int = 4096


static func topic(secret: String) -> String:
	return "veloeter/2/" + ("canal:" + secret).sha256_text().left(32)


static func seal(secret: String, data: Dictionary) -> PackedByteArray:
	var key := ("clave:" + secret).sha256_buffer()
	var plain := JSON.stringify(data).to_utf8_buffer()
	var pad := 16 - plain.size() % 16
	for i in pad:
		plain.append(pad)
	var iv := PackedByteArray()
	for i in 4:
		iv.append_array(var_to_bytes(randi()).slice(4, 8))
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, key, iv)
	var hidden := aes.update(plain)
	aes.finish()
	return _sign(key, iv + hidden) + iv + hidden


## Vacío si no es para esta clave, está cortado o no es lo que esperamos.
static func open(secret: String, raw: PackedByteArray) -> Dictionary:
	if raw.size() < 48 or raw.size() > LIMIT or raw.size() % 16 != 0:
		return {}
	var key := ("clave:" + secret).sha256_buffer()
	if _sign(key, raw.slice(16)) != raw.slice(0, 16):
		return {}
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, key, raw.slice(16, 32))
	var plain := aes.update(raw.slice(32))
	aes.finish()
	var pad := plain[plain.size() - 1]
	if pad < 1 or pad > 16:
		return {}
	var parser := JSON.new()
	if parser.parse(plain.slice(0, plain.size() - pad).get_string_from_utf8()) != OK or not parser.data is Dictionary:
		return {}
	return parser.data


static func _sign(key: PackedByteArray, body: PackedByteArray) -> PackedByteArray:
	return (key.hex_encode() + (key.hex_encode() + body.hex_encode()).sha256_text()).sha256_buffer().slice(0, 16)


static func secret() -> String:
	var strong := WebShell.random_hex()
	return strong if strong != "" else ("%x%x%x%d%d" % [randi(), randi(), randi(), Time.get_ticks_usec(), int(Time.get_unix_time_from_system() * 1000.0)]).sha256_text().left(32)
