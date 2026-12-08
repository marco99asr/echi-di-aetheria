extends Node
# Autoload singleton CombatManager: deterministic combat formulas from GDD_Core.md,
# 4-hit combo multipliers/knockback, active skill execution, and loot rolling.

signal damage_dealt(attacker: Node3D, target: Node3D, result: Dictionary)
signal skill_executed(skill_id: String, cooldown_sec: float)
signal entity_killed(killer: Node3D, victim: Node3D, loot_rolls: Array)

const COMBO_MULTIPLIERS: Array[float] = [1.0, 1.05, 1.15, 1.45]
const COMBO_KNOCKBACK_M: Array[float] = [0.0, 0.0, 0.0, 3.4]
const COMBO_STAGGER_SEC: Array[float] = [0.0, 0.0, 0.0, 0.35]

# skill_id -> ready_at timestamp in seconds (Time.get_ticks_msec() / 1000.0)
var skill_cooldowns: Dictionary = {}

func scale_weapon_value(base_val: float, upgrade_level: int) -> float:
	var u := clampf(float(upgrade_level), 0.0, 9.0)
	return base_val * (1.0 + 0.12 * u + 0.015 * u * u)

func calculate_attack_interval(base_sec: float, attack_speed: float) -> float:
	var spd := maxf(50.0, attack_speed)
	return base_sec / (spd / 100.0)

func get_combo_step_data(step_index: int) -> Dictionary:
	var idx := clampi(step_index, 0, COMBO_MULTIPLIERS.size() - 1)
	return {
		"step": idx + 1,
		"multiplier": COMBO_MULTIPLIERS[idx],
		"knockback_m": COMBO_KNOCKBACK_M[idx],
		"stagger_sec": COMBO_STAGGER_SEC[idx],
		"is_finisher": idx == (COMBO_MULTIPLIERS.size() - 1)
	}

func resolve_melee_combo_hit(attacker_node: Node3D, step_index: int, targets: Array) -> Dictionary:
	var step_data := get_combo_step_data(step_index)
	var mult := float(step_data.get("multiplier", 1.0))
	var knockback_m := float(step_data.get("knockback_m", 0.0))
	var stagger_sec := float(step_data.get("stagger_sec", 0.0))
	var step_num := int(step_data.get("step", 1))
	var is_finisher := bool(step_data.get("is_finisher", false))

	var attacker_stats := GameManager.get_combat_stats()
	var total_dmg := 0
	var hit_records: Array[Dictionary] = []

	for t in targets:
		if not is_instance_valid(t) or not (t is Node3D) or bool(t.get("is_dead")):
			continue
		var t_node := t as Node3D
		var def_stats := {}
		if t_node.has_method("get_defense_stats"):
			def_stats = t_node.call("get_defense_stats")
		var res := calculate_physical_damage(attacker_stats, def_stats, mult)
		res["knockback_m"] = knockback_m
		res["stagger_sec"] = stagger_sec
		res["combo_step"] = step_num
		res["is_finisher"] = is_finisher
		total_dmg += int(res.get("damage", 0))

		emit_signal("damage_dealt", attacker_node, t_node, res)
		if t_node.has_method("take_damage"):
			t_node.call("take_damage", int(res.get("damage", 0)), attacker_node, res)
		hit_records.append({ "target": t_node, "result": res })

	return {
		"step": step_num,
		"is_finisher": is_finisher,
		"total_damage": total_dmg,
		"hits": hit_records
	}

func calculate_physical_damage(attacker_stats: Dictionary, defender_stats: Dictionary, multiplier: float = 1.0, rng_roll_variance: float = -1.0) -> Dictionary:
	var min_atk := float(attacker_stats.get("phys_atk_min", 20.0))
	var max_atk := maxf(min_atk, float(attacker_stats.get("phys_atk_max", min_atk)))
	var atk_roll := lerpf(min_atk, max_atk, randf() if rng_roll_variance < 0.0 else 0.5)
	var variance := randf_range(0.95, 1.05) if rng_roll_variance < 0.0 else rng_roll_variance
	var raw_dmg := atk_roll * multiplier * variance

	var target_def := float(defender_stats.get("phys_def", 0.0))
	var pierce_chance := float(attacker_stats.get("pierce_chance", 0.03))
	var crit_chance := float(attacker_stats.get("crit_chance", 0.05))

	var is_pierce := randf() < pierce_chance
	var is_crit := randf() < crit_chance

	var mitigated := 0.0
	if is_pierce:
		mitigated = maxf(1.0, raw_dmg + floor(0.15 * target_def))
	else:
		mitigated = maxf(1.0, raw_dmg - target_def)

	if is_crit:
		mitigated *= 2.0

	return {
		"damage": int(round(mitigated)),
		"is_crit": is_crit,
		"is_pierce": is_pierce,
		"school": "physical"
	}

func calculate_magical_damage(attacker_stats: Dictionary, defender_stats: Dictionary, multiplier: float = 1.0) -> Dictionary:
	var min_matk := float(attacker_stats.get("mag_atk_min", 18.0))
	var max_matk := maxf(min_matk, float(attacker_stats.get("mag_atk_max", min_matk)))
	var matk_roll := lerpf(min_matk, max_matk, randf())
	var target_mdef := float(defender_stats.get("mag_def", 0.0))

	var raw := matk_roll * multiplier * (100.0 / (100.0 + target_mdef))
	var is_crit := randf() < float(attacker_stats.get("crit_chance", 0.05))
	if is_crit:
		raw *= 2.0

	return {
		"damage": int(round(maxf(1.0, raw))),
		"is_crit": is_crit,
		"is_pierce": false,
		"school": "magical"
	}

func is_skill_ready(skill_id: String) -> bool:
	return get_skill_remaining_cd(skill_id) <= 0.05

func get_skill_remaining_cd(skill_id: String) -> float:
	var ready_at := float(skill_cooldowns.get(skill_id, 0.0))
	var now_sec := float(Time.get_ticks_msec()) / 1000.0
	return maxf(0.0, ready_at - now_sec)

func try_cast_skill(caster_node: Node3D, skill_id: String, targets: Array) -> Dictionary:
	var skill: Dictionary = DataManager.get_skill(skill_id)
	if skill.is_empty():
		return { "success": false, "reason": "Abilita sconosciuta." }

	var rem_cd := get_skill_remaining_cd(skill_id)
	if rem_cd > 0.05:
		return { "success": false, "reason": "Abilita in ricarica (%.1fs)." % rem_cd }

	var mp_cost := int(skill.get("mp_cost", 0))
	var stype := str(skill.get("type", "attack_aoe"))

	# Validate attack targets before deducting MP or starting cooldown
	var valid_targets: Array[Node3D] = []
	if stype != "buff_self":
		for t in targets:
			if is_instance_valid(t) and t is Node3D and not bool(t.get("is_dead")):
				valid_targets.append(t)
		if valid_targets.is_empty():
			return { "success": false, "reason": "Nessun bersaglio a portata." }

	if not GameManager.consume_mp(mp_cost):
		return { "success": false, "reason": "Punti Magia (MP) insufficienti." }

	var cd_sec := float(skill.get("cooldown_sec", 5.0))
	var now_sec := float(Time.get_ticks_msec()) / 1000.0
	skill_cooldowns[skill_id] = now_sec + cd_sec
	emit_signal("skill_executed", skill_id, cd_sec)

	if stype == "buff_self":
		var duration := float(skill.get("duration_sec", 60.0))
		var bonuses: Dictionary = skill.get("buff_bonuses", {})
		GameManager.apply_buff(skill_id, duration, bonuses)
		return {
			"success": true,
			"is_buff": true,
			"skill": skill,
			"total_damage": 0,
			"hits": []
		}

	var school := str(skill.get("damage_school", "physical"))
	var mult := float(skill.get("multiplier", 1.5))
	var hit_count := maxi(1, int(skill.get("hit_count", 1)))
	var knockback_m := float(skill.get("knockback_m", 0.0))
	var attacker_stats := GameManager.get_combat_stats()
	var total_dmg := 0
	var hit_records: Array[Dictionary] = []

	for t_node in valid_targets:
		var def_stats := {}
		if t_node.has_method("get_defense_stats"):
			def_stats = t_node.call("get_defense_stats")
		for _h in range(hit_count):
			if not is_instance_valid(t_node) or bool(t_node.get("is_dead")):
				break
			var res: Dictionary = (
				calculate_magical_damage(attacker_stats, def_stats, mult)
				if school == "magical"
				else calculate_physical_damage(attacker_stats, def_stats, mult)
			)
			total_dmg += int(res.get("damage", 0))
			res["knockback_m"] = knockback_m
			res["skill_id"] = skill_id
			emit_signal("damage_dealt", caster_node, t_node, res)
			if t_node.has_method("take_damage"):
				t_node.call("take_damage", int(res.get("damage", 0)), caster_node, res)
			hit_records.append({ "target": t_node, "result": res })

	return {
		"success": true,
		"is_buff": false,
		"skill": skill,
		"total_damage": total_dmg,
		"hits": hit_records
	}

func roll_mob_loot(mob_id: String) -> Array[Dictionary]:
	var mob: Dictionary = DataManager.get_mob(mob_id)
	var drops: Array[Dictionary] = []
	if mob.is_empty():
		return drops
	for raw_entry in mob.get("loot_table", []):
		if typeof(raw_entry) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw_entry
		if randf() <= float(entry.get("chance", 0.0)):
			var min_q := int(entry.get("min_qty", 1))
			var max_q := maxi(min_q, int(entry.get("max_qty", min_q)))
			drops.append({
				"item_id": str(entry.get("item_id", "")),
				"qty": randi_range(min_q, max_q)
			})
	return drops
