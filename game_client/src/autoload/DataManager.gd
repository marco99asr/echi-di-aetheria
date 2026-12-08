extends Node
# Autoload singleton DataManager: loads and validates JSON databases from res://data/.
# Intentionally omits class_name to avoid shadowing the Godot Autoload singleton.

const ITEMS_PATH := "res://data/items.json"
const MOBS_PATH := "res://data/mobs.json"
const SKILLS_PATH := "res://data/skills.json"
const UPGRADE_PATH := "res://data/upgrade_table.json"
const NPCS_PATH := "res://data/npcs.json"
const ZONES_PATH := "res://data/zones.json"
const GATES_PATH := "res://data/gates.json"

var items_by_id: Dictionary = {}
var mobs_by_id: Dictionary = {}
var skills_by_id: Dictionary = {}
var upgrade_rules_by_level: Dictionary = {}
var npcs_by_zone_id: Dictionary = {}
var zones_by_id: Dictionary = {}
var gates: Array = []
var max_upgrade_level: int = 9
var blessed_scroll_id: String = "scroll_blessed"
var is_loaded: bool = false

func _ready() -> void:
	reload_all()

func reload_all() -> void:
	items_by_id.clear()
	mobs_by_id.clear()
	skills_by_id.clear()
	upgrade_rules_by_level.clear()
	npcs_by_zone_id.clear()

	_load_items()
	_load_upgrade_table()
	_load_mobs()
	_load_skills()
	_load_npcs()
	_load_zones()
	_load_gates()
	is_loaded = true

func _read_json_dict(res_path: String) -> Dictionary:
	if not FileAccess.file_exists(res_path):
		push_warning("[DataManager] Missing JSON file: " + res_path)
		return {}
	var f := FileAccess.open(res_path, FileAccess.READ)
	if f == null:
		push_warning("[DataManager] Could not open JSON file: " + res_path)
		return {}
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("[DataManager] Root must be a Dictionary in " + res_path)
		return {}
	return parsed

func _load_items() -> void:
	var doc := _read_json_dict(ITEMS_PATH)
	var rows: Array = doc.get("items", [])
	for raw_item in rows:
		if typeof(raw_item) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = raw_item
		var iid := str(item.get("id", ""))
		if iid == "":
			push_warning("[DataManager] Item without id in items.json")
			continue
		var gw := int(item.get("grid_w", 1))
		var gh := int(item.get("grid_h", 1))
		if gw != 1 or gh < 1 or gh > 3:
			push_warning("[DataManager] Invalid grid size for item '%s': %dx%d" % [iid, gw, gh])
		items_by_id[iid] = item

func _load_upgrade_table() -> void:
	var doc := _read_json_dict(UPGRADE_PATH)
	max_upgrade_level = int(doc.get("max_level", 9))
	blessed_scroll_id = str(doc.get("blessed_scroll_id", "scroll_blessed"))
	var rules: Array = doc.get("rules", [])
	for raw_rule in rules:
		if typeof(raw_rule) != TYPE_DICTIONARY:
			continue
		var rule: Dictionary = raw_rule
		var from_lvl := int(rule.get("from_level", -1))
		if from_lvl < 0:
			continue
		for mat_req in rule.get("materials", []):
			if typeof(mat_req) == TYPE_DICTIONARY:
				var req_id := str(mat_req.get("item_id", ""))
				if req_id != "" and not items_by_id.has(req_id):
					push_warning("[DataManager] Upgrade rule +%d references unknown material '%s'" % [from_lvl, req_id])
		upgrade_rules_by_level[from_lvl] = rule

func _load_mobs() -> void:
	var doc := _read_json_dict(MOBS_PATH)
	var rows: Array = doc.get("mobs", [])
	for raw_mob in rows:
		if typeof(raw_mob) != TYPE_DICTIONARY:
			continue
		var mob: Dictionary = raw_mob
		var mid := str(mob.get("id", ""))
		if mid == "":
			continue
		for loot_entry in mob.get("loot_table", []):
			if typeof(loot_entry) == TYPE_DICTIONARY:
				var drop_id := str(loot_entry.get("item_id", ""))
				if drop_id != "" and not items_by_id.has(drop_id):
					push_warning("[DataManager] Mob '%s' loot references unknown item '%s'" % [mid, drop_id])
		mobs_by_id[mid] = mob

func _load_skills() -> void:
	var doc := _read_json_dict(SKILLS_PATH)
	var rows: Array = doc.get("skills", [])
	for raw_skill in rows:
		if typeof(raw_skill) != TYPE_DICTIONARY:
			continue
		var skill: Dictionary = raw_skill
		var sid := str(skill.get("id", ""))
		if sid != "":
			skills_by_id[sid] = skill

func _load_npcs() -> void:
	var doc := _read_json_dict(NPCS_PATH)
	var rows: Array = doc.get("npcs", [])
	for raw_npc in rows:
		if typeof(raw_npc) != TYPE_DICTIONARY:
			continue
		var npc: Dictionary = raw_npc
		var zone_id := str(npc.get("zoneId", ""))
		if zone_id == "":
			continue
		if not npcs_by_zone_id.has(zone_id):
			npcs_by_zone_id[zone_id] = []
		(npcs_by_zone_id[zone_id] as Array).append(npc)

func get_npcs_for_zone(zone_id: String) -> Array:
	var result: Array = []
	if npcs_by_zone_id.has(zone_id):
		result = (npcs_by_zone_id[zone_id] as Array).duplicate()
	return result

func _load_zones() -> void:
	var doc := _read_json_dict(ZONES_PATH)
	for raw_zone in doc.get("zones", []):
		if typeof(raw_zone) != TYPE_DICTIONARY:
			continue
		var zone: Dictionary = raw_zone
		var zid := str(zone.get("id", ""))
		if zid == "":
			continue
		zones_by_id[zid] = zone

func get_travel_stones(zone_id: String) -> Array:
	var zone: Dictionary = zones_by_id.get(zone_id, {})
	var stones: Array = zone.get("travelStones", [])
	return stones

func _load_gates() -> void:
	gates.clear()
	var doc := _read_json_dict(GATES_PATH)
	for raw_gate in doc.get("gates", []):
		if typeof(raw_gate) != TYPE_DICTIONARY:
			continue
		gates.append(raw_gate)

func get_gates_for_zone(zone_id: String) -> Array:
	var result: Array = []
	for raw_gate in gates:
		if typeof(raw_gate) != TYPE_DICTIONARY:
			continue
		if str((raw_gate as Dictionary).get("biomeTag", "")) == zone_id:
			result.append(raw_gate)
	return result

func get_item(item_id: String) -> Dictionary:
	return items_by_id.get(item_id, {})

func get_mob(mob_id: String) -> Dictionary:
	return mobs_by_id.get(mob_id, {})

func get_skill(skill_id: String) -> Dictionary:
	return skills_by_id.get(skill_id, {})

func get_skills_for_class(class_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for sid in skills_by_id.keys():
		var skill: Dictionary = skills_by_id[sid]
		if str(skill.get("class_id", "")) == class_id:
			result.append(skill)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("slot", 99)) < int(b.get("slot", 99))
	)
	return result

func get_upgrade_rule(from_level: int) -> Dictionary:
	return upgrade_rules_by_level.get(from_level, {})

func get_max_upgrade_level() -> int:
	return max_upgrade_level

func get_blessed_scroll_id() -> String:
	return blessed_scroll_id

func get_all_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in items_by_id.keys():
		out.append(items_by_id[k])
	return out

func get_all_mobs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in mobs_by_id.keys():
		out.append(mobs_by_id[k])
	return out
