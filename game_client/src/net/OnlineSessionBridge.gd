extends RefCounted
class_name OnlineSessionBridge
# Static session handoff between Login.tscn (Gateway REST) and VerticalSlice.tscn (ZoneServer WS).

static var is_online: bool = false
static var active_net: NetClient = null
static var gateway_url: String = "http://127.0.0.1:8080"
static var zone_ws_url: String = "ws://127.0.0.1:8090"
static var zone_ticket: String = ""
static var zone_id: String = "village_solaris_1"
static var character_data: Dictionary = {}

static func set_session(p_gateway_url: String, ticket_payload: Dictionary) -> void:
	is_online = true
	gateway_url = p_gateway_url
	zone_ws_url = str(ticket_payload.get("zoneWsUrl", "ws://127.0.0.1:8090"))
	zone_ticket = str(ticket_payload.get("zoneTicket", ""))
	zone_id = str(ticket_payload.get("zoneId", "village_solaris_1"))
	character_data = ticket_payload.get("character", {}) as Dictionary

static func clear_session() -> void:
	is_online = false
	active_net = null
	zone_ticket = ""
	character_data = {}
