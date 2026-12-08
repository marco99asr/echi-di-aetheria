extends Node
# Autoload singleton InventoryManager: manages 5x9 multi-cell grid inventory,
# equipped gear slots, F1-F4 quickbar slots, and Blacksmith upgrades.

signal inventory_changed()
signal equipment_changed(slot_name: String, item_instance: Dictionary)
signal quick_slots_changed()
signal upgrade_resolved(success: bool, destroyed: bool, item_instance: Dictionary, message: String)

const EQUIP_SLOTS: Array[String] = [
	"weapon", "armor", "helmet", "shield", "boots", "necklace", "bracelet", "earrings"
]

var grid := InventoryGridData.new()
var upgrade_system := UpgradeSystem.new()
var equipment: Dictionary = {}
var quick_slots: Array[String] = ["", "", "", ""]
var _uid_counter: int = 0

func _ready() -> void:
	for s in EQUIP_SLOTS:
		equipment[s] = {}
	setup_starter_loadout()

func _next_uid() -> String:
	_uid_counter += 1
	return "inst_%d" % _uid_counter

func setup_starter_loadout() -> void:
	grid.clear()
	for s in EQUIP_SLOTS:
		equipment[s] = {}

	var starter_sword := add_item("sword_recruit", 1, 0)
	if not starter_sword.is_empty():
		equip_item(str(starter_sword.get("uid", "")))

	add_item("armor_monk", 1, 0)
	add_item("greatsword_crescent", 1, 0)
	add_item("potion_red_s", 20, 0)
	add_item("potion_blue_s", 10, 0)
	add_item("mat_iron_shard", 4, 0)
	add_item("scroll_blessed", 1, 0)

	quick_slots = ["potion_red_s", "potion_blue_s", "", ""]
	emit_signal("quick_slots_changed")

# Applica uno snapshot INVENTORY_SYNC autoritativo dal Zone Server.
func apply_server_sync(server_items: Array, server_equipped: Array) -> void:
	grid.clear()
	equipment.clear()
	var inst_to_uid: Dictionary = {}
	for raw_item in server_items:
		if typeof(raw_item) != TYPE_DICTIONARY:
			continue
		var it: Dictionary = raw_item
		var item_id := str(it.get("itemDefId", ""))
		if item_id == "":
			continue
		var qty := maxi(1, int(it.get("qty", 1)))
		var up := maxi(0, int(it.get("upgradeLevel", 0)))
		var inst := add_item(item_id, qty, up)
		if not inst.is_empty():
			var client_uid := str(inst.get("uid", ""))
			if client_uid != "":
				inst_to_uid[str(it.get("instanceId", ""))] = client_uid
	for raw_eq in server_equipped:
		if typeof(raw_eq) != TYPE_DICTIONARY:
			continue
		var eq: Dictionary = raw_eq
		var slot := str(eq.get("slot", ""))
		var mapped_uid: String = str(inst_to_uid.get(str(eq.get("instanceId", "")), ""))
		if slot != "" and mapped_uid != "":
			equip_item(str(mapped_uid))
	emit_signal("inventory_changed")
	emit_signal("equipment_changed", "", {})

func add_item(item_id: String, qty: int = 1, upgrade_level: int = 0) -> Dictionary:
	var meta: Dictionary = DataManager.get_item(item_id)
	if meta.is_empty():
		push_warning("[InventoryManager] Unknown item_id: " + item_id)
		return {}

	var stackable := bool(meta.get("stackable", false))
	var max_stack := maxi(1, int(meta.get("max_stack", 1)))
	var gw := maxi(1, int(meta.get("grid_w", 1)))
	var gh := maxi(1, int(meta.get("grid_h", 1)))

	var last_inst: Dictionary = {}
	var remaining := maxi(1, qty)

	# 1. Merge into existing stacks if stackable
	if stackable:
		for inst in grid.get_all_instances():
			if remaining <= 0:
				break
			if str(inst.get("item_id", "")) == item_id:
				var cur := int(inst.get("count", 1))
				var space := max_stack - cur
				if space > 0:
					var add_now := mini(space, remaining)
					inst["count"] = cur + add_now
					remaining -= add_now
					last_inst = inst

	# 2. Place remaining qty (or non-stackable unit) into free grid cells
	while remaining > 0:
		var slot := grid.find_free_slot(gw, gh)
		if slot == Vector2i(-1, -1):
			emit_signal("inventory_changed")
			if GameManager != null:
				GameManager.emit_signal("system_message", "Inventario pieno: impossibile raccogliere %s." % str(meta.get("name", item_id)), "warning")
			return last_inst
		var stack_now := mini(max_stack, remaining) if stackable else 1
		var inst := {
			"uid": _next_uid(),
			"item_id": item_id,
			"upgrade_level": clampi(upgrade_level, 0, DataManager.get_max_upgrade_level()),
			"count": stack_now,
			"grid_x": slot.x,
			"grid_y": slot.y,
			"grid_w": gw,
			"grid_h": gh,
			"sockets": []
		}
		grid.place_instance(inst, slot.x, slot.y)
		remaining -= stack_now
		last_inst = inst

	emit_signal("inventory_changed")
	return last_inst

func move_item(uid: String, new_x: int, new_y: int) -> bool:
	if not grid.move_item(uid, new_x, new_y):
		return false
	emit_signal("inventory_changed")
	return true

func remove_item(uid: String) -> Dictionary:
	var removed := grid.remove_item(uid)
	if not removed.is_empty():
		emit_signal("inventory_changed")
	return removed

func equip_item(uid: String) -> bool:
	var inst := grid.get_item_by_uid(uid)
	if inst.is_empty():
		return false
	var meta: Dictionary = DataManager.get_item(str(inst.get("item_id", "")))
	var slot_name := str(meta.get("equip_slot", ""))
	if slot_name == "" or not equipment.has(slot_name):
		return false

	var old_eq: Dictionary = equipment[slot_name]
	var orig_x := int(inst.get("grid_x", 0))
	var orig_y := int(inst.get("grid_y", 0))
	grid.remove_item(uid)

	if not old_eq.is_empty():
		var ow := maxi(1, int(old_eq.get("grid_w", 1)))
		var oh := maxi(1, int(old_eq.get("grid_h", 1)))
		var placed := grid.place_instance(old_eq, orig_x, orig_y)
		if not placed:
			var fallback := grid.find_free_slot(ow, oh)
			if fallback == Vector2i(-1, -1):
				# Restore original item if swap cannot fit
				grid.place_instance(inst, orig_x, orig_y)
				return false
			grid.place_instance(old_eq, fallback.x, fallback.y)

	equipment[slot_name] = inst
	emit_signal("equipment_changed", slot_name, inst)
	emit_signal("inventory_changed")
	if GameManager != null:
		GameManager.recalculate_stats(false)
	return true

func unequip_item(slot_name: String) -> bool:
	if not equipment.has(slot_name):
		return false
	var cur: Dictionary = equipment[slot_name]
	if cur.is_empty():
		return false
	var w := maxi(1, int(cur.get("grid_w", 1)))
	var h := maxi(1, int(cur.get("grid_h", 1)))
	var free_pos := grid.find_free_slot(w, h)
	if free_pos == Vector2i(-1, -1):
		return false
	equipment[slot_name] = {}
	grid.place_instance(cur, free_pos.x, free_pos.y)
	emit_signal("equipment_changed", slot_name, {})
	emit_signal("inventory_changed")
	if GameManager != null:
		GameManager.recalculate_stats(false)
	return true

func use_consumable_by_uid(uid: String) -> bool:
	var inst := grid.get_item_by_uid(uid)
	if inst.is_empty():
		return false
	return _consume_instance(inst)

func use_quick_slot(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= quick_slots.size():
		return false
	var item_id := quick_slots[slot_index]
	if item_id == "":
		return false
	for inst in grid.get_all_instances():
		if str(inst.get("item_id", "")) == item_id:
			return _consume_instance(inst)
	return false

func assign_quick_slot(slot_index: int, item_id: String) -> void:
	if slot_index < 0 or slot_index >= quick_slots.size():
		return
	quick_slots[slot_index] = item_id
	emit_signal("quick_slots_changed")

func _consume_instance(inst: Dictionary) -> bool:
	var meta: Dictionary = DataManager.get_item(str(inst.get("item_id", "")))
	if str(meta.get("type", "")) != "consumable":
		return false
	var heal_hp := int(meta.get("heal_hp", 0))
	var heal_mp := int(meta.get("heal_mp", 0))
	if GameManager == null or not GameManager.heal(heal_hp, heal_mp):
		return false
	var uid := str(inst.get("uid", ""))
	var cnt := int(inst.get("count", 1))
	if cnt <= 1:
		grid.remove_item(uid)
	else:
		inst["count"] = cnt - 1
	emit_signal("inventory_changed")
	return true

func preview_upgrade(uid: String, use_blessed_scroll: bool = false) -> Dictionary:
	var inst := _find_owned_instance(uid)
	return upgrade_system.preview_upgrade(inst, GameManager.yang if GameManager != null else 0, grid, use_blessed_scroll)

func upgrade_item(uid: String, use_blessed_scroll: bool = false, force_roll: float = -1.0) -> Dictionary:
	var inst := _find_owned_instance(uid)
	var eq_slot := _find_equipped_slot_for_uid(uid)
	var result := upgrade_system.execute_upgrade(inst, grid, use_blessed_scroll, force_roll)

	if bool(result.get("destroyed", false)):
		if eq_slot != "":
			equipment[eq_slot] = {}
			emit_signal("equipment_changed", eq_slot, {})
		else:
			grid.remove_item(uid)
	elif bool(result.get("success", false)) or str(result.get("status", "")) == "FAILED_DOWNGRADED":
		if eq_slot != "":
			emit_signal("equipment_changed", eq_slot, inst)

	emit_signal("inventory_changed")
	emit_signal(
		"upgrade_resolved",
		bool(result.get("success", false)),
		bool(result.get("destroyed", false)),
		inst,
		str(result.get("message", ""))
	)
	if GameManager != null:
		GameManager.recalculate_stats(false)
		GameManager.emit_signal("system_message", str(result.get("message", "")), "info")
	return result

func get_total_equipment_bonuses() -> Dictionary:
	var totals := {
		"weapon_atk_min": 0.0,
		"weapon_atk_max": 0.0,
		"weapon_mag_atk_min": 0.0,
		"weapon_mag_atk_max": 0.0,
		"armor_def": 0.0,
		"attack_speed_mod": 0.0,
		"hp": 0,
		"mp": 0,
		"crit_chance": 0.0,
		"pierce_chance": 0.0,
		"str": 0,
		"vit": 0,
		"int": 0,
		"dex": 0,
		"mag_def": 0.0,
		"weapon_upgrade_level": 0
	}

	for slot_name in EQUIP_SLOTS:
		var inst: Dictionary = equipment.get(slot_name, {})
		if inst.is_empty():
			continue
		var meta: Dictionary = DataManager.get_item(str(inst.get("item_id", "")))
		if meta.is_empty():
			continue
		var upg := int(inst.get("upgrade_level", 0))
		if slot_name == "weapon":
			totals["weapon_upgrade_level"] = upg
			totals["weapon_atk_min"] += CombatManager.scale_weapon_value(float(meta.get("base_atk_min", 0.0)), upg)
			totals["weapon_atk_max"] += CombatManager.scale_weapon_value(float(meta.get("base_atk_max", 0.0)), upg)
			totals["weapon_mag_atk_min"] += CombatManager.scale_weapon_value(float(meta.get("base_mag_atk_min", 0.0)), upg)
			totals["weapon_mag_atk_max"] += CombatManager.scale_weapon_value(float(meta.get("base_mag_atk_max", 0.0)), upg)

		var base_def := float(meta.get("base_def", 0.0))
		if base_def > 0.0:
			totals["armor_def"] += base_def + float(upg) * 4.0

		totals["attack_speed_mod"] += float(meta.get("attack_speed_mod", 0.0))
		var bonuses: Dictionary = meta.get("bonuses", {})
		totals["hp"] += int(bonuses.get("hp", 0))
		totals["mp"] += int(bonuses.get("mp", 0))
		totals["str"] += int(bonuses.get("str", 0))
		totals["vit"] += int(bonuses.get("vit", 0))
		totals["int"] += int(bonuses.get("int", 0))
		totals["dex"] += int(bonuses.get("dex", 0))
		totals["crit_chance"] += float(bonuses.get("crit_chance", 0.0))
		totals["pierce_chance"] += float(bonuses.get("pierce_chance", 0.0))
		totals["mag_def"] += float(bonuses.get("mag_def", 0.0))

	return totals

func _find_owned_instance(uid: String) -> Dictionary:
	var in_bag := grid.get_item_by_uid(uid)
	if not in_bag.is_empty():
		return in_bag
	for slot_name in EQUIP_SLOTS:
		var eq: Dictionary = equipment.get(slot_name, {})
		if not eq.is_empty() and str(eq.get("uid", "")) == uid:
			return eq
	return {}

func _find_equipped_slot_for_uid(uid: String) -> String:
	for slot_name in EQUIP_SLOTS:
		var eq: Dictionary = equipment.get(slot_name, {})
		if not eq.is_empty() and str(eq.get("uid", "")) == uid:
			return slot_name
	return ""
