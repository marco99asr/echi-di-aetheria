extends Node3D
class_name VillagePrototypeWorld
# Self-contained Vertical Slice Playable Scene (met1n2 Remastered Edition):
# Combines sculpted 3D heightfield terrain, stream & bridge, Korean Hanok Village 1,
# organic animated foliage, hunting camps, volcanic Metin stones, PlayerController3D, and HUD.

@export var initial_region_id: String = "solaris_valley"

var player_node: PlayerController3D = null
var hud_node: MetinHUD = null
var net_client: NetClient = null
var remote_entities: RemoteEntityManager = null
var _region_root: Node3D = null
var _portal_cooldown: float = 0.0

func _ready() -> void:
	var start_rid := WorldRegionPresets.active_region_id if (initial_region_id == "solaris_valley" and WorldRegionPresets.active_region_id != "") else initial_region_id
	load_region(start_rid, false)
	_spawn_player()
	_mount_hud()
	_mount_online_session_if_active()
	# Posiziona il player sullo spawn corretto della regione iniziale
	var reg := WorldRegionPresets.get_region(start_rid)
	if is_instance_valid(player_node) and start_rid != "solaris_valley":
		var sp: Vector3 = reg.get("spawn_pos", Vector3.ZERO)
		var gy := sp.y if str(reg.get("terrain_profile", "")) == "sky_islands" else ProceduralTerrain.get_height_at(sp.x, sp.z)
		player_node.global_position = Vector3(sp.x, gy + 0.35, sp.z)

func _process(delta: float) -> void:
	if _portal_cooldown > 0.0:
		_portal_cooldown -= delta
		return
	if not is_instance_valid(player_node) or not is_instance_valid(_region_root):
		return
	var ppos := player_node.global_position
	for gate in get_tree().get_nodes_in_group("region_border_gates"):
		if not is_instance_valid(gate) or not (gate is Node3D):
			continue
		var g3 := gate as Node3D
		if ppos.distance_to(g3.global_position) <= 4.8:
			var target_id := str(g3.get_meta("target_region_id", ""))
			if target_id != "" and target_id != WorldRegionPresets.active_region_id:
				_portal_cooldown = 2.5
				load_region(target_id, true)
				break

func load_region(region_id: String, teleport_player: bool = true) -> void:
	var reg := WorldRegionPresets.get_region(region_id)
	var rid := str(reg.get("id", "solaris_valley"))
	WorldRegionPresets.active_region_id = rid
	ProceduralTerrain.set_active_profile(str(reg.get("terrain_profile", "solaris")))

	# Rimuove la vecchia geometria di regione in sicurezza
	if is_instance_valid(_region_root):
		remove_child(_region_root)
		_region_root.queue_free()
		_region_root = null

	_region_root = Node3D.new()
	_region_root.name = "RegionContentRoot"
	add_child(_region_root)

	ProceduralTerrain.build_environment_and_ground(_region_root)
	WorldRegionPresets.apply_atmosphere_only(_region_root, reg)

	if rid == "solaris_valley":
		OrientalArchitectureBuilder.build_village_solaris(_region_root)
		OrientalArchitectureBuilder.build_south_bridge(_region_root)
		OrientalFoliageBuilder.populate_world(_region_root)
		_build_hunt_camps_in(_region_root)
		_spawn_gate_portals_in(_region_root)
		_spawn_village_npcs_in(_region_root)
		if not OnlineSessionBridge.is_online:
			_spawn_mobs_and_metins_in(_region_root)
	else:
		RegionWorldBuilder.build_region_props(_region_root, rid)
		if not OnlineSessionBridge.is_online:
			_spawn_region_mobs_in(_region_root, rid)

	# Sotto-distretti della mega-regione 1200x1200m (avamposti, rovine antiche, arena boss)
	RegionWorldBuilder.build_mega_region_subdistricts(_region_root, reg)

	# Portali fisici di confine verso le regioni confinanti (collegano tutte le 10 mappe)
	RegionWorldBuilder.build_region_border_gates(_region_root, reg)

	if teleport_player and is_instance_valid(player_node):
		var sp: Vector3 = reg.get("spawn_pos", Vector3(0.0, 0.0, 2.0))
		var is_sky := str(reg.get("terrain_profile", "")) == "sky_islands"
		var gy := sp.y if is_sky else ProceduralTerrain.get_height_at(sp.x, sp.z)
		player_node.global_position = Vector3(sp.x, gy + 0.45, sp.z)
		if player_node is CharacterBody3D:
			(player_node as CharacterBody3D).velocity = Vector3.ZERO
		GameManager.emit_signal("system_message", "Regione raggiunta: %s (%s · Rango %s)" % [str(reg.get("name", rid)), str(reg.get("level_range", "")), str(reg.get("rank", "E"))], "info")

# Contract VISUAL_CONTRACTS_GATE_SHADOW §1: i portali nascono dai GateDefinition
# esportati dal server (gates.json) e costruiti da GatePortalBuilder.
func _spawn_gate_portals_in(target_parent: Node3D) -> void:
	var zone_id := _active_zone_id()
	for raw_gate in DataManager.get_gates_for_zone(zone_id):
		if typeof(raw_gate) != TYPE_DICTIONARY:
			continue
		var gate_def: Dictionary = raw_gate
		var pos_arr: Array = gate_def.get("position", []) as Array
		if pos_arr.size() < 3:
			continue
		var gx := float(pos_arr[0])
		var gz := float(pos_arr[2])
		var grounded := Vector3(gx, ProceduralTerrain.get_height_at(gx, gz), gz)
		var portal := GatePortalBuilder.build_gate_portal(target_parent, gate_def)
		if portal != null:
			portal.global_position = grounded

func _on_zone_breach_started(payload: Dictionary) -> void:
	# Contract §2: Dungeon Break — transizione atmosfera verso il breach.
	var world_env := (_region_root.get_node_or_null("WorldEnvironment") if is_instance_valid(_region_root) else get_node_or_null("WorldEnvironment")) as WorldEnvironment
	var variant := str(payload.get("variant", "RED_CHAOS"))
	ZoneBreachAtmosphereFX.apply_breach_state(world_env, true, variant)
	GameManager.emit_signal("system_message", "⚠ DUNGEON BREAK! La Fenditura è collassata!", "warning")

func _active_zone_id() -> String:
	if OnlineSessionBridge.is_online and OnlineSessionBridge.zone_id != "":
		return OnlineSessionBridge.zone_id
	return "village_solaris_1"

func _spawn_village_npcs_in(target_parent: Node3D) -> void:
	var npc_rows := DataManager.get_npcs_for_zone(_active_zone_id())
	for raw_npc in npc_rows:
		if typeof(raw_npc) != TYPE_DICTIONARY:
			continue
		var npc: Dictionary = raw_npc
		var pos_dict: Dictionary = npc.get("pos", {}) as Dictionary
		var nx := float(pos_dict.get("x", 0.0))
		var nz := float(pos_dict.get("z", 0.0))
		var grounded := Vector3(nx, ProceduralTerrain.get_height_at(nx, nz) + 0.05, nz)
		var npc_entity := NpcEntity.new()
		npc_entity.setup(npc, grounded)
		if player_node != null:
			npc_entity.bind_player(player_node)
		npc_entity.interact_requested.connect(_on_npc_interact_requested)
		target_parent.add_child(npc_entity)

func _on_npc_interact_requested(npc: Dictionary) -> void:
	var hud_layer := get_node_or_null("HUDLayer") as CanvasLayer
	if hud_layer == null:
		return
	var dialogue := hud_layer.get_node_or_null("NpcDialogueUI") as NpcDialogueUI
	if dialogue == null:
		dialogue = NpcDialogueUI.new()
		dialogue.name = "NpcDialogueUI"
		hud_layer.add_child(dialogue)
	dialogue.open_dialogue(npc)

	# Servizi funzionali per ruolo (GDD S13: NPC funzionali)
	var role := str(npc.get("role", ""))
	if hud_node != null and (role == "blacksmith" or role == "merchant"):
		hud_node.interact_with_npc(role)
	elif role == "instructor":
		var adventure_ui := hud_layer.get_node_or_null("AdventurePanelUI") as AdventurePanelUI
		if adventure_ui != null:
			adventure_ui.visible = true
			if net_client != null:
				net_client.send_adventure_action("STATUS")
	elif role == "alchemist":
		GameManager.emit_signal("system_message", "L'Alchimista osserva le tue pozioni: usale con il tasto 'Usa' nell'inventario.", "info")

func _mount_online_session_if_active() -> void:
	if not OnlineSessionBridge.is_online or OnlineSessionBridge.zone_ticket == "":
		return
	net_client = NetClient.new()
	net_client.name = "OnlineNetClient"
	add_child(net_client)
	OnlineSessionBridge.active_net = net_client

	net_client.entity_died.connect(_on_entity_died_online)
	net_client.respawned_received.connect(_on_respawned_online)
	net_client.vitals_updated.connect(_on_vitals_online)
	net_client.inventory_sync_received.connect(_on_inventory_sync_online)
	net_client.zone_breach_started.connect(_on_zone_breach_started)

	if hud_node != null:
		var inv_ui := hud_node.find_child("InventoryPanelUI", true, false) as InventoryPanelUI
		if inv_ui != null:
			inv_ui.bind_net(net_client)

	var chat_layer := get_node_or_null("HUDLayer") as CanvasLayer
	if chat_layer != null:
		var chat_ui := ChatBarUI.new()
		chat_layer.add_child(chat_ui)
		chat_ui.bind(net_client)

		var party_ui := PartyPanelUI.new()
		chat_layer.add_child(party_ui)
		party_ui.bind(net_client)

		var massacro_ui := MassacroCounterUI.new()
		chat_layer.add_child(massacro_ui)
		massacro_ui.bind(net_client)

	net_client.teleported.connect(_on_teleported_online)

	remote_entities = RemoteEntityManager.new()
	remote_entities.name = "RemoteEntityManager"
	add_child(remote_entities)
	remote_entities.bind(net_client, player_node)
	if player_node != null:
		player_node.online_authoritative = true
		player_node.bind_net(net_client)

	var hud_layer := get_node_or_null("HUDLayer") as CanvasLayer
	if hud_layer != null:
		var adventure_ui := AdventurePanelUI.new()
		hud_layer.add_child(adventure_ui)
		adventure_ui.bind(net_client)

	net_client.connect_to_zone(OnlineSessionBridge.zone_ws_url, OnlineSessionBridge.zone_ticket)

func _on_entity_died_online(payload: Dictionary) -> void:
	if net_client == null:
		return
	# Contract §3: estrazione ombra riuscita -> VFX "Sorge" + soldato legante al padrone.
	if bool(payload.get("shadowExtracted", false)):
		_spawn_arise_visuals(payload)
	if str(payload.get("entityId", "")) != net_client.local_entity_id:
		return
	var hud_layer := get_node_or_null("HUDLayer") as CanvasLayer
	if hud_layer == null:
		return
	var overlay := hud_layer.get_node_or_null("DeathOverlayUI") as DeathOverlayUI
	if overlay == null:
		overlay = DeathOverlayUI.new()
		hud_layer.add_child(overlay)
		overlay.respawn_pressed.connect(_on_death_overlay_respawn)
	overlay.show_overlay()

func _on_death_overlay_respawn() -> void:
	var hud_layer := get_node_or_null("HUDLayer") as CanvasLayer
	if hud_layer != null:
		var overlay := hud_layer.get_node_or_null("DeathOverlayUI") as DeathOverlayUI
		if overlay != null:
			overlay.set_respawn_pending()
	if net_client != null:
		net_client.send_respawn()

func _on_respawned_online(payload: Dictionary) -> void:
	var hud_layer := get_node_or_null("HUDLayer") as CanvasLayer
	if hud_layer != null:
		var overlay := hud_layer.get_node_or_null("DeathOverlayUI") as DeathOverlayUI
		if overlay != null:
			overlay.hide_overlay()
	if player_node != null:
		var respawn_pos := Vector3(
			float(payload.get("x", 0.0)),
			float(payload.get("y", 0.0)),
			float(payload.get("z", 0.0))
		)
		player_node.apply_server_respawn(respawn_pos)

func _on_vitals_online(payload: Dictionary) -> void:
	if net_client == null:
		return
	if str(payload.get("entityId", "")) != net_client.local_entity_id:
		return
	GameManager.sync_server_vitals(int(payload.get("hp", 0)), int(payload.get("mp", 0)))

const MAX_BOUND_SHADOW_VISUALS := 3
var _bound_shadow_count: int = 0

# Contract §3: VFX di estrazione sul boss + visual del soldato d'ombra vincolato
# al proprietario (max 1-3 per player, coerente con MAX_ACTIVE_SHADOWS server).
func _spawn_arise_visuals(payload: Dictionary) -> void:
	if _bound_shadow_count >= MAX_BOUND_SHADOW_VISUALS:
		return
	var pos_dict: Dictionary = payload.get("pos", {}) as Dictionary
	var wx := float(pos_dict.get("x", 0.0))
	var wz := float(pos_dict.get("z", 0.0))
	var boss_pos := Vector3(wx, ProceduralTerrain.get_height_at(wx, wz) + 1.2, wz)
	CombatVFXBuilder.spawn_arise_extraction_vfx(self, boss_pos)

	_bound_shadow_count += 1
	var rank := str(payload.get("shadowRank", "E"))
	if player_node != null:
		var soldier := CombatVFXBuilder.build_shadow_soldier_visual(player_node, rank)
		if soldier != null:
			soldier.position = Vector3(1.4, 0.0, 1.4)

func _on_inventory_sync_online(payload: Dictionary) -> void:
	InventoryManager.apply_server_sync(
		payload.get("items", []) as Array,
		payload.get("equipped", []) as Array
	)

func _on_teleported_online(payload: Dictionary) -> void:
	if player_node == null:
		return
	var dest := Vector3(
		float(payload.get("x", 0.0)),
		float(payload.get("y", 0.0)),
		float(payload.get("z", 0.0))
	)
	player_node.global_position = dest + Vector3(0.0, 0.12, 0.0)

func _spawn_player() -> void:
	player_node = PlayerController3D.new()
	player_node.name = "LocalPlayer"
	var spawn_x := 0.0
	var spawn_z := 2.4
	player_node.position = Vector3(spawn_x, ProceduralTerrain.get_height_at(spawn_x, spawn_z) + 0.12, spawn_z)
	add_child(player_node)

func _spawn_mobs_and_metins_in(target_parent: Node3D) -> void:
	var mob_spawns := [
		["wild_dog", Vector3(-6.2, 0.0, 16.0)],
		["wild_dog", Vector3(6.8, 0.0, 17.5)],
		["wild_dog", Vector3(-9.5, 0.0, 23.0)],
		["wild_dog", Vector3(9.2, 0.0, 24.5)],
		["hungry_wolf", Vector3(-11.5, 0.0, 28.5)],
		["hungry_wolf", Vector3(11.8, 0.0, 29.0)],
		["hungry_wolf", Vector3(0.0, 0.0, 46.5)],
		["alpha_boar", Vector3(19.5, 0.0, 14.5)],
		["alpha_boar", Vector3(24.5, 0.0, 20.5)],
		["orc_raider", Vector3(-24.0, 0.0, 8.0)],
		["orc_raider", Vector3(-30.0, 0.0, 14.0)],
		# Nuovi mob dei campi di grind S13
		["bandit_recruit", Vector3(38.0, 0.0, -6.0)],
		["bandit_recruit", Vector3(41.0, 0.0, -10.0)],
		["thorn_boar", Vector3(-18.0, 0.0, -42.0)],
		["thorn_boar", Vector3(-22.0, 0.0, -47.0)],
		["steppe_kestrel", Vector3(-3.0, 0.0, -30.0)],
		["lake_wisp", Vector3(14.0, 0.0, 38.0)],
		["corrupted_stag", Vector3(28.0, 0.0, 50.0)],
		["shadow_hound", Vector3(-34.0, 0.0, 34.0)],
		["ember_wolf", Vector3(32.0, 0.0, -24.0)]
	]
	for entry in mob_spawns:
		var raw_pos: Vector3 = entry[1]
		var grounded_pos := Vector3(raw_pos.x, ProceduralTerrain.get_height_at(raw_pos.x, raw_pos.z), raw_pos.z)
		var enemy := EnemyAI.new()
		enemy.setup(str(entry[0]), grounded_pos, false, null)
		target_parent.add_child(enemy)

	for m_entry in [
		["metin_sorrow", Vector3(0.0, 0.0, 22.0)],
		["metin_battle", Vector3(24.0, 0.0, -12.0)]
	]:
		var m_pos: Vector3 = m_entry[1]
		var grounded_m := Vector3(m_pos.x, ProceduralTerrain.get_height_at(m_pos.x, m_pos.z), m_pos.z)
		var metin := MetinStone.new()
		metin.setup(str(m_entry[0]), grounded_m)
		target_parent.add_child(metin)

func _spawn_region_mobs_in(target_parent: Node3D, region_id: String) -> void:
	var roster: Array[String] = ["orc_raider", "bandit_recruit", "shadow_hound"]
	match region_id:
		"kharun_steppe": roster = ["orc_raider", "bandit_recruit", "thorn_boar"]
		"lunaris_sanctuary": roster = ["lake_wisp", "corrupted_stag", "hungry_wolf"]
		"crimson_forest": roster = ["shadow_hound", "corrupted_stag", "thorn_boar"]
		"aether_desert": roster = ["steppe_kestrel", "orc_raider", "ember_wolf"]
		"frozen_peaks": roster = ["hungry_wolf", "corrupted_stag", "shadow_hound"]
		"sura_marsh": roster = ["lake_wisp", "shadow_hound", "thorn_boar"]
		"aetherion_sky": roster = ["steppe_kestrel", "lake_wisp"]
		"obsidian_caldera": roster = ["ember_wolf", "orc_raider", "shadow_hound"]
		"monarch_rift": roster = ["shadow_hound", "ember_wolf", "orc_raider"]

	var is_sky := region_id == "aetherion_sky"
	var spots: Array[Vector3] = [
		Vector3(-12.0, 18.0, 14.0), Vector3(12.0, 18.0, 14.0),
		Vector3(-16.0, 18.0, -6.0), Vector3(16.0, 18.0, -6.0),
		Vector3(-24.0, 0.0, 32.0),  Vector3(24.0, 0.0, 32.0),
		Vector3(-34.0, 0.0, 12.0),  Vector3(34.0, 0.0, 12.0),
	]
	var limit := 4 if is_sky else spots.size()
	for i in range(limit):
		var sp := spots[i]
		var gy := sp.y if is_sky else ProceduralTerrain.get_height_at(sp.x, sp.z)
		var enemy := EnemyAI.new()
		enemy.setup(roster[i % roster.size()], Vector3(sp.x, gy, sp.z), false, null)
		target_parent.add_child(enemy)

func _build_hunt_camps() -> void:
	_build_hunt_camps_in(_region_root if is_instance_valid(_region_root) else self)

func _build_hunt_camps_in(target_parent: Node3D) -> void:
	for camp_pos: Vector3 in [
		Vector3(-20.0, 0.0, -44.0),
		Vector3(40.0, 0.0, -8.0),
		Vector3(-14.0, 0.0, 48.0),
		Vector3(30.0, 0.0, -22.0)
	]:
		var grounded := Vector3(camp_pos.x, ProceduralTerrain.get_height_at(camp_pos.x, camp_pos.z), camp_pos.z)
		HuntCampBuilder.build_camp(target_parent, grounded, randf() * 360.0)

func _mount_hud() -> void:
	var canvas_layer := CanvasLayer.new()
	canvas_layer.name = "HUDLayer"
	add_child(canvas_layer)

	hud_node = MetinHUD.new()
	hud_node.name = "MetinHUD"
	canvas_layer.add_child(hud_node)
	hud_node.bind_player(player_node)
