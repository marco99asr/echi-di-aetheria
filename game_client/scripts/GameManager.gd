extends Node
class_name MultiplayerSceneManager

@export var server_url := "ws://127.0.0.1:8080"
@export var username := "Guerriero"

@onready var network: NetworkManager = $NetworkManager
@onready var world: Node3D = $World
@onready var ui_manager: UIManager = $HUD

var player_scene = preload("res://scenes/Player.tscn")
var mob_scene = preload("res://scenes/Mob.tscn")
var metin_scene = preload("res://scenes/MetinStone.tscn")
var drop_scene = preload("res://scenes/DropItem.tscn")

var local_player: PlayerController = null
var local_player_id := 0
var feature_registry: FeatureRegistryClient = null
var entities := {} # entity_id -> Node

func _ready() -> void:
	network.connected_to_server.connect(_on_connected_to_server)
	network.disconnected_from_server.connect(_on_disconnected_from_server)
	network.login_succeeded.connect(_on_login_succeeded)
	network.entity_spawned.connect(_on_entity_spawned)
	network.entity_moved.connect(_on_entity_moved)
	network.entity_despawned.connect(_on_entity_despawned)
	network.combat_action.connect(_on_combat_action)
	network.item_dropped.connect(_on_item_dropped)
	network.wave_spawned.connect(_on_wave_spawned)
	network.player_died.connect(_on_player_died)
	network.player_respawned.connect(_on_player_respawned)
	
	# Mount LeadIntegratorAgent's FeatureRegistryClient
	feature_registry = FeatureRegistryClient.new()
	feature_registry.name = "FeatureRegistryClient"
	add_child(feature_registry)
	feature_registry.setup_integrator(network)
	
	ui_manager.setup_network(network)
	if ui_manager.has_method("setup_feature_registry"):
		ui_manager.setup_feature_registry(feature_registry)
	
	network.connect_to_server(server_url)

func _on_connected_to_server() -> void:
	print("[GameManager] Connected — sending authoritative login for ", username)
	network.send_login(username, username)

func _on_disconnected_from_server() -> void:
	print("[GameManager] Disconnected — clearing remote world entities pending auto-reconnect.")
	for eid in entities.keys():
		var node = entities[eid]
		if is_instance_valid(node):
			node.queue_free()
	entities.clear()
	local_player = null
	local_player_id = 0

func _on_login_succeeded(data: Dictionary) -> void:
	print("[GameManager] Logged in successfully: ", data.get("character_name"))
	var my_id = data.get("player_id", 1)
	local_player_id = int(my_id)
	
	# Instantiate local player
	var p = player_scene.instantiate()
	p.is_local_player = true
	p.player_id = my_id
	p.network = network
	var pos = data.get("spawn_position", {})
	p.global_position = Vector3(pos.get("x", 0.0), pos.get("y", 0.0), pos.get("z", 0.0))
	world.add_child(p)
	local_player = p
	entities[my_id] = p
	
	# Sync stats and initial inventory to UI
	ui_manager._on_stats_updated(data.get("stats", {}))
	if ui_manager.has_method("populate_initial_inventory"):
		ui_manager.populate_initial_inventory(data.get("inventory", []))

func _on_entity_spawned(data: Dictionary) -> void:
	var eid = data.get("entity_id", 0)
	if entities.has(eid):
		return
	
	var etype = data.get("entity_type", "")
	var node = null
	
	if etype == "mob":
		node = mob_scene.instantiate()
		world.add_child(node)
		node.setup_data(data)
	elif etype == "metin" or etype == "monolith":
		node = metin_scene.instantiate()
		world.add_child(node)
		node.setup_data(data)
	elif etype == "player":
		node = player_scene.instantiate()
		node.is_local_player = false
		node.player_id = eid
		var pos = data.get("position", {})
		node.global_position = Vector3(pos.get("x", 0.0), pos.get("y", 0.0), pos.get("z", 0.0))
		world.add_child(node)
	
	if node:
		entities[eid] = node

func _on_entity_moved(data: Dictionary) -> void:
	var eid = data.get("entity_id", 0)
	var node = entities.get(eid)
	if node:
		var pos = Vector3(data.get("x", 0.0), data.get("y", 0.0), data.get("z", 0.0))
		var rot_y = data.get("rotation_y", 0.0)
		if node is MobController:
			node.update_server_position(pos, rot_y)
		elif node is PlayerController and not node.is_local_player:
			node.global_position = node.global_position.lerp(pos, 0.5)
			if node.visual_model:
				node.visual_model.rotation.y = lerp_angle(node.visual_model.rotation.y, rot_y, 0.4)
			else:
				node.rotation.y = rot_y

func _on_entity_despawned(eid: int, _reason: String) -> void:
	var node = entities.get(eid, null)
	if node:
		entities.erase(eid)
		if is_instance_valid(node):
			if node is MobController or node is MetinStoneController:
				node.on_death()
			else:
				node.queue_free()

func _on_combat_action(data: Dictionary) -> void:
	var tid = data.get("target_id", 0)
	var node = entities.get(tid)
	if node and is_instance_valid(node):
		var dmg = data.get("damage", 0)
		var rem_hp = data.get("target_remaining_hp", 0)
		var crit = data.get("is_critical", false)
		var pierce = data.get("is_pierce", false)
		if node is MobController or node is MetinStoneController:
			node.on_hit(dmg, rem_hp, crit, pierce)

func _on_item_dropped(data: Dictionary) -> void:
	var drop_id = data.get("drop_id", 0)
	if entities.has(drop_id):
		return
	var drop_node = drop_scene.instantiate()
	world.add_child(drop_node)
	drop_node.setup_data(data)
	entities[drop_id] = drop_node

func _on_wave_spawned(data: Dictionary) -> void:
	var mid = data.get("metin_id", 0)
	var node = entities.get(mid)
	if node and node is MetinStoneController:
		node.on_wave_spawn(data.get("wave_index", 1), data.get("message", ""))

func _on_player_died(data: Dictionary) -> void:
	var eid := int(data.get("entity_id", 0))
	if eid != local_player_id or not is_instance_valid(local_player):
		return
	local_player.set_dead(true)
	ui_manager.show_death_overlay(
		int(data.get("respawn_in", 5)),
		str(data.get("killer_name", "Aetheria"))
	)

func _on_player_respawned(data: Dictionary) -> void:
	var eid := int(data.get("entity_id", 0))
	var pos_data: Dictionary = data.get("position", {})
	var pos: Vector3 = Vector3(
		float(pos_data.get("x", 0.0)),
		float(pos_data.get("y", 0.0)),
		float(pos_data.get("z", 0.0))
	)

	if eid == local_player_id and is_instance_valid(local_player):
		local_player.global_position = pos
		local_player.set_dead(false)
		ui_manager.hide_death_overlay()
		return

	var other = entities.get(eid)
	if other and is_instance_valid(other):
		other.global_position = pos
		other.visible = true
