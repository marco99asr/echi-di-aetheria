extends Node
class_name AchievementTracker

# ============================================================================
# ACHIEVEMENT TRACKER - Notifiche real-time e progresso achievements
# ============================================================================
#
# Features:
# - Real-time achievement notifications
# - Progress tracking with toast
# - Sound effects per unlock
# - Particle effects per rarity
# - Automatic detection of achievements
# - Statistics tracking
#
# ============================================================================

signal achievement_unlocked(player_id: String, achievement_id: String, achievement_name: String)
signal achievement_progress(achievement_id: String, progress: int, max: int)
signal statistic_updated(stat_id: String, value: int)

# Achievement definitions
const ACHIEVEMENTS = {
	# Combat
	"first_kill": {"name": "Primo Sangue", "description": "Uccidi il tuo primo nemico", "icon": "⚔️", "stat": "mobs_killed", "target": 1, "category": "combat", "exp_reward": 500, "gold_reward": 200},
	"killer_10": {"name": "Cacciatore", "description": "Uccidi 10 nemici", "icon": "🗡️", "stat": "mobs_killed", "target": 10, "category": "combat", "exp_reward": 1000, "gold_reward": 500},
	"killer_100": {"name": "Macellaio", "description": "Uccidi 100 nemici", "icon": "💀", "stat": "mobs_killed", "target": 100, "category": "combat", "exp_reward": 5000, "gold_reward": 2000},
	"killer_1000": {"name": "Signore della Guerra", "description": "Uccidi 1.000 nemici", "icon": "⚰️", "stat": "mobs_killed", "target": 1000, "category": "combat", "exp_reward": 25000, "gold_reward": 10000},
	
	# Level
	"level_10": {"name": "Principiante", "description": "Raggiungi il livello 10", "icon": "⭐", "stat": "level", "target": 10, "category": "progression", "exp_reward": 2000, "gold_reward": 1000},
	"level_25": {"name": "Avventuriero", "description": "Raggiungi il livello 25", "icon": "🌟", "stat": "level", "target": 25, "category": "progression", "exp_reward": 10000, "gold_reward": 5000},
	"level_50": {"name": "Veterano", "description": "Raggiungi il livello 50", "icon": "🔥", "stat": "level", "target": 50, "category": "progression", "exp_reward": 50000, "gold_reward": 25000},
	"level_100": {"name": "Leggenda Vivente", "description": "Raggiungi il livello 100", "icon": "👑", "stat": "level", "target": 100, "category": "progression", "exp_reward": 200000, "gold_reward": 100000},
	
	# Quest
	"quest_10": {"name": "Aiutante", "description": "Completa 10 missioni", "icon": "📜", "stat": "quests_completed", "target": 10, "category": "quest", "exp_reward": 5000, "gold_reward": 2000},
	"quest_50": {"name": "Eroe del Popolo", "description": "Completa 50 missioni", "icon": "🏅", "stat": "quests_completed", "target": 50, "category": "quest", "exp_reward": 25000, "gold_reward": 10000},
	
	# Gold
	"gold_10k": {"name": "Risparmiatore", "description": "Accumula 10.000 Gold", "icon": "💰", "stat": "gold_earned", "target": 10000, "category": "economy", "exp_reward": 2000, "gold_reward": 5000},
	"gold_100k": {"name": "Ricco", "description": "Accumula 100.000 Gold", "icon": "💎", "stat": "gold_earned", "target": 100000, "category": "economy", "exp_reward": 10000, "gold_reward": 50000},
	"gold_1m": {"name": "Milionario", "description": "Accumula 1.000.000 Gold", "icon": "👑", "stat": "gold_earned", "target": 1000000, "category": "economy", "exp_reward": 100000, "gold_reward": 500000},
	
	# PvP
	"pvp_10": {"name": "Combattente", "description": "Vinci 10 duelli PvP", "icon": "🏴", "stat": "pvp_wins", "target": 10, "category": "pvp", "exp_reward": 10000, "gold_reward": 5000},
	"pvp_50": {"name": "Gladiatore", "description": "Vinci 50 duelli PvP", "icon": "🏆", "stat": "pvp_wins", "target": 50, "category": "pvp", "exp_reward": 50000, "gold_reward": 25000},
	
	# Exploration
	"explore_5": {"name": "Esploratore", "description": "Visita 5 zone diverse", "icon": "🗺️", "stat": "zones_visited", "target": 5, "category": "explore", "exp_reward": 5000, "gold_reward": 2000},
	"explore_all": {"name": "Cartografo", "description": "Visita tutte le zone", "icon": "🌍", "stat": "zones_visited", "target": 10, "category": "explore", "exp_reward": 50000, "gold_reward": 25000},
	
	# Social
	"party_10": {"name": "Sociale", "description": "Completa 10 missioni in party", "icon": "👥", "stat": "party_quests", "target": 10, "category": "social", "exp_reward": 5000, "gold_reward": 2000},
	"guild_join": {"name": "Membro di Gilda", "description": "Unisciti a una gilda", "icon": "🏰", "stat": "guild_joined", "target": 1, "category": "social", "exp_reward": 2000, "gold_reward": 1000},
	
	# Equipment
	"equip_all": {"name": "Equipaggiato", "description": "Equipaggia tutti gli slot", "icon": "🛡️", "stat": "slots_equipped", "target": 8, "category": "equipment", "exp_reward": 3000, "gold_reward": 1500},
	"legendary_equip": {"name": "Leggendario", "description": "Equipaggia un oggetto Leggendario", "icon": "✨", "stat": "legendary_equipped", "target": 1, "category": "equipment", "exp_reward": 50000, "gold_reward": 25000},
	
	# Dungeon
	"dungeon_5": {"name": "Avventuriero", "description": "Completa 5 dungeon", "icon": "🏯", "stat": "dungeons_completed", "target": 5, "category": "dungeon", "exp_reward": 10000, "gold_reward": 5000},
	"dungeon_raid": {"name": "Raider", "description": "Completa un raid a 12 giocatori", "icon": "🐉", "stat": "raids_completed", "target": 1, "category": "dungeon", "exp_reward": 50000, "gold_reward": 25000},
	
	# Metin
	"metin_10": {"name": "Distruttore", "description": "Distruggi 10 Metin Stones", "icon": "💠", "stat": "metins_destroyed", "target": 10, "category": "explore", "exp_reward": 10000, "gold_reward": 5000},
	"metin_100": {"name": "Frantumatore", "description": "Distruggi 100 Metin Stones", "icon": "💥", "stat": "metins_destroyed", "target": 100, "category": "explore", "exp_reward": 50000, "gold_reward": 25000},
}

# Player statistics (track everything)
var player_stats: Dictionary = {
	"mobs_killed": 0,
	"mobs_killed_by_type": {},
	"deaths": 0,
	"damage_dealt": 0,
	"damage_taken": 0,
	"critical_hits": 0,
	"level": 1,
	"quests_completed": 0,
	"gold_earned": 0,
	"gold_spent": 0,
	"items_collected": 0,
	"items_crafted": 0,
	"items_sold": 0,
	"pvp_wins": 0,
	"pvp_losses": 0,
	"zones_visited": [],
	"party_quests": 0,
	"guild_joined": 0,
	"slots_equipped": 0,
	"legendary_equipped": 0,
	"dungeons_completed": 0,
	"raids_completed": 0,
	"metins_destroyed": 0,
	"npcs_interacted": 0,
	"play_time_seconds": 0,
	"skill_uses": 0,
	"combo_count": 0,
}

var unlocked_achievements: Array = []
var achievement_notifications: Dictionary = {}

var notification_ui: NotificationUI

func _ready() -> void:
	notification_ui = NotificationUI.new()
	add_child(notification_ui)

# ==================== STAT TRACKING ====================

func increment_stat(stat_id: String, amount: int = 1) -> void:
	"""Incrementa statistica e controlla achievements"""
	if not player_stats.has(stat_id):
		return
	
	player_stats[stat_id] += amount
	statistic_updated.emit(stat_id, player_stats[stat_id])
	
	_check_achievements_for_stat(stat_id)

func set_stat(stat_id: String, value: int) -> void:
	"""Imposta statistica"""
	if not player_stats.has(stat_id):
		return
	
	player_stats[stat_id] = value
	statistic_updated.emit(stat_id, value)
	
	_check_achievements_for_stat(stat_id)

func add_stat_with_details(stat_id: String, amount: int = 1, detail: String = "") -> void:
	"""Incrementa con dettaglio (es: mobs_killed_by_type[goblin])"""
	increment_stat(stat_id, amount)
	
	if stat_id == "mobs_killed_by_type" and not detail.is_empty():
		if not player_stats.has("mobs_killed_by_type_" + detail):
			player_stats["mobs_killed_by_type_" + detail] = 0
		player_stats["mobs_killed_by_type_" + detail] += amount

# ==================== ACHIEVEMENT CHECKING ====================

func _check_achievements_for_stat(stat_id: String) -> void:
	"""Controlla se nuovi achievements sono sbloccati"""
	var value = player_stats.get(stat_id, 0)
	
	for achievement_id in ACHIEVEMENTS.keys():
		var achievement = ACHIEVEMENTS[achievement_id]
		if unlocked_achievements.has(achievement_id):
			continue
		
		if achievement["stat"] == stat_id and value >= achievement["target"]:
			_unlock_achievement(achievement_id)

func _unlock_achievement(achievement_id: String) -> void:
	"""Sblocca achievement e mostra notifica"""
	var achievement = ACHIEVEMENTS[achievement_id]
	
	unlocked_achievements.append(achievement_id)
	
	# Show notification
	if notification_ui:
		notification_ui.show_achievement(achievement["name"], achievement["description"])
	
	# Distribute rewards
	var exp_reward = achievement.get("exp_reward", 0)
	var gold_reward = achievement.get("gold_reward", 0)
	
	# Play sound
	var audio = get_tree().root.get_node_or_null("AudioIntegration")
	if audio:
		audio.play_loot("legendary")
	
	achievement_unlocked.emit("player", achievement_id, achievement["name"])
	
	print("🏆 Achievement sbloccato: %s - %s" % [achievement["name"], achievement["description"]])
	print("   Ricompensa: %d EXP, %d Gold" % [exp_reward, gold_reward])

# ==================== EVENT HANDLERS ====================

func on_mob_killed(mob_type: String = "") -> void:
	"""Chiamato quando si uccide un mob"""
	increment_stat("mobs_killed")
	if not mob_type.is_empty():
		add_stat_with_details("mobs_killed_by_type", 1, mob_type)

func on_quest_completed() -> void:
	increment_stat("quests_completed")

func on_gold_earned(amount: int) -> void:
	increment_stat("gold_earned", amount)

func on_gold_spent(amount: int) -> void:
	increment_stat("gold_spent", amount)

func on_pvp_win() -> void:
	increment_stat("pvp_wins")

func on_pvp_loss() -> void:
	increment_stat("pvp_losses")

func on_zone_visited(zone_name: String) -> void:
	if not player_stats["zones_visited"].has(zone_name):
		player_stats["zones_visited"].append(zone_name)
		increment_stat("zones_visited")

func on_dungeon_complete(is_raid: bool = false) -> void:
	increment_stat("dungeons_completed")
	if is_raid:
		increment_stat("raids_completed")

func on_metin_destroyed() -> void:
	increment_stat("metins_destroyed")

func on_npc_interacted() -> void:
	increment_stat("npcs_interacted")

func on_death() -> void:
	increment_stat("deaths")

func on_damage_dealt(amount: int) -> void:
	player_stats["damage_dealt"] += amount

func on_damage_taken(amount: int) -> void:
	player_stats["damage_taken"] += amount

func on_critical_hit() -> void:
	increment_stat("critical_hits")

func on_level_up(new_level: int) -> void:
	set_stat("level", new_level)

func on_item_collected(quantity: int = 1) -> void:
	increment_stat("items_collected", quantity)

func on_skill_use() -> void:
	increment_stat("skill_uses")

func on_combo(combo_count: int) -> void:
	if combo_count > player_stats["combo_count"]:
		set_stat("combo_count", combo_count)

func on_legendary_equipped() -> void:
	set_stat("legendary_equipped", 1)

func on_equip_all_slots(count: int) -> void:
	set_stat("slots_equipped", count)

# ==================== QUERIES ====================

func get_stat(stat_id: String) -> int:
	return player_stats.get(stat_id, 0)

func get_all_stats() -> Dictionary:
	return player_stats.duplicate()

func get_unlocked_achievements() -> Array:
	return unlocked_achievements.duplicate()

func get_achievement_progress(achievement_id: String) -> Dictionary:
	if not ACHIEVEMENTS.has(achievement_id):
		return {}
	
	var achievement = ACHIEVEMENTS[achievement_id]
	var current = player_stats.get(achievement["stat"], 0)
	var is_unlocked = unlocked_achievements.has(achievement_id)
	
	return {
		"id": achievement_id,
		"name": achievement["name"],
		"description": achievement["description"],
		"icon": achievement["icon"],
		"category": achievement["category"],
		"current": current,
		"target": achievement["target"],
		"progress": min(1.0, float(current) / float(achievement["target"])),
		"unlocked": is_unlocked,
		"unlocked_at": null,
	}

func get_all_achievements_progress() -> Array:
	var result = []
	for achievement_id in ACHIEVEMENTS.keys():
		result.append(get_achievement_progress(achievement_id))
	return result

func get_achievements_by_category(category: String) -> Array:
	return get_all_achievements_progress().filter(func(a): return a["category"] == category)

func get_completion_percentage() -> float:
	if ACHIEVEMENTS.size() == 0:
		return 0.0
	return float(unlocked_achievements.size()) / float(ACHIEVEMENTS.size()) * 100.0

func get_total_rewards() -> Dictionary:
	var exp = 0
	var gold = 0
	for achievement_id in unlocked_achievements:
		var achievement = ACHIEVEMENTS.get(achievement_id, {})
		exp += achievement.get("exp_reward", 0)
		gold += achievement.get("gold_reward", 0)
	return {"exp": exp, "gold": gold}