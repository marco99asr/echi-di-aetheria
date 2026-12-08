extends Node
class_name CraftingSystem

# ============================================================================
# CRAFTING SYSTEM PRIORITY 7.1 - Alchemy, Blacksmith, Cooking
# ============================================================================

signal crafting_started(player_id: String, recipe_id: String, time: float)
signal crafting_completed(player_id: String, recipe_id: String, result: Dictionary)
signal crafting_failed(player_id: String, recipe_id: String, lost_materials: Array)
signal recipe_discovered(player_id: String, recipe_id: String)

const CRAFTING_STATIONS = {
	"anvil": {"name": "Incudine", "icon": "⚒️", "recipes": ["iron_sword", "steel_armor", "bronze_shield"]},
	"cauldron": {"name": "Calderone", "icon": "🧪", "recipes": ["health_potion_g", "mana_potion_g", "elixir_strength"]},
	"cooking_fire": {"name": "Focolare", "icon": "🔥", "recipes": ["hearty_stew", "bread", "fish_meal"]},
	"enchanting_table": {"name": "Tavolo d'Incanto", "icon": "✨", "recipes": ["weapon_enchant", "armor_enchant", "jewel_enchant"]},
}

const RECIPES = {
	"iron_sword": {
		"name": "Spada di Ferro", "station": "anvil", "level": 1, "time": 10.0,
		"materials": {"iron_ore": 5, "wood": 2},
		"result": {"item": "sword_01", "quantity": 1, "rarity": "uncommon"},
		"difficulty": 0.3,
	},
	"steel_armor": {
		"name": "Armatura d'Acciaio", "station": "anvil", "level": 10, "time": 30.0,
		"materials": {"iron_ore": 15, "coal": 5, "leather": 3},
		"result": {"item": "armor_01", "quantity": 1, "rarity": "rare"},
		"difficulty": 0.5,
	},
	"health_potion_g": {
		"name": "Pozione Grossa", "station": "cauldron", "level": 3, "time": 8.0,
		"materials": {"herb": 5, "crystal_blue": 1},
		"result": {"item": "potion_big_hp", "quantity": 3, "rarity": "uncommon"},
		"difficulty": 0.3,
	},
	"elixir_strength": {
		"name": "Elisir di Forza", "station": "cauldron", "level": 20, "time": 45.0,
		"materials": {"dark_essence": 3, "crystal_gold": 2, "werewolf_fang": 1},
		"result": {"item": "elixir_strength", "quantity": 1, "rarity": "epic"},
		"difficulty": 0.7,
	},
	"weapon_enchant": {
		"name": "Incantamento Arma", "station": "enchanting_table", "level": 15, "time": 20.0,
		"materials": {"crystal_gold": 3, "dark_essence": 5},
		"result": {"item": "enchant_scroll_weapon", "quantity": 1, "rarity": "rare"},
		"difficulty": 0.6,
	},
}

var active_crafts: Dictionary = {} # player_id -> {recipe_id, time_remaining, timer}
var discovered_recipes: Array = []
var crafting_level: int = 1
var crafting_exp: int = 0

func start_crafting(player_id: String, recipe_id: String, materials: Dictionary) -> Dictionary:
	if not RECIPES.has(recipe_id): return {"success": false, "error": "Recipe not found"}
	var recipe = RECIPES[recipe_id]
	if crafting_level < recipe["level"]: return {"success": false, "error": "Level too low"}
	if player_id in active_crafts: return {"success": false, "error": "Already crafting"}
	
	for mat_id in recipe["materials"].keys():
		if materials.get(mat_id, 0) < recipe["materials"][mat_id]:
			return {"success": false, "error": "Missing materials: %s" % mat_id}
	
	# Start craft timer
	var timer = Timer.new()
	timer.wait_time = recipe["time"]
	timer.one_shot = true
	timer.timeout.connect(func(): _on_craft_complete(player_id, recipe_id))
	add_child(timer)
	timer.start()
	
	active_crafts[player_id] = {"recipe_id": recipe_id, "time_remaining": recipe["time"], "timer": timer}
	crafting_started.emit(player_id, recipe_id, recipe["time"])
	
	return {"success": true, "time": recipe["time"]}

func _on_craft_complete(player_id: String, recipe_id: String) -> void:
	var recipe = RECIPES.get(recipe_id)
	if not recipe: return
	
	active_crafts.erase(player_id)
	
	# Check for success (based on difficulty + level)
	# Could add fail chance later
	var result_item = recipe["result"].duplicate(true)
	
	crafting_completed.emit(player_id, recipe_id, result_item)
	
	# Gain exp
	var exp_gain = recipe["level"] * 50
	crafting_exp += exp_gain
	_check_level_up()

func _check_level_up() -> void:
	var needed = crafting_level * 200
	if crafting_exp >= needed:
		crafting_level += 1
		crafting_exp -= needed

func discover_recipe(recipe_id: String) -> void:
	if not recipe_id in discovered_recipes:
		discovered_recipes.append(recipe_id)
		recipe_discovered.emit("player", recipe_id)

func get_recipes_for_station(station_id: String) -> Array:
	var station = CRAFTING_STATIONS.get(station_id, {})
	return station.get("recipes", []).filter(func(r): return r in discovered_recipes or crafting_level >= RECIPES.get(r, {}).get("level", 1))

func get_crafting_time(player_id: String) -> float:
	if player_id in active_crafts:
		return active_crafts[player_id]["time_remaining"]
	return 0.0

func is_crafting(player_id: String) -> bool:
	return player_id in active_crafts