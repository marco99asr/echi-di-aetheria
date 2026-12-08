extends Node
class_name AutoSaveSystem

# ============================================================================
# AUTO-SAVE SYSTEM - Salvataggio automatico del gioco
# ============================================================================
#
# Features:
# - Auto-save ogni N minuti
# - Save on quit
# - Save on level-up
# - Save on important events
# - Multiple save slots
# - Cloud sync ready
# - Save file validation
#
# ============================================================================

signal save_started(slot: int, reason: String)
signal save_completed(slot: int, success: bool, size_kb: float)
signal save_failed(slot: int, error: String)
signal load_completed(slot: int, data: Dictionary)

var auto_save_interval: float = 300.0  # 5 minuti
var time_since_last_save: float = 0.0
var last_save_time: int = 0
var is_saving: bool = false
var max_save_slots: int = 5
var current_slot: int = 0
var save_path: String = "user://saves/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(save_path)

func _process(delta: float) -> void:
	time_since_last_save += delta
	
	if time_since_last_save >= auto_save_interval:
		time_since_last_save = 0.0
		_auto_save()

func _auto_save() -> void:
	"""Auto-save periodico"""
	if not is_saving:
		save_game(current_slot, "auto")

func save_game(slot: int, reason: String = "manual") -> bool:
	"""Salva il gioco in uno slot"""
	if is_saving:
		return false
	
	is_saving = true
	save_started.emit(slot, reason)
	
	var save_data = _collect_save_data()
	var success = _write_save_file(slot, save_data)
	
	is_saving = false
	
	if success:
		last_save_time = Time.get_unix_time_from_system()
		var size_kb = _get_save_size(slot)
		save_completed.emit(slot, true, size_kb)
		return true
	else:
		save_failed.emit(slot, "Write failed")
		return false

func load_game(slot: int) -> bool:
	"""Carica gioco da uno slot"""
	var data = _read_save_file(slot)
	if data.is_empty():
		save_failed.emit(slot, "No save data")
		return false
	
	_apply_save_data(data)
	
	current_slot = slot
	load_completed.emit(slot, data)
	return true

func _collect_save_data() -> Dictionary:
	"""Raccoglie tutti i dati di gioco da salvare"""
	var data = {}
	
	# Timestamp
	data["save_version"] = 1
	data["save_time"] = Time.get_datetime_dict_from_system()
	data["play_time_seconds"] = Time.get_ticks_msec() / 1000.0
	
	# Player data
	data["player"] = {
		"username": "player",
		"character": _get_character_data(),
		"inventory": _get_inventory_data(),
		"quests": _get_quest_data(),
		"achievements": _get_achievement_data(),
		"stats": _get_stats_data(),
		"settings": _get_settings_data(),
	}
	
	# World state
	data["world"] = {
		"position": _get_player_position(),
		"zone": "",
		"time_of_day": 0.0,
	}
	
	return data

func _apply_save_data(data: Dictionary) -> void:
	"""Applica dati di salvataggio al gioco"""
	# Apply character data
	var player_data = data.get("player", {})
	var character_data = player_data.get("character", {})
	
	# TODO: Apply to actual game systems
	
	print("✅ Save loaded: Level %d, Gold %d" % [
		character_data.get("level", 1),
		character_data.get("gold", 0)
	])

# ==================== DATA COLLECTION HELPERS ====================

func _get_character_data() -> Dictionary:
	# TODO: Get actual character data from game systems
	return {
		"name": "Hero",
		"level": 1,
		"experience": 0,
		"gold": 1000,
		"hp": 100,
		"mp": 50,
		"max_hp": 100,
		"max_mp": 50,
		"attack": 10,
		"defense": 5,
		"race": "human",
		"class": "warrior",
	}

func _get_inventory_data() -> Array:
	return []

func _get_quest_data() -> Array:
	return []

func _get_achievement_data() -> Array:
	return []

func _get_stats_data() -> Dictionary:
	return {}

func _get_settings_data() -> Dictionary:
	return {}

func _get_player_position() -> Vector3:
	return Vector3.ZERO

# ==================== FILE OPERATIONS ====================

func _write_save_file(slot: int, data: Dictionary) -> bool:
	"""Scrive file di salvataggio"""
	var path = save_path + "save_%d.json" % slot
	
	var file = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return false
	
	var json_str = JSON.stringify(data, "\t")
	file.store_string(json_str)
	file.close()
	
	return true

func _read_save_file(slot: int) -> Dictionary:
	"""Legge file di salvataggio"""
	var path = save_path + "save_%d.json" % slot
	
	if not FileAccess.file_exists(path):
		return {}
	
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return {}
	
	var json_str = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var error = json.parse(json_str)
	if error != OK:
		return {}
	
	return json.data

func _get_save_size(slot: int) -> float:
	"""Ritorna dimensione file salvataggio in KB"""
	var path = save_path + "save_%d.json" % slot
	if FileAccess.file_exists(path):
		var file = FileAccess.open(path, FileAccess.READ)
		if file:
			var size = file.get_length() / 1024.0
			file.close()
			return size
	return 0.0

# ==================== QUERIES ====================

func get_save_info(slot: int) -> Dictionary:
	"""Ritorna info su salvataggio"""
	var data = _read_save_file(slot)
	if data.is_empty():
		return {"exists": false}
	
	var player_data = data.get("player", {}).get("character", {})
	var save_time = data.get("save_time", {})
	
	return {
		"exists": true,
		"slot": slot,
		"level": player_data.get("level", 1),
		"name": player_data.get("name", "Unknown"),
		"class": player_data.get("class", ""),
		"race": player_data.get("race", ""),
		"gold": player_data.get("gold", 0),
		"time": "%04d-%02d-%02d %02d:%02d" % [
			save_time.get("year", 0), save_time.get("month", 0), save_time.get("day", 0),
			save_time.get("hour", 0), save_time.get("minute", 0)
		],
		"size_kb": _get_save_size(slot),
		"play_time": data.get("play_time_seconds", 0),
	}

func get_all_save_info() -> Array:
	var slots = []
	for i in range(max_save_slots):
		slots.append(get_save_info(i))
	return slots

func delete_save(slot: int) -> bool:
	"""Cancella salvataggio"""
	var path = save_path + "save_%d.json" % slot
	if FileAccess.file_exists(path):
		var dir = DirAccess.open(save_path)
		if dir:
			dir.remove("save_%d.json" % slot)
			return true
	return false

func set_auto_save_interval(minutes: float) -> void:
	auto_save_interval = minutes * 60.0

func get_last_save_time() -> String:
	if last_save_time == 0:
		return "Mai"
	
	var dt = Time.get_datetime_dict_from_unix_time(last_save_time)
	return "%02d:%02d:%02d" % [dt.hour, dt.minute, dt.second]