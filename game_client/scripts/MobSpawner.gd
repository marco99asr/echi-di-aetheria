extends Node
class_name MobSpawner

# ============================================================================
# MOB SPAWNER - Spawning nemici con AI e loot tables
# ============================================================================
#
# Features:
# - Zone-based spawning
# - Dynamic difficulty scaling
# - Respawn timers
# - Mob AI (patrol, aggro, attack, flee)
# - Loot tables per mob type
# - Boss spawning events
#
# ============================================================================

signal mob_spawned(mob_id: String, pos: Vector3, mob_type: Dictionary)
signal mob_killed(mob_id: String, killer_id: String, loot: Array)
signal boss_spawned(boss_id: String, pos: Vector3)
signal boss_killed(boss_id: String, killer_id: String, loot: Array)
signal zone_cleared(zone_id: String)
signal wave_started(wave_number: int, total_mobs: int)
signal wave_completed(wave_number: int)

# Mob definitions
const MOB_TYPES = {
	# Tier 1 - Low level
	"goblin": {
		"name": "Goblin",
		"level": 5,
		"rank": "normal",
		"hp": 500, "max_hp": 500, "mp": 20, "max_mp": 20,
		"attack": 15, "defense": 5, "magic_attack": 2, "magic_defense": 3,
		"speed": 100, "exp_reward": 50, "gold_reward": 25,
		"element": "none", "aggro_range": 80, "attack_range": 20,
		"attack_speed": 1.5, "drops": [{"item": "potion_hp", "chance": 0.3, "qty": [1, 3]}, {"item": "crystal_blue", "chance": 0.05, "qty": [1, 1]}],
		"abilities": [{"id": "scratch", "damage_mult": 1.0, "cooldown": 2.0}],
	},
	"goblin_warrior": {
		"name": "Goblin Guerriero",
		"level": 8,
		"rank": "elite",
		"hp": 1500, "max_hp": 1500, "mp": 30, "max_mp": 30,
		"attack": 25, "defense": 10, "magic_attack": 3, "magic_defense": 5,
		"speed": 100, "exp_reward": 150, "gold_reward": 75,
		"element": "none", "aggro_range": 120, "attack_range": 25,
		"attack_speed": 1.2, "drops": [{"item": "potion_hp", "chance": 0.5, "qty": [2, 5]}, {"item": "sword_01", "chance": 0.02, "qty": [1, 1]}],
		"abilities": [{"id": "power_swing", "damage_mult": 1.5, "cooldown": 4.0}],
	},
	
	# Tier 2 - Mid level
	"skeleton": {
		"name": "Scheletro",
		"level": 15,
		"rank": "normal",
		"hp": 2000, "max_hp": 2000, "mp": 30, "max_mp": 30,
		"attack": 40, "defense": 15, "magic_attack": 5, "magic_defense": 10,
		"speed": 80, "exp_reward": 200, "gold_reward": 100,
		"element": "dark", "aggro_range": 100, "attack_range": 25,
		"attack_speed": 2.0, "drops": [{"item": "potion_mp", "chance": 0.3, "qty": [1, 3]}, {"item": "shield_01", "chance": 0.03, "qty": [1, 1]}],
		"abilities": [{"id": "bone_throw", "damage_mult": 1.5, "cooldown": 5.0}],
		"resistance": {"poison": 0.5, "dark": 0.3},
	},
	"skeleton_mage": {
		"name": "Scheletro Mago",
		"level": 18,
		"rank": "elite",
		"hp": 3000, "max_hp": 3000, "mp": 100, "max_mp": 100,
		"attack": 20, "defense": 10, "magic_attack": 50, "magic_defense": 20,
		"speed": 70, "exp_reward": 400, "gold_reward": 200,
		"element": "dark", "aggro_range": 150, "attack_range": 50,
		"attack_speed": 2.5, "drops": [{"item": "crystal_blue", "chance": 0.2, "qty": [1, 3]}, {"item": "staff_magic", "chance": 0.03, "qty": [1, 1]}],
		"abilities": [{"id": "dark_bolt", "damage_mult": 2.0, "cooldown": 4.0, "element": "dark"}],
	},
	
	# Tier 3 - High level
	"wolf": {
		"name": "Lupo Feroce",
		"level": 25,
		"rank": "normal",
		"hp": 4000, "max_hp": 4000, "mp": 40, "max_mp": 40,
		"attack": 60, "defense": 20, "magic_attack": 5, "magic_defense": 15,
		"speed": 150, "exp_reward": 500, "gold_reward": 250,
		"element": "none", "aggro_range": 200, "attack_range": 15,
		"attack_speed": 1.0, "drops": [{"item": "potion_hp", "chance": 0.4, "qty": [2, 5]}],
		"abilities": [{"id": "bite", "damage_mult": 1.3, "cooldown": 2.0, "status_effects": [{"type": "bleed", "duration": 4.0}]}],
	},
	"werewolf": {
		"name": "Lupo Mannaro",
		"level": 30,
		"rank": "elite",
		"hp": 10000, "max_hp": 10000, "mp": 60, "max_mp": 60,
		"attack": 100, "defense": 30, "magic_attack": 10, "magic_defense": 20,
		"speed": 130, "exp_reward": 1500, "gold_reward": 750,
		"element": "dark", "aggro_range": 250, "attack_range": 20,
		"attack_speed": 1.2, "drops": [{"item": "potion_big_hp", "chance": 0.3, "qty": [1, 2]}, {"item": "crystal_gold", "chance": 0.05, "qty": [1, 1]}],
		"abilities": [{"id": "claw_swipe", "damage_mult": 2.0, "cooldown": 4.0}, {"id": "howl", "damage_mult": 0.0, "cooldown": 20.0, "self_buff": {"attack_bonus": 30, "duration": 10.0}}],
	},
	
	# Tier 4 - Endgame
	"dark_knight": {
		"name": "Cavaliere Oscuro",
		"level": 45,
		"rank": "boss",
		"hp": 100000, "max_hp": 100000, "mp": 200, "max_mp": 200,
		"attack": 200, "defense": 80, "magic_attack": 50, "magic_defense": 60,
		"speed": 100, "exp_reward": 10000, "gold_reward": 5000,
		"element": "dark", "aggro_range": 300, "attack_range": 30,
		"attack_speed": 1.5, "drops": [{"item": "crystal_gold", "chance": 1.0, "qty": [3, 5]}, {"item": "sword_dark", "chance": 0.2, "qty": [1, 1]}],
		"abilities": [{"id": "dark_slash", "damage_mult": 3.0, "cooldown": 5.0}, {"id": "summon_minions", "damage_mult": 0.0, "cooldown": 30.0, "summon": "skeleton"}],
		"resistance": {"dark": 0.5, "fire": 0.3, "light": -0.5},
		"boss_phases": [{"hp_percent": 0.5, "ability": "enrage", "modifier": {"attack_mult": 1.5, "speed_mult": 1.3}}],
	},
	
	# Bosses
	"dragon": {
		"name": "Drago Oscuro",
		"level": 60,
		"rank": "raid",
		"hp": 500000, "max_hp": 500000, "mp": 500, "max_mp": 500,
		"attack": 500, "defense": 150, "magic_attack": 200, "magic_defense": 100,
		"speed": 80, "exp_reward": 50000, "gold_reward": 100000,
		"element": "fire", "aggro_range": 500, "attack_range": 50,
		"attack_speed": 2.0, "drops": [{"item": "crystal_gold", "chance": 1.0, "qty": [10, 20]}, {"item": "armor_dragon", "chance": 0.5, "qty": [1, 1]}, {"item": "sword_legendary", "chance": 0.1, "qty": [1, 1]}],
		"abilities": [{"id": "fire_breath", "damage_mult": 5.0, "cooldown": 8.0, "element": "fire", "aoe": true}, {"id": "tail_sweep", "damage_mult": 3.0, "cooldown": 5.0, "aoe": true}, {"id": "flight", "damage_mult": 0.0, "cooldown": 40.0, "self_buff": {"invulnerable": true, "duration": 5.0}}],
		"boss_phases": [{"hp_percent": 0.7, "ability": "enrage", "modifier": {"attack_mult": 2.0}}, {"hp_percent": 0.3, "ability": "desperation", "modifier": {"attack_mult": 3.0, "speed_mult": 1.5}}],
	},
}

# Zone definitions
const ZONES = {
	"forest": {
		"name": "Foresta Iniziale",
		"level_range": [1, 10],
		"mobs": [{"type": "goblin", "weight": 70}, {"type": "goblin_warrior", "weight": 30}],
		"max_mobs": 20, "respawn_time": 10.0,
		"position": {"center": Vector3(0, 0, 0), "radius": 100},
	},
	"graveyard": {
		"name": "Cimitero Antico",
		"level_range": [15, 25],
		"mobs": [{"type": "skeleton", "weight": 60}, {"type": "skeleton_mage", "weight": 25}, {"type": "dark_knight", "weight": 5}],
		"max_mobs": 15, "respawn_time": 15.0,
		"position": {"center": Vector3(300, 0, 200), "radius": 150},
	},
	"mountain": {
		"name": "Montagne Rocciose",
		"level_range": [25, 35],
		"mobs": [{"type": "wolf", "weight": 50}, {"type": "werewolf", "weight": 20}],
		"max_mobs": 12, "respawn_time": 20.0,
		"position": {"center": Vector3(-200, 0, -300), "radius": 200},
	},
	"dragon_lair": {
		"name": "Covo del Drago",
		"level_range": [55, 65],
		"mobs": [{"type": "dragon", "weight": 100}],
		"max_mobs": 1, "respawn_time": 120.0,
		"position": {"center": Vector3(500, 100, -200), "radius": 50},
		"boss_zone": true,
	},
}

var combat_system: CombatSystem
var active_mobs: Dictionary = {} # mob_id -> mob_data
var zone_mob_counts: Dictionary = {} # zone_id -> count
var respawn_timers: Dictionary = {} # zone_id -> timer
var wave_data: Dictionary = {} # wave_number -> {total, spawned, killed}

func _ready() -> void:
	combat_system = CombatSystem.new()
	add_child(combat_system)
	
	combat_system.damage_dealt.connect(_on_damage_dealt)
	combat_system.target_killed.connect(_on_mob_killed)

func start_spawning(zone_id: String = "") -> void:
	"""Avvia spawning per zona"""
	var zones_to_start = [zone_id] if zone_id else ZONES.keys()
	
	for z_id in zones_to_start:
		if ZONES.has(z_id):
			zone_mob_counts[z_id] = 0
			_spawn_initial_mobs(z_id)
			_setup_respawn_timer(z_id)

func _spawn_initial_mobs(zone_id: String) -> void:
	"""Spawna mobs iniziali per zona"""
	var zone = ZONES[zone_id]
	var to_spawn = randi_range(zone["max_mobs"] / 2, zone["max_mobs"])
	
	for i in range(to_spawn):
		_spawn_mob(zone_id, zone)

func _spawn_mob(zone_id: String, zone: Dictionary) -> void:
	"""Spawna un singolo mob nella zona"""
	# Pick mob type based on weight
	var total_weight = 0
	for mob in zone["mobs"]:
		total_weight += mob["weight"]
	
	var roll = randi_range(1, total_weight)
	var cumulative = 0
	var mob_type = zone["mobs"][0]["type"]
	
	for mob in zone["mobs"]:
		cumulative += mob["weight"]
		if roll <= cumulative:
			mob_type = mob["type"]
			break
	
	# Random position in zone
	var center = zone["position"]["center"]
	var radius = zone["position"]["radius"]
	var pos = Vector3(
		center.x + randf_range(-radius, radius),
		center.y,
		center.z + randf_range(-radius, radius)
	)
	
	# Create mob data
	var mob_data = MOB_TYPES[mob_type].duplicate(true)
	var mob_id = "mob_%s_%d" % [mob_type, randi()]
	
	mob_data["id"] = mob_id
	mob_data["zone_id"] = zone_id
	mob_data["position"] = pos
	mob_data["ai_state"] = "patrol"  # patrol, aggro, attack, flee, dead
	mob_data["aggro_target"] = ""
	mob_data["patrol_center"] = pos
	mob_data["patrol_range"] = 30
	mob_data["ai_timer"] = 0.0
	mob_data["is_dead"] = false
	
	# Level scaling based on player level
	var player_level = _get_nearby_player_level(pos)
	var level_diff = player_level - mob_data["level"]
	if level_diff > 0:
		var scale = 1.0 + level_diff * 0.1
		mob_data["hp"] = int(mob_data["hp"] * scale)
		mob_data["max_hp"] = int(mob_data["max_hp"] * scale)
		mob_data["attack"] = int(mob_data["attack"] * scale)
	
	active_mobs[mob_id] = mob_data
	zone_mob_counts[zone_id] = zone_mob_counts.get(zone_id, 0) + 1
	
	mob_spawned.emit(mob_id, pos, mob_type)
	
	# Boss notification
	if mob_data.get("rank") == "boss" or mob_data.get("rank") == "raid":
		boss_spawned.emit(mob_id, pos)

func _setup_respawn_timer(zone_id: String) -> void:
	"""Setup timer per respawn mobs"""
	var zone = ZONES[zone_id]
	var timer = Timer.new()
	timer.wait_time = zone["respawn_time"]
	timer.one_shot = false
	timer.timeout.connect(func(): _on_respawn_timer(zone_id))
	add_child(timer)
	timer.start()
	respawn_timers[zone_id] = timer

func _on_respawn_timer(zone_id: String) -> void:
	"""Timer respawn scaduto"""
	var zone = ZONES[zone_id]
	var current_count = zone_mob_counts.get(zone_id, 0)
	
	if current_count < zone["max_mobs"]:
		_spawn_mob(zone_id, zone)

func _on_damage_dealt(attacker_id: String, target_id: String, damage: int, is_critical: bool, damage_type: String) -> void:
	"""Gestisci danno inflitto"""
	if active_mobs.has(target_id):
		var mob = active_mobs[target_id]
		mob["hp"] -= damage
		
		# Set aggro
		mob["aggro_target"] = attacker_id
		mob["ai_state"] = "attack"

func _on_mob_killed(killer_id: String, target_id: String, exp_reward: int, gold_reward: int) -> void:
	"""Gestisci mob ucciso"""
	if active_mobs.has(target_id):
		var mob = active_mobs[target_id]
		mob["is_dead"] = true
		
		# Calculate loot
		var loot = _calculate_loot(mob)
		
		# Emit signals
		mob_killed.emit(target_id, killer_id, loot)
		
		# Boss kill
		if mob.get("rank") == "boss" or mob.get("rank") == "raid":
			boss_killed.emit(target_id, killer_id, loot)
		
		# Remove from active
		var zone_id = mob.get("zone_id", "")
		zone_mob_counts[zone_id] = max(0, zone_mob_counts.get(zone_id, 1) - 1)
		active_mobs.erase(target_id)
		
		# Check zone cleared
		if zone_mob_counts.get(zone_id, 0) <= 0 and ZONES.get(zone_id, {}).get("boss_zone", false):
			zone_cleared.emit(zone_id)

func _calculate_loot(mob: Dictionary) -> Array:
	"""Calcola loot drops basato sulle drop tables"""
	var drops = []
	var drops_table = mob.get("drops", [])
	
	for drop_entry in drops_table:
		var chance = drop_entry.get("chance", 0.0)
		if randf() < chance:
			var qty_range = drop_entry.get("qty", [1, 1])
			var quantity = randi_range(qty_range[0], qty_range[1])
			drops.append({
				"item": drop_entry["item"],
				"quantity": quantity
			})
	
	return drops

func _get_nearby_player_level(pos: Vector3) -> int:
	"""Ottiene livello del giocatore più vicino per scaling"""
	# TODO: Get actual player levels from game state
	return randi_range(1, 60)

# ==================== COMBAT FUNCTIONS ====================

func player_attack_player(attacker_id: String, target_id: String, skill: Dictionary = {}) -> Dictionary:
	"""PvP attack"""
	if not active_mobs.has(target_id):
		return {"success": false, "error": "Target not found"}
	
	var mob = active_mobs[target_id]
	var attacker_stats = _get_player_stats(attacker_id)
	var target_stats = mob
	
	var result = combat_system.execute_skill(attacker_id, target_id, skill, attacker_stats, target_stats)
	
	# Update mob HP
	if result.get("success", false):
		mob["hp"] -= result.get("damage_taken", 0)
		if mob["hp"] <= 0:
			_on_mob_killed(attacker_id, target_id, mob.get("exp_reward", 0), mob.get("gold_reward", 0))
	
	return result

func _get_player_stats(player_id: String) -> Dictionary:
	"""Ottiene stats giocatore"""
	# TODO: Get actual player stats from game state
	return {
		"attack": 100,
		"defense": 50,
		"magic_attack": 50,
		"magic_defense": 30,
		"level": 50,
		"crit_rate": 10,
		"weapon_damage": 50,
	}

# ==================== WAVE SYSTEM ====================

func start_wave(wave_number: int, zone_id: String = "") -> void:
	"""Avvia wave di nemici"""
	var zone = ZONES.get(zone_id, ZONES["forest"])
	var mobs_per_wave = 5 + (wave_number * 2)
	var total_mobs = min(mobs_per_wave, 30)
	
	wave_data[wave_number] = {"total": total_mobs, "spawned": 0, "killed": 0}
	wave_started.emit(wave_number, total_mobs)
	
	for i in range(total_mobs):
		_spawn_mob(zone_id, zone)
		await get_tree().create_timer(0.5).timeout

# ==================== AI UPDATE ====================

func update_mob_ai(delta: float) -> void:
	"""Aggiorna AI per tutti i mobs"""
	for mob_id in active_mobs.keys():
		var mob = active_mobs[mob_id]
		if mob.get("is_dead", false):
			continue
		
		mob["ai_timer"] += delta
		
		match mob.get("ai_state", "patrol"):
			"patrol":
				_ai_patrol(mob, delta)
			"aggro":
				_ai_aggro(mob, delta)
			"attack":
				_ai_attack(mob, delta)
			"flee":
				_ai_flee(mob, delta)

func _ai_patrol(mob: Dictionary, delta: float) -> void:
	"""AI pattugliamento"""
	# Move around patrol center
	if mob["ai_timer"] > 3.0:
		mob["ai_timer"] = 0.0
		
		var center = mob.get("patrol_center", mob["position"])
		var patrol_range = mob.get("patrol_range", 30)
		
		mob["target_position"] = Vector3(
			center.x + randf_range(-patrol_range, patrol_range),
			center.y,
			center.z + randf_range(-patrol_range, patrol_range)
		)
	
	# Check for players in aggro range
	# TODO: Check actual player positions
	if randi() % 100 < 5:
		mob["ai_state"] = "aggro"

func _ai_aggro(mob: Dictionary, delta: float) -> void:
	"""AI inseguimento"""
	# Move toward target
	if mob["ai_timer"] > 1.0:
		mob["ai_timer"] = 0.0
		
		# Check if in attack range
		if mob.get("distance_to_target", 100) < mob.get("attack_range", 20):
			mob["ai_state"] = "attack"
		else:
			# Move closer
			mob["position"] = _move_toward(mob["position"], Vector3(0, 0, 0), mob.get("speed", 100) * delta)

func _ai_attack(mob: Dictionary, delta: float) -> void:
	"""AI attacco"""
	# Execute attack
	if mob["ai_timer"] > mob.get("attack_speed", 1.5):
		mob["ai_timer"] = 0.0
		
		# Execute random ability
		var abilities = mob.get("abilities", [{"id": "attack", "damage_mult": 1.0, "cooldown": 2.0}])
		if abilities.size() > 0:
			var skill = abilities[randi() % abilities.size()]
			combat_system.execute_skill(
				mob["id"], mob.get("aggro_target", ""),
				skill, mob, _get_player_stats(mob.get("aggro_target", ""))
			)

func _ai_flee(mob: Dictionary, delta: float) -> void:
	"""AI fuga (quando HP basso)"""
	if mob["hp"] < mob["max_hp"] * 0.2:
		mob["position"] = _move_toward(
			mob["position"],
			mob.get("patrol_center", mob["position"]) * 2,
			mob.get("speed", 100) * delta * 1.5
		)

func _move_toward(from: Vector3, to: Vector3, max_distance: float) -> Vector3:
	"""Muovi verso target"""
	var diff = to - from
	var distance = diff.length()
	if distance <= max_distance or distance <= 0:
		return to
	return from + (diff / distance) * max_distance

func get_zone_glyph(zone_id: String) -> int:
	"""Ritorna total mobs in una zona"""
	return zone_mob_counts.get(zone_id, 0)

func is_boss_alive(boss_id: String) -> bool:
	"""Controlla se boss è vivo"""
	return active_mobs.has(boss_id) and not active_mobs[boss_id].get("is_dead", false)