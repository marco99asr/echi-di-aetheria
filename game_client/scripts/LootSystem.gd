extends Node
class_name LootSystem

# ============================================================================
# LOOT SYSTEM - Drop, raccolta e distribuzione loot
# ============================================================================
#
# Features:
# - Drop table system con weighted random
# - Rarity-based drop rates
# - Quantity scaling
# - Party loot distribution
# - Loot effects (particles, glow)
# - Auto-loot option
# - Rarity color coding
#
# ============================================================================

signal loot_dropped(item_id: String, quantity: int, position: Vector3, rarity: String)
signal loot_picked_up(player_id: String, item_id: String, quantity: int)
signal loot_distributed(party_id: String, items: Array)

const RARITY_COLORS = {
	"common": Color(0.8, 0.8, 0.8),
	"uncommon": Color(0.2, 0.9, 0.2),
	"rare": Color(0.2, 0.5, 1.0),
	"epic": Color(0.8, 0.2, 1.0),
	"legendary": Color(1.0, 0.84, 0.0),
}

# Drop tables per mob type
const DROP_TABLES = {
	"goblin": {
		"common": [
			{"item": "goblin_tooth", "weight": 50},
			{"item": "old_coin", "weight": 40},
			{"item": "cloth_scrap", "weight": 30},
		],
		"uncommon": [
			{"item": "potion_hp", "weight": 20},
			{"item": "potion_mp", "weight": 15},
			{"item": "iron_ore", "weight": 10},
		],
		"rare": [
			{"item": "crystal_blue", "weight": 3},
			{"item": "goblin_earring", "weight": 2},
		],
		"epic": [{"item": "goblin_chief_ring", "weight": 0.5}],
		"legendary": [],
	},
	"skeleton": {
		"common": [
			{"item": "bone_shard", "weight": 50},
			{"item": "ancient_coin", "weight": 30},
		],
		"uncommon": [
			{"item": "potion_hp", "weight": 20},
			{"item": "potion_mp", "weight": 20},
			{"item": "dark_essence", "weight": 10},
		],
		"rare": [
			{"item": "crystal_blue", "weight": 5},
			{"item": "skeleton_key", "weight": 3},
			{"item": "shield_01", "weight": 2},
		],
		"epic": [
			{"item": "crystal_gold", "weight": 1},
			{"item": "staff_magic", "weight": 0.5},
		],
		"legendary": [{"item": "skeleton_crown", "weight": 0.1}],
	},
	"werewolf": {
		"common": [
			{"item": "wolf_fur", "weight": 50},
			{"item": "sharp_claw", "weight": 40},
		],
		"uncommon": [
			{"item": "potion_big_hp", "weight": 25},
			{"item": "potion_big_mp", "weight": 20},
			{"item": "tough_leather", "weight": 15},
		],
		"rare": [
			{"item": "crystal_blue", "weight": 8},
			{"item": "werewolf_fang", "weight": 5},
			{"item": "armor_01", "weight": 3},
		],
		"epic": [
			{"item": "crystal_gold", "weight": 2},
			{"item": "sword_01", "weight": 1},
		],
		"legendary": [{"item": "werewolf_amulet", "weight": 0.2}],
	},
}

# Item definitions
const ITEM_DEFINITIONS = {
	"goblin_tooth": {"name": "Dente di Goblin", "type": "material", "base_price": 5, "description": "Usato per crafting"},
	"old_coin": {"name": "Moneta Antica", "type": "material", "base_price": 10, "description": "Venduta ai mercanti"},
	"cloth_scrap": {"name": "Stoffa Strappata", "type": "material", "base_price": 3, "description": "Materiale povero"},
	"bone_shard": {"name": "Frammento d'Osso", "type": "material", "base_price": 8, "description": "Materiale scheletrico"},
	"ancient_coin": {"name": "Moneta Antica", "type": "material", "base_price": 20, "description": "Vendita preziosa"},
	"dark_essence": {"name": "Essenza Oscura", "type": "material", "base_price": 50, "description": "Usata per magie nere"},
	"iron_ore": {"name": "Minerale di Ferro", "type": "material", "base_price": 30, "description": "Per crafting armi"},
	"wolf_fur": {"name": "Pelliccia di Lupo", "type": "material", "base_price": 25, "description": "Per crafting armature"},
	"sharp_claw": {"name": "Artiglio Affilato", "type": "material", "base_price": 35, "description": "Materiale raro"},
	"tough_leather": {"name": "Cuoio Resistente", "type": "material", "base_price": 40, "description": "Per alta qualità"},
	"werewolf_fang": {"name": "Zanna di Lupo Mannaro", "type": "material", "base_price": 100, "description": "Trofeo prezioso"},
	"skeleton_key": {"name": "Chiave Oscura", "type": "key", "base_price": 200, "description": "Apre forzieri maledetti"},
	"goblin_earring": {"name": "Orecchino Goblin", "type": "accessory", "base_price": 500, "description": "Raro ornamento goblin"},
	"goblin_chief_ring": {"name": "Anello del Capo", "type": "accessory", "base_price": 2000, "description": "Potente anello epico"},
	"skeleton_crown": {"name": "Corona dello Scheletro", "type": "head", "base_price": 10000, "description": "Forziere leggendario"},
	"werewolf_amulet": {"name": "Amuleto del Lupo", "type": "accessory", "base_price": 5000, "description": "Amuleto leggendario"},
}

# Rarity drop chances (%)
const RARITY_CHANCES = {
	"common": 50.0,
	"uncommon": 30.0,
	"rare": 15.0,
	"epic": 4.0,
	"legendary": 1.0,
}

# Quantity per mob level
const QUANTITY_BY_RARITY = {
	"common": [1, 5],
	"uncommon": [1, 3],
	"rare": [1, 2],
	"epic": [1, 1],
	"legendary": [1, 1],
}

var active_loot_items: Dictionary = {} # loot_id -> loot_data
var auto_loot_enabled: bool = false

func generate_loot(mob_type: String, mob_level: int, position: Vector3, bonus_luck: float = 0.0) -> Array:
	"""Genera loot per un mob"""
	var drops = []
	var drop_table = DROP_TABLES.get(mob_type, DROP_TABLES["goblin"])
	
	for rarity in ["legendary", "epic", "rare", "uncommon", "common"]:
		var chance = RARITY_CHANCES.get(rarity, 0) / 100.0
		chance += bonus_luck * (["legendary", "epic", "rare", "uncommon", "common"].find(rarity) * 0.01)
		chance = min(chance, 0.5)
		
		if randf() < chance:
			var items = drop_table.get(rarity, [])
			if items.size() > 0:
				var total_weight = 0
				for item in items:
					total_weight += item["weight"]
				
				var roll = randf_range(0, total_weight)
				var cumulative = 0
				for item in items:
					cumulative += item["weight"]
					if roll <= cumulative:
						var qty_range = QUANTITY_BY_RARITY.get(rarity, [1, 1])
						var quantity = randi_range(qty_range[0], qty_range[1])
						
						drops.append({
							"item": item["item"],
							"quantity": quantity,
							"rarity": rarity,
							"position": position,
						})
						
						loot_dropped.emit(item["item"], quantity, position, rarity)
						break
	
	return drops

func generate_boss_loot(boss_type: String, boss_level: int, position: Vector3) -> Array:
	"""Genera loot boss (garantito)"""
	var drops = []
	var drop_table = DROP_TABLES.get(boss_type, DROP_TABLES["werewolf"])
	
	# Boss always drops at least rare+
	for rarity in ["legendary", "epic", "rare"]:
		var items = drop_table.get(rarity, [])
		if items.size() > 0:
			var item = items[randi() % items.size()]
			var qty_range = QUANTITY_BY_RARITY.get(rarity, [1, 1])
			var quantity = randi_range(qty_range[0], qty_range[1])
			
			drops.append({
				"item": item["item"],
				"quantity": quantity,
				"rarity": rarity,
				"position": position,
			})
			
			loot_dropped.emit(item["item"], quantity, position, rarity)
	
	# Boss also drops gold
	var gold = boss_level * 100 * randi_range(5, 15)
	drops.append({
		"item": "gold",
		"quantity": gold,
		"rarity": "common",
		"position": position,
	})
	
	return drops

func add_loot_to_world(loot_data: Dictionary) -> String:
	"""Aggiunge loot al mondo"""
	var loot_id = "loot_%s_%d" % [loot_data["item"], randi()]
	
	loot_data["id"] = loot_id
	loot_data["claimed"] = false
	loot_data["despawn_timer"] = 30.0
	loot_data["protection_time"] = 5.0  # Only killer can pick up initially
	loot_data["owner"] = ""
	
	active_loot_items[loot_id] = loot_data
	
	# Auto-despawn timer
	var timer = Timer.new()
	timer.wait_time = 30.0
	timer.one_shot = true
	timer.timeout.connect(func(): _despawn_loot(loot_id))
	add_child(timer)
	timer.start()
	
	return loot_id

func _despawn_loot(loot_id: String) -> void:
	"""Rimuove loot dal mondo"""
	if active_loot_items.has(loot_id):
		active_loot_items.erase(loot_id)

func pick_up_loot(loot_id: String, player_id: String) -> Dictionary:
	"""Raccoglie loot"""
	if not active_loot_items.has(loot_id):
		return {"success": false, "error": "Loot not found"}
	
	var loot = active_loot_items[loot_id]
	
	if loot.get("claimed", false):
		return {"success": false, "error": "Already claimed"}
	
	# Check protection time
	var protection = loot.get("protection_time", 0)
	if protection > 0 and loot.get("owner", "") != "" and loot["owner"] != player_id:
		return {"success": false, "error": "Protected loot"}
	
	loot["claimed"] = true
	loot_picked_up.emit(player_id, loot["item"], loot["quantity"])
	
	active_loot_items.erase(loot_id)
	
	return {
		"success": true,
		"item": loot["item"],
		"quantity": loot["quantity"],
		"rarity": loot.get("rarity", "common"),
	}

func distribute_loot_to_party(party_id: String, items: Array, party_members: Array) -> void:
	"""Distribuisce loot tra i membri del party"""
	# Round-robin distribution
	for i in range(items.size()):
		var member_index = i % party_members.size()
		var member_id = party_members[member_index]
		
		# Add to member's inventory
		loot_distributed.emit(party_id, [items[i]])

func get_item_price(item_id: String) -> int:
	"""Ritorna prezzo base di un item"""
	var item_def = ITEM_DEFINITIONS.get(item_id, {})
	return item_def.get("base_price", 0)

func is_auto_loot_enabled() -> bool:
	return auto_loot_enabled

func toggle_auto_loot() -> void:
	auto_loot_enabled = !auto_loot_enabled

func get_rarity_color(rarity: String) -> Color:
	return RARITY_COLORS.get(rarity, Color.WHITE)

func get_item_display_name(item_id: String) -> String:
	var item_def = ITEM_DEFINITIONS.get(item_id, {})
	return item_def.get("name", item_id)

func get_item_type(item_id: String) -> String:
	var item_def = ITEM_DEFINITIONS.get(item_id, {})
	return item_def.get("type", "unknown")