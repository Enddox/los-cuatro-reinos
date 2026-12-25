class_name PortMapper
extends RefCounted

## Opens and closes a temporary UDP port mapping through UPnP (Internet Gateway Device).

const MAPPING_TTL_SECONDS := 3600
const DISCOVER_TIMEOUT_MS := 1000
const DEFAULT_DESCRIPTION := "Los Cuatro Reinos"

var mapped_port: int = -1
var external_ip: String = ""
var _upnp: UPNP = null
var _gateway: UPNPDevice = null


func open_port(port: int, description: String = DEFAULT_DESCRIPTION) -> Dictionary:
	close_port()
	if port < 1 or port > 65535:
		return {"ok": false, "external_ip": "", "port": port, "error": "El puerto debe estar entre 1 y 65535."}
	_upnp = UPNP.new()
	var discovered := _upnp.discover(DISCOVER_TIMEOUT_MS, 2, "InternetGatewayDevice")
	if discovered <= 0:
		_reset()
		return {"ok": false, "external_ip": "", "port": port, "error": "No se encontró un router compatible con UPnP."}
	_gateway = _upnp.get_gateway()
	if _gateway == null or not _gateway.is_valid_gateway():
		_reset()
		return {"ok": false, "external_ip": "", "port": port, "error": "El router no aceptó la configuración UPnP."}
	var mapping_error := _gateway.add_port_mapping(port, port, description, "UDP", MAPPING_TTL_SECONDS)
	if mapping_error != OK:
		_reset()
		return {
			"ok": false, "external_ip": "", "port": port,
			"error": "El router rechazó abrir el puerto UDP (%s)." % error_string(mapping_error),
		}
	var external := _gateway.query_external_address().strip_edges()
	if not RoomCode.is_valid_ipv4(external):
		_gateway.delete_port_mapping(port, "UDP")
		_reset()
		return {"ok": false, "external_ip": "", "port": port, "error": "UPnP no devolvió una IP pública IPv4."}
	mapped_port = port
	external_ip = external
	return {"ok": true, "external_ip": external, "port": port, "error": ""}


func close_port() -> void:
	if mapped_port >= 1 and _gateway != null and _gateway.is_valid_gateway():
		_gateway.delete_port_mapping(mapped_port, "UDP")
	mapped_port = -1
	external_ip = ""
	_reset()


func _reset() -> void:
	_gateway = null
	_upnp = null
