extends PanelContainer
class_name TargetFrameUI
# Top-center AAA met1n2-style target nameplate with crest badge,
# crimson metallic HP bar, and delayed golden damage trail.

var _target_node: Node3D = null
var _crest_tex: TextureRect = null
var _lvl_lbl: Label = null
var _name_label: Label = null
var _hp_trail_bar: ProgressBar = null
var _hp_bar: ProgressBar = null
var _hp_text: Label = null
var _trail_val: float = 100.0
var _cur_val: float = 100.0

func _ready() -> void:
	name = "TargetFrameUI"
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	custom_minimum_size = Vector2(364.0, 62.0)
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -182.0
	offset_top = 12.0
	offset_right = 182.0
	offset_bottom = 74.0

	add_theme_stylebox_override("panel", MetinUITheme.make_window_style(MetinUITheme.COL_CRIMSON, MetinUITheme.COL_MAHOGANY, 6))

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	hbox.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(hbox)

	# Enemy Archetype Crest Medallion
	var crest_box := Panel.new()
	crest_box.custom_minimum_size = Vector2(44.0, 44.0)
	crest_box.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(MetinUITheme.COL_GOLD, MetinUITheme.COL_SLOT_BG, 2, 22))
	hbox.add_child(crest_box)

	_crest_tex = TextureRect.new()
	_crest_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_crest_tex.offset_left = 4.0
	_crest_tex.offset_top = 4.0
	_crest_tex.offset_right = -4.0
	_crest_tex.offset_bottom = -4.0
	_crest_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crest_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_box.add_child(_crest_tex)

	_lvl_lbl = Label.new()
	_lvl_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_lvl_lbl.offset_left = -24.0
	_lvl_lbl.offset_top = -14.0
	_lvl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	MetinUITheme.style_label_shadow(_lvl_lbl, MetinUITheme.COL_GOLD, 10, 3)
	crest_box.add_child(_lvl_lbl)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 4)
	hbox.add_child(vbox)

	_name_label = Label.new()
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MetinUITheme.style_label_shadow(_name_label, Color(1.0, 0.88, 0.56), 13, 3)
	vbox.add_child(_name_label)

	# Layered Delayed Trail + Foreground Crimson HP Bar
	var bar_holder := Control.new()
	bar_holder.custom_minimum_size = Vector2(280.0, 20.0)
	vbox.add_child(bar_holder)

	_hp_trail_bar = ProgressBar.new()
	_hp_trail_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	MetinUITheme.style_progress_bar(_hp_trail_bar, Color(0.98, 0.72, 0.22, 0.92), Color(0.14, 0.03, 0.03))
	bar_holder.add_child(_hp_trail_bar)

	_hp_bar = ProgressBar.new()
	_hp_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	MetinUITheme.style_progress_bar(_hp_bar, Color(0.86, 0.12, 0.14), Color(0.0, 0.0, 0.0, 0.0), MetinUITheme.COL_GOLD)
	bar_holder.add_child(_hp_bar)

	_hp_text = Label.new()
	_hp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	MetinUITheme.style_label_shadow(_hp_text, Color.WHITE, 11, 3)
	bar_holder.add_child(_hp_text)

	CombatManager.damage_dealt.connect(_on_damage_dealt)
	CombatManager.entity_killed.connect(_on_entity_killed)

func _process(delta: float) -> void:
	if visible and is_instance_valid(_hp_trail_bar):
		_trail_val = lerpf(_trail_val, _cur_val, clampf(delta * 5.2, 0.0, 1.0))
		_hp_trail_bar.value = _trail_val

func set_target(target_node: Node3D) -> void:
	var changed := (target_node != _target_node)
	_target_node = target_node
	_refresh(changed)

func _refresh(snap_trail: bool = false) -> void:
	if not is_instance_valid(_target_node) or bool(_target_node.get("is_dead")):
		visible = false
		return
	if not _target_node.has_method("get_target_info"):
		visible = false
		return

	var info: Dictionary = _target_node.call("get_target_info")
	var arch := str(info.get("archetype", ""))
	var is_metin := arch == "metin_stone"
	var is_boss := arch == "boss" or bool(info.get("is_boss", false))
	if is_instance_valid(_crest_tex):
		_crest_tex.texture = MetinUITheme.load_icon("metin_crest" if (is_metin or is_boss) else "btn_character")
	var lvl := int(info.get("level", 1))
	var rank := MetinUITheme.rank_for_level(lvl)
	var rank_col := MetinUITheme.rank_color(rank)
	if is_instance_valid(_lvl_lbl):
		_lvl_lbl.text = "%s·%d" % [rank, lvl]
		_lvl_lbl.add_theme_color_override("font_color", rank_col)

	var frame_accent := MetinUITheme.COL_MONARCH_VIOLET if (is_metin or is_boss) else MetinUITheme.COL_CRIMSON
	add_theme_stylebox_override("panel", MetinUITheme.make_window_style(frame_accent, MetinUITheme.COL_MAHOGANY, 6))
	var tag := "[MONOLITO] " if is_metin else ("[BOSS] " if is_boss else "")
	_name_label.text = "%s%s  [Rango %s]" % [tag, str(info.get("name", "Nemico")), rank]
	_name_label.add_theme_color_override("font_color", MetinUITheme.COL_MONARCH_VIOLET.lightened(0.35) if (is_metin or is_boss) else Color(1.0, 0.92, 0.68))

	var cur_hp := int(info.get("hp", 0))
	var max_hp := maxi(1, int(info.get("max_hp", 100)))
	_cur_val = float(cur_hp)
	_hp_bar.max_value = float(max_hp)
	_hp_bar.value = _cur_val
	_hp_trail_bar.max_value = float(max_hp)
	if snap_trail or _trail_val < _cur_val:
		_trail_val = _cur_val
		_hp_trail_bar.value = _trail_val
	var pct := clampf(float(cur_hp) / float(max_hp) * 100.0, 0.0, 100.0)
	_hp_text.text = "%d / %d  (%.0f%%)" % [cur_hp, max_hp, pct]
	visible = true

func _on_damage_dealt(_attacker: Node3D, target: Node3D, _res: Dictionary) -> void:
	if target == _target_node:
		_refresh(false)

func _on_entity_killed(_killer: Node3D, victim: Node3D, _loot: Array) -> void:
	if victim == _target_node:
		_target_node = null
		visible = false
