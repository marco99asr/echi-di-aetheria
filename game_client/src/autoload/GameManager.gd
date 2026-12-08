extends Node
# Autoload singleton GameManager: manages active character profile, stats,
# level progression, buffs, Yang currency, and regeneration.

signal stats_changed(stats: Dictionary)
signal vitals_changed(hp: int, max_hp: int, mp: int, max_mp: int)
signal exp_changed(exp: int, exp_required: int, level: int)
signal leveled_up(new_level: int, stat_points_gained: int)
signal yang_changed(new_yang: int)
signal buff_updated(buff_id: String, remaining_sec: float, bonus_data: Dictionary)
signal system_message(text: String, severity: String)

const STAT_CAP := 90
const STAT_POINTS_PER_LEVEL := 3
const REGEN_COMBAT_DELAY_SEC := 5.0
const HP_REGEN_PER_SEC := 8.0
const MP_REGEN_PER_SEC := 5.0

const CLASS_ARCHETYPES := {
	"warrior": {
		"name": "Guerriero",
		"vit": 4,
		"intel": 3,
		"str": 6,
		"dex": 3,
		"base_hp": 760,
		"base_mp": 220
	},
	"sura": {
		"name": "Sura",
		"vit": 3,
		"intel": 5,
		"str": 5,
		"dex": 3,
		"base_hp": 690,
		"base_mp": 310
	},
	"ninja": {
		"name": "Ninja",
		"vit": 3,
		"intel": 3,
		"str": 4,
		"dex": 6,
		"base_hp": 660,
		"base_mp": 240
	},
	"shaman": {
		"name": "Shamano",
		"vit": 4,
		"intel": 6,
		"str": 3,
		"dex": 3,
		"base_hp": 680,
		"base_mp": 360
	}
}

var class_id: String = "warrior"
var player_name: String = "Guerriero"
var level: int = 1
var exp: int = 0
var stat_points: int = 0

var vit: int = 4
var intel: int = 3
var str_stat: int = 6
var dex: int = 3

var hp: int = 760
var max_hp: int = 760
var mp: int = 220
var max_mp: int = 220
var yang: int = 1500
var is_dead: bool = false

# buff_id -> { remaining_sec: float, bonuses: Dictionary }
var active_buffs: Dictionary = {}
var derived_stats: Dictionary = {}

var _time_since_combat: float = 10.0
var _hp_regen_carry: float = 0.0
var _mp_regen_carry: float = 0.0

func _ready() -> void:
	init_character("warrior", "Eroe di Solaris")

func init_character(new_class_id: String, new_name: String) -> void:
	class_id = new_class_id if CLASS_ARCHETYPES.has(new_class_id) else "warrior"
	player_name = new_name
	var arch: Dictionary = CLASS_ARCHETYPES[class_id]
	level = 1
	exp = 0
	stat_points = 0
	vit = int(arch.get("vit", 4))
	intel = int(arch.get("intel", 3))
	str_stat = int(arch.get("str", 6))
	dex = int(arch.get("dex", 3))
	yang = 1500
	is_dead = false
	active_buffs.clear()
	recalculate_stats(true)

# Allineamento autoritativo del profilo dal Zone Server (WELCOME / STATS_UPDATED / LEVEL_UP).
func apply_server_profile(payload: Dictionary) -> void:
	var cls := str(payload.get("classId", ""))
	if CLASS_ARCHETYPES.has(cls):
		class_id = cls
	level = maxi(1, int(payload.get("level", payload.get("newLevel", level))))
	exp = maxi(0, int(payload.get("xp", exp)))
	var sp_raw: Variant = payload.get("statPoints", payload.get("statPointsAvailable", stat_points))
	stat_points = maxi(0, int(sp_raw))
	vit = int(payload.get("vit", vit))
	intel = int(payload.get("intel", intel))
	str_stat = int(payload.get("str", str_stat))
	dex = int(payload.get("dex", dex))
	max_hp = maxi(1, int(payload.get("maxHp", max_hp)))
	max_mp = maxi(1, int(payload.get("maxMp", max_mp)))
	hp = clampi(int(payload.get("hp", hp)), 0, max_hp)
	mp = clampi(int(payload.get("mp", mp)), 0, max_mp)
	yang = maxi(0, int(payload.get("yang", yang)))
	recalculate_stats(false)
	emit_signal("stats_changed", get_combat_stats())
	emit_signal("vitals_changed", hp, max_hp, mp, max_mp)
	emit_signal("exp_changed", exp, get_exp_required(), level)
	emit_signal("yang_changed", yang)

func get_exp_required(lvl: int = -1) -> int:
	var target_lvl := level if lvl < 1 else lvl
	return int(floor(300.0 * pow(float(target_lvl), 1.55)))

func recalculate_stats(refill_vitals: bool = false) -> void:
	var arch: Dictionary = CLASS_ARCHETYPES.get(class_id, CLASS_ARCHETYPES["warrior"])
	var eq_bonuses := {}
	if InventoryManager != null and InventoryManager.has_method("get_total_equipment_bonuses"):
		eq_bonuses = InventoryManager.get_total_equipment_bonuses()

	var eff_vit := vit + int(eq_bonuses.get("vit", 0))
	var eff_int := intel + int(eq_bonuses.get("int", 0))
	var eff_str := str_stat + int(eq_bonuses.get("str", 0))
	var eff_dex := dex + int(eq_bonuses.get("dex", 0))

	var buff_atk := 0.0
	var buff_def := 0.0
	var buff_mag_atk := 0.0
	var buff_speed := 0.0
	var knockback_immune := false
	for bid in active_buffs.keys():
		var b_entry: Dictionary = active_buffs[bid]
		var bonuses: Dictionary = b_entry.get("bonuses", {})
		buff_atk += float(bonuses.get("phys_atk_flat", 0.0)) + float(bonuses.get("phys_atk_str_ratio", 0.0)) * float(eff_str)
		buff_def += float(bonuses.get("phys_def_flat", 0.0))
		buff_mag_atk += float(bonuses.get("mag_atk_flat", 0.0))
		buff_speed += float(bonuses.get("attack_speed_flat", 0.0))
		if bool(bonuses.get("knockback_immune", false)):
			knockback_immune = true

	var prev_max_hp := max_hp
	var prev_max_mp := max_mp
	max_hp = int(arch.get("base_hp", 760)) + (level - 1) * 38 + eff_vit * 40 + int(eq_bonuses.get("hp", 0))
	max_mp = int(arch.get("base_mp", 220)) + (level - 1) * 18 + eff_int * 20 + int(eq_bonuses.get("mp", 0))

	if refill_vitals:
		hp = max_hp
		mp = max_mp
	else:
		if max_hp > prev_max_hp:
			hp += (max_hp - prev_max_hp)
		if max_mp > prev_max_mp:
			mp += (max_mp - prev_max_mp)
		hp = clampi(hp, 0, max_hp)
		mp = clampi(mp, 0, max_mp)

	var weapon_atk_min := float(eq_bonuses.get("weapon_atk_min", 0.0))
	var weapon_atk_max := float(eq_bonuses.get("weapon_atk_max", 0.0))
	var weapon_mag_min := float(eq_bonuses.get("weapon_mag_atk_min", 0.0))
	var weapon_mag_max := float(eq_bonuses.get("weapon_mag_atk_max", 0.0))
	var armor_def := float(eq_bonuses.get("armor_def", 0.0))

	var base_phys := 2.0 * float(level) + 2.0 * float(eff_str) + 0.6 * float(eff_dex) + buff_atk
	var base_mag := 2.0 * float(level) + 2.4 * float(eff_int) + 0.4 * float(eff_dex) + buff_mag_atk

	derived_stats = {
		"class_id": class_id,
		"class_name": str(arch.get("name", "Guerriero")),
		"level": level,
		"vit": eff_vit,
		"int": eff_int,
		"str": eff_str,
		"dex": eff_dex,
		"phys_atk_min": int(round(base_phys + weapon_atk_min)),
		"phys_atk_max": int(round(base_phys + weapon_atk_max)),
		"phys_def": int(round(float(level) + 1.0 * float(eff_vit) + 0.35 * float(eff_dex) + armor_def + buff_def)),
		"mag_atk_min": int(round(base_mag + weapon_mag_min)),
		"mag_atk_max": int(round(base_mag + weapon_mag_max)),
		"mag_def": int(round(float(level) + 0.8 * float(eff_int) + 0.5 * float(eff_vit) + float(eq_bonuses.get("mag_def", 0.0)))),
		"attack_speed": clampf(100.0 + 0.35 * float(eff_dex) + float(eq_bonuses.get("attack_speed_mod", 0.0)) + buff_speed, 75.0, 180.0),
		"crit_chance": minf(0.65, 0.05 + 0.0025 * float(eff_dex) + float(eq_bonuses.get("crit_chance", 0.0))),
		"pierce_chance": minf(0.50, 0.03 + float(eq_bonuses.get("pierce_chance", 0.0))),
		"knockback_immune": knockback_immune,
		"weapon_upgrade_level": int(eq_bonuses.get("weapon_upgrade_level", 0))
	}

	emit_signal("stats_changed", derived_stats)
	emit_signal("vitals_changed", hp, max_hp, mp, max_mp)
	emit_signal("exp_changed", exp, get_exp_required(), level)

func get_combat_stats() -> Dictionary:
	return derived_stats

func add_exp(amount: int) -> void:
	if amount <= 0:
		return
	exp += amount
	var gained_levels := 0
	while exp >= get_exp_required(level):
		exp -= get_exp_required(level)
		level += 1
		stat_points += STAT_POINTS_PER_LEVEL
		gained_levels += 1

	if gained_levels > 0:
		recalculate_stats(true)
		emit_signal("leveled_up", level, gained_levels * STAT_POINTS_PER_LEVEL)
		emit_signal("system_message", "Livello %d raggiunto! (+%d Punti Status)" % [level, gained_levels * STAT_POINTS_PER_LEVEL], "success")
	else:
		emit_signal("exp_changed", exp, get_exp_required(), level)

func spend_stat_point(stat_key: String) -> bool:
	if stat_points <= 0:
		return false
	match stat_key:
		"vit":
			if vit >= STAT_CAP:
				return false
			vit += 1
		"int":
			if intel >= STAT_CAP:
				return false
			intel += 1
		"str":
			if str_stat >= STAT_CAP:
				return false
			str_stat += 1
		"dex":
			if dex >= STAT_CAP:
				return false
			dex += 1
		_:
			return false
	stat_points -= 1
	recalculate_stats(false)
	return true

func add_yang(amount: int) -> void:
	if amount <= 0:
		return
	yang += amount
	emit_signal("yang_changed", yang)

func spend_yang(amount: int) -> bool:
	if amount < 0 or yang < amount:
		return false
	yang -= amount
	emit_signal("yang_changed", yang)
	return true

func consume_mp(amount: int) -> bool:
	if amount <= 0:
		return true
	if mp < amount:
		return false
	mp -= amount
	emit_signal("vitals_changed", hp, max_hp, mp, max_mp)
	return true

func apply_damage(amount: int) -> bool:
	if is_dead or amount <= 0:
		return false
	_time_since_combat = 0.0
	hp = max(0, hp - amount)
	emit_signal("vitals_changed", hp, max_hp, mp, max_mp)
	if hp == 0:
		is_dead = true
		active_buffs.clear()
		recalculate_stats(false)
		return true
	return false

func sync_server_vitals(server_hp: int, server_mp: int) -> void:
	hp = clampi(server_hp, 0, max_hp)
	mp = clampi(server_mp, 0, max_mp)
	emit_signal("vitals_changed", hp, max_hp, mp, max_mp)

func respawn_at_village() -> void:
	is_dead = false
	hp = max(1, int(floor(float(max_hp) * 0.55)))
	mp = max_mp
	_time_since_combat = 0.0
	emit_signal("vitals_changed", hp, max_hp, mp, max_mp)
	emit_signal("system_message", "Sei stato riportato al Villaggio di Solaris.", "info")

func heal(hp_amt: int, mp_amt: int) -> bool:
	var changed := false
	if hp_amt > 0 and hp < max_hp:
		hp = mini(max_hp, hp + hp_amt)
		changed = true
	if mp_amt > 0 and mp < max_mp:
		mp = mini(max_mp, mp + mp_amt)
		changed = true
	if changed:
		emit_signal("vitals_changed", hp, max_hp, mp, max_mp)
	return changed

func apply_buff(buff_id: String, duration_sec: float, bonuses: Dictionary) -> void:
	var refreshed := active_buffs.has(buff_id)
	active_buffs[buff_id] = {
		"remaining_sec": duration_sec,
		"bonuses": bonuses.duplicate(true)
	}
	if not refreshed:
		recalculate_stats(false)
	emit_signal("buff_updated", buff_id, duration_sec, bonuses)

func _process(delta: float) -> void:
	# 1. Tick active buffs
	if not active_buffs.is_empty():
		var expired_ids: Array[String] = []
		for bid in active_buffs.keys():
			var entry: Dictionary = active_buffs[bid]
			var rem := float(entry.get("remaining_sec", 0.0)) - delta
			if rem <= 0.0:
				expired_ids.append(bid)
			else:
				entry["remaining_sec"] = rem
		for bid in expired_ids:
			active_buffs.erase(bid)
			emit_signal("buff_updated", bid, 0.0, {})
		if not expired_ids.is_empty():
			recalculate_stats(false)

	# 2. Out-of-combat HP/MP regeneration
	if is_dead:
		return
	_time_since_combat += delta
	if _time_since_combat >= REGEN_COMBAT_DELAY_SEC and (hp < max_hp or mp < max_mp):
		var vit_bonus := 1.0 + float(vit) * 0.02
		var int_bonus := 1.0 + float(intel) * 0.02
		_hp_regen_carry += HP_REGEN_PER_SEC * vit_bonus * delta
		_mp_regen_carry += MP_REGEN_PER_SEC * int_bonus * delta
		var add_hp := int(floor(_hp_regen_carry))
		var add_mp := int(floor(_mp_regen_carry))
		if add_hp > 0 or add_mp > 0:
			_hp_regen_carry -= float(add_hp)
			_mp_regen_carry -= float(add_mp)
			heal(add_hp, add_mp)
