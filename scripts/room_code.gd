class_name RoomCode
extends RefCounted

## Encodes an IPv4 address and UDP port into a short shareable room code.
## Payload: 4 IPv4 bytes + 2 port bytes + 1 CRC-8 byte, as Crockford Base32.
## Format: REINOS-XXXX-XXXX-XXXX (12 payload characters).

const PREFIX := "REINOS"
const ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const CODE_CHARS := 12
const PAYLOAD_BYTES := 7


static func _error(message: String) -> Dictionary:
	return {"ok": false, "ip": "", "port": 0, "error": message}


static func is_valid_ipv4(text: String) -> bool:
	var value := text.strip_edges()
	if value == "" or value.contains(" ") or value.contains("\t"):
		return false
	var parts := value.split(".", true)
	if parts.size() != 4:
		return false
	for part_variant in parts:
		var part := String(part_variant)
		if part == "" or part.length() > 3:
			return false
		for index in part.length():
			var code := part.unicode_at(index)
			if code < 48 or code > 57:
				return false
		if part.length() > 1 and part.begins_with("0"):
			return false
		if int(part) > 255:
			return false
	return true


static func _crc8(bytes: Array[int]) -> int:
	var crc := 0
	for byte_variant in bytes:
		crc ^= int(byte_variant) & 0xFF
		for _bit in 8:
			if (crc & 0x80) != 0:
				crc = ((crc << 1) ^ 0x07) & 0xFF
			else:
				crc = (crc << 1) & 0xFF
	return crc & 0xFF


static func encode(ip: String, port: int) -> String:
	if not is_valid_ipv4(ip) or port < 1 or port > 65535:
		return ""
	var parts := ip.strip_edges().split(".")
	var bytes: Array[int] = []
	for part_variant in parts:
		bytes.append(int(part_variant) & 0xFF)
	bytes.append((port >> 8) & 0xFF)
	bytes.append(port & 0xFF)
	bytes.append(_crc8(bytes))
	var value := 0
	for byte_variant in bytes:
		value = (value << 8) | int(byte_variant)
	value <<= 4
	var payload := ""
	for index in CODE_CHARS:
		var shift := (CODE_CHARS - 1 - index) * 5
		var alphabet_index := (value >> shift) & 0x1F
		payload += ALPHABET.substr(alphabet_index, 1)
	return "%s-%s-%s-%s" % [PREFIX, payload.substr(0, 4), payload.substr(4, 4), payload.substr(8, 4)]


static func decode(text: String) -> Dictionary:
	var normalized := text.strip_edges().to_upper()
	normalized = normalized.replace(" ", "").replace("-", "").replace("\t", "").replace("\n", "")
	if normalized.begins_with(PREFIX):
		normalized = normalized.substr(PREFIX.length())
	if normalized == "":
		return _error("Pega un código de sala o una dirección IP:puerto.")
	if normalized.length() != CODE_CHARS:
		return _error("El código de sala debe tener 12 caracteres después de REINOS-.")
	var value := 0
	for index in normalized.length():
		var character := normalized.substr(index, 1)
		if character == "O":
			character = "0"
		elif character == "I" or character == "L":
			character = "1"
		var alphabet_index := ALPHABET.find(character)
		if alphabet_index < 0:
			return _error("El código de sala contiene un carácter no válido.")
		value = (value << 5) | alphabet_index
	if (value & 0x0F) != 0:
		return _error("El código de sala no es válido. Revisa que esté completo.")
	value >>= 4
	var bytes: Array[int] = []
	for index in PAYLOAD_BYTES:
		var shift := (PAYLOAD_BYTES - 1 - index) * 8
		bytes.append((value >> shift) & 0xFF)
	var ip := "%d.%d.%d.%d" % [bytes[0], bytes[1], bytes[2], bytes[3]]
	var port := (bytes[4] << 8) | bytes[5]
	if _crc8(bytes.slice(0, 6)) != bytes[6]:
		return _error("El código de sala no es válido. Comprueba que lo copiaste completo.")
	if port < 1 or port > 65535 or not is_valid_ipv4(ip):
		return _error("El código de sala no contiene una IP y un puerto válidos.")
	return {"ok": true, "ip": ip, "port": port, "error": ""}


static func parse_address(input: String, default_port: int = 7777) -> Dictionary:
	var value := input.strip_edges()
	if value == "":
		return {"ok": false, "mode": "", "ip": "", "port": 0, "error": "Escribe un código de sala o una dirección IP:puerto."}
	var compact := value.to_upper().replace(" ", "").replace("-", "").replace("\t", "")
	var looks_like_code := compact.begins_with(PREFIX) or (not value.contains(".") and not value.contains(":"))
	if looks_like_code:
		var decoded := decode(value)
		if bool(decoded.get("ok", false)):
			return {"ok": true, "mode": "code", "ip": String(decoded["ip"]), "port": int(decoded["port"]), "error": ""}
		return {"ok": false, "mode": "code", "ip": "", "port": 0, "error": String(decoded.get("error", "El código de sala no es válido."))}
	var ip_part := value
	var port := default_port
	if value.contains(":"):
		var pieces := value.split(":", true)
		if pieces.size() != 2:
			return {"ok": false, "mode": "address", "ip": "", "port": 0, "error": "Usa el formato IP:puerto, por ejemplo 192.168.1.50:7777."}
		ip_part = String(pieces[0]).strip_edges()
		var port_text := String(pieces[1]).strip_edges()
		if port_text == "" or not port_text.is_valid_int():
			return {"ok": false, "mode": "address", "ip": "", "port": 0, "error": "El puerto debe ser un número entre 1 y 65535."}
		port = int(port_text)
	if port < 1 or port > 65535:
		return {"ok": false, "mode": "address", "ip": "", "port": 0, "error": "El puerto debe estar entre 1 y 65535."}
	if not is_valid_ipv4(ip_part):
		return {"ok": false, "mode": "address", "ip": "", "port": 0, "error": "La IP no es válida. Usa IPv4, por ejemplo 192.168.1.50."}
	return {"ok": true, "mode": "address", "ip": ip_part, "port": port, "error": ""}
