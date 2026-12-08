extends Panel
class_name InventoryPanelUI
# AAA met1n2 Remastered Inventory Window:
# - Top: Warrior Paperdoll Silhouette with positioned Equipment Slots & real painted icons
# - Bottom: Engraved 5x9 multi-cell Grid (1x1, 1x2, 1x3) with scaled icons, +X & stack badges, double-click
# - Footer: Yang coin readout + styled Equip/Use/Forge actions & floating ItemTooltipUI integration.

signal request_open_forge(item_uid: String)

const CELL_SIZE := 36.0
const CELL_GAP := 2.0

var _paperdoll_layer: Panel = null
var _grid_container: Control = null
var _selection_label: Label = null
var _yang_lbl: Label = null
var _btn_equip: Button = null
var _btn_use: Button = null
var _btn_forge: Button = null
var _tooltip: ItemTooltipUI = null

var _selected_uid: String = ""
var _last_click_uid: String = ""
var _last_click_ms: int = 0

func set_tooltip_ref(tip: ItemTooltipUI) -> void:
	_tooltip = tip

var _net: NetClient = null

func bind_net(net: NetClient) -> void:
	_net = net

func _ready() -> void:
	name = "InventoryPanelUI"
	add_to_group("ui_panels")
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var grid_w := float(InventoryGridData.COLS) * CELL_SIZE + float(InventoryGridData.COLS - 1) * CELL_GAP
	var grid_h := float(InventoryGridData.ROWS) * CELL_SIZE + float(InventoryGridData.ROWS - 1) * CELL_GAP
	var win_w := grid_w + 22.0
	var win_h := grid_h + 256.0

	custom_minimum_size = Vector2(win_w, win_h)
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_right = -212.0
	offset_left = offset_right - win_w
	offset_top = 10.0
	offset_bottom = 10.0 + win_h

	add_theme_stylebox_override("panel", MetinUITheme.make_window_style(MetinUITheme.COL_BRONZE, MetinUITheme.COL_MAHOGANY, 6))
	_build_layout(grid_w, grid_h)

	visibility_changed.connect(func() -> void:
		if not visible and is_instance_valid(_tooltip):
			_tooltip.hide_tip()
	)
	InventoryManager.inventory_changed.connect(refresh)
	InventoryManager.equipment_changed.connect(func(_s: String, _i: Dictionary) -> void: refresh())
	GameManager.yang_changed.connect(_on_yang_changed)
	refresh()
	_on_yang_changed(GameManager.yang)

func _build_layout(grid_w: float, grid_h: float) -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 10.0
	root.offset_top = 6.0
	root.offset_right = -10.0
	root.offset_bottom = -6.0
	root.add_theme_constant_override("separation", 4)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	# Title Bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(top)

	var bag_ico := TextureRect.new()
	bag_ico.custom_minimum_size = Vector2(20.0, 20.0)
	bag_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bag_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bag_ico.texture = MetinUITheme.load_icon("btn_inventory")
	top.add_child(bag_ico)

	var title := Label.new()
	title.text = "EQUIP & INVENTARIO [I]"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MetinUITheme.style_label_shadow(title, MetinUITheme.COL_GOLD, 12, 3)
	top.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(24.0, 22.0)
	close_btn.focus_mode = Control.FOCUS_NONE
	MetinUITheme.style_button(close_btn, MetinUITheme.COL_CRIMSON)
	close_btn.pressed.connect(func() -> void: visible = false)
	top.add_child(close_btn)

	# Paperdoll Equipment Panel
	_paperdoll_layer = Panel.new()
	_paperdoll_layer.custom_minimum_size = Vector2(grid_w, 138.0)
	_paperdoll_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_paperdoll_layer.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(MetinUITheme.COL_BRONZE, Color(0.05, 0.035, 0.03, 0.98), 1, 5))
	root.add_child(_paperdoll_layer)

	var pd_bg := TextureRect.new()
	pd_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pd_bg.offset_left = 2.0
	pd_bg.offset_top = 2.0
	pd_bg.offset_right = -2.0
	pd_bg.offset_bottom = -2.0
	pd_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pd_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pd_bg.modulate = Color(1.0, 1.0, 1.0, 0.86)
	pd_bg.texture = MetinUITheme.load_icon("paperdoll")
	pd_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paperdoll_layer.add_child(pd_bg)

	# 5x9 Grid Canvas
	_grid_container = Control.new()
	_grid_container.custom_minimum_size = Vector2(grid_w, grid_h)
	_grid_container.size = Vector2(grid_w, grid_h)
	_grid_container.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_grid_container)

	# Selection status bar
	_selection_label = Label.new()
	_selection_label.text = "Seleziona o doppio click su un oggetto."
	_selection_label.clip_text = true
	MetinUITheme.style_label_shadow(_selection_label, MetinUITheme.COL_TEXT_IVORY, 10, 2)
	root.add_child(_selection_label)

	# Action Buttons Row
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 5)
	actions.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(actions)

	_btn_equip = Button.new()
	_btn_equip.text = "Equipaggia"
	_btn_equip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_equip.focus_mode = Control.FOCUS_NONE
	_btn_equip.add_theme_font_size_override("font_size", 10)
	MetinUITheme.style_button(_btn_equip, MetinUITheme.COL_BRONZE)
	_btn_equip.pressed.connect(_on_equip_clicked)
	actions.add_child(_btn_equip)

	_btn_use = Button.new()
	_btn_use.text = "Usa"
	_btn_use.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_use.focus_mode = Control.FOCUS_NONE
	_btn_use.add_theme_font_size_override("font_size", 10)
	MetinUITheme.style_button(_btn_use, Color(0.24, 0.64, 0.34))
	_btn_use.pressed.connect(_on_use_clicked)
	actions.add_child(_btn_use)

	_btn_forge = Button.new()
	_btn_forge.text = "Forgia"
	_btn_forge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_forge.focus_mode = Control.FOCUS_NONE
	_btn_forge.add_theme_font_size_override("font_size", 10)
	MetinUITheme.style_button(_btn_forge, Color(0.86, 0.44, 0.16))
	_btn_forge.pressed.connect(_on_forge_clicked)
	actions.add_child(_btn_forge)

	# Footer Yang Counter
	var yang_row := HBoxContainer.new()
	yang_row.add_theme_constant_override("separation", 6)
	yang_row.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(yang_row)

	var y_ico := TextureRect.new()
	y_ico.custom_minimum_size = Vector2(18.0, 18.0)
	y_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	y_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	y_ico.texture = MetinUITheme.load_icon("yang")
	yang_row.add_child(y_ico)

	_yang_lbl = Label.new()
	_yang_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MetinUITheme.style_label_shadow(_yang_lbl, MetinUITheme.COL_GOLD, 12, 3)
	yang_row.add_child(_yang_lbl)

func _on_yang_changed(val: int) -> void:
	if is_instance_valid(_yang_lbl):
		_yang_lbl.text = "%d Yang" % val

func refresh() -> void:
	if not is_instance_valid(_grid_container) or not is_instance_valid(_paperdoll_layer):
		return

	# Rebuild dynamic Paperdoll equipment slots (keeping pd_bg at index 0)
	var pd_children := _paperdoll_layer.get_children()
	for i in range(1, pd_children.size()):
		pd_children[i].queue_free()

	for ch in _grid_container.get_children():
		ch.queue_free()

	# Positioned Paperdoll Slots over silhouette (panel ~188x138)
	var pd_layout := [
		["weapon", "Arma",    Rect2(10.0, 22.0, 36.0, 78.0)],
		["helmet", "Elmo",    Rect2(76.0,  5.0, 36.0, 34.0)],
		["armor",  "Corazza", Rect2(74.0, 42.0, 40.0, 58.0)],
		["shield", "Scudo",   Rect2(142.0, 26.0, 36.0, 68.0)],
		["boots",  "Stivali", Rect2(76.0, 103.0, 36.0, 30.0)]
	]
	for slot_cfg in pd_layout:
		var sname := str(slot_cfg[0])
		var tag_txt := str(slot_cfg[1])
		var rect: Rect2 = slot_cfg[2]
		var eq_inst: Dictionary = InventoryManager.equipment.get(sname, {})

		var sbtn := Button.new()
		sbtn.position = rect.position
		sbtn.size = rect.size
		sbtn.focus_mode = Control.FOCUS_NONE
		sbtn.mouse_filter = Control.MOUSE_FILTER_STOP

		if eq_inst.is_empty():
			sbtn.add_theme_stylebox_override("normal", MetinUITheme.make_slot_style(Color(0.42, 0.32, 0.16, 0.72), Color(0.05, 0.035, 0.025, 0.64), 1, 4))
			sbtn.add_theme_stylebox_override("hover", MetinUITheme.make_slot_style(MetinUITheme.COL_BRONZE, Color(0.09, 0.06, 0.04, 0.78), 1, 4))
			sbtn.add_theme_stylebox_override("disabled", MetinUITheme.make_slot_style(Color(0.42, 0.32, 0.16, 0.72), Color(0.05, 0.035, 0.025, 0.64), 1, 4))
			sbtn.disabled = true
			var hint := Label.new()
			hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			hint.text = tag_txt
			MetinUITheme.style_label_shadow(hint, Color(0.70, 0.62, 0.48, 0.75), 9, 2)
			hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sbtn.add_child(hint)
		else:
			var iid := str(eq_inst.get("item_id", ""))
			var meta: Dictionary = DataManager.get_item(iid)
			var upg := int(eq_inst.get("upgrade_level", 0))
			var rarity := str(meta.get("rarity", "common"))
			var border_c := MetinUITheme.upgrade_aura_color(upg) if upg >= 7 else MetinUITheme.rarity_color(rarity)
			sbtn.add_theme_stylebox_override("normal", MetinUITheme.make_slot_style(border_c, Color(0.11, 0.08, 0.05, 0.90), 2 if upg >= 7 else 1, 4))
			sbtn.add_theme_stylebox_override("hover", MetinUITheme.make_slot_style(MetinUITheme.COL_GOLD, Color(0.18, 0.12, 0.07, 0.94), 2, 4))

			var ico := TextureRect.new()
			ico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			ico.offset_left = 3.0
			ico.offset_top = 3.0
			ico.offset_right = -3.0
			ico.offset_bottom = -3.0
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ico.texture = MetinUITheme.load_icon(iid)
			ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sbtn.add_child(ico)

			var badge := Label.new()
			badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			badge.offset_left = -26.0
			badge.offset_top = 1.0
			badge.offset_right = -2.0
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			badge.text = "+%d" % upg
			MetinUITheme.style_label_shadow(badge, MetinUITheme.upgrade_aura_color(upg) if upg >= 4 else MetinUITheme.COL_GOLD, 9, 3)
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sbtn.add_child(badge)

			var captured_slot := sname
			sbtn.pressed.connect(func() -> void:
				if is_instance_valid(_tooltip):
					_tooltip.hide_tip()
				InventoryManager.unequip_item(captured_slot)
			)
			sbtn.mouse_entered.connect(func() -> void:
				if is_instance_valid(_tooltip):
					_tooltip.show_item(iid, upg, 1, true)
			)
			sbtn.mouse_exited.connect(func() -> void:
				if is_instance_valid(_tooltip):
					_tooltip.hide_tip()
			)
		_paperdoll_layer.add_child(sbtn)

	# 2. Engraved Empty 5x9 Grid Background Cells
	var step := CELL_SIZE + CELL_GAP
	for y in range(InventoryGridData.ROWS):
		for x in range(InventoryGridData.COLS):
			var cell_btn := Button.new()
			cell_btn.position = Vector2(float(x) * step, float(y) * step)
			cell_btn.size = Vector2(CELL_SIZE, CELL_SIZE)
			cell_btn.focus_mode = Control.FOCUS_NONE
			cell_btn.mouse_filter = Control.MOUSE_FILTER_STOP
			cell_btn.add_theme_stylebox_override("normal", MetinUITheme.make_slot_style(Color(0.32, 0.24, 0.13, 0.85), Color(0.04, 0.03, 0.025, 0.94), 1, 2))
			cell_btn.add_theme_stylebox_override("hover", MetinUITheme.make_slot_style(MetinUITheme.COL_GOLD, Color(0.11, 0.08, 0.05, 0.95), 1, 2))
			var cx := x
			var cy := y
			cell_btn.pressed.connect(func() -> void: _on_empty_cell_clicked(cx, cy))
			_grid_container.add_child(cell_btn)

	# 3. Render Multi-Cell Item Tiles with Painted Icons
	for inst in InventoryManager.grid.get_all_instances():
		var uid := str(inst.get("uid", ""))
		var item_id := str(inst.get("item_id", ""))
		var meta: Dictionary = DataManager.get_item(item_id)
		var gx := int(inst.get("grid_x", 0))
		var gy := int(inst.get("grid_y", 0))
		var gw := maxi(1, int(inst.get("grid_w", 1)))
		var gh := maxi(1, int(inst.get("grid_h", 1)))
		var upg := int(inst.get("upgrade_level", 0))
		var cnt := int(inst.get("count", 1))
		var rarity := str(meta.get("rarity", "common"))
		var is_sel := (uid == _selected_uid)

		var tile := Button.new()
		tile.position = Vector2(float(gx) * step + 1.0, float(gy) * step + 1.0)
		tile.size = Vector2(float(gw) * CELL_SIZE + float(gw - 1) * CELL_GAP - 2.0, float(gh) * CELL_SIZE + float(gh - 1) * CELL_GAP - 2.0)
		tile.focus_mode = Control.FOCUS_NONE
		tile.mouse_filter = Control.MOUSE_FILTER_STOP

		var border_col := MetinUITheme.COL_GOLD if is_sel else (MetinUITheme.upgrade_aura_color(upg) if upg >= 7 else MetinUITheme.rarity_color(rarity))
		var bg_col := Color(0.20, 0.14, 0.08, 0.96) if is_sel else Color(0.11, 0.08, 0.055, 0.96)
		tile.add_theme_stylebox_override("normal", MetinUITheme.make_slot_style(border_col, bg_col, 2 if (is_sel or upg >= 7) else 1, 3))
		tile.add_theme_stylebox_override("hover", MetinUITheme.make_slot_style(MetinUITheme.COL_GOLD, Color(0.22, 0.15, 0.08, 0.98), 2, 3))
		tile.add_theme_stylebox_override("pressed", MetinUITheme.make_slot_style(MetinUITheme.COL_GOLD, Color(0.14, 0.09, 0.05, 0.98), 2, 3))

		var ico := TextureRect.new()
		ico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ico.offset_left = 3.0
		ico.offset_top = 3.0
		ico.offset_right = -3.0
		ico.offset_bottom = -3.0
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture = MetinUITheme.load_icon(item_id)
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(ico)

		var is_gear := str(meta.get("type", "")) in ["weapon", "armor"]
		if is_gear:
			var upg_lbl := Label.new()
			upg_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			upg_lbl.offset_left = -26.0
			upg_lbl.offset_top = 1.0
			upg_lbl.offset_right = -3.0
			upg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			upg_lbl.text = "+%d" % upg
			MetinUITheme.style_label_shadow(upg_lbl, MetinUITheme.upgrade_aura_color(upg) if upg >= 4 else MetinUITheme.COL_GOLD, 10, 3)
			upg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.add_child(upg_lbl)
		elif cnt > 1:
			var cnt_lbl := Label.new()
			cnt_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			cnt_lbl.offset_left = -30.0
			cnt_lbl.offset_top = -15.0
			cnt_lbl.offset_right = -3.0
			cnt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			cnt_lbl.text = "%d" % cnt
			MetinUITheme.style_label_shadow(cnt_lbl, Color.WHITE, 10, 3)
			cnt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.add_child(cnt_lbl)

		var cap_uid := uid
		var cap_iid := item_id
		var cap_upg := upg
		var cap_cnt := cnt
		tile.pressed.connect(func() -> void: _on_item_tile_clicked(cap_uid))
		tile.mouse_entered.connect(func() -> void:
			if is_instance_valid(_tooltip):
				_tooltip.show_item(cap_iid, cap_upg, cap_cnt, false)
		)
		tile.mouse_exited.connect(func() -> void:
			if is_instance_valid(_tooltip):
				_tooltip.hide_tip()
		)
		_grid_container.add_child(tile)

	_update_selection_buttons()

func _on_empty_cell_clicked(x: int, y: int) -> void:
	if _selected_uid == "":
		return
	if InventoryManager.move_item(_selected_uid, x, y):
		_selection_label.text = "Spostato nella cella (%d, %d)." % [x, y]
	else:
		_selection_label.text = "Spazio insufficiente in (%d, %d)." % [x, y]

func _on_item_tile_clicked(uid: String) -> void:
	var now_ms := Time.get_ticks_msec()
	if uid == _last_click_uid and (now_ms - _last_click_ms) <= 360:
		_last_click_uid = ""
		_last_click_ms = 0
		var inst := InventoryManager.grid.get_item_by_uid(uid)
		if not inst.is_empty():
			var meta: Dictionary = DataManager.get_item(str(inst.get("item_id", "")))
			var itype := str(meta.get("type", ""))
			if itype in ["weapon", "armor"]:
				InventoryManager.equip_item(uid)
				_selected_uid = ""
				if is_instance_valid(_tooltip):
					_tooltip.hide_tip()
				return
			elif itype == "consumable":
				InventoryManager.use_consumable_by_uid(uid)
				return

	_last_click_uid = uid
	_last_click_ms = now_ms
	_selected_uid = uid
	_update_selection_buttons()
	refresh()

func _update_selection_buttons() -> void:
	var inst := InventoryManager.grid.get_item_by_uid(_selected_uid)
	if inst.is_empty():
		_selected_uid = ""
		_selection_label.text = "Doppio click: Equipaggia/Usa  |  Click cella: Sposta"
		_btn_equip.disabled = true
		_btn_use.disabled = true
		_btn_forge.disabled = true
		return

	var meta: Dictionary = DataManager.get_item(str(inst.get("item_id", "")))
	var itype := str(meta.get("type", ""))
	var upg := int(inst.get("upgrade_level", 0))
	_selection_label.text = "%s%s" % [str(meta.get("name", "")), (" +%d" % upg) if itype in ["weapon", "armor"] else ""]
	_btn_equip.disabled = not (itype in ["weapon", "armor"])
	_btn_use.disabled = (itype != "consumable")
	_btn_forge.disabled = not (itype in ["weapon", "armor"])

func _on_equip_clicked() -> void:
	if _selected_uid != "":
		InventoryManager.equip_item(_selected_uid)
		_selected_uid = ""

func _on_use_clicked() -> void:
	if _selected_uid == "":
		return
	# Online: il consumo è autoritativo — il server risponde con INVENTORY_SYNC + VITALS_UPDATED.
	if _net != null and OnlineSessionBridge.is_online:
		_net.send_use_item(_selected_uid)
		_selected_uid = ""
		return
	InventoryManager.use_consumable_by_uid(_selected_uid)

func _on_forge_clicked() -> void:
	if _selected_uid != "":
		emit_signal("request_open_forge", _selected_uid)
