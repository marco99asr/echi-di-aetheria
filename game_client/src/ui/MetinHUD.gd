extends Control
class_name MetinHUD
# AAA met1n2 Remastered HUD:
# - Bottom Unified Dragon-Bronze Taskbar: HP & MP Liquid Glass Orbs, 4 Golden EXP Spheres, Level Crest,
#   Painted Skill Slots [1-4] with cooldown sweep & active aura highlight, Potion Quickbar [F1-F4],
#   Yang Display, and Painted Menu Icon Buttons [C] [I] [B] [M].
# - Top-Right Circular Minimap + [M] Full World Map; Top-Center TargetFrameUI; Bottom-Left System Log.
# Root uses MOUSE_FILTER_IGNORE; all interactive panels strictly enforce MOUSE_FILTER_STOP.

var _player: PlayerController3D = null
var _target_frame: TargetFrameUI = null
var _minimap_ui: MinimapWidgetUI = null
var _inventory_ui: InventoryPanelUI = null
var _blacksmith_ui: BlacksmithModalUI = null
var _status_ui: CharacterStatusModalUI = null
var _tooltip_ui: ItemTooltipUI = null
var _hunter_badge_ui: HunterRankBadgeUI = null
var _massacro_ui: MassacroCounterUI = null
var _death_overlay_ui: DeathOverlayUI = null
var _adventure_ui: AdventurePanelUI = null
var _party_ui: PartyPanelUI = null
var _chat_bar_ui: ChatBarUI = null

var _hp_orb: LiquidOrbWidget = null
var _mp_orb: LiquidOrbWidget = null
var _level_lbl: Label = null
var _stat_plus_btn: Button = null
var _exp_orbs_ctrl: Control = null
var _exp_ratio: float = 0.0
var _yang_lbl: Label = null
var _log_box: RichTextLabel = null
var _controls_hint: Label = null

var _skill_buttons: Dictionary = {} # slot_num -> { btn, ico, cd_veil, cd_lbl, skill_meta }
var _quick_buttons: Array[Dictionary] = [] # [{ btn, ico, qty_lbl }]

func _ready() -> void:
	name = "MetinHUD"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_tooltip_ui = ItemTooltipUI.new()

	_target_frame = TargetFrameUI.new()
	add_child(_target_frame)

	_minimap_ui = MinimapWidgetUI.new()
	add_child(_minimap_ui)

	_build_bottom_left_chat_log()
	_build_unified_bottom_taskbar()

	_status_ui = CharacterStatusModalUI.new()
	add_child(_status_ui)

	_inventory_ui = InventoryPanelUI.new()
	_inventory_ui.set_tooltip_ref(_tooltip_ui)
	add_child(_inventory_ui)

	_blacksmith_ui = BlacksmithModalUI.new()
	_blacksmith_ui.set_tooltip_ref(_tooltip_ui)
	add_child(_blacksmith_ui)

	# Funzionalità integrate precedentemente non montate in HUD:
	_hunter_badge_ui = HunterRankBadgeUI.new()
	add_child(_hunter_badge_ui)

	_massacro_ui = MassacroCounterUI.new()
	add_child(_massacro_ui)

	_adventure_ui = AdventurePanelUI.new()
	_adventure_ui.visible = false
	add_child(_adventure_ui)

	_party_ui = PartyPanelUI.new()
	_party_ui.visible = false
	add_child(_party_ui)

	_chat_bar_ui = ChatBarUI.new()
	add_child(_chat_bar_ui)

	_death_overlay_ui = DeathOverlayUI.new()
	add_child(_death_overlay_ui)

	add_child(_tooltip_ui)

	_inventory_ui.request_open_forge.connect(func(uid: String) -> void: _blacksmith_ui.open_for_item(uid))

	GameManager.vitals_changed.connect(_on_vitals_changed)
	GameManager.exp_changed.connect(_on_exp_changed)
	GameManager.stats_changed.connect(_on_stats_changed)
	GameManager.yang_changed.connect(_on_yang_changed)
	GameManager.system_message.connect(_on_system_message)
	InventoryManager.inventory_changed.connect(_refresh_quickbar_counts)
	InventoryManager.quick_slots_changed.connect(_refresh_quickbar_counts)

	_on_vitals_changed(GameManager.hp, GameManager.max_hp, GameManager.mp, GameManager.max_mp)
	_on_exp_changed(GameManager.exp, GameManager.get_exp_required(), GameManager.level)
	_on_stats_changed(GameManager.get_combat_stats())
	_on_yang_changed(GameManager.yang)
	_refresh_skill_buttons()
	_refresh_quickbar_counts()

func bind_player(player_node: PlayerController3D) -> void:
	_player = player_node
	if is_instance_valid(_player):
		_player.target_changed.connect(_on_player_target_changed)
		if _player.has_signal("npc_interacted"):
			_player.npc_interacted.connect(_on_npc_interacted)
	if is_instance_valid(_minimap_ui):
		_minimap_ui.bind_player(player_node)

func _on_player_target_changed(target_node: Node3D) -> void:
	if is_instance_valid(_target_frame):
		_target_frame.set_target(target_node)

# Wrapper pubblico per i servizi NPC dei villaggi (NpcEntity di npcs.json).
func interact_with_npc(npc_type: String) -> void:
	_on_npc_interacted(npc_type)

func _on_npc_interacted(npc_type: String) -> void:
	if npc_type == "blacksmith" and is_instance_valid(_blacksmith_ui):
		_blacksmith_ui.open_for_item()
	elif npc_type == "merchant":
		var red_cnt := InventoryManager.grid.count_item_id("potion_red_s")
		if red_cnt < 10 and GameManager.spend_yang(80):
			InventoryManager.add_item("potion_red_s", 10, 0)
			GameManager.emit_signal("system_message", "Bottegaia: Ecco 10 Pozioni Rosse (P) per 80 Yang!", "success")
		else:
			GameManager.emit_signal("system_message", "Bottegaia: Tieni sempre pozioni su F1-F4 per sopravvivere ai Monoliti!", "info")

func _build_bottom_left_chat_log() -> void:
	var panel := Panel.new()
	panel.name = "CombatLogPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.offset_left = 10.0
	panel.offset_top = -224.0
	panel.offset_right = 332.0
	panel.offset_bottom = -96.0
	panel.add_theme_stylebox_override("panel", MetinUITheme.make_window_style(MetinUITheme.COL_BRONZE, Color(0.04, 0.03, 0.025, 0.78), 5))
	add_child(panel)

	_log_box = RichTextLabel.new()
	_log_box.bbcode_enabled = true
	_log_box.scroll_following = true
	_log_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_log_box.offset_left = 8.0
	_log_box.offset_top = 6.0
	_log_box.offset_right = -8.0
	_log_box.offset_bottom = -6.0
	_log_box.add_theme_font_size_override("normal_font_size", 11)
	_log_box.text = "[color=#ffd166][SISTEMA][/color] Benvenuto ad Aetheria!\n[color=#3ddcff]WASD / Freccette:[/color] Muovi  |  [color=#3ddcff]Q/E o Tasto Centrale:[/color] Camera  |  [color=#3ddcff]1-4:[/color] Skill  |  [color=#3ddcff]F1-F4:[/color] Oggetti/Buff  |  [color=#3ddcff]Spazio:[/color] Combo\n"
	panel.add_child(_log_box)

func _build_unified_bottom_taskbar() -> void:
	var taskbar := Panel.new()
	taskbar.name = "MetinTaskbar"
	taskbar.mouse_filter = Control.MOUSE_FILTER_STOP
	taskbar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	taskbar.offset_left = -454.0
	taskbar.offset_top = -88.0
	taskbar.offset_right = 454.0
	taskbar.offset_bottom = -8.0
	taskbar.add_theme_stylebox_override("panel", MetinUITheme.make_window_style(MetinUITheme.COL_GOLD, MetinUITheme.COL_OBSIDIAN, 7))
	add_child(taskbar)

	var main_hb := HBoxContainer.new()
	main_hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_hb.offset_left = 10.0
	main_hb.offset_top = 4.0
	main_hb.offset_right = -10.0
	main_hb.offset_bottom = -4.0
	main_hb.add_theme_constant_override("separation", 10)
	main_hb.mouse_filter = Control.MOUSE_FILTER_STOP
	taskbar.add_child(main_hb)

	# === LEFT: Glass HP/MP Orbs + Level Crest + 4 Golden EXP Orbs ===
	var left_hb := HBoxContainer.new()
	left_hb.add_theme_constant_override("separation", 7)
	left_hb.mouse_filter = Control.MOUSE_FILTER_STOP
	main_hb.add_child(left_hb)

	_hp_orb = LiquidOrbWidget.new()
	_hp_orb.configure(false, 64.0)
	left_hb.add_child(_hp_orb)

	_mp_orb = LiquidOrbWidget.new()
	_mp_orb.configure(true, 64.0)
	left_hb.add_child(_mp_orb)

	var exp_vb := VBoxContainer.new()
	exp_vb.custom_minimum_size = Vector2(114.0, 0.0)
	exp_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	exp_vb.add_theme_constant_override("separation", 4)
	left_hb.add_child(exp_vb)

	var lvl_row := HBoxContainer.new()
	lvl_row.add_theme_constant_override("separation", 6)
	exp_vb.add_child(lvl_row)

	_level_lbl = Label.new()
	_level_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MetinUITheme.style_label_shadow(_level_lbl, MetinUITheme.COL_GOLD, 13, 3)
	lvl_row.add_child(_level_lbl)

	_stat_plus_btn = Button.new()
	_stat_plus_btn.text = "+Stat"
	_stat_plus_btn.custom_minimum_size = Vector2(42.0, 20.0)
	_stat_plus_btn.focus_mode = Control.FOCUS_NONE
	_stat_plus_btn.add_theme_font_size_override("font_size", 10)
	MetinUITheme.style_button(_stat_plus_btn, MetinUITheme.COL_GOLD, Color(0.32, 0.16, 0.05))
	_stat_plus_btn.pressed.connect(func() -> void: _toggle_panel(_status_ui))
	lvl_row.add_child(_stat_plus_btn)

	_exp_orbs_ctrl = Control.new()
	_exp_orbs_ctrl.custom_minimum_size = Vector2(114.0, 28.0)
	_exp_orbs_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	_exp_orbs_ctrl.draw.connect(_on_draw_exp_orbs)
	exp_vb.add_child(_exp_orbs_ctrl)

	# Bronze Vertical Divider
	var div1 := Panel.new()
	div1.custom_minimum_size = Vector2(2.0, 56.0)
	div1.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(MetinUITheme.COL_BRONZE, MetinUITheme.COL_BRONZE, 0, 1))
	main_hb.add_child(div1)

	# === CENTER: Painted Skill Slots [1-4] + Potion Quickbar [F1-F4] ===
	var center_hb := HBoxContainer.new()
	center_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	center_hb.add_theme_constant_override("separation", 5)
	center_hb.mouse_filter = Control.MOUSE_FILTER_STOP
	main_hb.add_child(center_hb)

	var skill_keycaps := { 1: "1/Q", 2: "2/W", 3: "3/E", 4: "4/R" }
	for slot_num in [1, 2, 3, 4]:
		var btn := _create_painted_action_slot(str(skill_keycaps.get(slot_num, str(slot_num))))
		var captured_slot: int = slot_num
		btn.pressed.connect(func() -> void:
			if is_instance_valid(_player):
				_player.cast_skill_slot(captured_slot)
		)
		var ico := btn.get_node("Icon") as TextureRect
		var cd_veil := btn.get_node("CDVeil") as ColorRect
		var cd_lbl := btn.get_node("CDLabel") as Label

		btn.mouse_entered.connect(func() -> void:
			var entry: Dictionary = _skill_buttons.get(captured_slot, {})
			var sk_m: Dictionary = entry.get("skill_meta", {})
			if is_instance_valid(_tooltip_ui) and not sk_m.is_empty():
				_tooltip_ui.show_skill(sk_m)
		)
		btn.mouse_exited.connect(func() -> void:
			if is_instance_valid(_tooltip_ui):
				_tooltip_ui.hide_tip()
		)
		center_hb.add_child(btn)
		_skill_buttons[slot_num] = { "btn": btn, "ico": ico, "cd_veil": cd_veil, "cd_lbl": cd_lbl, "skill_meta": {} }

	var slot_sep := Panel.new()
	slot_sep.custom_minimum_size = Vector2(2.0, 44.0)
	slot_sep.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(MetinUITheme.COL_BRONZE, MetinUITheme.COL_BRONZE, 0, 1))
	center_hb.add_child(slot_sep)

	for qi in range(4):
		var qbtn := _create_painted_action_slot("F%d" % (qi + 1))
		var captured_qi: int = qi
		qbtn.pressed.connect(func() -> void: InventoryManager.use_quick_slot(captured_qi))
		var ico := qbtn.get_node("Icon") as TextureRect
		var qty_lbl := qbtn.get_node("BottomBadge") as Label

		qbtn.mouse_entered.connect(func() -> void:
			var iid := InventoryManager.quick_slots[captured_qi] if captured_qi < InventoryManager.quick_slots.size() else ""
			if is_instance_valid(_tooltip_ui) and iid != "":
				_tooltip_ui.show_item(iid, 0, InventoryManager.grid.count_item_id(iid), false)
		)
		qbtn.mouse_exited.connect(func() -> void:
			if is_instance_valid(_tooltip_ui):
				_tooltip_ui.hide_tip()
		)
		center_hb.add_child(qbtn)
		_quick_buttons.append({ "btn": qbtn, "ico": ico, "qty_lbl": qty_lbl })

	# Bronze Vertical Divider
	var div2 := Panel.new()
	div2.custom_minimum_size = Vector2(2.0, 56.0)
	div2.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(MetinUITheme.COL_BRONZE, MetinUITheme.COL_BRONZE, 0, 1))
	main_hb.add_child(div2)

	# === RIGHT: Yang Counter + 4 Painted Ornate HUD Menu Buttons [C] [I] [B] [M] ===
	var right_vb := VBoxContainer.new()
	right_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	right_vb.add_theme_constant_override("separation", 4)
	right_vb.mouse_filter = Control.MOUSE_FILTER_STOP
	main_hb.add_child(right_vb)

	var yang_hb := HBoxContainer.new()
	yang_hb.add_theme_constant_override("separation", 5)
	right_vb.add_child(yang_hb)
	var y_ico := TextureRect.new()
	y_ico.custom_minimum_size = Vector2(16.0, 16.0)
	y_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	y_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	y_ico.texture = MetinUITheme.load_icon("yang")
	yang_hb.add_child(y_ico)
	_yang_lbl = Label.new()
	MetinUITheme.style_label_shadow(_yang_lbl, MetinUITheme.COL_GOLD, 12, 3)
	yang_hb.add_child(_yang_lbl)

	var menu_hb := HBoxContainer.new()
	menu_hb.add_theme_constant_override("separation", 4)
	menu_hb.mouse_filter = Control.MOUSE_FILTER_STOP
	right_vb.add_child(menu_hb)

	for m_cfg in [
		["btn_character", "C", "Personaggio [C]", func() -> void: _toggle_panel(_status_ui)],
		["btn_inventory", "I", "Inventario [I]",  func() -> void: _toggle_panel(_inventory_ui)],
		["btn_blacksmith","B", "Fabbro [B]",      func() -> void: _toggle_blacksmith()],
		["btn_map",       "M", "Mappa [M]",       func() -> void: _minimap_ui.toggle_world_map()],
		["btn_character", "J", "Avventura [J]",   func() -> void: _toggle_panel(_adventure_ui)],
		["btn_character", "P", "Gruppo [P]",      func() -> void: _toggle_panel(_party_ui)]
	]:
		var mbtn := Button.new()
		mbtn.custom_minimum_size = Vector2(38.0, 38.0)
		mbtn.focus_mode = Control.FOCUS_NONE
		mbtn.mouse_filter = Control.MOUSE_FILTER_STOP
		mbtn.tooltip_text = str(m_cfg[2])
		MetinUITheme.style_button(mbtn, MetinUITheme.COL_BRONZE, MetinUITheme.COL_SLOT_BG, 4)

		var mico := TextureRect.new()
		mico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mico.offset_left = 4.0
		mico.offset_top = 4.0
		mico.offset_right = -4.0
		mico.offset_bottom = -4.0
		mico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mico.texture = MetinUITheme.load_icon(str(m_cfg[0]))
		mico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mbtn.add_child(mico)

		var key_tag := Label.new()
		key_tag.set_anchors_preset(Control.PRESET_TOP_LEFT)
		key_tag.offset_left = 2.0
		key_tag.offset_top = 0.0
		key_tag.text = str(m_cfg[1])
		MetinUITheme.style_label_shadow(key_tag, MetinUITheme.COL_GOLD, 9, 3)
		key_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mbtn.add_child(key_tag)

		var cb: Callable = m_cfg[3]
		mbtn.pressed.connect(cb)
		menu_hb.add_child(mbtn)

func _create_painted_action_slot(key_txt: String) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(46.0, 48.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	MetinUITheme.style_button(btn, MetinUITheme.COL_BRONZE, MetinUITheme.COL_SLOT_BG, 4)

	var ico := TextureRect.new()
	ico.name = "Icon"
	ico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ico.offset_left = 4.0
	ico.offset_top = 4.0
	ico.offset_right = -4.0
	ico.offset_bottom = -4.0
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(ico)

	var cd_veil := ColorRect.new()
	cd_veil.name = "CDVeil"
	cd_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cd_veil.offset_left = 2.0
	cd_veil.offset_top = 2.0
	cd_veil.offset_right = -2.0
	cd_veil.offset_bottom = -2.0
	cd_veil.color = Color(0.03, 0.02, 0.02, 0.72)
	cd_veil.visible = false
	cd_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(cd_veil)

	var key_lbl := Label.new()
	key_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	key_lbl.offset_left = 3.0
	key_lbl.offset_top = 1.0
	key_lbl.text = key_txt
	MetinUITheme.style_label_shadow(key_lbl, MetinUITheme.COL_GOLD, 9, 3)
	key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(key_lbl)

	var cd_lbl := Label.new()
	cd_lbl.name = "CDLabel"
	cd_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cd_lbl.visible = false
	MetinUITheme.style_label_shadow(cd_lbl, Color(1.0, 0.90, 0.36), 13, 4)
	cd_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(cd_lbl)

	var bot_lbl := Label.new()
	bot_lbl.name = "BottomBadge"
	bot_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bot_lbl.offset_left = -28.0
	bot_lbl.offset_top = -14.0
	bot_lbl.offset_right = -3.0
	bot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	MetinUITheme.style_label_shadow(bot_lbl, Color.WHITE, 9, 3)
	bot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(bot_lbl)

	return btn

func _on_draw_exp_orbs() -> void:
	if not is_instance_valid(_exp_orbs_ctrl):
		return
	var r := 11.5
	for i in range(4):
		var center := Vector2(15.0 + float(i) * 28.0, 14.0)
		_exp_orbs_ctrl.draw_circle(center, r, Color(0.08, 0.06, 0.04, 0.96))
		var orb_fill := clampf((_exp_ratio - float(i) * 0.25) / 0.25, 0.0, 1.0)
		if orb_fill > 0.01:
			var fill_r := r * (0.34 + 0.62 * orb_fill)
			_exp_orbs_ctrl.draw_circle(center, fill_r, Color(0.96, 0.76, 0.16, 0.95))
			_exp_orbs_ctrl.draw_circle(center + Vector2(-3.0, -3.0), fill_r * 0.36, Color(1.0, 0.96, 0.72, 0.78))
		_exp_orbs_ctrl.draw_arc(center, r, 0.0, TAU, 24, MetinUITheme.COL_BRONZE, 1.8, true)

func _toggle_panel(p_ctrl: Control) -> void:
	if is_instance_valid(p_ctrl):
		p_ctrl.visible = not p_ctrl.visible
		if p_ctrl.visible:
			p_ctrl.move_to_front()

func _toggle_blacksmith() -> void:
	if not is_instance_valid(_blacksmith_ui):
		return
	if _blacksmith_ui.visible:
		_blacksmith_ui.visible = false
	else:
		_blacksmith_ui.open_for_item()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		var focused := get_viewport().gui_get_focus_owner()
		if focused is LineEdit or focused is TextEdit:
			return
		if ke.keycode == KEY_I:
			_toggle_panel(_inventory_ui)
		elif ke.keycode == KEY_B:
			_toggle_blacksmith()
		elif ke.keycode == KEY_C:
			_toggle_panel(_status_ui)
		elif ke.keycode == KEY_J:
			_toggle_panel(_adventure_ui)
		elif ke.keycode == KEY_P:
			_toggle_panel(_party_ui)
		elif ke.keycode == KEY_M and is_instance_valid(_minimap_ui):
			_minimap_ui.toggle_world_map()
		elif ke.keycode == KEY_F10:
			if ResourceLoader.exists("res://scenes/Login.tscn"):
				get_tree().change_scene_to_file("res://scenes/Login.tscn")
		elif ke.keycode == KEY_ESCAPE:
			if is_instance_valid(_minimap_ui) and _minimap_ui.is_world_map_open():
				_minimap_ui.toggle_world_map()
			elif is_instance_valid(_blacksmith_ui) and _blacksmith_ui.visible:
				_blacksmith_ui.visible = false
			elif is_instance_valid(_inventory_ui) and _inventory_ui.visible:
				_inventory_ui.visible = false
			elif is_instance_valid(_status_ui) and _status_ui.visible:
				_status_ui.visible = false
			elif is_instance_valid(_adventure_ui) and _adventure_ui.visible:
				_adventure_ui.visible = false
			elif is_instance_valid(_party_ui) and _party_ui.visible:
				_party_ui.visible = false

func _process(_delta: float) -> void:
	for slot_num in _skill_buttons.keys():
		var entry: Dictionary = _skill_buttons[slot_num]
		var sk_m: Dictionary = entry.get("skill_meta", {})
		var sid := str(sk_m.get("id", ""))
		var cd_veil := entry.get("cd_veil") as ColorRect
		var cd_lbl := entry.get("cd_lbl") as Label
		var btn := entry.get("btn") as Button
		if sid == "" or not is_instance_valid(cd_lbl) or not is_instance_valid(cd_veil):
			continue
		var rem := CombatManager.get_skill_remaining_cd(sid)
		var is_buff_active := GameManager.active_buffs.has(sid)
		if rem > 0.05:
			cd_veil.visible = true
			cd_lbl.visible = true
			cd_lbl.text = "%ds" % int(ceil(rem))
			var total_cd := maxf(1.0, float(sk_m.get("cooldown_sec", 10.0)))
			cd_veil.anchor_top = 1.0 - clampf(rem / total_cd, 0.0, 1.0)
			if is_instance_valid(btn):
				btn.modulate = Color(0.85, 0.85, 0.90)
		else:
			cd_veil.visible = false
			cd_lbl.visible = false
			if is_instance_valid(btn):
				btn.modulate = Color(1.15, 1.08, 0.78) if is_buff_active else Color.WHITE

func _refresh_skill_buttons() -> void:
	var class_skills := DataManager.get_skills_for_class(GameManager.class_id)
	for slot_num in _skill_buttons.keys():
		var entry: Dictionary = _skill_buttons[slot_num]
		var ico := entry.get("ico") as TextureRect
		entry["skill_meta"] = {}
		if is_instance_valid(ico):
			ico.texture = null
		for sk in class_skills:
			if int(sk.get("slot", 0)) == int(slot_num):
				entry["skill_meta"] = sk
				if is_instance_valid(ico):
					ico.texture = MetinUITheme.load_icon(str(sk.get("id", "")))

func _refresh_quickbar_counts() -> void:
	for i in range(mini(_quick_buttons.size(), InventoryManager.quick_slots.size())):
		var qb := _quick_buttons[i]
		var ico := qb["ico"] as TextureRect
		var qty_lbl := qb["qty_lbl"] as Label
		var iid := InventoryManager.quick_slots[i]
		if iid == "":
			ico.texture = null
			qty_lbl.text = ""
			continue
		ico.texture = MetinUITheme.load_icon(iid)
		var qty := InventoryManager.grid.count_item_id(iid)
		qty_lbl.text = "%d" % qty
		qty_lbl.modulate = Color.WHITE if qty > 0 else Color(0.5, 0.45, 0.45)

func _on_vitals_changed(cur_hp: int, cur_max_hp: int, cur_mp: int, cur_max_mp: int) -> void:
	if is_instance_valid(_hp_orb):
		_hp_orb.set_vitals(cur_hp, cur_max_hp, "HP")
	if is_instance_valid(_mp_orb):
		_mp_orb.set_vitals(cur_mp, cur_max_mp, "MP")

func _on_exp_changed(cur_exp: int, req_exp: int, lvl: int) -> void:
	if is_instance_valid(_level_lbl):
		_level_lbl.text = "Lv. %d" % lvl
	_exp_ratio = clampf(float(cur_exp) / maxf(1.0, float(req_exp)), 0.0, 1.0)
	if is_instance_valid(_exp_orbs_ctrl):
		_exp_orbs_ctrl.queue_redraw()
		_exp_orbs_ctrl.tooltip_text = "EXP: %d / %d (%.1f%%)" % [cur_exp, req_exp, _exp_ratio * 100.0]

func _on_stats_changed(_stats: Dictionary) -> void:
	if is_instance_valid(_stat_plus_btn):
		_stat_plus_btn.visible = GameManager.stat_points > 0
		_stat_plus_btn.tooltip_text = "Punti Status disponibili: %d [Premi C]" % GameManager.stat_points

func _on_yang_changed(new_yang: int) -> void:
	if is_instance_valid(_yang_lbl):
		_yang_lbl.text = "%d Yang" % new_yang

func _on_system_message(text: String, severity: String) -> void:
	if not is_instance_valid(_log_box):
		return
	var col := "#e8dcc4"
	if severity == "success":
		col = "#66ff99"
	elif severity == "warning":
		col = "#ff9f43"
	_log_box.append_text("[color=%s]%s[/color]\n" % [col, text])
