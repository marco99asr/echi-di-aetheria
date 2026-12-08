extends Node
class_name DungeonInstance

# ============================================================================
# DUNGEON INSTANCE - Dungeon instanced per raid e party
# ============================================================================
#
# Features:
# - Instance dungeons per party/raid
# - Multiple dungeon templates
# - Room-based progression
# - Boss rooms with phases
# - Trap rooms
# - Treasure rooms
# - Timer/leaderboard
#
# ============================================================================

signal instance_created(instance_id: String, dungeon_type: String, party_size: int)
signal instance_completed(instance_id: String, success: bool, time: float, rewards: Dictionary)
signal room_entered(instance_id: String, room_id: int, room_type: String)
signal room_cleared(instance_id: String, room_id: int, drops: Array)
signal boss_engaged(instance_id: String, boss_id: String)
signal boss_defeated_in_instance(instance_id: String, boss_id: String, loot: Array)
signal party_member_died(instance_id: String, member_id: String)
signal instance_timer_update(instance_id: String, time_remaining: float)

# Dungeon templates
const DUNGEON_TEMPLATES = {
	"goblin_cave": {
		"name": "Grotta dei Goblin",
		"min_level": 10,
		"max_level": 20,
		"min_players": 1,
		"max_players": 4,
		"room_count": 5,
		"boss": "goblin_chief",
		"time_limit": 1800,
		"difficulty": "facile",
		"rewards": {"exp": 5000, "gold": 2000},
		"possible_rooms": ["mob_room", "trap_room", "treasure_room", "boss_room"],
	},
	"ancient_temple": {
		"name": "Tempio Antico",
		"min_level": 25,
		"max_level": 40,
		"min_players": 2,
		"max_players": 6,
		"room_count": 8,
		"boss": "lich_king",
		"time_limit": 3600,
		"difficulty": "medio",
		"rewards": {"exp": 20000, "gold": 10000},
		"possible_rooms": ["mob_room", "trap_room", "treasure_room", "puzzle_room", "boss_room"],
	},
	"dragon_lair_instance": {
		"name": "Covo del Drago",
		"min_level": 45,
		"max_level": 60,
		"min_players": 4,
		"max_players": 12,
		"room_count": 10,
		"boss": "elder_dragon",
		"time_limit": 5400,
		"difficulty": "epico",
		"rewards": {"exp": 100000, "gold": 50000},
		"possible_rooms": ["mob_room", "trap_room", "treasure_room", "puzzle_room", "boss_room"],
	},
	"shadow_fortress": {
		"name": "Fortezza dell'Ombra",
		"min_level": 50,
		"max_level": 70,
		"min_players": 6,
		"max_players": 12,
		"room_count": 12,
		"boss": "shadow_lord",
		"time_limit": 7200,
		"difficulty": "leggendario",
		"rewards": {"exp": 250000, "gold": 100000},
		"possible_rooms": ["mob_room", "trap_room", "treasure_room", "puzzle_room", "boss_room"],
	},
}

# Room types
const ROOM_TEMPLATES = {
	"mob_room": {
		"name": "Sala dei Nemici",
		"mobs": [
			{"type": "skeleton", "count": 3},
			{"type": "skeleton_mage", "count": 1},
		],
		"completion": "kill_all",
	},
	"trap_room": {
		"name": "Sala delle Trappole",
		"description": "Attento alle trappole!",
		"traps": ["spike", "flame", "arrow", "poison"],
		"completion": "survive",
		"time_limit": 60,
	},
	"treasure_room": {
		"name": "Sala del Tesoro",
		"description": "Un tesoro ti aspetta!",
		"chests": 3,
		"completion": "loot_all",
	},
	"puzzle_room": {
		"name": "Sala degli Enigmi",
		"description": "Risolvi il puzzle per proseguire...",
		"completion": "solve_puzzle",
		"time_limit": 120,
	},
	"boss_room": {
		"name": "Sala del Boss",
		"description": "Il boss finale ti aspetta!",
		"completion": "kill_boss",
	},
}

var active_instances: Dictionary = {}  # instance_id -> instance_data
var instance_id_counter: int = 0

func create_instance(dungeon_type: String, party_id: String, party_members: Array) -> String:
	"""Crea nuova istanza dungeon"""
	if not DUNGEON_TEMPLATES.has(dungeon_type):
		return ""
	
	var template = DUNGEON_TEMPLATES[dungeon_type]
	var instance_id = "instance_%d" % instance_id_counter
	instance_id_counter += 1
	
	var rooms = _generate_rooms(template, party_members.size())
	
	var instance = {
		"id": instance_id,
		"dungeon_type": dungeon_type,
		"dungeon_name": template["name"],
		"party_id": party_id,
		"members": party_members,
		"current_room": 0,
		"total_rooms": rooms.size(),
		"rooms": rooms,
		"boss": template["boss"],
		"time_limit": template["time_limit"],
		"time_elapsed": 0.0,
		"started_at": Time.get_unix_time_from_system(),
		"completed": false,
		"success": false,
		"active": true,
		"player_deaths": {},
		"loot_collected": [],
	}
	
	active_instances[instance_id] = instance
	
	instance_created.emit(instance_id, dungeon_type, party_members.size())
	
	return instance_id

func _generate_rooms(template: Dictionary, party_size: int) -> Array:
	"""Genera stanze per dungeon"""
	var rooms = []
	var total_rooms = template["room_count"]
	var possible = template["possible_rooms"]
	
	# Always end with boss room
	for i in range(total_rooms - 1):
		var room_type = possible[randi() % possible.size()]
		if room_type == "boss_room":
			room_type = "mob_room"  # Boss is always last
		
		var room_template = ROOM_TEMPLATES[room_type]
		var room = room_template.duplicate(true)
		room["id"] = i
		room["cleared"] = false
		room["time_started"] = 0.0
		
		# Scale mobs by party size
		if room_type == "mob_room" and room.has("mobs"):
			for mob in room["mobs"]:
				mob["count"] = max(1, mob["count"] + (party_size - 1))
		
		rooms.append(room)
	
	# Boss room (last)
	var boss_template = ROOM_TEMPLATES["boss_room"].duplicate(true)
	boss_template["id"] = total_rooms - 1
	boss_template["cleared"] = false
	boss_template["boss_id"] = template["boss"]
	rooms.append(boss_template)
	
	return rooms

func enter_next_room(instance_id: String) -> Dictionary:
	"""Entra nella prossima stanza"""
	var instance = active_instances.get(instance_id)
	if not instance:
		return {"error": "Instance not found"}
	
	var current_room = instance["current_room"]
	instance["rooms"][current_room]["time_started"] = Time.get_unix_time_from_system()
	
	room_entered.emit(instance_id, current_room, instance["rooms"][current_room].get("name", "Unknown"))
	
	return {
		"room": instance["rooms"][current_room],
		"room_number": current_room + 1,
		"total_rooms": instance["total_rooms"],
	}

func clear_current_room(instance_id: String, drops: Array = []) -> Dictionary:
	"""Segna stanza come completata"""
	var instance = active_instances.get(instance_id)
	if not instance:
		return {"error": "Instance not found"}
	
	var current = instance["current_room"]
	var room = instance["rooms"][current]
	room["cleared"] = true
	
	room_cleared.emit(instance_id, current, drops)
	
	# Move to next room
	instance["current_room"] += 1
	
	# Check if instance complete
	if instance["current_room"] >= instance["total_rooms"]:
		return _complete_instance(instance_id, true)
	
	return {
		"room_cleared": true,
		"next_room": instance["current_room"],
		"total_rooms": instance["total_rooms"],
		"drops": drops,
	}

func _complete_instance(instance_id: String, success: bool) -> Dictionary:
	"""Completa istanza"""
	var instance = active_instances.get(instance_id)
	if not instance:
		return {"error": "Instance not found"}
	
	instance["completed"] = true
	instance["active"] = false
	
	var time_taken = Time.get_unix_time_from_system() - instance["started_at"]
	instance["time_elapsed"] = time_taken
	
	# Calculate rewards
	var template = DUNGEON_TEMPLATES[instance["dungeon_type"]]
	var rewards = template["rewards"].duplicate(true)
	
	if success:
		var time_bonus = max(0, 1.0 - (time_taken / instance["time_limit"]))
		rewards["exp"] = int(rewards["exp"] * (1.0 + time_bonus))
		rewards["gold"] = int(rewards["gold"] * (1.0 + time_bonus))
		rewards["items"] = _generate_dungeon_loot(instance["dungeon_type"])
	
	instance_completed.emit(instance_id, success, time_taken, rewards)
	
	return {
		"completed": true,
		"success": success,
		"time": time_taken,
		"rewards": rewards,
	}

func _generate_dungeon_loot(dungeon_type: String) -> Array:
	"""Genera loot per dungeon completion"""
	var items = [
		{"item": "crystal_blue", "quantity": randi_range(5, 15), "rarity": "rare"},
	]
	
	if randf() < 0.5:
		items.append({"item": "crystal_gold", "quantity": randi_range(1, 5), "rarity": "epic"})
	
	if randf() < 0.2:
		var equipment = ["sword_01", "armor_01", "staff_magic", "shield_01"]
		items.append({"item": equipment[randi() % equipment.size()], "quantity": 1, "rarity": "epic"})
	
	return items

func handle_death(instance_id: String, member_id: String) -> void:
	"""Gestisce morte membro in istanza"""
	var instance = active_instances.get(instance_id)
	if not instance:
		return
	
	if not instance["player_deaths"].has(member_id):
		instance["player_deaths"][member_id] = 0
	instance["player_deaths"][member_id] += 1
	
	party_member_died.emit(instance_id, member_id)
	
	# Check if too many deaths = fail
	if instance["player_deaths"].size() >= instance["members"].size():
		_complete_instance(instance_id, false)

func get_instance(instance_id: String) -> Dictionary:
	return active_instances.get(instance_id, {})

func get_active_instances_for_player(player_id: String) -> Array:
	return active_instances.values().filter(func(i): 
		return i["active"] and i["members"].has(player_id)
	)

func get_available_dungeons(player_level: int, party_size: int) -> Array:
	"""Ritorna dungeon disponibili per party"""
	var available = []
	
	for dungeon_id in DUNGEON_TEMPLATES.keys():
		var template = DUNGEON_TEMPLATES[dungeon_id]
		if player_level >= template["min_level"] and party_size >= template["min_players"] and party_size <= template["max_players"]:
			available.append({"id": dungeon_id, **template})
	
	return available

func _process(delta: float) -> void:
	"""Aggiorna timer istanze"""
	for instance_id in active_instances.keys():
		var instance = active_instances[instance_id]
		
		if not instance["active"]:
			continue
		
		var elapsed = Time.get_unix_time_from_system() - instance["started_at"]
		var remaining = instance["time_limit"] - elapsed
		
		instance_timer_update.emit(instance_id, remaining)
		
		# Time's up!
		if remaining <= 0:
			_complete_instance(instance_id, false)