extends RefCounted
class_name InventoryGridData
# Pure 5x9 met1n2-style grid matrix supporting 1x1, 1x2, and 1x3 item footprints.

const COLS: int = 5
const ROWS: int = 9

# 2D Array [y][x] storing occupying item UID or "" when empty.
var cells: Array = []
# uid -> { uid, item_id, upgrade_level, count, grid_x, grid_y, grid_w, grid_h, sockets }
var items: Dictionary = {}

func _init() -> void:
	clear()

func clear() -> void:
	items.clear()
	cells.clear()
	for _y in range(ROWS):
		var row: Array[String] = []
		row.resize(COLS)
		row.fill("")
		cells.append(row)

func in_bounds(x: int, y: int, w: int, h: int) -> bool:
	return x >= 0 and y >= 0 and w >= 1 and h >= 1 and (x + w) <= COLS and (y + h) <= ROWS

func can_place_at(x: int, y: int, w: int, h: int, ignore_uid: String = "") -> bool:
	if not in_bounds(x, y, w, h):
		return false
	for dy in range(h):
		for dx in range(w):
			var occ: String = str(cells[y + dy][x + dx])
			if occ != "" and occ != ignore_uid:
				return false
	return true

func find_free_slot(w: int, h: int) -> Vector2i:
	for y in range(ROWS - h + 1):
		for x in range(COLS - w + 1):
			if can_place_at(x, y, w, h):
				return Vector2i(x, y)
	return Vector2i(-1, -1)

func place_instance(instance: Dictionary, x: int, y: int) -> bool:
	var uid := str(instance.get("uid", ""))
	if uid == "" or items.has(uid):
		return false
	var w := maxi(1, int(instance.get("grid_w", 1)))
	var h := maxi(1, int(instance.get("grid_h", 1)))
	if not can_place_at(x, y, w, h):
		return false
	instance["grid_x"] = x
	instance["grid_y"] = y
	items[uid] = instance
	_set_footprint(x, y, w, h, uid)
	return true

func move_item(uid: String, new_x: int, new_y: int) -> bool:
	if not items.has(uid):
		return false
	var inst: Dictionary = items[uid]
	var w := maxi(1, int(inst.get("grid_w", 1)))
	var h := maxi(1, int(inst.get("grid_h", 1)))
	if not can_place_at(new_x, new_y, w, h, uid):
		return false
	_set_footprint(int(inst.get("grid_x", 0)), int(inst.get("grid_y", 0)), w, h, "")
	inst["grid_x"] = new_x
	inst["grid_y"] = new_y
	_set_footprint(new_x, new_y, w, h, uid)
	return true

func remove_item(uid: String) -> Dictionary:
	if not items.has(uid):
		return {}
	var inst: Dictionary = items[uid]
	var w := maxi(1, int(inst.get("grid_w", 1)))
	var h := maxi(1, int(inst.get("grid_h", 1)))
	_set_footprint(int(inst.get("grid_x", 0)), int(inst.get("grid_y", 0)), w, h, "")
	items.erase(uid)
	return inst

func get_item_at(x: int, y: int) -> Dictionary:
	if x < 0 or y < 0 or x >= COLS or y >= ROWS:
		return {}
	var uid := str(cells[y][x])
	if uid == "" or not items.has(uid):
		return {}
	return items[uid]

func get_item_by_uid(uid: String) -> Dictionary:
	return items.get(uid, {})

func count_item_id(item_id: String) -> int:
	var total := 0
	for uid in items.keys():
		var inst: Dictionary = items[uid]
		if str(inst.get("item_id", "")) == item_id:
			total += maxi(1, int(inst.get("count", 1)))
	return total

func consume_item_id(item_id: String, qty: int) -> bool:
	if qty <= 0:
		return true
	if count_item_id(item_id) < qty:
		return false
	var remaining := qty
	var uids := items.keys()
	for uid in uids:
		if remaining <= 0:
			break
		var inst: Dictionary = items[uid]
		if str(inst.get("item_id", "")) != item_id:
			continue
		var c := maxi(1, int(inst.get("count", 1)))
		if c <= remaining:
			remaining -= c
			remove_item(uid)
		else:
			inst["count"] = c - remaining
			remaining = 0
	return true

func get_all_instances() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for uid in items.keys():
		out.append(items[uid])
	return out

func _set_footprint(x: int, y: int, w: int, h: int, uid_value: String) -> void:
	for dy in range(h):
		for dx in range(w):
			cells[y + dy][x + dx] = uid_value
