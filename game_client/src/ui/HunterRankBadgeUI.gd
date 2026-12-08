extends PanelContainer
class_name HunterRankBadgeUI
# alone leveling Hunter Rank HUD Badge (E..S+) consuming additive server `rank` field (Sprint 12 G3).
# Automatically falls back to MetinUITheme.rank_for_level(GameManager.level) when offline or rank absent.

var _rank_letter_lbl: Label = null
var _rank_title_lbl: Label = null
var _current_rank: String = "E"

func _ready() -> void:
	name = "HunterRankBadgeUI"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(158.0, 44.0)
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	offset_left = 12.0
	offset_top = 12.0
	offset_right = 170.0
	offset_bottom = 56.0

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hb)

	var emblem := Panel.new()
	emblem.custom_minimum_size = Vector2(32.0, 32.0)
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(MetinUITheme.COL_SYSTEM_CYAN, MetinUITheme.COL_SLOT_BG, 2, 16))
	hb.add_child(emblem)

	_rank_letter_lbl = Label.new()
	_rank_letter_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rank_letter_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rank_letter_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	MetinUITheme.style_label_shadow(_rank_letter_lbl, MetinUITheme.COL_SYSTEM_CYAN, 15, 3)
	emblem.add_child(_rank_letter_lbl)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(vb)

	var sub := Label.new()
	sub.text = "RANGO CACCIATORE"
	MetinUITheme.style_label_shadow(sub, MetinUITheme.COL_TEXT_MUTED, 9, 2)
	vb.add_child(sub)

	_rank_title_lbl = Label.new()
	MetinUITheme.style_label_shadow(_rank_title_lbl, MetinUITheme.COL_TEXT_IVORY, 12, 3)
	vb.add_child(_rank_title_lbl)

	if GameManager and GameManager.has_signal("exp_changed"):
		GameManager.exp_changed.connect(_on_exp_changed)

	set_rank(MetinUITheme.rank_for_level(GameManager.level if GameManager else 1), false)

func _on_exp_changed(_exp: int, _req: int, lvl: int) -> void:
	set_rank(MetinUITheme.rank_for_level(lvl), true)

func set_rank(rank_code: String, animate_if_changed: bool = true) -> void:
	var clean := rank_code.strip_edges().to_upper()
	if clean == "":
		clean = MetinUITheme.rank_for_level(GameManager.level if GameManager else 1)
	var changed := (clean != _current_rank)
	_current_rank = clean
	var col := MetinUITheme.rank_color(clean)

	add_theme_stylebox_override("panel", MetinUITheme.make_window_style(col, MetinUITheme.COL_OBSIDIAN, 6))
	if is_instance_valid(_rank_letter_lbl):
		_rank_letter_lbl.text = clean
		_rank_letter_lbl.add_theme_color_override("font_color", col)
	if is_instance_valid(_rank_title_lbl):
		_rank_title_lbl.text = "Cacciatore Rango %s" % clean
		_rank_title_lbl.add_theme_color_override("font_color", col.lightened(0.22))

	if changed and animate_if_changed:
		scale = Vector2(1.18, 1.18)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
