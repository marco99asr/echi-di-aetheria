extends Panel
class_name WorldAtlasModalUI
# Atlante Continentale Interattivo di Aetheria (10 Regioni + World Map Complessiva + Concept 2D + Viaggio Live).

signal region_selected(region_data: Dictionary)

var _selected_id: String = "solaris_valley"
var _map_tex_rect: TextureRect = null
var _pin_overlay: Control = null
var _pin_buttons: Dictionary = {}
var _quick_buttons: Dictionary = {}

var _concept_rect: TextureRect = null
var _title_lbl: Label = null
var _subtitle_lbl: Label = null
var _meta_lbl: Label = null
var _lore_lbl: Label = null
var _travel_btn: Button = null
var _status_lbl: Label = null

func _ready() -> void:
	name = "WorldAtlasModalUI"
	add_to_group("blocking_modals")
	add_to_group("ui_panels")
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -560.0
	offset_top = -325.0
	offset_right = 560.0
	offset_bottom = 325.0
	add_theme_stylebox_override("panel", MetinUITheme.make_window_style(MetinUITheme.COL_SYSTEM_CYAN))

	_build_ui()
	_select_region(WorldRegionPresets.active_region_id)

func _build_ui() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vb.offset_left = 14.0
	root_vb.offset_top = 10.0
	root_vb.offset_right = -14.0
	root_vb.offset_bottom = -10.0
	root_vb.add_theme_constant_override("separation", 8)
	root_vb.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root_vb)

	# Header Bar
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	root_vb.add_child(hdr)

	var ttl := Label.new()
	ttl.text = "ATLANTE MONDIALE DI AETHERIA  —  10 REGIONI DEL CONTINENTE [M]"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MetinUITheme.style_label_shadow(ttl, MetinUITheme.COL_GOLD, 16, 4)
	hdr.add_child(ttl)

	_status_lbl = Label.new()
	_status_lbl.text = "Regione Attiva: Valle di Solaris"
	MetinUITheme.style_label_shadow(_status_lbl, MetinUITheme.COL_SYSTEM_CYAN, 12, 3)
	hdr.add_child(_status_lbl)

	var cls := Button.new()
	cls.text = "Chiudi [ESC]"
	cls.focus_mode = Control.FOCUS_NONE
	cls.add_theme_font_size_override("font_size", 11)
	MetinUITheme.style_button(cls, MetinUITheme.COL_CRIMSON)
	cls.pressed.connect(func() -> void: visible = false)
	hdr.add_child(cls)

	# Main Split: Left 16:9 World Map (66%) + Right Region Dossier & 2D Concept Art (34%)
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	root_vb.add_child(split)

	# Left World Map Frame
	var map_frame := Panel.new()
	map_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_stretch_ratio = 2.05
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(MetinUITheme.COL_GOLD, Color(0.03, 0.04, 0.07), 2, 6))
	split.add_child(map_frame)

	_map_tex_rect = TextureRect.new()
	_map_tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_tex_rect.offset_left = 4.0
	_map_tex_rect.offset_top = 4.0
	_map_tex_rect.offset_right = -4.0
	_map_tex_rect.offset_bottom = -4.0
	_map_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	var wtex := ProceduralTerrain.load_texture_safe("res://assets/ui/world_map_aetheria.png")
	if wtex:
		_map_tex_rect.texture = wtex
	map_frame.add_child(_map_tex_rect)

	_pin_overlay = Control.new()
	_pin_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pin_overlay.mouse_filter = Control.MOUSE_FILTER_PASS
	_pin_overlay.resized.connect(_layout_region_pins)
	_map_tex_rect.add_child(_pin_overlay)

	for reg in WorldRegionPresets.get_all_regions():
		var rid := str(reg["id"])
		var idx := int(reg["index"])
		var rank := str(reg["rank"])
		var rcol := _rank_color(rank)

		var btn := Button.new()
		btn.text = "%d" % idx
		btn.tooltip_text = "%02d · %s (%s | Rango %s)" % [idx, str(reg["name"]), str(reg["level_range"]), rank]
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(28.0, 28.0)
		btn.size = Vector2(28.0, 28.0)
		btn.add_theme_font_size_override("font_size", 11)
		btn.add_theme_stylebox_override("normal", _make_pin_style(rcol, false))
		btn.add_theme_stylebox_override("hover", _make_pin_style(Color.WHITE, true))
		btn.add_theme_stylebox_override("pressed", _make_pin_style(MetinUITheme.COL_SYSTEM_CYAN, true))
		btn.pressed.connect(func() -> void: _select_region(rid))
		_pin_overlay.add_child(btn)
		_pin_buttons[rid] = btn

	# Right Region Dossier Panel
	var dossier := Panel.new()
	dossier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dossier.size_flags_stretch_ratio = 1.05
	dossier.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dossier.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(MetinUITheme.COL_BRONZE, Color(0.05, 0.06, 0.10, 0.96), 2, 6))
	split.add_child(dossier)

	var dvb := VBoxContainer.new()
	dvb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dvb.offset_left = 10.0
	dvb.offset_top = 10.0
	dvb.offset_right = -10.0
	dvb.offset_bottom = -10.0
	dvb.add_theme_constant_override("separation", 8)
	dossier.add_child(dvb)

	# 2D Concept Art Frame
	var concept_frame := Panel.new()
	concept_frame.custom_minimum_size = Vector2(0.0, 198.0)
	concept_frame.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(MetinUITheme.COL_SYSTEM_CYAN, Color(0.02, 0.03, 0.05), 2, 5))
	dvb.add_child(concept_frame)

	_concept_rect = TextureRect.new()
	_concept_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_concept_rect.offset_left = 3.0
	_concept_rect.offset_top = 3.0
	_concept_rect.offset_right = -3.0
	_concept_rect.offset_bottom = -3.0
	_concept_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_concept_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	concept_frame.add_child(_concept_rect)

	_title_lbl = Label.new()
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MetinUITheme.style_label_shadow(_title_lbl, MetinUITheme.COL_GOLD, 16, 4)
	dvb.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MetinUITheme.style_label_shadow(_subtitle_lbl, MetinUITheme.COL_SYSTEM_CYAN, 11, 2)
	dvb.add_child(_subtitle_lbl)

	_meta_lbl = Label.new()
	MetinUITheme.style_label_shadow(_meta_lbl, MetinUITheme.COL_TEXT_IVORY, 12, 3)
	dvb.add_child(_meta_lbl)

	_lore_lbl = Label.new()
	_lore_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lore_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	MetinUITheme.style_label_shadow(_lore_lbl, Color(0.84, 0.87, 0.94), 11, 2)
	dvb.add_child(_lore_lbl)

	_travel_btn = Button.new()
	_travel_btn.text = "VIAGGIA NELLA REGIONE"
	_travel_btn.custom_minimum_size = Vector2(0.0, 38.0)
	_travel_btn.focus_mode = Control.FOCUS_NONE
	_travel_btn.add_theme_font_size_override("font_size", 13)
	MetinUITheme.style_button(_travel_btn, MetinUITheme.COL_SYSTEM_CYAN)
	_travel_btn.pressed.connect(_on_travel_pressed)
	dvb.add_child(_travel_btn)

	# Bottom Quick-Select Strip for all 10 Regions
	var strip := GridContainer.new()
	strip.columns = 5
	strip.add_theme_constant_override("h_separation", 6)
	strip.add_theme_constant_override("v_separation", 5)
	root_vb.add_child(strip)

	for reg in WorldRegionPresets.get_all_regions():
		var rid := str(reg["id"])
		var idx := int(reg["index"])
		var qb := Button.new()
		qb.text = "%02d · %s [%s]" % [idx, str(reg["name"]), str(reg["rank"])]
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.focus_mode = Control.FOCUS_NONE
		qb.clip_text = true
		qb.add_theme_font_size_override("font_size", 10)
		MetinUITheme.style_button(qb, _rank_color(str(reg["rank"])))
		qb.pressed.connect(func() -> void: _select_region(rid))
		strip.add_child(qb)
		_quick_buttons[rid] = qb

	call_deferred("_layout_region_pins")

func _layout_region_pins() -> void:
	if not is_instance_valid(_pin_overlay):
		return
	var sz := _pin_overlay.size
	if sz.x <= 10.0 or sz.y <= 10.0:
		return
	for reg in WorldRegionPresets.get_all_regions():
		var rid := str(reg["id"])
		var btn := _pin_buttons.get(rid) as Button
		if not is_instance_valid(btn):
			continue
		var uv: Vector2 = reg["map_uv"]
		btn.position = Vector2(uv.x * sz.x - btn.size.x * 0.5, uv.y * sz.y - btn.size.y * 0.5)

func _select_region(region_id: String) -> void:
	_selected_id = region_id
	var reg := WorldRegionPresets.get_region(region_id)
	var idx := int(reg["index"])
	var rank := str(reg["rank"])

	if is_instance_valid(_title_lbl):
		_title_lbl.text = "%02d · %s" % [idx, str(reg["name"])]
	if is_instance_valid(_subtitle_lbl):
		_subtitle_lbl.text = str(reg["subtitle"])
	if is_instance_valid(_meta_lbl):
		_meta_lbl.text = "Livello: %s   |   Rango Gate: %s" % [str(reg["level_range"]), rank]
		_meta_lbl.add_theme_color_override("font_color", _rank_color(rank))
	if is_instance_valid(_lore_lbl):
		_lore_lbl.text = str(reg["lore"])

	if is_instance_valid(_concept_rect):
		var ctex := ProceduralTerrain.load_texture_safe(str(reg["concept_path"]))
		if ctex == null:
			ctex = ProceduralTerrain.load_texture_safe("res://assets/ui/world_map_aetheria.png")
		_concept_rect.texture = ctex

	for rid_key in _pin_buttons.keys():
		var btn := _pin_buttons[rid_key] as Button
		if not is_instance_valid(btn):
			continue
		var rdata := WorldRegionPresets.get_region(str(rid_key))
		var is_sel := str(rid_key) == _selected_id
		var is_act := str(rid_key) == WorldRegionPresets.active_region_id
		var col := MetinUITheme.COL_SYSTEM_CYAN if is_sel else (_rank_color(str(rdata["rank"])) if not is_act else MetinUITheme.COL_GOLD)
		btn.add_theme_stylebox_override("normal", _make_pin_style(col, is_sel or is_act))

func _on_travel_pressed() -> void:
	var world_root := _find_world_root()
	var reg := WorldRegionPresets.apply_region_to_world(world_root, _selected_id, true)
	if is_instance_valid(_status_lbl):
		_status_lbl.text = "Regione Attiva: %s" % str(reg["name"])
	region_selected.emit(reg)
	if Engine.has_singleton("GameManager") or get_node_or_null("/root/GameManager") != null:
		var gm := get_node_or_null("/root/GameManager")
		if gm != null and gm.has_signal("system_message"):
			gm.emit_signal("system_message", "Viaggio completato: %s (%s · Rango %s)" % [str(reg["name"]), str(reg["level_range"]), str(reg["rank"])], "info")
	visible = false

func _find_world_root() -> Node:
	var tree := get_tree()
	if tree == null:
		return null
	var cur := tree.current_scene
	if cur != null and (cur.has_method("load_region") or cur.get_node_or_null("WorldEnvironment") != null):
		return cur
	var root := tree.root
	if root != null:
		for child in root.get_children():
			if child.has_method("load_region") or child.get_node_or_null("WorldEnvironment") != null:
				return child
	return cur

func _make_pin_style(accent: Color, highlight: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.13, 0.94) if not highlight else accent.darkened(0.45)
	sb.border_color = accent
	sb.border_width_left = 2 if not highlight else 3
	sb.border_width_top = 2 if not highlight else 3
	sb.border_width_right = 2 if not highlight else 3
	sb.border_width_bottom = 2 if not highlight else 3
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.55 if highlight else 0.25)
	sb.shadow_size = 6 if highlight else 2
	return sb

func _rank_color(rank: String) -> Color:
	match rank:
		"E": return Color(0.68, 0.78, 0.88)
		"D": return Color(0.32, 0.86, 0.62)
		"C": return Color(0.28, 0.76, 1.0)
		"B": return Color(0.62, 0.46, 1.0)
		"A": return Color(1.0, 0.64, 0.20)
		"S": return Color(1.0, 0.28, 0.28)
		"S+": return Color(0.86, 0.28, 1.0)
		_: return MetinUITheme.COL_GOLD
