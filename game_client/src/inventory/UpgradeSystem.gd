extends RefCounted
class_name UpgradeSystem
# Probabilistic met1n2-style Blacksmith (+0 .. +9) with material & Yang validation
# and Blessed Scroll (Papiro Consacrato) destruction protection.

func preview_upgrade(item_instance: Dictionary, player_yang: int, grid: InventoryGridData, use_blessed_scroll: bool) -> Dictionary:
	if item_instance.is_empty():
		return { "can_upgrade": false, "reason": "Nessun oggetto selezionato." }

	var item_id := str(item_instance.get("item_id", ""))
	var meta: Dictionary = DataManager.get_item(item_id)
	var item_type := str(meta.get("type", ""))
	if item_type != "weapon" and item_type != "armor":
		return { "can_upgrade": false, "reason": "Solo armi e armature sono potenziabili." }

	var cur_lvl := int(item_instance.get("upgrade_level", 0))
	var max_lvl := DataManager.get_max_upgrade_level()
	if cur_lvl >= max_lvl:
		return { "can_upgrade": false, "reason": "Oggetto gia al livello massimo +%d." % max_lvl }

	var rule: Dictionary = DataManager.get_upgrade_rule(cur_lvl)
	if rule.is_empty():
		return { "can_upgrade": false, "reason": "Regola di upgrade non trovata per +%d." % cur_lvl }

	var yang_cost := int(rule.get("yang_cost", 0))
	var mat_statuses: Array[Dictionary] = []
	var has_all_mats := true

	for req in rule.get("materials", []):
		if typeof(req) != TYPE_DICTIONARY:
			continue
		var mat_id := str(req.get("item_id", ""))
		var needed := int(req.get("qty", 1))
		var owned := grid.count_item_id(mat_id)
		var mat_meta: Dictionary = DataManager.get_item(mat_id)
		mat_statuses.append({
			"item_id": mat_id,
			"name": str(mat_meta.get("name", mat_id)),
			"needed": needed,
			"owned": owned,
			"satisfied": owned >= needed
		})
		if owned < needed:
			has_all_mats = false

	var scroll_id := DataManager.get_blessed_scroll_id()
	var has_scroll := grid.count_item_id(scroll_id) > 0
	var can_afford := player_yang >= yang_cost
	var scroll_ok := (not use_blessed_scroll) or has_scroll

	var reason := ""
	if not can_afford:
		reason = "Yang insufficienti (%d richiesti)." % yang_cost
	elif not has_all_mats:
		reason = "Materiali richiesti mancanti."
	elif not scroll_ok:
		reason = "Papiro Consacrato non presente nell'inventario."

	return {
		"can_upgrade": can_afford and has_all_mats and scroll_ok,
		"reason": reason,
		"from_level": cur_lvl,
		"to_level": int(rule.get("to_level", cur_lvl + 1)),
		"success_rate": float(rule.get("success_rate", 0.5)),
		"yang_cost": yang_cost,
		"materials": mat_statuses,
		"destroy_on_fail": bool(rule.get("destroy_on_fail", false)) and not use_blessed_scroll,
		"has_blessed_scroll": has_scroll,
		"aura_tier": int(rule.get("aura_tier", 0))
	}

func execute_upgrade(item_instance: Dictionary, grid: InventoryGridData, use_blessed_scroll: bool = false, force_roll: float = -1.0) -> Dictionary:
	var preview := preview_upgrade(item_instance, GameManager.yang, grid, use_blessed_scroll)
	if not bool(preview.get("can_upgrade", false)):
		return {
			"success": false,
			"status": "REJECTED",
			"destroyed": false,
			"item": item_instance,
			"message": str(preview.get("reason", "Upgrade non valido."))
		}

	var yang_cost := int(preview.get("yang_cost", 0))
	if not GameManager.spend_yang(yang_cost):
		return {
			"success": false,
			"status": "REJECTED",
			"destroyed": false,
			"item": item_instance,
			"message": "Yang insufficienti."
		}

	# Consume required materials & optional Blessed Scroll
	var rule: Dictionary = DataManager.get_upgrade_rule(int(preview.get("from_level", 0)))
	for req in rule.get("materials", []):
		if typeof(req) == TYPE_DICTIONARY:
			grid.consume_item_id(str(req.get("item_id", "")), int(req.get("qty", 1)))

	if use_blessed_scroll:
		grid.consume_item_id(DataManager.get_blessed_scroll_id(), 1)

	var roll := randf() if force_roll < 0.0 else force_roll
	var rate := float(preview.get("success_rate", 0.5))
	var item_id := str(item_instance.get("item_id", ""))
	var meta: Dictionary = DataManager.get_item(item_id)
	var base_name := str(meta.get("name", item_id))

	if roll <= rate:
		var new_lvl := int(preview.get("to_level", int(item_instance.get("upgrade_level", 0)) + 1))
		item_instance["upgrade_level"] = new_lvl
		var aura_tier := int(preview.get("aura_tier", 0))
		return {
			"success": true,
			"status": "SUCCESS",
			"destroyed": false,
			"new_level": new_lvl,
			"aura_tier": aura_tier,
			"item": item_instance,
			"message": "Forgia riuscita! %s +%d ottenuto!" % [base_name, new_lvl]
		}

	var raw_destroy := bool(rule.get("destroy_on_fail", false))
	if not raw_destroy:
		return {
			"success": false,
			"status": "FAILED_SAFE",
			"destroyed": false,
			"new_level": int(item_instance.get("upgrade_level", 0)),
			"item": item_instance,
			"message": "Forgia fallita, ma %s +%d non si e rotto." % [base_name, int(item_instance.get("upgrade_level", 0))]
		}

	if use_blessed_scroll:
		var downgraded := maxi(0, int(item_instance.get("upgrade_level", 0)) - 1)
		item_instance["upgrade_level"] = downgraded
		return {
			"success": false,
			"status": "FAILED_DOWNGRADED",
			"destroyed": false,
			"new_level": downgraded,
			"item": item_instance,
			"message": "Il Papiro Consacrato ha salvato %s! Livello sceso a +%d." % [base_name, downgraded]
		}

	return {
		"success": false,
		"status": "FAILED_DESTROYED",
		"destroyed": true,
		"new_level": 0,
		"item": item_instance,
		"message": "Fallimento critico! %s si e distrutto sull'incudine." % base_name
	}
