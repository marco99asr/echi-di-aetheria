extends RefCounted
class_name MetinUITheme
# Unified met1n2 x alone leveling Dark-Fantasy System UI theme library and cached painted icon loader.

const COL_OBSIDIAN := Color(0.035, 0.045, 0.075, 0.94)
const COL_MAHOGANY := Color(0.055, 0.068, 0.115, 0.96)
const COL_SLOT_BG := Color(0.024, 0.032, 0.058, 0.95)
const COL_BRONZE := Color(0.26, 0.62, 0.82)
const COL_GOLD := Color(0.96, 0.78, 0.30)
const COL_CRIMSON := Color(0.88, 0.18, 0.24)
const COL_TEXT_IVORY := Color(0.93, 0.95, 0.99)
const COL_TEXT_MUTED := Color(0.58, 0.67, 0.78)

# alone leveling System & Shadow Monarch palette
const COL_SYSTEM_CYAN := Color(0.24, 0.86, 1.0)
const COL_MONARCH_VIOLET := Color(0.68, 0.32, 1.0)
const COL_GATE_BLUE := Color(0.16, 0.50, 0.98)
const COL_SHADOW_GLOW := Color(0.06, 0.22, 0.38, 0.65)

static var _icon_cache: Dictionary = {}

static func _icon_path_for_key(key: String) -> String:
	match key:
		"warrior_triple_cut":
			return "res://assets/ui/metin_icons/skill_warrior_triple_cut.png"
		"warrior_sword_spin":
			return "res://assets/ui/metin_icons/skill_warrior_sword_spin.png"
		"warrior_sword_aura":
			return "res://assets/ui/metin_icons/skill_warrior_sword_aura.png"
		"warrior_strong_body":
			return "res://assets/ui/metin_icons/skill_warrior_strong_body.png"
		"sura_finger_strike":
			return "res://assets/ui/metin_icons/item_blade_runic_sura.png"
		"ninja_ambush":
			return "res://assets/ui/metin_icons/item_daggers_shadow.png"
		"shaman_dragon_roar":
			return "res://assets/ui/metin_icons/skill_warrior_sword_aura.png"
		"sword_recruit", "sword_broad", "greatsword_crescent", "blade_runic_sura", \
		"daggers_shadow", "fan_jade", "armor_monk", "armor_black_steel", \
		"helmet_iron", "shield_pentagon", "boots_leather", \
		"potion_red_s", "potion_red_l", "potion_blue_s", \
		"mat_iron_shard", "mat_wolf_fur_plus", "mat_white_pearl", "mat_blue_pearl", "mat_red_pearl", \
		"scroll_blessed", "book_sword_aura", "stone_deathblow_3":
			return "res://assets/ui/metin_icons/item_%s.png" % key
		"btn_character":
			return "res://assets/ui/metin_icons/ui_btn_character.png"
		"btn_inventory":
			return "res://assets/ui/metin_icons/ui_btn_inventory.png"
		"btn_blacksmith":
			return "res://assets/ui/metin_icons/ui_btn_blacksmith.png"
		"btn_map":
			return "res://assets/ui/metin_icons/ui_btn_map.png"
		"yang":
			return "res://assets/ui/metin_icons/ui_yang_coin.png"
		"metin_crest":
			return "res://assets/ui/metin_icons/ui_metin_crest.png"
		"paperdoll":
			return "res://assets/ui/paperdoll_warrior.png"
		"world_map":
			return "res://assets/ui/world_map_aetheria.png"
		_:
			return "res://assets/ui/metin_icons/item_%s.png" % key

static func load_icon(key: String) -> Texture2D:
	if key == "":
		return null
	if _icon_cache.has(key):
		var cached := _icon_cache[key] as Texture2D
		if is_instance_valid(cached):
			return cached
	var res_path := _icon_path_for_key(key)
	var tex := ProceduralTerrain.load_texture_safe(res_path)
	if tex:
		_icon_cache[key] = tex
	return tex

static func rarity_color(rarity: String) -> Color:
	match rarity:
		"uncommon":
			return Color(0.42, 0.92, 0.52)
		"rare":
			return Color(0.36, 0.78, 1.0)
		"epic":
			return Color(0.84, 0.42, 1.0)
		_:
			return Color(0.76, 0.62, 0.34)

static func upgrade_aura_color(upg: int) -> Color:
	if upg >= 9:
		return Color(1.0, 0.76, 0.22)
	if upg == 8:
		return Color(0.76, 0.36, 1.0)
	if upg == 7:
		return Color(0.28, 0.78, 1.0)
	if upg >= 4:
		return Color(0.82, 0.86, 0.92)
	return Color(0.68, 0.56, 0.34)

static func rank_for_level(lvl: int) -> String:
	if lvl >= 100:
		return "S+"
	if lvl >= 75:
		return "S"
	if lvl >= 50:
		return "A"
	if lvl >= 30:
		return "B"
	if lvl >= 15:
		return "C"
	if lvl >= 6:
		return "D"
	return "E"

static func rank_color(rank: String) -> Color:
	match rank:
		"S+":
			return Color(1.0, 0.84, 0.26)
		"S":
			return COL_MONARCH_VIOLET
		"A":
			return Color(0.96, 0.32, 0.42)
		"B":
			return COL_SYSTEM_CYAN
		"C":
			return Color(0.34, 0.92, 0.62)
		"D":
			return Color(0.74, 0.82, 0.92)
		_:
			return Color(0.58, 0.64, 0.72)

static func make_window_style(border_col: Color = COL_BRONZE, bg_col: Color = COL_OBSIDIAN, radius: int = 6) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = border_col
	st.set_border_width_all(2)
	st.border_width_top = 3
	st.border_blend = true
	st.set_corner_radius_all(radius)
	st.shadow_color = Color(border_col.r * 0.22, border_col.g * 0.32, border_col.b * 0.45, 0.68)
	st.shadow_size = 14
	st.anti_aliasing = true
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	return st

static func make_slot_style(border_col: Color = Color(0.22, 0.50, 0.68), bg_col: Color = COL_SLOT_BG, bw: int = 1, radius: int = 4) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = border_col
	st.set_border_width_all(bw)
	st.border_blend = true
	st.set_corner_radius_all(radius)
	st.anti_aliasing = true
	return st

static func style_button(btn: Button, accent: Color = COL_BRONZE, bg_normal: Color = Color(0.06, 0.085, 0.14, 0.96), radius: int = 4) -> void:
	if not is_instance_valid(btn):
		return
	var norm := StyleBoxFlat.new()
	norm.bg_color = bg_normal
	norm.border_color = accent
	norm.set_border_width_all(1)
	norm.border_width_top = 2
	norm.border_blend = true
	norm.set_corner_radius_all(radius)
	norm.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	norm.shadow_size = 4
	norm.anti_aliasing = true
	norm.content_margin_left = 8
	norm.content_margin_right = 8
	norm.content_margin_top = 4
	norm.content_margin_bottom = 4

	var hov := norm.duplicate() as StyleBoxFlat
	hov.bg_color = bg_normal.lightened(0.16)
	hov.border_color = COL_SYSTEM_CYAN
	hov.shadow_color = Color(COL_SYSTEM_CYAN.r, COL_SYSTEM_CYAN.g, COL_SYSTEM_CYAN.b, 0.35)
	hov.shadow_size = 8

	var prs := norm.duplicate() as StyleBoxFlat
	prs.bg_color = bg_normal.darkened(0.18)
	prs.border_color = COL_GOLD

	var dis := norm.duplicate() as StyleBoxFlat
	dis.bg_color = Color(0.05, 0.06, 0.09, 0.72)
	dis.border_color = Color(0.20, 0.26, 0.34, 0.50)

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_stylebox_override("focus", hov)

	btn.add_theme_color_override("font_color", COL_TEXT_IVORY)
	btn.add_theme_color_override("font_hover_color", Color(0.76, 0.96, 1.0))
	btn.add_theme_color_override("font_pressed_color", COL_GOLD)
	btn.add_theme_color_override("font_disabled_color", Color(0.42, 0.48, 0.56, 0.75))
	btn.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	btn.add_theme_constant_override("outline_size", 3)

static func style_progress_bar(bar: ProgressBar, fill_col: Color, bg_col: Color, border_col: Color = COL_BRONZE) -> void:
	if not is_instance_valid(bar):
		return
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_col
	bg.border_color = border_col
	bg.set_border_width_all(1)
	bg.border_blend = true
	bg.set_corner_radius_all(3)
	bg.anti_aliasing = true
	bar.add_theme_stylebox_override("background", bg)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.border_color = fill_col.lightened(0.32)
	fill.border_width_top = 1
	fill.set_corner_radius_all(2)
	fill.anti_aliasing = true
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false

static func style_label_shadow(lbl: Label, col: Color = COL_TEXT_IVORY, size: int = 12, outline_sz: int = 3) -> void:
	if not is_instance_valid(lbl):
		return
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	lbl.add_theme_constant_override("outline_size", outline_sz)
