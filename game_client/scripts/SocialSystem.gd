extends Node
class_name SocialSystem

# ============================================================================
# SOCIAL SYSTEM PRIORITY 6 - Friends, party finder, whisper, guild wars
# ============================================================================

signal friend_added(friend_id: String, friend_name: String)
signal friend_removed(friend_id: String)
signal friend_online(friend_id: String)
signal friend_offline(friend_id: String)
signal friend_request_received(from_id: String, from_name: String)
signal whisper_received(from: String, message: String)
signal party_finder_match(finder_id: String, party_id: String)
signal guild_war_started(guild_id_1: String, guild_id_2: String)
signal guild_war_ended(winner: String, loser: String, score: Dictionary)

var friends: Dictionary = {} # id -> {name, level, class, online}
var blocked_players: Array = []
var friend_requests: Array = []
var guild_wars: Dictionary = {} # war_id -> {guild1, guild2, score1, score2, end_time}
var party_finder_entries: Array = []

func add_friend(friend_id: String, friend_name: String) -> bool:
	if friend_id in friends: return false
	friends[friend_id] = {"name": friend_name, "level": 1, "class": "", "online": false}
	friend_added.emit(friend_id, friend_name)
	return true

func remove_friend(friend_id: String) -> void:
	friends.erase(friend_id)
	friend_removed.emit(friend_id)

func block_player(player_id: String) -> void:
	if not player_id in blocked_players:
		blocked_players.append(player_id)

func unblock_player(player_id: String) -> void:
	blocked_players.erase(player_id)

func is_blocked(player_id: String) -> bool:
	return player_id in blocked_players

func set_friend_online(friend_id: String, online: bool) -> void:
	if friend_id in friends:
		friends[friend_id]["online"] = online
		if online: friend_online.emit(friend_id)
		else: friend_offline.emit(friend_id)

func send_whisper(from: String, to: String, message: String) -> void:
	if not is_blocked(to):
		whisper_received.emit(from, message)

func join_party_finder(entry: Dictionary) -> void:
	entry["joined_at"] = Time.get_unix_time_from_system()
	party_finder_entries.append(entry)

func leave_party_finder(player_id: String) -> void:
	party_finder_entries = party_finder_entries.filter(func(e): return e.get("player_id") != player_id)

func find_party_match(player_data: Dictionary) -> Dictionary:
	for entry in party_finder_entries:
		if entry.get("player_id") != player_data.get("player_id"):
			var match_score = _calculate_match_score(player_data, entry)
			if match_score > 0.7:
				party_finder_match.emit(player_data.get("player_id"), entry.get("party_id"))
				return entry
	return {}

func _calculate_match_score(a: Dictionary, b: Dictionary) -> float:
	var score = 0.0
	if a.get("level_range", [1, 100]) == b.get("level_range", [1, 100]): score += 0.3
	if a.get("dungeon") == b.get("dungeon"): score += 0.3
	if a.get("role") != b.get("role"): score += 0.2
	return score

func start_guild_war(guild_1: String, guild_2: String, duration: float = 3600.0) -> String:
	var war_id = "war_%s_vs_%s" % [guild_1, guild_2]
	guild_wars[war_id] = {
		"guild1": guild_1, "guild2": guild_2,
		"score1": 0, "score2": 0,
		"start_time": Time.get_unix_time_from_system(),
		"end_time": Time.get_unix_time_from_system() + duration
	}
	guild_war_started.emit(guild_1, guild_2)
	return war_id

func add_guild_war_score(war_id: String, guild: String, points: int = 1) -> void:
	if war_id in guild_wars:
		if guild_wars[war_id]["guild1"] == guild:
			guild_wars[war_id]["score1"] += points
		else:
			guild_wars[war_id]["score2"] += points
		_check_guild_war_end(war_id)

func _check_guild_war_end(war_id: String) -> void:
	var war = guild_wars.get(war_id)
	if not war: return
	if Time.get_unix_time_from_system() >= war["end_time"] or war["score1"] >= 100 or war["score2"] >= 100:
		var winner = war["guild1"] if war["score1"] > war["score2"] else war["guild2"]
		var loser = war["guild2"] if war["score1"] > war["score2"] else war["guild1"]
		guild_war_ended.emit(winner, loser, war)
		guild_wars.erase(war_id)

func get_friends() -> Dictionary: return friends
func get_friend_requests() -> Array: return friend_requests
func get_blocked() -> Array: return blocked_players
func get_active_wars() -> Dictionary: return guild_wars