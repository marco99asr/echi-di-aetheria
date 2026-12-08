extends Panel
class_name BlacksmithModalUI
# Blocking Modal AAA Blacksmith (+0 .. +9):
# Two-column layout with painted item selector cards, 68x68 anvil pedestal preview,
# visual success-rate gauge, material cards, Blessed Scroll toggle, and flash feedback.
# Added to group "blocking_modals" with MOUSE_FILTER_STOP so clicks never leak to the 3D world.

var _gear_list_vbox: VBoxContainer = null
var _pedestal_panel: Panel = null
var _pedestal_icon: TextureRect = null
var _pedestal_name: Label = null
var _pedestal_tier: Label = null
var _rate_bar: ProgressBar = null
var _rate_lbl: Label = null
var _cost_lbl: Label = null
var _mats_hbox: HBoxContainer = null
var _risk_lbl: Label = null
var _blessed_check: CheckBox = null
var _forge_btn: Button = null
var _result_label: Label = null
var _tooltip: ItemTooltipUI = null

var _owned_uids: Array[String] = []
var _owned_meta_map: Dictionary = {} # uid -> item_id
var _selected_uid: String = ""

func set_tooltip_ref(tip: ItemTooltipUI) -> void:
	_tooltip = tip

func _ready() -> void:
	name = "BlacksmithModalUI"
	add_to_group("blocking_modals")
	add_to_group("ui_panels")
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	custom_minimum_size = Vector2(584.0, 414.0)
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -292.0
	offset_top = -207.0
	offset_right = 292.0
	offset_bottom = 207.0

	add_theme_stylebox_override("panel", MetinUITheme.make_window_style(Color(0.92, 0.52, 0.18), MetinUITheme.COL_MAHOGANY, 7))
	_build_ui()

	visibility_changed.connect(func() -> void:
		if not visible and is_instance_valid(_tooltip):
			_tooltip.hide_tip()
	)
	InventoryManager.inventory_changed.connect(refresh)
	InventoryManager.upgrade_resolved.connect(_on_upgrade_resolved)
	GameManager.yang_changed.connect(func(_y: int) -> void: _refresh_preview())

func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 12.0
	root.offset_top = 10.0
	root.offset_right = -12.0
	root.offset_bottom = -10.0
	root.add_theme_constant_override("separation", 8)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root.add_child(header)

	var smith_ico := TextureRect.new()
	smith_ico.custom_minimum_size = Vector2(28.0, 28.0)
	smith_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	smith_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	smith_ico.texture = MetinUITheme.load_icon("btn_blacksmith")
	header.add_child(smith_ico)

	var title := Label.new()
	title.text = "INCUDINE DEL MASTRO FORGIATORE (+0 ⟶ +9)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MetinUITheme.style_label_shadow(title, Color(1.0, 0.76, 0.30), 15, 3)
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Chiudi [ESC]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_size_override("font_size", 11)
	MetinUITheme.style_button(close_btn, MetinUITheme.COL_CRIMSON)
	close_btn.pressed.connect(func() -> void: visible = false)
	header.add_child(close_btn)

	# Two-Column Workspace
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	body.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(body)

	# Left Column: Selectable Equipment Cards
	var list_panel := Panel.new()
	list_panel.custom_minimum_size = Vector2(218.0, 0.0)
	list_panel.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(MetinUITheme.COL_BRONZE, MetinUITheme.COL_SLOT_BG, 1, 5))
	body.add_child(list_panel)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 5.0
	scroll.offset_top = 5.0
	scroll.offset_right = -5.0
	scroll.offset_bottom = -5.0
	list_panel.add_child(scroll)

	_gear_list_vbox = VBoxContainer.new()
	_gear_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gear_list_vbox.add_theme_constant_override("separation", 4)
	scroll.add_child(_gear_list_vbox)

	# Right Column: Anvil Forging Pedestal
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 7)
	body.add_child(right_col)

	_pedestal_panel = Panel.new()
	_pedestal_panel.custom_minimum_size = Vector2(0.0, 92.0)
	_pedestal_panel.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(MetinUITheme.COL_BRONZE, Color(0.08, 0.05, 0.035, 0.96), 2, 5))
	right_col.add_child(_pedestal_panel)

	var ped_hb := HBoxContainer.new()
	ped_hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ped_hb.offset_left = 10.0
	ped_hb.offset_top = 8.0
	ped_hb.offset_right = -10.0
	ped_hb.offset_bottom = -8.0
	ped_hb.add_theme_constant_override("separation", 12)
	_pedestal_panel.add_child(ped_hb)

	var ico_slot := Panel.new()
	ico_slot.custom_minimum_size = Vector2(72.0, 72.0)
	ico_slot.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(MetinUITheme.COL_GOLD, MetinUITheme.COL_SLOT_BG, 2, 5))
	ped_hb.add_child(ico_slot)

	_pedestal_icon = TextureRect.new()
	_pedestal_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pedestal_icon.offset_left = 4.0
	_pedestal_icon.offset_top = 4.0
	_pedestal_icon.offset_right = -4.0
	_pedestal_icon.offset_bottom = -4.0
	_pedestal_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pedestal_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico_slot.add_child(_pedestal_icon)

	var ped_info := VBoxContainer.new()
	ped_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ped_info.add_theme_constant_override("separation", 4)
	ped_hb.add_child(ped_info)

	_pedestal_name = Label.new()
	MetinUITheme.style_label_shadow(_pedestal_name, Color.WHITE, 14, 3)
	ped_info.add_child(_pedestal_name)

	_pedestal_tier = Label.new()
	MetinUITheme.style_label_shadow(_pedestal_tier, MetinUITheme.COL_GOLD, 16, 3)
	ped_info.add_child(_pedestal_tier)

	# Visual Success Gauge
	_rate_bar = ProgressBar.new()
	_rate_bar.custom_minimum_size = Vector2(0.0, 18.0)
	MetinUITheme.style_progress_bar(_rate_bar, Color(0.28, 0.80, 0.36), Color(0.08, 0.04, 0.03))
	ped_info.add_child(_rate_bar)
	_rate_lbl = Label.new()
	_rate_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rate_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rate_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	MetinUITheme.style_label_shadow(_rate_lbl, Color.WHITE, 10, 3)
	_rate_bar.add_child(_rate_lbl)

	# Cost Row
	var cost_row := HBoxContainer.new()
	cost_row.add_theme_constant_override("separation", 6)
	right_col.add_child(cost_row)
	var y_ico := TextureRect.new()
	y_ico.custom_minimum_size = Vector2(18.0, 18.0)
	y_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	y_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	y_ico.texture = MetinUITheme.load_icon("yang")
	cost_row.add_child(y_ico)
	_cost_lbl = Label.new()
	MetinUITheme.style_label_shadow(_cost_lbl, MetinUITheme.COL_GOLD, 12, 2)
	cost_row.add_child(_cost_lbl)

	# Materials Visual Row
	_mats_hbox = HBoxContainer.new()
	_mats_hbox.custom_minimum_size = Vector2(0.0, 48.0)
	_mats_hbox.add_theme_constant_override("separation", 8)
	right_col.add_child(_mats_hbox)

	# Risk & Aura Notice
	_risk_lbl = Label.new()
	_risk_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MetinUITheme.style_label_shadow(_risk_lbl, Color(0.95, 0.72, 0.54), 11, 2)
	right_col.add_child(_risk_lbl)

	# Blessed Scroll Option with Scroll Icon
	var scroll_box := HBoxContainer.new()
	scroll_box.add_theme_constant_override("separation", 6)
	right_col.add_child(scroll_box)
	var sc_ico := TextureRect.new()
	sc_ico.custom_minimum_size = Vector2(24.0, 24.0)
	sc_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sc_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sc_ico.texture = MetinUITheme.load_icon("scroll_blessed")
	scroll_box.add_child(sc_ico)

	_blessed_check = CheckBox.new()
	_blessed_check.text = "Usa Papiro Consacrato (-1 liv. se fallisce, zero rottura)"
	_blessed_check.focus_mode = Control.FOCUS_NONE
	_blessed_check.add_theme_font_size_override("font_size", 11)
	_blessed_check.toggled.connect(func(_on: bool) -> void: _refresh_preview())
	scroll_box.add_child(_blessed_check)

	_result_label = Label.new()
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MetinUITheme.style_label_shadow(_result_label, MetinUITheme.COL_TEXT_IVORY, 12, 3)
	_result_label.text = "Scegli arma o armatura e colpisci l'incudine."
	right_col.add_child(_result_label)

	_forge_btn = Button.new()
	_forge_btn.text = "FORGIA SULL'INCUDINE"
	_forge_btn.custom_minimum_size = Vector2(0.0, 40.0)
	_forge_btn.focus_mode = Control.FOCUS_NONE
	_forge_btn.add_theme_font_size_override("font_size", 13)
	MetinUITheme.style_button(_forge_btn, MetinUITheme.COL_GOLD, Color(0.46, 0.14, 0.06, 0.98), 5)
	_forge_btn.pressed.connect(_on_forge_pressed)
	right_col.add_child(_forge_btn)

func open_for_item(uid: String = "") -> void:
	visible = true
	move_to_front()
	if uid != "":
		_selected_uid = uid
	refresh()

func _add_selector_card(uid: String, item_id: String, upg: int, is_eq: bool) -> void:
	var meta: Dictionary = DataManager.get_item(item_id)
	var is_sel := (uid == _selected_uid)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0.0, 42.0)
	btn.focus_mode = Control.FOCUS_NONE
	MetinUITheme.style_button(
		btn,
		MetinUITheme.COL_GOLD if is_sel else MetinUITheme.COL_BRONZE,
		Color(0.24, 0.14, 0.06, 0.96) if is_sel else Color(0.09, 0.06, 0.04, 0.94),
		4
	)

	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 5.0
	hb.offset_right = -5.0
	hb.add_theme_constant_override("separation", 6)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(hb)

	var ico := TextureRect.new()
	ico.custom_minimum_size = Vector2(30.0, 30.0)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = MetinUITheme.load_icon(item_id)
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(ico)

	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.clip_text = true
	lbl.text = "%s%s" % ["[EQ] " if is_eq else "", str(meta.get("name", item_id))]
	MetinUITheme.style_label_shadow(lbl, Color.WHITE, 10, 2)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(lbl)

	var p_lbl := Label.new()
	p_lbl.text = "+%d" % upg
	MetinUITheme.style_label_shadow(p_lbl, MetinUITheme.upgrade_aura_color(upg) if upg >= 4 else MetinUITheme.COL_GOLD, 11, 3)
	p_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(p_lbl)

	var cap_uid := uid
	btn.pressed.connect(func() -> void:
		_selected_uid = cap_uid
		refresh()
	)
	_gear_list_vbox.add_child(btn)

func refresh() -> void:
	if not is_instance_valid(_gear_list_vbox):
		return
	for ch in _gear_list_vbox.get_children():
		ch.queue_free()
	_owned_uids.clear()
	_owned_meta_map.clear()

	var cards: Array[Dictionary] = []
	for slot_name in InventoryManager.EQUIP_SLOTS:
		var eq: Dictionary = InventoryManager.equipment.get(slot_name, {})
		if eq.is_empty():
			continue
		var iid := str(eq.get("item_id", ""))
		var meta: Dictionary = DataManager.get_item(iid)
		if str(meta.get("type", "")) in ["weapon", "armor"]:
			var u := str(eq.get("uid", ""))
			_owned_uids.append(u)
			_owned_meta_map[u] = iid
			cards.append({ "uid": u, "item_id": iid, "upg": int(eq.get("upgrade_level", 0)), "eq": true })

	for inst in InventoryManager.grid.get_all_instances():
		var iid := str(inst.get("item_id", ""))
		var meta: Dictionary = DataManager.get_item(iid)
		if str(meta.get("type", "")) in ["weapon", "armor"]:
			var u := str(inst.get("uid", ""))
			_owned_uids.append(u)
			_owned_meta_map[u] = iid
			cards.append({ "uid": u, "item_id": iid, "upg": int(inst.get("upgrade_level", 0)), "eq": false })

	if _owned_uids.is_empty():
		_selected_uid = ""
	elif not _owned_uids.has(_selected_uid):
		_selected_uid = _owned_uids[0]

	for c in cards:
		_add_selector_card(str(c["uid"]), str(c["item_id"]), int(c["upg"]), bool(c["eq"]))

	_refresh_preview()

func _refresh_preview() -> void:
	if not is_instance_valid(_pedestal_name):
		return
	for ch in _mats_hbox.get_children():
		ch.queue_free()

	if _selected_uid == "":
		_pedestal_icon.texture = null
		_pedestal_name.text = "Nessun equipaggiamento selezionato"
		_pedestal_tier.text = "--"
		_rate_bar.value = 0.0
		_rate_lbl.text = "--"
		_cost_lbl.text = "--"
		_risk_lbl.text = ""
		_forge_btn.disabled = true
		return

	var prev := InventoryManager.preview_upgrade(_selected_uid, _blessed_check.button_pressed)
	var item_id := str(_owned_meta_map.get(_selected_uid, ""))
	_pedestal_icon.texture = MetinUITheme.load_icon(item_id)
	var item_meta: Dictionary = DataManager.get_item(item_id)
	_pedestal_name.text = str(item_meta.get("name", "Equipaggiamento"))

	if not prev.has("from_level"):
		_pedestal_tier.text = "MASSIMO +9"
		_rate_bar.value = 100.0
		_rate_lbl.text = str(prev.get("reason", "Livello Massimo"))
		_cost_lbl.text = "--"
		_risk_lbl.text = "Questo oggetto ha gia raggiunto il potere leggendario."
		_forge_btn.disabled = true
		return

	var from_l := int(prev["from_level"])
	var to_l := int(prev["to_level"])
	_pedestal_tier.text = "+%d   ⟶   +%d" % [from_l, to_l]

	var rate_pct := int(round(float(prev.get("success_rate", 0.0)) * 100.0))
	_rate_bar.max_value = 100.0
	_rate_bar.value = float(rate_pct)
	_rate_lbl.text = "Probabilita di Successo: %d%%" % rate_pct
	var bar_col := Color(0.28, 0.82, 0.36) if rate_pct >= 60 else (Color(0.92, 0.64, 0.16) if rate_pct >= 30 else Color(0.86, 0.20, 0.18))
	MetinUITheme.style_progress_bar(_rate_bar, bar_col, Color(0.10, 0.05, 0.04))

	var cost := int(prev.get("yang_cost", 0))
	_cost_lbl.text = "Costo: %d Yang   (Tuoi: %d Yang)" % [cost, GameManager.yang]

	var mats: Array = prev.get("materials", [])
	if mats.is_empty():
		var no_m := Label.new()
		no_m.text = "Materiali: Nessuno richiesto (+0..+3 sicuro)"
		MetinUITheme.style_label_shadow(no_m, Color(0.68, 0.92, 0.72), 11, 2)
		_mats_hbox.add_child(no_m)
	else:
		for m in mats:
			var ok := bool(m.get("satisfied", false))
			var card := Panel.new()
			card.custom_minimum_size = Vector2(158.0, 44.0)
			card.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(Color(0.35, 0.85, 0.42) if ok else Color(0.90, 0.25, 0.22), MetinUITheme.COL_SLOT_BG, 1, 4))
			var mhb := HBoxContainer.new()
			mhb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			mhb.offset_left = 4.0
			mhb.offset_right = -4.0
			mhb.add_theme_constant_override("separation", 6)
			card.add_child(mhb)
			var m_ico := TextureRect.new()
			m_ico.custom_minimum_size = Vector2(30.0, 30.0)
			m_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			m_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			m_ico.texture = MetinUITheme.load_icon(str(m.get("item_id", "")))
			mhb.add_child(m_ico)
			var m_lbl := Label.new()
			m_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			m_lbl.clip_text = true
			m_lbl.text = "%s\n%d / %d" % [str(m.get("name", "")), int(m.get("owned", 0)), int(m.get("needed", 1))]
			MetinUITheme.style_label_shadow(m_lbl, Color(0.55, 1.0, 0.62) if ok else Color(1.0, 0.45, 0.42), 9, 2)
			mhb.add_child(m_lbl)
			_mats_hbox.add_child(card)

	var risk_txt := ""
	if bool(prev.get("destroy_on_fail", false)):
		risk_txt = "ATTENZIONE: Da +4 in poi l'oggetto puo DISTRUGGERSI in caso di fallimento!"
		_risk_lbl.add_theme_color_override("font_color", Color(1.0, 0.38, 0.34))
	else:
		risk_txt = "Esito protetto: l'oggetto non verra distrutto."
		_risk_lbl.add_theme_color_override("font_color", Color(0.52, 0.96, 0.62))
	var aura := int(prev.get("aura_tier", 0))
	if aura >= 7:
		risk_txt += "  ★ Sblocca Aura Shader +%d!" % aura
	if not bool(prev.get("can_upgrade", false)) and str(prev.get("reason", "")) != "":
		risk_txt += "\n" + str(prev.get("reason", ""))
	_risk_lbl.text = risk_txt

	_blessed_check.disabled = not bool(prev.get("has_blessed_scroll", false))
	if _blessed_check.disabled:
		_blessed_check.button_pressed = false
	_forge_btn.disabled = not bool(prev.get("can_upgrade", false))

func _on_forge_pressed() -> void:
	if _selected_uid == "":
		return
	var res := InventoryManager.upgrade_item(_selected_uid, _blessed_check.button_pressed)
	if bool(res.get("destroyed", false)):
		_selected_uid = ""
	refresh()

func _on_upgrade_resolved(success: bool, destroyed: bool, _inst: Dictionary, msg: String) -> void:
	if is_instance_valid(_result_label):
		_result_label.text = msg
		if success:
			_result_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.58))
		elif destroyed:
			_result_label.add_theme_color_override("font_color", Color(1.0, 0.32, 0.28))
		else:
			_result_label.add_theme_color_override("font_color", Color(1.0, 0.80, 0.35))
	if is_instance_valid(_pedestal_panel):
		var flash_c := Color(1.0, 0.88, 0.36) if success else Color(1.0, 0.25, 0.16)
		_pedestal_panel.modulate = flash_c
		var tw := create_tween()
		tw.tween_property(_pedestal_panel, "modulate", Color.WHITE, 0.38)
