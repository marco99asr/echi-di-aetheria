extends Node
class_name MetinStoneSystem

# ============================================================================
# METIN STONE SYSTEM - Pietre magiche da distruggere (come met1n2)
# ============================================================================
#
# Features:
# - Multiple Metin types with different effects
# - Random spawn in zones
# - Respawn timer
# - Rewards on destruction (EXP, items, gold)
# - Visual effects (glow, particles)
# - Metin guardians (mobs that protect them)
# - Progressive difficulty
#
# ============================================================================

signal metin_spawned(metin_id: String, position: Vector3, metin_type: String, level: int)
signal metin_attacked(metin_id: String, damage: int, attacker_id: String)
signal metin_destroyed(metin_id: String, destroyer_id: String, rewards: Dictionary)
signal metin_despawned(metin_id: String, reason: String)
signal metin_guardian_spawned(metin_id: String, guardian_type: String)

# Metin types with different properties
const METIN_TYPES = {
	"fire": {
		"name": "Metin del Fuoco",
		"color": Color(1.0, 0.3, 0.0),
		"hp": 5000,
		"element": "fire",
		"effect": "burn_aura",
		"particles": "fire_particles",
		"guardian": "fire_elemental",
		"rewards_mult": 1.0,
		"level_min": 10,
	},
	"ice": {
		"name": "Metin del Ghiaccio",
		"color": Color(0.3, 0.6, 1.0),
		"hp": 6000,
		"element": "water",
		"effect": "freeze_aura",
		"particles": "ice_particles",
		"guardian": "ice_golem",
		"rewards_mult": 1.2,
		"level_min": 20,
	},
	"dark": {
		"name": "Metin Oscuro",
		"color": Color(0.6, 0.1, 0.6),
		"hp": 8000,
		"element": "dark",
		"effect": "darkness_aura",
		"particles": "dark_particles",
		"guardian": "shadow_knight",
		"rewards_mult": 1.5,
		"level_min": 30,
	},
	"gold": {
		"name": "Metin d'Oro",
		"color": Color(1.0, 0.84, 0.0),
		"hp": 12000,
		"element": "light",
		"effect": "gold_aura",
		"particles": "gold_particles",
		"guardian": "golden_golem",
		"rewards_mult": 2.0,
		"level_min": 40,
	},
	"meteor": {
		"name": "Metin di Meteora",
		"color": Color(1.0, 0.5, 0.0),
		"hp": 20000,
		"element": "fire",
		"effect": "meteor_aura",
		"particles": "meteor_particles",
		"guardian": "elder_dragon",
		"rewards_mult": 3.0,
		"level_min": 55,
	},
}

# Spawn zones
const SPAWN_ZONES = {
	"forest_start": {
		"center": Vector3(0, 0, 0),
		"radius": 100,
		"metin_types": ["fire"],
		"max_count": 3,
		"respawn_time": 120,
		"level_range": [1, 15],
	},
	"dark_forest": {
		"center": Vector3(200, 0, 200),
		"radius": 150,
		"metin_types": ["fire", "ice"],
		"max_count": 5,
		"respawn_time": 180,
		"level_range": [15, 30],
	},
	"mountain_pass": {
		"center": Vector3(-200, 0, -200),
		"radius": 200,
		"metin_types": ["ice", "dark"],
		"max_count": 4,
		"respawn_time": 240,
		"level_range": [25, 45],
	},
	"desert": {
		"center": Vector3(500, 0, 100),
		"radius": 150,
		"metin_types": ["dark", "gold"],
		"max_count": 3,
		"respawn_time": 300,
		"level_range": [35, 55],
	},
	"dragon_valley": {
		"center": Vector3(-400, 0, 300),
		"radius": 100,
		"metin_types": ["meteor"],
		"max_count": 1,
		"respawn_time": 600,
		"level_range": [50, 70],
	},
}

var active_metins: Dictionary = {}  # metin_id -> metin_data
var zone_spawn_timers: Dictionary = {}  # zone_name -> timer

func _ready() -> void:
	# Start spawn timers for all zones
	for zone_id in SPAWN_ZONES.keys():
		_start_zone_spawning(zone_id)

func _start_zone_spawning(zone_id: String) -> void:
	"""Avvia spawn timer per zona"""
	var zone = SPAWN_ZONES[zone_id]
	
	# Initial spawn
	var initial_count = randi_range(1, zone["max_count"])
	for i in range(initial_count):
		_spawn_metin_in_zone(zone_id)
	
	# Respawn timer
	var timer = Timer.new()
	timer.wait_time = zone["respawn_time"]
	timer.one_shot = false
	timer.timeout.connect(func(): _on_zone_respawn(zone_id))
	add_child(timer)
	timer.start()
	
	zone_spawn_timers[zone_id] = timer

func _on_zone_respawn(zone_id: String) -> void:
	"""Timer respawn scaduto per zona"""
	var current_count = _get_zone_metin_count(zone_id)
	var zone = SPAWN_ZONES[zone_id]
	
	if current_count < zone["max_count"]:
		_spawn_metin_in_zone(zone_id)

func _spawn_metin_in_zone(zone_id: String) -> void:
	"""Spawna metin in una zona"""
	var zone = SPAWN_ZONES[zone_id]
	
	# Pick random metin type
	var metin_type = zone["metin_types"][randi() % zone["metin_types"].size()]
	var template = METIN_TYPES[metin_type]
	
	# Calculate level based on zone
	var level = randi_range(zone["level_range"][0], zone["level_range"][1])
	
	# Calculate HP based on level scaling
	var hp = template["hp"] + (level * 100)
	
	# Random position in zone
	var center = zone["center"]
	var radius = zone["radius"]
	var pos = Vector3(
		center.x + randf_range(-radius, radius),
		center.y,
		center.z + randf_range(-radius, radius)
	)
	
	var metin_id = "metin_%s_%d" % [metin_type, randi()]
	
	var metin_data = {
		"id": metin_id,
		"type": metin_type,
		"name": template["name"],
		"position": pos,
		"zone_id": zone_id,
		"hp": hp,
		"max_hp": hp,
		"level": level,
		"element": template["element"],
		"color": template["color"],
		"reward_mult": template["rewards_mult"],
		"guardian": template["guardian"],
		"destroyed": false,
		"spawned_at": Time.get_unix_time_from_system(),
		"guardian_alive": false,
	}
	
	active_metins[metin_id] = metin_data
	
	metin_spawned.emit(metin_id, pos, metin_type, level)
	
	# 40% chance to spawn guardian
	if randi() % 100 < 40:
		_spawn_guardian(metin_id, template["guardian"], pos)

func _spawn_guardian(metin_id: String, guardian_type: String, metin_pos: Vector3) -> void:
	"""Spawna guardiano per la metin"""
	if active_metins.has(metin_id):
		active_metins[metin_id]["guardian_alive"] = true
		metin_guardian_spawned.emit(metin_id, guardian_type)

# ==================== COMBAT ====================

func attack_metin(metin_id: String, attacker_id: String, damage: int, element: String = "none") -> Dictionary:
	"""Attacca una Metin Stone"""
	if not active_metins.has(metin_id):
		return {"error": "Metin non trovata"}
	
	var metin = active_metins[metin_id]
	
	# Element effectiveness
	var element_mult = 1.0
	if element == "light" and metin["element"] == "dark":
		element_mult = 2.0
	elif element == "dark" and metin["element"] == "light":
		element_mult = 2.0
	elif element == metin["element"]:
		element_mult = 0.5
	
	final_damage = int(damage * element_mult)
	
	metin["hp"] -= final_damage
	metin_attacked.emit(metin_id, final_damage, attacker_id)
	
	# Check destruction
	if metin["hp"] <= 0:
		return _destroy_metin(metin_id, attacker_id)
	
	return {
		"damage": final_damage,
		"metin_hp": metin["hp"],
		"metin_max_hp": metin["max_hp"],
		"destroyed": false,
	}

func _destroy_metin(metin_id: String, destroyer_id: String) -> Dictionary:
	"""Distrugge la Metin Stone e distribuisce rewards"""
	var metin = active_metins[metin_id]
	metin["destroyed"] = true
	
	# Calculate rewards based on level and type
	var base_exp = metin["level"] * 200
	var base_gold = metin["level"] * 100
	
	var rewards = {
		"exp": int(base_exp * metin["reward_mult"]),
		"gold": int(base_gold * metin["reward_mult"]),
		"items": _generate_metin_rewards(metin),
	}
	
	metin_destroyed.emit(metin_id, destroyer_id, rewards)
	
	# Remove metin
	active_metins.erase(metin_id)
	
	return {
		"damage": 0,
		"destroyed": true,
		"rewards": rewards,
	}

func _generate_metin_rewards(metin: Dictionary) -> Array:
	"""Genera ricompense per distruzione metin"""
	var items = []
	
	# Always drop crystals
	var crystal_types = [
		{"item": "crystal_blue", "chance": 0.8},
		{"item": "crystal_gold", "chance": 0.3},
	]
	
	for crystal in crystal_types:
		if randf() < crystal["chance"]:
			items.append({
				"item": crystal["item"],
				"quantity": randi_range(1, 5),
				"rarity": "rare" if crystal["item"] == "crystal_gold" else "uncommon",
			})
	
	# Rare drops based on level
	if metin["level"] > 30 and randf() < 0.2:
		var rare_items = ["sword_01", "armor_01", "staff_magic"]
		items.append({
			"item": rare_items[randi() % rare_items.size()],
			"quantity": 1,
			"rarity": "epic",
		})
	
	# Legendary drop (very rare)
	if metin["type"] == "meteor" and randf() < 0.1:
		items.append({
			"item": "sword_legendary",
			"quantity": 1,
			"rarity": "legendary",
		})
	
	return items

# ==================== QUERIES ====================

func get_nearby_metins(pos: Vector3, radius: float = 200.0) -> Array:
	"""Trova metins vicine"""
	var nearby = []
	for metin_id in active_metins.keys():
		var metin = active_metins[metin_id]
		var dist = pos.distance_to(metin["position"])
		if dist <= radius:
			metin["distance"] = dist
			nearby.append(metin)
	
	nearby.sort_custom(func(a, b): return a["distance"] < b["distance"])
	return nearby

func get_zone_metins(zone_id: String) -> Array:
	"""Ritorna tutte le metins in una zona"""
	return active_metins.values().filter(func(m): return m["zone_id"] == zone_id)

func _get_zone_metin_count(zone_id: String) -> int:
	"""Conta metins attive in una zona"""
	return active_metins.values().filter(func(m): return m["zone_id"] == zone_id).size()

func get_total_metin_count() -> int:
	return active_metins.size()

func get_metin_data(metin_id: String) -> Dictionary:
	return active_metins.get(metin_id, {})

func is_metin_alive(metin_id: String) -> bool:
	return active_metins.has(metin_id) and not active_metins[metin_id].get("destroyed", true)

func get_all_active_metins() -> Dictionary:
	return active_metins