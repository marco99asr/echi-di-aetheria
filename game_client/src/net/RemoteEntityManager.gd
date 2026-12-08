extends Node3D
class_name RemoteEntityManager
# Spawns, interpolates, and despawns remote players/mobs/monoliths driven by @aetheria/zone AOI snapshots.

var _entities: Dictionary = {} # entity_id -> { node: Node3D, target_pos: Vector3, target_yaw: float, label: Label3D }
var _server_drops: Dictionary = {} # drop_id -> LootDrop
var _net_client: NetClient = null
var _local_player: PlayerController3D = null
var _move_sync_accum: float = 0.0
var _last_sent_pos: Vector3 = Vector3.ZERO

func bind(net_client: NetClient, local_player: PlayerController3D) -> void:
	_net_client = net_client
	_local_player = local_player
	if is_instance_valid(_net_client):
		_net_client.connected_welcome.connect(_on_welcome)
		_net_client.aoi_entered.connect(_on_aoi_entered)
		_net_client.aoi_left.connect(_on_aoi_left)
		_net_client.snapshot_received.connect(_on_snapshot_received)
		_net_client.monolith_wave_triggered.connect(_on_monolith_wave)
		_net_client.level_up_received.connect(_on_level_up)
		_net_client.chat_message_received.connect(_on_chat_message)
		_net_client.server_error.connect(_on_server_error)
		_net_client.combat_event_received.connect(_on_combat_event)
		_net_client.loot_spawned.connect(_on_loot_spawned)
		_net_client.loot_despawned.connect(_on_loot_despawned)
		_net_client.stats_updated.connect(_on_stats_updated)

func _process(delta: float) -> void:
	# Smooth interpolation of remote entities
	for eid in _entities.keys():
		var entry: Dictionary = _entities[eid]
		var entity_node := entry.get("node") as Node3D
		if not is_instance_valid(entity_node):
			continue
		var tgt: Vector3 = entry.get("target_pos", entity_node.global_position)
		entity_node.global_position = entity_node.global_position.lerp(tgt, clampf(delta * 12.0, 0.0, 1.0))
		var tgt_yaw: float = float(entry.get("target_yaw", 0.0))
		entity_node.rotation.y = lerp_angle(entity_node.rotation.y, tgt_yaw, clampf(delta * 12.0, 0.0, 1.0))

	# Stream local player movement target to ZoneServer at 10 Hz
	if is_instance_valid(_net_client) and is_instance_valid(_local_player):
		_move_sync_accum += delta
		if _move_sync_accum >= 0.1:
			_move_sync_accum = 0.0
			var cur := _local_player.global_position
			if cur.distance_to(_last_sent_pos) > 0.15:
				_last_sent_pos = cur
				_net_client.send_move_input(cur.x, cur.z, _local_player.rotation.y)

func _on_welcome(payload: Dictionary) -> void:
	var char_name := str(payload.get("charName", "Eroe"))
	var zone_name := str(payload.get("zoneId", "aetheria"))
	GameManager.apply_server_profile(payload)
	GameManager.emit_signal("system_message", "[ONLINE] Connesso a %s come %s!" % [zone_name, char_name], "success")

func _on_stats_updated(payload: Dictionary) -> void:
	if _net_client != null and str(payload.get("entityId", "")) != _net_client.local_entity_id:
		return
	GameManager.apply_server_profile(payload)

func _on_aoi_entered(entities: Array) -> void:
	for item in entities:
		if item is Dictionary:
			_upsert_entity(item as Dictionary)

func _on_snapshot_received(_tick: int, _ack_seq: int, _self_state: Dictionary, nearby: Array) -> void:
	for item in nearby:
		if item is Dictionary:
			_upsert_entity(item as Dictionary)

func _on_aoi_left(entity_ids: Array) -> void:
	for eid_raw in entity_ids:
		var eid := str(eid_raw)
		if _entities.has(eid):
			var entry: Dictionary = _entities[eid]
			var entity_node := entry.get("node") as Node3D
			if is_instance_valid(entity_node):
				entity_node.queue_free()
			_entities.erase(eid)

func _upsert_entity(snap: Dictionary) -> void:
	var eid := str(snap.get("id", ""))
	if eid == "":
		return
	var sx := float(snap.get("x", 0.0))
	var sz := float(snap.get("z", 0.0))
	var sy := ProceduralTerrain.get_height_at(sx, sz)
	var yaw := float(snap.get("yaw", 0.0))
	var kind := str(snap.get("kind", "player"))
	var ename := str(snap.get("name", eid))

	if not _entities.has(eid):
		var root := Node3D.new()
		root.name = "Remote_%s" % eid
		root.position = Vector3(sx, sy, sz)

		var mesh_inst := MeshInstance3D.new()
		var mat := StandardMaterial3D.new()
		if kind == "monolith":
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.65
			cyl.bottom_radius = 1.25
			cyl.height = 3.2
			mesh_inst.mesh = cyl
			mesh_inst.position = Vector3(0.0, 1.6, 0.0)
			mat.albedo_color = Color(0.85, 0.24, 0.12)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.35, 0.12)
		elif kind == "mob":
			var box := BoxMesh.new()
			box.size = Vector3(0.9, 1.1, 1.2)
			mesh_inst.mesh = box
			mesh_inst.position = Vector3(0.0, 0.55, 0.0)
			mat.albedo_color = Color(0.68, 0.32, 0.22)
		else:
			var cap := CapsuleMesh.new()
			cap.radius = 0.38
			cap.height = 1.75
			mesh_inst.mesh = cap
			mesh_inst.position = Vector3(0.0, 0.9, 0.0)
			mat.albedo_color = Color(0.24, 0.66, 0.95)
		mesh_inst.material_override = mat
		root.add_child(mesh_inst)

		var lbl := Label3D.new()
		lbl.text = ename
		lbl.font_size = 28
		lbl.outline_size = 6
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position = Vector3(0.0, 3.6 if kind == "monolith" else 2.25, 0.0)
		root.add_child(lbl)

		add_child(root)
		root.set_meta("server_entity_id", eid)
		if kind == "mob" or kind == "monolith":
			root.add_to_group("enemies")
		if kind == "monolith":
			root.add_to_group("metins")
		_entities[eid] = { "node": root, "target_pos": Vector3(sx, sy, sz), "target_yaw": yaw, "label": lbl }
	else:
		var entry: Dictionary = _entities[eid]
		entry["target_pos"] = Vector3(sx, sy, sz)
		entry["target_yaw"] = yaw

func _on_monolith_wave(ev: Dictionary) -> void:
	var mname := str(ev.get("monolithName", "Monolito"))
	GameManager.emit_signal("system_message", "[ONLINE] Il %s evoca guardiani a difesa!" % mname, "warning")

func _on_level_up(ev: Dictionary) -> void:
	if _net_client != null and str(ev.get("entityId", "")) != _net_client.local_entity_id:
		return
	GameManager.apply_server_profile(ev)
	var lvl := int(ev.get("newLevel", 1))
	GameManager.emit_signal("system_message", "[ONLINE] Sei salito al Livello %d!" % lvl, "success")

func _on_chat_message(ev: Dictionary) -> void:
	# I canali giocatori sono mostrati da ChatBarUI; qui passano solo i sistemi.
	var ch := str(ev.get("channel", "ZONE"))
	if ch != "SYSTEM":
		return
	var sender := str(ev.get("senderName", "Sistema"))
	var txt := str(ev.get("text", ""))
	GameManager.emit_signal("system_message", "[%s] %s" % [sender, txt], "info")

func _on_server_error(code: String, msg: String) -> void:
	GameManager.emit_signal("system_message", "[SERVER %s] %s" % [code, msg], "warning")

func _on_combat_event(ev: Dictionary) -> void:
	# Numeri di danno autoritativi sulle entità remote; il danno al player lo
	# mostra PlayerController3D._on_online_combat_event (evita doppi numeri).
	var target_id := str(ev.get("targetId", ""))
	if _net_client != null and target_id == _net_client.local_entity_id:
		return
	var entry: Dictionary = _entities.get(target_id, {})
	if entry.is_empty():
		return
	var node := entry.get("node") as Node3D
	if not is_instance_valid(node):
		return
	FloatingDamageText.spawn(
		get_tree().current_scene,
		node.global_position + Vector3(0.0, 1.5, 0.0),
		int(ev.get("damage", 0)),
		bool(ev.get("isCrit", false)),
		bool(ev.get("isPierce", false)),
		false
	)

func _on_loot_spawned(ev: Dictionary) -> void:
	var drop_id := str(ev.get("dropId", ""))
	if drop_id == "":
		return
	var wx := float(ev.get("x", 0.0))
	var wz := float(ev.get("z", 0.0))
	var grounded := Vector3(wx, ProceduralTerrain.get_height_at(wx, wz) + 0.05, wz)
	var drop := LootDrop.new()
	drop.server_drop_id = drop_id
	drop.net_ref = _net_client
	drop.lifetime_sec = 600.0
	var item_id := str(ev.get("itemDefId", ""))
	if item_id != "":
		drop.setup_item(item_id, maxi(1, int(ev.get("qty", 1))), grounded)
	else:
		drop.setup_yang(maxi(1, int(ev.get("yangAmount", 1))), grounded)
	add_child(drop)
	_server_drops[drop_id] = drop

func _on_loot_despawned(ev: Dictionary) -> void:
	var drop_id := str(ev.get("dropId", ""))
	if _server_drops.has(drop_id):
		var node: Node = _server_drops[drop_id]
		if is_instance_valid(node):
			node.queue_free()
		_server_drops.erase(drop_id)
