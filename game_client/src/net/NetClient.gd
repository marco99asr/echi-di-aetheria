extends Node
class_name NetClient
# Authoritative Zone Server WebSocket client for Godot 4 (Step S04).
# Speaks versioned protocol v1 with @aetheria/zone (HELLO, MOVE_INPUT, PING, WELCOME, AOI_ENTER/LEAVE, SNAPSHOT).

const PROTOCOL_VERSION: int = 1

signal connected_welcome(payload: Dictionary)
signal aoi_entered(entities: Array)
signal aoi_left(entity_ids: Array)
signal snapshot_received(tick: int, ack_seq: int, self_state: Dictionary, nearby: Array)
signal combat_event_received(event_payload: Dictionary)
signal entity_died(event_payload: Dictionary)
signal monolith_wave_triggered(event_payload: Dictionary)
signal buff_applied(event_payload: Dictionary)
signal level_up_received(event_payload: Dictionary)
signal stats_updated(event_payload: Dictionary)
signal loot_spawned(event_payload: Dictionary)
signal loot_despawned(event_payload: Dictionary)
signal upgrade_result_received(event_payload: Dictionary)
signal vendor_sold_received(event_payload: Dictionary)
signal chat_message_received(event_payload: Dictionary)
signal party_updated(event_payload: Dictionary)
signal teleported(event_payload: Dictionary)
signal adventure_state_received(event_payload: Dictionary)
signal zone_breach_started(event_payload: Dictionary)
signal respawned_received(event_payload: Dictionary)
signal inventory_sync_received(event_payload: Dictionary)
signal vitals_updated(event_payload: Dictionary)
signal pong_received(rtt_ms: int)
signal server_error(code: String, message: String)
signal disconnected(reason: String)

var _peer: WebSocketPeer = WebSocketPeer.new()
var _pending_ticket: String = ""
var _hello_sent: bool = false
var _is_connected: bool = false
var _input_seq: int = 0
var local_entity_id: String = ""

func connect_to_zone(ws_url: String, zone_ticket: String) -> Error:
	_pending_ticket = zone_ticket
	_hello_sent = false
	_is_connected = false
	_input_seq = 0
	local_entity_id = ""
	_peer = WebSocketPeer.new()
	return _peer.connect_to_url(ws_url)

func disconnect_from_zone() -> void:
	if _peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_peer.close(1000, "Client disconnect")
	_is_connected = false
	_hello_sent = false

func send_move_input(target_x: float, target_z: float, yaw: float = 0.0) -> int:
	if not _is_connected:
		return -1
	_input_seq += 1
	_send_json({
		"v": PROTOCOL_VERSION,
		"t": "MOVE_INPUT",
		"seq": _input_seq,
		"targetX": target_x,
		"targetZ": target_z,
		"yaw": yaw
	})
	return _input_seq

func send_attack(target_id: String = "") -> void:
	if not _is_connected:
		return
	var payload := { "v": PROTOCOL_VERSION, "t": "ATTACK" }
	if target_id != "":
		payload["targetId"] = target_id
	_send_json(payload)

func send_cast_skill(slot: int, target_id: String = "") -> void:
	if not _is_connected:
		return
	var payload := { "v": PROTOCOL_VERSION, "t": "CAST_SKILL", "slot": slot }
	if target_id != "":
		payload["targetId"] = target_id
	_send_json(payload)

func send_allocate_stat(stat_name: String, points: int = 1) -> void:
	if not _is_connected:
		return
	_send_json({
		"v": PROTOCOL_VERSION,
		"t": "ALLOCATE_STAT",
		"stat": stat_name,
		"points": points
	})

func send_pickup_loot(drop_id: String) -> void:
	if not _is_connected:
		return
	_send_json({
		"v": PROTOCOL_VERSION,
		"t": "PICKUP_LOOT",
		"dropId": drop_id
	})

func send_upgrade_item(item_instance_id: String, use_blessed_scroll: bool = false) -> void:
	if not _is_connected:
		return
	_send_json({
		"v": PROTOCOL_VERSION,
		"t": "UPGRADE_ITEM",
		"itemInstanceId": item_instance_id,
		"useBlessedScroll": use_blessed_scroll
	})

func send_sell_item(item_instance_id: String, qty: int = 1) -> void:
	if not _is_connected:
		return
	_send_json({
		"v": PROTOCOL_VERSION,
		"t": "SELL_ITEM",
		"itemInstanceId": item_instance_id,
		"qty": qty
	})

func send_chat(channel: String, text: String, target_name: String = "") -> void:
	if not _is_connected:
		return
	var payload := { "v": PROTOCOL_VERSION, "t": "CHAT_SEND", "channel": channel, "text": text }
	if target_name != "":
		payload["targetName"] = target_name
	_send_json(payload)

func send_party_action(action: String, target_entity_id: String = "", party_id: String = "") -> void:
	if not _is_connected:
		return
	var payload := { "v": PROTOCOL_VERSION, "t": "PARTY_ACTION", "action": action }
	if target_entity_id != "":
		payload["targetEntityId"] = target_entity_id
	if party_id != "":
		payload["partyId"] = party_id
	_send_json(payload)

func send_teleport_travel_stone(travel_stone_id: String) -> void:
	if not _is_connected:
		return
	_send_json({
		"v": PROTOCOL_VERSION,
		"t": "TELEPORT_TRAVEL_STONE",
		"travelStoneId": travel_stone_id
	})

func send_auto_loot() -> void:
	if not _is_connected:
		return
	_send_json({ "v": PROTOCOL_VERSION, "t": "AUTO_LOOT" })

func send_use_item(item_instance_id: String) -> void:
	if not _is_connected:
		return
	_send_json({
		"v": PROTOCOL_VERSION,
		"t": "USE_ITEM",
		"itemInstanceId": item_instance_id
	})

func send_respawn() -> void:
	if not _is_connected:
		return
	_send_json({ "v": PROTOCOL_VERSION, "t": "RESPAWN" })

func send_adventure_action(action: String, quest_id: String = "", mount_id: String = "", pet_id: String = "", boss_id: String = "") -> void:
	if not _is_connected:
		return
	var payload := {
		"v": PROTOCOL_VERSION,
		"t": "ADVENTURE_ACTION",
		"action": action
	}
	if quest_id != "":
		payload["questId"] = quest_id
	if mount_id != "":
		payload["mountId"] = mount_id
	if pet_id != "":
		payload["petId"] = pet_id
	if boss_id != "":
		payload["bossId"] = boss_id
	_send_json(payload)

func send_ping() -> void:
	if not _is_connected:
		return
	_send_json({
		"v": PROTOCOL_VERSION,
		"t": "PING",
		"clientTimeMs": Time.get_ticks_msec()
	})

func _process(_delta: float) -> void:
	var state := _peer.get_ready_state()
	if state == WebSocketPeer.STATE_CLOSED:
		if _is_connected:
			_is_connected = false
			emit_signal("disconnected", _peer.get_close_reason())
		return

	_peer.poll()
	state = _peer.get_ready_state()

	if state == WebSocketPeer.STATE_OPEN:
		if not _hello_sent and _pending_ticket != "":
			_hello_sent = true
			_send_json({
				"v": PROTOCOL_VERSION,
				"t": "HELLO",
				"ticket": _pending_ticket
			})

		while _peer.get_available_packet_count() > 0:
			var pkt_bytes := _peer.get_packet()
			var txt := pkt_bytes.get_string_from_utf8()
			var parsed: Variant = JSON.parse_string(txt)
			if parsed is Dictionary:
				_dispatch_message(parsed as Dictionary)

func _send_json(payload: Dictionary) -> void:
	if _peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_peer.send_text(JSON.stringify(payload))

func _dispatch_message(msg: Dictionary) -> void:
	var msg_type := str(msg.get("t", ""))
	match msg_type:
		"WELCOME":
			_is_connected = true
			local_entity_id = str(msg.get("entityId", ""))
			emit_signal("connected_welcome", msg)
		"AOI_ENTER":
			emit_signal("aoi_entered", msg.get("entities", []) as Array)
		"AOI_LEAVE":
			emit_signal("aoi_left", msg.get("entityIds", []) as Array)
		"SNAPSHOT":
			emit_signal(
				"snapshot_received",
				int(msg.get("tick", 0)),
				int(msg.get("ackSeq", 0)),
				msg.get("self", {}) as Dictionary,
				msg.get("nearby", []) as Array
			)
		"COMBAT_EVENT":
			emit_signal("combat_event_received", msg)
		"ENTITY_DIED":
			emit_signal("entity_died", msg)
		"MONOLITH_WAVE":
			emit_signal("monolith_wave_triggered", msg)
		"BUFF_APPLIED":
			emit_signal("buff_applied", msg)
		"LEVEL_UP":
			emit_signal("level_up_received", msg)
		"STATS_UPDATED":
			emit_signal("stats_updated", msg)
		"LOOT_SPAWNED":
			emit_signal("loot_spawned", msg)
		"LOOT_DESPAWNED":
			emit_signal("loot_despawned", msg)
		"UPGRADE_RESULT":
			emit_signal("upgrade_result_received", msg)
		"VENDOR_SOLD":
			emit_signal("vendor_sold_received", msg)
		"CHAT_MESSAGE":
			emit_signal("chat_message_received", msg)
		"PARTY_UPDATE":
			emit_signal("party_updated", msg)
		"TELEPORTED":
			emit_signal("teleported", msg)
		"ADVENTURE_STATE":
			emit_signal("adventure_state_received", msg)
		"ZONE_BREACH_STARTED":
			emit_signal("zone_breach_started", msg)
		"RESPAWNED":
			emit_signal("respawned_received", msg)
		"INVENTORY_SYNC":
			emit_signal("inventory_sync_received", msg)
		"VITALS_UPDATED":
			emit_signal("vitals_updated", msg)
		"PONG":
			var rtt := maxi(0, Time.get_ticks_msec() - int(msg.get("clientTimeMs", 0)))
			emit_signal("pong_received", rtt)
		"ERROR":
			emit_signal("server_error", str(msg.get("code", "ERROR")), str(msg.get("message", "")))
