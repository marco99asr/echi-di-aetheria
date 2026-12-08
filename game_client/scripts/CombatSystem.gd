extends Node
class_name CombatSystem

# ============================================================================
# COMBAT SYSTEM - Fisica, danni, skill e combattimento reale
# ============================================================================
#
# Features:
# - Damage calculation (ATK, DEF, crit, element)
# - Skill execution with cooldowns
# - Hit detection
# - Status effects (stun, burn, poison, freeze)
# - Experience & level-up
# - Combo system
#
# ============================================================================

signal damage_dealt(attacker_id: String, target_id: String, damage: int, is_critical: bool, damage_type: String)
signal target_killed(killer_id: String, target_id: String, exp_reward: int, gold_reward: int)
signal level_up(character_id: String, new_level: int)
signal skill_used(character_id: String, skill_id: String, cooldown: float)
signal combo_triggered(character_id: String, combo_count: int)
signal status_applied(target_id: String, status_type: String, duration: float)
signal status_removed(target_id: String, status_type: String)

# Element system for damage types
const ELEMENT_MULTIPLIERS = {
	"fire": {"fire": 0.5, "water": 0.5, "earth": 2.0, "wind": 1.5, "light": 1.0, "dark": 1.0},
	"water": {"fire": 2.0, "water": 0.5, "earth": 0.5, "wind": 1.5, "light": 1.0, "dark": 1.0},
	"earth": {"fire": 0.5, "water": 2.0, "earth": 0.5, "wind": 0.5, "light": 1.0, "dark": 1.0},
	"wind": {"fire": 1.5, "water": 1.5, "earth": 2.0, "wind": 0.5, "light": 1.0, "dark": 1.0},
	"light": {"dark": 2.0, "fire": 1.0, "water": 1.0, "earth": 1.0, "wind": 1.0, "light": 0.5},
	"dark": {"light": 0.5, "fire": 1.0, "water": 1.0, "earth": 1.0, "wind": 1.0, "dark": 2.0},
	"none": {"fire": 1.0, "water": 1.0, "earth": 1.0, "wind": 1.0, "light": 1.0, "dark": 1.0},
}

# Status effects
const STATUS_EFFECTS = {
	"burn": {"color": Color(1.0, 0.3, 0.0), "tick_damage": 0.05, "tick_interval": 1.0},
	"poison": {"color": Color(0.0, 1.0, 0.2), "tick_damage": 0.03, "tick_interval": 1.5},
	"freeze": {"color": Color(0.3, 0.6, 1.0), "speed_reduction": 0.5, "duration": 3.0},
	"stun": {"color": Color(1.0, 1.0, 0.0), "stun_duration": 2.0},
	"bleed": {"color": Color(1.0, 0.0, 0.0), "tick_damage": 0.08, "tick_interval": 0.8},
}

# Level-up requirements
const EXP_PER_LEVEL = [
	0, 100, 300, 600, 1000, 1500, 2100, 2800, 3600, 4500,
	5500, 6600, 7800, 9100, 10500, 12000, 13600, 15300, 17100, 19000,
	21000, 23100, 25300, 27600, 30000, 32500, 35100, 37800, 40600, 43500,
]

var active_status_effects: Dictionary = {} # entity_id -> [statuses]
var skill_cooldowns: Dictionary = {} # entity_id -> {skill_id: remaining}
var combos: Dictionary = {} # entity_id -> combo_count
var combo_timers: Dictionary = {} # entity_id -> timer

func calculate_damage(attacker: Dictionary, defender: Dictionary, skill: Dictionary = {}) -> Dictionary:
	"""Calcola danno completo con critici e elementi"""
	
	# Base damage
	var base_atk = attacker.get("attack", 10)
	var magic_atk = attacker.get("magic_attack", 5)
	var def_value = defender.get("defense", 5)
	var magic_def = defender.get("magic_defense", 5)
	var level_diff = attacker.get("level", 1) - defender.get("level", 1)
	var weapon_damage = attacker.get("weapon_damage", 0)
	
	# Skill modifiers
	var skill_mult = skill.get("damage_mult", 1.0)
	var skill_flat = skill.get("flat_damage", 0)
	var damage_type = skill.get("element", "none")
	
	# Physical damage
	var physical_damage = (base_atk + weapon_damage) * skill_mult + skill_flat
	physical_damage = max(1, physical_damage - def_value * 0.5)
	
	# Magic damage
	var magic_damage = magic_atk * skill_mult * 0.5
	magic_damage = max(1, magic_damage - magic_def * 0.3)
	
	# Element multiplier
	var element_mult = ELEMENT_MULTIPLIERS.get(damage_type, ELEMENT_MULTIPLIERS["none"])
	var defender_element = defender.get("element", "none")
	var elem_mult = element_mult.get(defender_element, 1.0)
	
	# Level difference bonus/penalty
	var level_bonus = 1.0 + (level_diff * 0.05)
	level_bonus = clamp(level_bonus, 0.5, 2.0)
	
	# Critical hit
	var crit_rate = attacker.get("crit_rate", 5.0) / 100.0
	var is_critical = randf() < crit_rate
	var crit_mult = 1.5 + (attacker.get("crit_damage", 0) / 100.0)
	
	var total_damage = (physical_damage + magic_damage) * elem_mult * level_bonus
	if is_critical:
		total_damage *= crit_mult
	
	total_damage = max(1, int(total_damage))
	
	return {
		"damage": total_damage,
		"is_critical": is_critical,
		"element": damage_type,
		"physical": int(physical_damage),
		"magic": int(magic_damage),
		"element_mult": elem_mult,
		"level_bonus": level_bonus,
	}

func apply_damage(target_id: String, target_stats: Dictionary, damage_data: Dictionary) -> Dictionary:
	"""Applica danno al target"""
	var armor = target_stats.get("defense", 5)
	var hp = target_stats.get("hp", 100)
	var hp_max = target_stats.get("max_hp", 100)
	var damage_reduction = armor * 0.002
	var final_damage = int(damage_data["damage"] * (1.0 - min(damage_reduction, 0.7)))
	
	hp -= final_damage
	hp = max(0, hp)
	
	damage_dealt.emit(
		damage_data.get("attacker_id", "unknown"),
		target_id,
		final_damage,
		damage_data["is_critical"],
		damage_data["element"]
	)
	
	return {"hp": hp, "hp_max": hp_max, "damage_taken": final_damage, "killed": hp <= 0}

func calculate_exp_reward(target_level: int, target_rank: String = "normal") -> int:
	"""Calcola EXP reward per kill"""
	var base_exp = target_level * 20
	match target_rank:
		"elite": base_exp *= 3
		"boss": base_exp *= 10
		"raid": base_exp *= 25
	return base_exp

func calculate_gold_reward(target_level: int, target_rank: String = "normal") -> int:
	"""Calcola Gold reward per kill"""
	var base_gold = target_level * 10
	match target_rank:
		"elite": base_gold *= 2
		"boss": base_gold *= 8
		"raid": base_gold *= 15
	return base_gold

func calculate_level(exp: int) -> Dictionary:
	"""Calcola livello in base a EXP"""
	var level = 1
	var exp_needed = 0
	
	for i in range(EXP_PER_LEVEL.size() - 1):
		if exp >= EXP_PER_LEVEL[i]:
			level = i + 1
			exp_needed = exp - EXP_PER_LEVEL[i]
		else:
			break
	
	var next_level_exp = EXP_PER_LEVEL[min(level, EXP_PER_LEVEL.size() - 1)]
	
	return {
		"level": level,
		"exp_current": exp_needed,
		"exp_next": next_level_exp,
		"progress": float(exp_needed) / float(next_level_exp) if next_level_exp > 0 else 1.0
	}

func check_level_up(character_id: String, current_level: int, current_exp: int) -> bool:
	"""Controlla e gestisci level-up"""
	var level_data = calculate_level(current_exp)
	
	if level_data["level"] > current_level:
		level_up.emit(character_id, level_data["level"])
		return true
	
	return false

func execute_skill(attacker_id: String, target_id: String, skill: Dictionary, 
				   attacker_stats: Dictionary, target_stats: Dictionary) -> Dictionary:
	"""Esegui skill con cooldown"""
	var skill_id = skill.get("id", "unknown")
	var cooldown = skill.get("cooldown", 0.0)
	
	# Check cooldown
	var current_time = Time.get_unix_time_from_system()
	if skill_cooldowns.has(attacker_id) and skill_cooldowns[attacker_id].has(skill_id):
		var remaining = skill_cooldowns[attacker_id][skill_id] - current_time
		if remaining > 0:
			return {"success": false, "cooldown_remaining": remaining}
	
	# Calculate damage
	var damage_data = calculate_damage(attacker_stats, target_stats, skill)
	var result = apply_damage(target_id, target_stats, damage_data)
	
	# Set cooldown
	if not skill_cooldowns.has(attacker_id):
		skill_cooldowns[attacker_id] = {}
	skill_cooldowns[attacker_id][skill_id] = current_time + cooldown
	
	# Apply status effects
	var statuses = skill.get("status_effects", [])
	for status in statuses:
		apply_status_effect(target_id, status["type"], status["duration"])
	
	# Combo tracking
	var combo_count = _update_combo(attacker_id)
	skill_used.emit(attacker_id, skill_id, cooldown)
	
	result["success"] = true
	result["combo_count"] = combo_count
	return result

func _update_combo(entity_id: String) -> int:
	"""Aggiorna combo counter"""
	var current_time = Time.get_unix_time_from_system()
	
	if not combos.has(entity_id):
		combos[entity_id] = 0
		combo_timers[entity_id] = current_time
	
	if current_time - combo_timers[entity_id] > 3.0:
		combos[entity_id] = 0
	
	combos[entity_id] += 1
	combo_timers[entity_id] = current_time
	
	if combos[entity_id] >= 3:
		combo_triggered.emit(entity_id, combos[entity_id])
	
	return combos[entity_id]

func apply_status_effect(target_id: String, status_type: String, duration: float) -> void:
	"""Applica status effect"""
	if not active_status_effects.has(target_id):
		active_status_effects[target_id] = []
	
	var effect_data = STATUS_EFFECTS.get(status_type, {})
	if effect_data.is_empty():
		return
	
	active_status_effects[target_id].append({
		"type": status_type,
		"duration": duration,
		"remaining": duration,
		"tick_timer": 0.0
	})
	
	status_applied.emit(target_id, status_type, duration)

func remove_status(target_id: String, status_type: String) -> void:
	"""Rimuovi status effect"""
	if active_status_effects.has(target_id):
		var i = 0
		while i < active_status_effects[target_id].size():
			if active_status_effects[target_id][i]["type"] == status_type:
				active_status_effects[target_id].remove_at(i)
				status_removed.emit(target_id, status_type)
				return
			i += 1

func tick_status_effects(entity_id: String, delta: float, stats: Dictionary) -> Dictionary:
	"""Tick per status effects (danno over time, etc)"""
	var result = {"damage": 0, "stunned": false, "speed_mult": 1.0}
	
	if not active_status_effects.has(entity_id):
		return result
	
	var i = 0
	while i < active_status_effects[entity_id].size():
		var effect = active_status_effects[entity_id][i]
		effect["remaining"] -= delta
		effect["tick_timer"] += delta
		
		# Tick damage
		var tick_damage = effect.get("tick_damage", 0.0)
		var tick_interval = effect.get("tick_interval", 1.0)
		if tick_damage > 0 and effect["tick_timer"] >= tick_interval:
			effect["tick_timer"] = 0
			var dmg = int(stats.get("max_hp", 100) * tick_damage)
			result["damage"] += dmg
		
		# Stun
		if effect.get("stun_duration", 0) > 0:
			result["stunned"] = true
		
		# Speed reduction
		result["speed_mult"] = min(result["speed_mult"], effect.get("speed_reduction", 1.0))
		
		# Remove expired
		if effect["remaining"] <= 0:
			active_status_effects[entity_id].remove_at(i)
			status_removed.emit(entity_id, effect["type"])
		else:
			i += 1
	
	return result

func get_skill_cooldown_remaining(entity_id: String, skill_id: String) -> float:
	"""Ritorna cooldown rimanente per skill"""
	if skill_cooldowns.has(entity_id) and skill_cooldowns[entity_id].has(skill_id):
		var remaining = skill_cooldowns[entity_id][skill_id] - Time.get_unix_time_from_system()
		return max(0.0, remaining)
	return 0.0

# ============================================================================
# SKILL DEFINITIONS
# ============================================================================

func get_class_skills(character_class: String) -> Array[Dictionary]:
	"""Ritorna skills per classe"""
	match character_class:
		"warrior":
			return [
				{"id": "slash", "name": "Colpo Poderoso", "damage_mult": 2.0, "flat_damage": 20, "cooldown": 3.0, "element": "none", "mp_cost": 10, "description": "Un potente fendente"},
				{"id": "shield_bash", "name": "Colpo di Scudo", "damage_mult": 1.5, "flat_damage": 10, "cooldown": 5.0, "element": "earth", "mp_cost": 15, "status_effects": [{"type": "stun", "duration": 2.0}], "description": "Stordisce il nemico"},
				{"id": "war_cry", "name": "Grido di Guerra", "damage_mult": 0.0, "flat_damage": 0, "cooldown": 30.0, "element": "none", "mp_cost": 20, "self_buff": {"attack_bonus": 20, "duration": 10.0}, "description": "Aumenta ATK del 20%"},
				{"id": "whirlwind", "name": "Mulinello", "damage_mult": 3.0, "flat_damage": 30, "cooldown": 8.0, "element": "wind", "mp_cost": 25, "aoe": true, "description": "Attacco ad area"},
			]
		"mage":
			return [
				{"id": "fireball", "name": "Palla di Fuoco", "damage_mult": 2.5, "flat_damage": 25, "cooldown": 3.0, "element": "fire", "mp_cost": 20, "status_effects": [{"type": "burn", "duration": 5.0}], "description": "Brucia il nemico"},
				{"id": "ice_bolt", "name": "Dardo di Ghiaccio", "damage_mult": 2.0, "flat_damage": 15, "cooldown": 4.0, "element": "water", "mp_cost": 15, "status_effects": [{"type": "freeze", "duration": 3.0}], "description": "Congela il nemico"},
				{"id": "thunder", "name": "Fulmine", "damage_mult": 4.0, "flat_damage": 40, "cooldown": 10.0, "element": "wind", "mp_cost": 30, "aoe": true, "description": "Folore ad area"},
				{"id": "heal", "name": "Guarigione", "damage_mult": 0.0, "flat_damage": 0, "cooldown": 8.0, "element": "light", "mp_cost": 25, "heal": 500, "description": "Cura 500 HP"},
			]
		"archer":
			return [
				{"id": "rapid_shot", "name": "Tiro Rapido", "damage_mult": 1.5, "flat_damage": 10, "cooldown": 2.0, "element": "none", "mp_cost": 8, "description": "Tiro veloce"},
				{"id": "poison_arrow", "name": "Freccia Avvelenata", "damage_mult": 2.0, "flat_damage": 15, "cooldown": 5.0, "element": "dark", "mp_cost": 15, "status_effects": [{"type": "poison", "duration": 6.0}], "description": "Avvelena il nemico"},
				{"id": "explosive_shot", "name": "Freccia Esplosiva", "damage_mult": 3.5, "flat_damage": 35, "cooldown": 8.0, "element": "fire", "mp_cost": 25, "aoe": true, "description": "Danno ad area"},
				{"id": "rain_of_arrows", "name": "Pioggia di Frecce", "damage_mult": 5.0, "flat_damage": 50, "cooldown": 15.0, "element": "wind", "mp_cost": 40, "aoe": true, "description": "Attacco massiccio"},
			]
		"priest":
			return [
				{"id": "holy_burst", "name": "Esplosione Sacra", "damage_mult": 2.0, "flat_damage": 15, "cooldown": 3.0, "element": "light", "mp_cost": 12, "description": "Danno luminoso"},
				{"id": "big_heal", "name": "Guarigione Maggiore", "damage_mult": 0.0, "flat_damage": 0, "cooldown": 5.0, "element": "light", "mp_cost": 30, "heal": 1500, "description": "Cura 1500 HP"},
				{"id": "blessing", "name": "Benedizione", "damage_mult": 0.0, "flat_damage": 0, "cooldown": 25.0, "element": "light", "mp_cost": 20, "self_buff": {"defense_bonus": 30, "duration": 15.0}, "description": "+30% DEF per 15s"},
				{"id": "divine_wrath", "name": "Ira Divina", "damage_mult": 4.5, "flat_damage": 45, "cooldown": 12.0, "element": "light", "mp_cost": 35, "aoe": true, "description": "Furia sacra"},
			]
		_:
			return []

func get_level_skill(character_class: String, level: int) -> Dictionary:
	"""Ritorna skill sbloccata a un certo livello"""
	var unlock_table = {
		"warrior": {1: "slash", 5: "shield_bash", 15: "war_cry", 30: "whirlwind"},
		"mage": {1: "fireball", 5: "ice_bolt", 15: "thunder", 30: "heal"},
		"archer": {1: "rapid_shot", 5: "poison_arrow", 15: "explosive_shot", 30: "rain_of_arrows"},
		"priest": {1: "holy_burst", 5: "big_heal", 15: "blessing", 30: "divine_wrath"},
	}
	
	var class_table = unlock_table.get(character_class, unlock_table["warrior"])
	for unlock_level in class_table.keys():
		if level >= unlock_level:
			var skill_id = class_table[unlock_level]
			var skills = get_class_skills(character_class)
			for skill in skills:
				if skill["id"] == skill_id:
					return skill
	
	return get_class_skills(character_class)[0] if get_class_skills(character_class).size() > 0 else {}

func get_class_base_stats(character_class: String) -> Dictionary:
	"""Ritorna stat base per classe"""
	match character_class:
		"warrior": return {"hp": 150, "mp": 50, "attack": 15, "defense": 10, "magic_attack": 3, "magic_defense": 5, "speed": 100, "crit_rate": 5}
		"mage": return {"hp": 80, "mp": 100, "attack": 5, "defense": 3, "magic_attack": 20, "magic_defense": 10, "speed": 100, "crit_rate": 10}
		"archer": return {"hp": 100, "mp": 70, "attack": 12, "defense": 5, "magic_attack": 8, "magic_defense": 5, "speed": 120, "crit_rate": 15}
		"priest": return {"hp": 100, "mp": 80, "attack": 8, "defense": 7, "magic_attack": 12, "magic_defense": 12, "speed": 100, "crit_rate": 5}
		_: return {"hp": 100, "mp": 50, "attack": 10, "defense": 5, "magic_attack": 5, "magic_defense": 5, "speed": 100, "crit_rate": 5}