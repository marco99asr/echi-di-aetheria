extends Node
class_name MountSystem

# ============================================================================
# MOUNT SYSTEM PRIORITY 7.3 - Cavalcature e viaggi
# ============================================================================

signal mount_summoned(mount_id: String, mount_name: String)
signal mount_dismissed(mount_id: String)
signal mount_level_up(mount_id: String, new_level: int)
signal mount_skill_unlocked(mount_id: String, skill_id: String)
signal mount_speed_changed(mount_id: String, speed: float)

const MOUNTS = {
	"horse": {"name": "Cavallo", "base_speed": 2.0, "level": 1, "max_level": 50, "skills": ["gallop"], "unlock_level": 1},
	"wolf": {"name": "Lupo Bianco", "base_speed": 2.5, "level": 1, "max_level": 60, "skills": ["gallop", "howl"], "unlock_level": 15},
	"tiger": {"name": "Tigre Dorata", "base_speed": 3.0, "level": 1, "max_level": 70, "skills": ["gallop", "pounce"], "unlock_level": 30},
	"dragonet": {"name": "Draghetto", "base_speed": 4.0, "level": 1, "max_level": 100, "skills": ["gallop", "fly", "fire_breath"], "unlock_level": 50},
	"phoenix": {"name": "Fenice", "base_speed": 5.0, "level": 1, "max_level": 120, "skills": ["gallop", "fly", "reborn"], "unlock_level": 75},
}

var owned_mounts: Dictionary = {} # mount_id -> mount_data
var active_mount: String = ""
var mount_exp: Dictionary = {} # mount_id -> exp

func summon_mount(mount_id: String) -> bool:
	if not owner_mounts.has(mount_id): return false
	active_mount = mount_id
	mount_summoned.emit(mount_id, MOUNTS[mount_id]["name"])
	return true

func dismiss_mount() -> void:
	if active_mount.is_empty(): return
	var mid = active_mount
	active_mount = ""
	mount_dismissed.emit(mid)

func add_mount_exp(mount_id: String, amount: int) -> void:
	if not owner_mounts.has(mount_id): return
	mount_exp[mount_id] = mount_exp.get(mount_id, 0) + amount
	var needed = owner_mounts[mount_id]["level"] * 100
	if mount_exp[mount_id] >= needed:
		owner_mounts[mount_id]["level"] += 1
		mount_exp[mount_id] -= needed
		mount_level_up.emit(mount_id, owner_mounts[mount_id]["level"])
		_check_skill_unlock(mount_id)

func _check_skill_unlock(mount_id: String) -> void:
	var mount = owner_mounts.get(mount_id)
	if not mount: return
	var template = MOUNTS.get(mount_id, {})
	for skill_id in template.get("skills", []):
		var unlock_lvl = template.get("unlock_level", 999)
		if mount["level"] >= unlock_lvl and not mount.get("unlocked_skills", []).has(skill_id):
			if not mount.has("unlocked_skills"):
				mount["unlocked_skills"] = []
			mount["unlocked_skills"].append(skill_id)
			mount_skill_unlocked.emit(mount_id, skill_id)

func get_mount_speed() -> float:
	if active_mount.is_empty(): return 1.0
	var mount = owner_mounts.get(active_mount, {})
	var template = MOUNTS.get(active_mount, {})
	var speed = template.get("base_speed", 1.0) * (1.0 + mount.get("level", 1) * 0.01)
	mount_speed_changed.emit(active_mount, speed)
	return speed

func has_mount(mount_id: String) -> bool:
	return owner_mounts.has(mount_id)

func is_mounted() -> bool:
	return not active_mount.is_empty()

func get_mount_info(mount_id: String) -> Dictionary:
	return owner_mounts.get(mount_id, {})

func get_all_mounts() -> Dictionary: return owner_mounts