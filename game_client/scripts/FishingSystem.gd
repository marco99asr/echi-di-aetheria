extends Node
class_name FishingSystem

# ============================================================================
# FISHING SYSTEM PRIORITY 7.2 - Minigioco di pesca
# ============================================================================

signal fishing_started(player_id: String, spot: String)
signal fish_bite(player_id: String, fish_type: String)
signal fish_caught(player_id: String, fish_data: Dictionary)
signal fish_escaped(player_id: String, fish_type: String)
signal fishing_ended(player_id: String)

const FISH_TYPES = {
	"common": [
		{"name": "Pesce Rosso", "value": 10, "weight": 0.5, "difficulty": 0.2},
		{"name": "Carpa", "value": 15, "weight": 0.6, "difficulty": 0.3},
		{"name": "Trota", "value": 25, "weight": 0.4, "difficulty": 0.4},
	],
	"uncommon": [
		{"name": "Pesce Spada", "value": 50, "weight": 0.3, "difficulty": 0.6},
		{"name": "Pesce Arcobaleno", "value": 80, "weight": 0.2, "difficulty": 0.7},
		{"name": "Anguilla Elettrica", "value": 100, "weight": 0.15, "difficulty": 0.8},
	],
	"rare": [
		{"name": "Pesce Drago", "value": 300, "weight": 0.05, "difficulty": 0.9},
		{"name": "Pesce Dorato", "value": 500, "weight": 0.03, "difficulty": 0.95},
	],
}

const FISHING_SPOTS = {
	"forest_lake": {"name": "Lago della Foresta", "tier": 1, "common": 0.7, "uncommon": 0.25, "rare": 0.05},
	"mountain_river": {"name": "Fiume di Montagna", "tier": 2, "common": 0.5, "uncommon": 0.35, "rare": 0.15},
	"ocean_shore": {"name": "Costa dell'Oceano", "tier": 3, "common": 0.3, "uncommon": 0.4, "rare": 0.3},
	"crystal_lake": {"name": "Lago di Cristallo", "tier": 4, "common": 0.1, "uncommon": 0.3, "rare": 0.6},
}

var active_fishing: Dictionary = {} # player_id -> {spot, timer, state}
var fishing_level: int = 1
var total_fish_caught: int = 0

func start_fishing(player_id: String, spot_id: String, rod_power: float = 1.0) -> bool:
	if not FISHING_SPOTS.has(spot_id): return false
	if player_id in active_fishing: return false
	
	active_fishing[player_id] = {"spot": spot_id, "state": "waiting", "rod_power": rod_power, "wait_time": 0.0}
	fishing_started.emit(player_id, spot_id)
	return true

func _process(delta: float) -> void:
	for player_id in active_fishing.keys():
		var fisher = active_fishing[player_id]
		if fisher["state"] == "waiting":
			fisher["wait_time"] += delta
			var spot = FISHING_SPOTS[fisher["spot"]]
			var base_wait = 5.0 - (fishing_level * 0.2)
			if fisher["wait_time"] >= base_wait + randf_range(-2.0, 2.0):
				var fish = _get_random_fish(spot)
				fisher["state"] = "biting"
				fisher["fish"] = fish
				fisher["bite_time"] = 0.0
				fisher["escape_time"] = 3.0 + randf_range(-1.0, 1.0)
				fish_bite.emit(player_id, fish["name"])

func reel_in(player_id: String, timing: float) -> Dictionary:
	if not player_id in active_fishing: return {"success": false, "error": "Not fishing"}
	var fisher = active_fishing[player_id]
	
	if fisher["state"] != "biting":
		return {"success": false, "error": "No fish biting"}
	
	var fish = fisher["fish"]
	var difficulty = fish["difficulty"] - (fishing_level * 0.02) - (fisher["rod_power"] * 0.05)
	var roll = randf()
	
	if roll > difficulty:
		fish_caught.emit(player_id, fish)
		total_fish_caught += 1
		fishing_ended.emit(player_id)
		active_fishes.erase(player_id)
		return {"success": true, "fish": fish, "value": fish["value"]}
	else:
		fish_escaped.emit(player_id, fish["name"])
		fishing_ended.emit(player_id)
		active_fishes.erase(player_id)
		return {"success": false, "error": "Fish escaped!"}
	
	return {"success": false, "error": "Unknown"}

func stop_fishing(player_id: String) -> void:
	active_fishing.erase(player_id)
	fishing_ended.emit(player_id)

func _get_random_fish(spot: Dictionary) -> Dictionary:
	var roll = randf()
	var tier = "common"
	if roll > 1.0 - spot["rare"]: tier = "rare"
	elif roll > 1.0 - spot["rare"] - spot["uncommon"]: tier = "uncommon"
	
	var fishes = FISH_TYPES[tier]
	return fishes[randi() % fishes.size()]

func get_active_fishing(player_id: String) -> Dictionary:
	return active_fishing.get(player_id, {})

func is_fishing(player_id: String) -> bool:
	return player_id in active_fishing