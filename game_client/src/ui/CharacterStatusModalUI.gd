extends Panel
class_name CharacterStatusModalUI
# Toggleable [C] met1n2 Character Sheet showing base attributes (VIT/INT/STR/DEX) with + buttons
# and complete derived combat metrics (ATK, MAG ATK, DEF, Crit %, Pierce %, Speed).

var _header_sub: Label = null
var _exp_bar: ProgressBar = null
var _exp_lbl: Label = null
var _pts_lbl: Label = null
var _attr_rows: Dictionary = {} # stat_key -> { val_lbl, plus_btn }
var _derived_lbl: RichTextLabel = null

func _ready() -> void:
	name = "CharacterStatusModalUI"
	add_to_group("ui_panels")
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	custom_minimum_size = Vector2(288.0, 390.0)
	set_anchors_preset(Control.PRESET_CENTER_LEFT)
	offset_left = 20.0
	offset_top = -205.0
	offset_right = 308.0
	offset_bottom = 185.0

	add_theme_stylebox_override("panel", MetinUITheme.make_window_style(MetinUITheme.COL_GOLD, MetinUITheme.COL_MAHOGANY))
	_build_ui()

	GameManager.stats_changed.connect(func(_s: Dictionary) -> void: refresh())
	GameManager.exp_changed.connect(func(_e: int, _req: int, _lvl: int) -> void: refresh())
	refresh()

func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 10.0
	root.offset_top = 8.0
	root.offset_right = -10.0
	root.offset_bottom = -8.0
	root.add_theme_constant_override("separation", 8)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	# Title bar with crest icon
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	root.add_child(hdr)

	var crest := TextureRect.new()
	crest.custom_minimum_size = Vector2(32.0, 32.0)
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.texture = MetinUITheme.load_icon("btn_character")
	hdr.add_child(crest)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title_box)

	var title := Label.new()
	title.text = "PERSONAGGIO [C]"
	MetinUITheme.style_label_shadow(title, MetinUITheme.COL_GOLD, 13, 3)
	title_box.add_child(title)

	_header_sub = Label.new()
	MetinUITheme.style_label_shadow(_header_sub, MetinUITheme.COL_TEXT_IVORY, 11, 2)
	title_box.add_child(_header_sub)

	var cls := Button.new()
	cls.text = "X"
	cls.custom_minimum_size = Vector2(26.0, 26.0)
	cls.focus_mode = Control.FOCUS_NONE
	MetinUITheme.style_button(cls, MetinUITheme.COL_CRIMSON)
	cls.pressed.connect(func() -> void: visible = false)
	hdr.add_child(cls)

	# EXP Bar
	_exp_bar = ProgressBar.new()
	_exp_bar.custom_minimum_size = Vector2(0.0, 18.0)
	MetinUITheme.style_progress_bar(_exp_bar, Color(0.95, 0.74, 0.20), Color(0.12, 0.08, 0.04))
	root.add_child(_exp_bar)

	_exp_lbl = Label.new()
	_exp_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_exp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_exp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	MetinUITheme.style_label_shadow(_exp_lbl, Color.WHITE, 10, 3)
	_exp_bar.add_child(_exp_lbl)

	# Stat points header
	_pts_lbl = Label.new()
	MetinUITheme.style_label_shadow(_pts_lbl, Color(0.45, 1.0, 0.56), 11, 2)
	root.add_child(_pts_lbl)

	# VIT / INT / STR / DEX Allocation Rows
	var attrs_panel := PanelContainer.new()
	attrs_panel.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(MetinUITheme.COL_BRONZE, MetinUITheme.COL_SLOT_BG, 1, 4))
	root.add_child(attrs_panel)

	var attrs_vb := VBoxContainer.new()
	attrs_vb.add_theme_constant_override("separation", 5)
	attrs_panel.add_child(attrs_vb)

	for row_cfg in [
		["vit", "VIT (Vitalita)", Color(1.0, 0.45, 0.45)],
		["int", "INT (Intelligenza)", Color(0.45, 0.78, 1.0)],
		["str", "STR (Forza)", Color(1.0, 0.68, 0.34)],
		["dex", "DEX (Destrezza)", Color(0.55, 0.96, 0.60)]
	]:
		var skey := str(row_cfg[0])
		var sname := str(row_cfg[1])
		var scol: Color = row_cfg[2]

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		attrs_vb.add_child(row)

		var lbl := Label.new()
		lbl.text = sname
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		MetinUITheme.style_label_shadow(lbl, scol, 11, 2)
		row.add_child(lbl)

		var v_lbl := Label.new()
		v_lbl.custom_minimum_size = Vector2(36.0, 0.0)
		v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		MetinUITheme.style_label_shadow(v_lbl, Color.WHITE, 12, 3)
		row.add_child(v_lbl)

		var pbtn := Button.new()
		pbtn.text = "+"
		pbtn.custom_minimum_size = Vector2(26.0, 22.0)
		pbtn.focus_mode = Control.FOCUS_NONE
		MetinUITheme.style_button(pbtn, MetinUITheme.COL_GOLD, Color(0.28, 0.16, 0.05))
		var captured := skey
		pbtn.pressed.connect(func() -> void:
			# Online: allocazione autoritativa — il server risponde con STATS_UPDATED.
			if OnlineSessionBridge.is_online and OnlineSessionBridge.active_net != null:
				OnlineSessionBridge.active_net.send_allocate_stat(captured)
			else:
				GameManager.spend_stat_point(captured)
		)
		row.add_child(pbtn)

		_attr_rows[skey] = { "val_lbl": v_lbl, "plus_btn": pbtn }

	# Derived Combat Stats Block
	var det_panel := PanelContainer.new()
	det_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	det_panel.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(MetinUITheme.COL_BRONZE, MetinUITheme.COL_SLOT_BG, 1, 4))
	root.add_child(det_panel)

	_derived_lbl = RichTextLabel.new()
	_derived_lbl.bbcode_enabled = true
	_derived_lbl.scroll_active = false
	_derived_lbl.add_theme_font_size_override("normal_font_size", 11)
	det_panel.add_child(_derived_lbl)

func refresh() -> void:
	if not is_instance_valid(_derived_lbl):
		return
	var stats := GameManager.get_combat_stats()
	if is_instance_valid(_header_sub):
		_header_sub.text = "%s  •  Guerriero Lv.%d" % [GameManager.player_name, GameManager.level]

	var req := maxi(1, GameManager.get_exp_required())
	_exp_bar.max_value = float(req)
	_exp_bar.value = float(GameManager.exp)
	_exp_lbl.text = "EXP: %d / %d (%.1f%%)" % [GameManager.exp, req, (float(GameManager.exp) / float(req)) * 100.0]

	var pts := GameManager.stat_points
	_pts_lbl.text = "Punti Status Disponibili: %d" % pts if pts > 0 else "Nessun punto status disponibile"
	_pts_lbl.modulate = Color(1.0, 1.0, 1.0) if pts > 0 else Color(0.7, 0.65, 0.58)

	var vals := {
		"vit": int(stats.get("vit", 0)),
		"int": int(stats.get("int", 0)),
		"str": int(stats.get("str", 0)),
		"dex": int(stats.get("dex", 0))
	}
	for k in _attr_rows.keys():
		var row: Dictionary = _attr_rows[k]
		(row["val_lbl"] as Label).text = str(vals.get(k, 0))
		(row["plus_btn"] as Button).disabled = (pts <= 0)

	_derived_lbl.text = "\n".join([
		"[color=#ffd166]Valore d'Attacco:[/color]  %d - %d" % [int(stats.get("phys_atk_min", 0)), int(stats.get("phys_atk_max", 0))],
		"[color=#73d2ff]Attacco Magico:[/color]  %d - %d" % [int(stats.get("mag_atk_min", 0)), int(stats.get("mag_atk_max", 0))],
		"[color=#90e898]Difesa Fisica / Magica:[/color]  %d / %d" % [int(stats.get("phys_def", 0)), int(stats.get("mag_def", 0))],
		"[color=#ff7f7f]Critico / Trafiggente:[/color]  %.1f%% / %.1f%%" % [float(stats.get("crit_chance", 0.0)) * 100.0, float(stats.get("pierce_chance", 0.0)) * 100.0],
		"[color=#e8dcc4]Velocita d'Attacco:[/color]  %.0f%%" % float(stats.get("attack_speed", 100.0)),
		"[color=#8be9fd]Livello Arma Attuale:[/color]  +%d" % int(stats.get("weapon_upgrade_level", 0))
	])
