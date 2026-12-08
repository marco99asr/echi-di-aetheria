extends Node
class_name DynamicQuestSystem

# ============================================================================
# DYNAMIC QUEST SYSTEM - Quest procedurali non statiche
# ============================================================================
#
# Features:
# - Procedural quest generation
# - Quest chains (multiple quests in sequence)
# - Difficulty scaling based on player level
# - Random objectives (kill, gather, explore, escort)
# - Dynamic rewards
# - Time-limited quests
# - Daily/Weekly rotation
# - Quest branching based on choices
#
# ============================================================================

signal quest_generated(quest_id: String, quest_data: Dictionary)
signal quest_accepted(player_id: String, quest_id: String)
signal quest_progress_updated(player_id: String, quest_id: String, progress: int, max: int)
signal quest_completed(player_id: String, quest_id: String, rewards: Dictionary)
signal quest_failed(player_id: String, quest_id: String, reason: String)
signal quest_chain_complete(player_id: String, chain_id: String, final_reward: Dictionary)

# Quest types
const QUEST_TYPES = {
	"kill": {
		"name": "Uccidi",
		"templates": [
			"Uccidi %d %s nella zona %s",
			"Elimina %d %s che infestano %s",
			"Caccia %d %s per ridurre la loro popolazione",
			"Pulisci %s dai %s (uccidine %d)",
		],
		"objectives": ["mob_kill"],
	},
	"gather": {
		"name": "Raccogli",
		"templates": [
			"Raccogli %d %s da %s",
			"Trova %d %s sparsi per %s",
			"Colleziona %d %s dalle creature di %s",
		],
		"objectives": ["item_collect"],
	},
	"explore": {
		"name": "Esplora",
		"templates": [
			"Esplora %s e trova l'artefatto perduto",
			"Raggiungi la cima di %s",
			"Scopri cosa si nasconde in %s",
		],
		"objectives": ["location_reach", "item_find"],
	},
	"escort": {
		"name": "Scorta",
		"templates": [
			"Scorta %s attraverso %s sano e salvo",
			"Accompagna la carovana fino a %s",
			"Proteggi %s mentre attraversa %s",
		],
		"objectives": ["npc_protect", "location_reach"],
	},
	"boss": {
		"name": "Sfida",
		"templates": [
			"Sconfiggi %s nelle profondità di %s",
			"Uccidi il temibile %s che dimora in %s",
			"Affronta %s e riporta il suo trofeo",
		],
		"objectives": ["boss_kill", "item_collect"],
	},
	"delivery": {
		"name": "Consegna",
		"templates": [
			"Consegna %d %s a %s",
			"Porta questo pacco a %s prima che sia troppo tardi",
			"Recapitai %s a %s",
		],
		"objectives": ["item_deliver"],
	},
}

# Quest chains
const QUEST_CHAINS = {
	"goblin_threat": {
		"name": "La Minaccia Goblin",
		"description": "I goblin stanno diventando un problema serio...",
		"quests": [
			{"type": "kill", "mob": "goblin", "count": 10},
			{"type": "kill", "mob": "goblin_warrior", "count": 5},
			{"type": "boss", "boss": "goblin_chief", "zone": "goblin_camp"},
		],
		"chain_reward": {"exp": 5000, "gold": 2000, "item": "goblin_slayer_badge"},
	},
	"dark_forest": {
		"name": "I Segreti della Foresta Oscura",
		"description": "Qualcosa di oscuro si agita nella foresta...",
		"quests": [
			{"type": "explore", "zone": "dark_forest"},
			{"type": "kill", "mob": "skeleton", "count": 20},
			{"type": "gather", "item": "dark_essence", "count": 10},
			{"type": "boss", "boss": "lich_king", "zone": "ancient_temple"},
		],
		"chain_reward": {"exp": 20000, "gold": 10000, "item": "light_amulet"},
	},
}

# Difficulty multipliers
const DIFFICULTY = {
	"simple": { "mult": 0.5, "color": Color.GREEN , "name": "Facile" },
	"easy": { "mult": 0.8, "color": Color.YELLOW , "name": "Normale" },
	"medium": { "mult": 1.0, "color": Color.ORANGE , "name": "Difficile" },
	"hard": { "mult": 1.5, "color": Color.RED , "name": "Molto Difficile" },
	"epic": { "mult": 2.5, "color": Color.VIOLET , "name": "Epica" },
	"legendary": { "mult": 5.0, "color": Color.GOLD , "name": "Leggendaria" },
}

var active_quests: Dictionary = {}  # player_id -> [quests]
var completed_quests: Dictionary = {}  # player_id -> [quest_ids]
var active_chains: Dictionary = {}  # player_id -> chain_state
var time_limited_quests: Dictionary = {}  # quest_id -> expiry

func generate_quest(player_level: int, zone_name: String = "", 
				   prefer_type: String = "", difficulty: String = "medium") -> Dictionary:
	"""Genera quest procedurale"""
	var quest_type = prefer_type if prefer_type else QUEST_TYPES.keys()[randi() % QUEST_TYPES.keys().size()]
	var type_data = QUEST_TYPES[quest_type]
	
	# Random zone
	var zones = _get_zones_for_level(player_level)
	var zone = zone_name if zone_name else zones[randi() % zones.size()]
	
	# Random mobs for kill quests
	var mob_names = get_mobs_for_level(player_level)
	var mob = mob_names[randi() % mob_names.size()] if mob_names.size() > 0 else "goblin"
	
	# Difficulty factors
	var diff_data = DIFFICULTY[difficulty]
	var count_base = randi_range(5, 20)
	var count = int(count_base * diff_data["mult"])
	
	# Generate quest ID
	var quest_id = "quest_proc_%d" % randi()
	
	# Pick template
	var templates = type_data["templates"]
	var template = templates[randi() % templates.size()]
	
	# Format template
	var quest_name = template % [count, mob, zone]
	
	# Calculate rewards
	var base_exp = player_level * 100
	var base_gold = player_level * 50
	var exp_reward = int(base_exp * diff_data["mult"])
	var gold_reward = int(base_gold * diff_data["mult"])
	
	var quest_data = {
		"id": quest_id,
		"type": quest_type,
		"name": quest_name,
		"description": "Una missione generata proceduralmente",
		"difficulty": difficulty,
		"level": player_level,
		"objectives": _generate_objectives(quest_type, mob, count, zone),
		"zone": zone,
		"mob_target": mob,
		"count_total": count,
		"count_current": 0,
		"rewards": {
			"exp": exp_reward,
			"gold": gold_reward,
			"items": _generate_reward_items(player_level, difficulty),
		},
		"time_limit": _get_time_limit(difficulty),
		"repeatable": true,
		"status": "available",
		"chain_id": "",
	}
	
	quest_generated.emit(quest_id, quest_data)
	return quest_data

func _generate_objectives(quest_type: String, mob: String, count: int, zone: String) -> Array:
	"""Genera obiettivi per la quest"""
	var objectives = []
	
	match quest_type:
		"kill":
			objectives.append({
				"type": "kill_mobs",
				"target": mob,
				"count": count,
				"current": 0,
				"zone": zone,
			})
		"gather":
			var items = _get_gatherable_items(zone)
			var item = items[randi() % items.size()] if items.size() > 0 else "crystal_blue"
			objectives.append({
				"type": "collect_items",
				"target": item,
				"count": count,
				"current": 0,
				"zone": zone,
			})
		"explore":
			objectives.append({
				"type": "reach_location",
				"target": zone,
				"count": 1,
				"current": 0,
			})
		"boss":
			var boss = get_boss_for_zone(zone)
			objectives.append({
				"type": "kill_boss",
				"target": boss,
				"count": 1,
				"current": 0,
				"zone": zone,
			})
		"escort":
			objectives.append({
				"type": "escort_npc",
				"target": zone,
				"count": 1,
				"current": 0,
			})
	
	return objectives

func _generate_reward_items(player_level: int, difficulty: String) -> Array:
	"""Genera item di ricompensa"""
	var items = []
	var diff_data = DIFFICULTY[difficulty]
	
	if randf() < 0.3 * diff_data["mult"]:  # 30% chance per rare item
		var rarity = "uncommon"
		if diff_data["mult"] >= 2.0:
			rarity = "rare"
		if diff_data["mult"] >= 3.0:
			rarity = "epic"
		if diff_data["mult"] >= 5.0:
			rarity = "legendary"
		
		items.append({
			"item": _get_random_reward_item(player_level),
			"quantity": randi_range(1, 3),
			"rarity": rarity,
		})
	
	return items

func update_quest_progress(player_id: String, objective_type: String, target: String, amount: int = 1) -> Dictionary:
	"""Aggiorna progress quest (chiamato quando player uccide mob, raccoglie item, etc)"""
	var player_quests = active_quests.get(player_id, [])
	var updates = []
	
	for quest in player_quests:
		for obj in quest["objectives"]:
			if obj["type"] == objective_type and obj["target"] == target:
				if objective_type == "kill_mobs" or objective_type == "collect_items":
					obj["current"] = min(obj["current"] + amount, obj["count"])
					
					quest_progress_updated.emit(player_id, quest["id"], obj["current"], obj["count"])
					updates.append({"quest_id": quest["id"], "objective": obj})
					
					# Check completion
					if _check_quest_complete(quest):
						var rewards = complete_quest(player_id, quest["id"])
						return {"quest_completed": true, "quest_id": quest["id"], "rewards": rewards}
	
	return {"updates": updates}

func _check_quest_complete(quest: Dictionary) -> bool:
	"""Verifica se tutti gli obiettivi sono completati"""
	for obj in quest["objectives"]:
		if obj["current"] < obj["count"]:
			return false
	return true

func complete_quest(player_id: String, quest_id: String) -> Dictionary:
	"""Completa quest e distribuisce ricompense"""
	var player_quests = active_quests.get(player_id, [])
	var quest_index = -1
	
	for i in range(player_quests.size()):
		if player_quests[i]["id"] == quest_id:
			quest_index = i
			break
	
	if quest_index == -1:
		return {"error": "Quest non trovata"}
	
	var quest = player_quests[quest_index]
	
	# Mark as completed
	if not completed_quests.has(player_id):
		completed_quests[player_id] = []
	completed_quests[player_id].append(quest_id)
	
	# Remove from active
	player_quests.remove_at(quest_index)
	
	quest_completed.emit(player_id, quest_id, quest["rewards"])
	
	# Check chain progress
	if quest.get("chain_id", "") != "":
		var chain_id = quest["chain_id"]
		if active_chains.has(player_id) and active_chains[player_id].has(chain_id):
			active_chains[player_id][chain_id]["current_quest"] += 1
			
			var chain = QUEST_CHAINS[chain_id]
			if active_chains[player_id][chain_id]["current_quest"] >= chain["quests"].size():
				# Chain complete!
				quest_chain_complete.emit(player_id, chain_id, chain["chain_reward"])
				active_chains[player_id].erase(chain_id)
				return {
					"rewards": quest["rewards"],
					"chain_complete": true,
					"chain_reward": chain["chain_reward"],
				}
	
	return {"rewards": quest["rewards"]}

func generate_quest_chain(player_id: String, chain_id: String, player_level: int) -> Array:
	"""Genera una catena di quest"""
	var chain = QUEST_CHAINS.get(chain_id)
	if not chain:
		return []
	
	if not active_chains.has(player_id):
		active_chains[player_id] = {}
	
	active_chains[player_id][chain_id] = {
		"current_quest": 0,
	}
	
	var quests = []
	for quest_def in chain["quests"]:
		var generated = generate_quest(
			player_level,
			quest_def.get("zone", "forest"),
			quest_def["type"],
			"medium"
		)
		generated["chain_id"] = chain_id
		generated["chain_name"] = chain["name"]
		generated["repeatable"] = false
		
		quests.append(generated)
	
	return quests

func get_daily_quests(player_level: int, count: int = 5) -> Array:
	"""Genera quest giornaliere"""
	var quests = []
	var types = ["kill", "gather", "kill", "explore", "boss"]
	
	for i in range(count):
		var q = generate_quest(player_level, "", types[i % types.size()], "easy")
		q["time_limit"] = 86400 # 24 hours
		quests.append(q)
	
	return quests

func get_weekly_quests(player_level: int, count: int = 3) -> Array:
	"""Genera quest settimanali (più difficili)"""
	var quests = []
	var types = ["kill", "boss", "escort"]
	
	for i in range(count):
		var q = generate_quest(player_level, "", types[i], "hard")
		q["time_limit"] = 604800 # 7 days
		quests.append(q)
	
	return quests

# ==================== HELPERS ====================

func _get_zones_for_level(level: int) -> Array:
	if level <= 10: return ["foresta di partenza", "pianure verdi"]
	if level <= 20: return ["foresta oscura", "cimitero antico"]
	if level <= 35: return ["montagne rocciose", "palude tossica"]
	if level <= 50: return ["deserto infuocato", "terre gelate"]
	return ["covo del drago", "terre di fuoco", "abisso oscuro"]

func get_mobs_for_level(level: int) -> Array:
	if level <= 10: return ["goblin", "goblin_warrior"]
	if level <= 20: return ["skeleton", "skeleton_mage"]
	if level <= 35: return ["wolf", "werewolf"]
	if level <= 50: return ["dark_knight", "demon"]
	return ["dragon", "lich_king", "elder_wyrm"]

func _get_gatherable_items(zone: String) -> Array:
	var items = {
		"foresta": ["herb", "flower", "fruit", "wood"],
		"montagna": ["iron_ore", "stone", "crystal_blue"],
		"deserto": ["cactus_flower", "ancient_relic", "gold_dust"],
		"palude": ["mushroom", "poison_sac", "swamp_flower"],
	}
	
	for key in items.keys():
		if zone.to_lower().contains(key):
			return items[key]
	
	return ["crystal_blue", "herb", "bone_shard"]

func get_boss_for_zone(zone: String) -> String:
	var bosses = {
		"foresta": "Goblin King",
		"cimitero": "Lich Necromancer",
		"montagna": "Stone Giant",
		"deserto": "Sand Worm",
		"palude": "Swamp Monster",
		"gelate": "Frost Giant",
		"drago": "Elder Dragon",
	}
	
	for key in bosses.keys():
		if zone.to_lower().contains(key):
			return bosses[key]
	
	return "Dark Lord"

func _get_random_reward_item(player_level: int) -> String:
	var items = ["sword_01", "shield_01", "armor_01", "staff_magic", "bow_01"]
	return items[randi() % items.size()]

func _get_time_limit(difficulty: String) -> int:
	match difficulty:
		"simple": return 1800  # 30 min
		"easy": return 3600   # 1 hour
		"medium": return 7200 # 2 hours
		"hard": return 14400  # 4 hours
		"epic": return 43200  # 12 hours
		"legendary": return 86400  # 24 hours
		_: return 3600

func accept_quest(player_id: String, quest_id: String) -> bool:
	"""Accetta quest"""
	# Generate it fresh
	var quest = null
	for pq in active_quests.get(player_id, []):
		if pq["id"] == quest_id:
			quest = pq
			break
	
	if not quest:
		# Try to generate a new one
		quest = generate_quest(1)  # Use player's actual level
		quest["id"] = quest_id
	
	quest["status"] = "active"
	
	if not active_quests.has(player_id):
		active_quests[player_id] = []
	active_quests[player_id].append(quest)
	
	quest_accepted.emit(player_id, quest_id)
	return true

func get_active_quests(player_id: String) -> Array:
	return active_quests.get(player_id, [])

func get_completed_quests(player_id: String) -> Array:
	return completed_quests.get(player_id, [])