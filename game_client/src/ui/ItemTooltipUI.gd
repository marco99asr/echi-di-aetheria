extends PanelContainer
class_name ItemTooltipUI
# Non-blocking dark-fantasy floating RPG tooltip for inventory/equipment items and skills.

var _icon_rect: TextureRect = null
var _title_lbl: Label = null
var _meta_lbl: Label = null
var _body_lbl: RichTextLabel = null

func _ready() -> void:
	name = "ItemTooltipUI"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	custom_minimum_size = Vector2(248.0, 0.0)
	z_index = 40

	add_theme_stylebox_override("panel", MetinUITheme.make_window_style(MetinUITheme.COL_GOLD, Color(0.05, 0.035, 0.025, 0.97), 5))

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 5)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(head)

	var icon_box := Panel.new()
	icon_box.custom_minimum_size = Vector2(46.0, 46.0)
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_box.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(MetinUITheme.COL_BRONZE))
	head.add_child(icon_box)

	_icon_rect = TextureRect.new()
	_icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_icon_rect.offset_left = 3.0
	_icon_rect.offset_top = 3.0
	_icon_rect.offset_right = -3.0
	_icon_rect.offset_bottom = -3.0
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_box.add_child(_icon_rect)

	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(titles)

	_title_lbl = Label.new()
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MetinUITheme.style_label_shadow(_title_lbl, MetinUITheme.COL_GOLD, 13, 3)
	titles.add_child(_title_lbl)

	_meta_lbl = Label.new()
	MetinUITheme.style_label_shadow(_meta_lbl, MetinUITheme.COL_TEXT_MUTED, 10, 2)
	titles.add_child(_meta_lbl)

	_body_lbl = RichTextLabel.new()
	_body_lbl.bbcode_enabled = true
	_body_lbl.fit_content = true
	_body_lbl.scroll_active = false
	_body_lbl.custom_minimum_size = Vector2(228.0, 0.0)
	_body_lbl.add_theme_font_size_override("normal_font_size", 11)
	_body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_body_lbl)

func show_item(item_id: String, upg: int = 0, qty: int = 1, is_equipped: bool = false) -> void:
	var meta: Dictionary = DataManager.get_item(item_id)
	if meta.is_empty():
		hide_tip()
		return
	var rarity := str(meta.get("rarity", "common"))
	var itype := str(meta.get("type", ""))
	var is_gear := itype in ["weapon", "armor"]
	var rar_col := MetinUITheme.rarity_color(rarity)
	var border_col := MetinUITheme.upgrade_aura_color(upg) if upg >= 7 else rar_col
	add_theme_stylebox_override("panel", MetinUITheme.make_window_style(border_col, MetinUITheme.COL_OBSIDIAN, 6))

	_icon_rect.texture = MetinUITheme.load_icon(item_id)
	var upg_txt := (" +%d" % upg) if is_gear else ""
	_title_lbl.text = "%s%s" % [str(meta.get("name", item_id)), upg_txt]
	_title_lbl.add_theme_color_override("font_color", border_col)

	var gw := int(meta.get("grid_w", 1))
	var gh := int(meta.get("grid_h", 1))
	var slot_desc := str(meta.get("equip_slot", itype)).capitalize()
	_meta_lbl.text = "%s  |  %s  |  Spazio %dx%d" % [rarity.capitalize(), slot_desc, gw, gh]

	var lines: Array[String] = []
	var atk_min := int(meta.get("base_atk_min", 0))
	var atk_max := int(meta.get("base_atk_max", 0))
	if atk_max > 0:
		var s_min := int(CombatManager.scale_weapon_value(float(atk_min), upg))
		var s_max := int(CombatManager.scale_weapon_value(float(atk_max), upg))
		lines.append("[color=#ffd166]Valore d'Attacco:[/color] %d - %d" % [s_min, s_max])
	var matk_max := int(meta.get("base_mag_atk_max", 0))
	if matk_max > 0:
		var sm_min := int(CombatManager.scale_weapon_value(float(meta.get("base_mag_atk_min", 0)), upg))
		var sm_max := int(CombatManager.scale_weapon_value(float(matk_max), upg))
		lines.append("[color=#73d2ff]Attacco Magico:[/color] %d - %d" % [sm_min, sm_max])
	var base_def := int(meta.get("base_def", 0))
	if base_def > 0:
		lines.append("[color=#90e898]Difesa Fisica:[/color] +%d" % (base_def + upg * 4))
	var asp := int(meta.get("attack_speed_mod", 0))
	if asp != 0:
		lines.append("[color=#e8dcc4]Velocita d'Attacco:[/color] %+d%%" % asp)

	var bonuses: Dictionary = meta.get("bonuses", {})
	for bk in bonuses.keys():
		var bv: float = float(bonuses[bk])
		if str(bk).ends_with("chance"):
			lines.append("[color=#8be9fd]+%.0f%% %s[/color]" % [bv * 100.0, str(bk).replace("_", " ").capitalize()])
		else:
			lines.append("[color=#8be9fd]+%d %s[/color]" % [int(bv), str(bk).to_upper()])

	var heal_hp := int(meta.get("heal_hp", 0))
	if heal_hp > 0:
		lines.append("[color=#ff6b6b]Ripristina +%d HP[/color]" % heal_hp)
	var heal_mp := int(meta.get("heal_mp", 0))
	if heal_mp > 0:
		lines.append("[color=#5cb8ff]Ripristina +%d MP[/color]" % heal_mp)

	if upg >= 7:
		lines.append("[color=#ffd166]★ Aura Energetica +%d Attiva[/color]" % upg)
	elif itype == "weapon":
		lines.append("[color=#8a7f70]Potenziabile +7/+8/+9 dal Fabbro[/color]")

	if qty > 1:
		lines.append("Quantita: [b]%d[/b]" % qty)
	lines.append("[color=#d9b252]Valore Vendita: %d Yang[/color]" % int(meta.get("sell_value", 0)))

	if is_equipped:
		lines.append("[color=#9e9280][Click] Rimuovi in inventario[/color]")
	elif is_gear:
		lines.append("[color=#9e9280][Doppio Click] Equipaggia subito[/color]")
	elif itype == "consumable":
		lines.append("[color=#9e9280][Doppio Click] Consuma[/color]")

	_body_lbl.text = "\n".join(lines)
	visible = true
	reset_size()
	_reposition_near_cursor()

func show_skill(skill_meta: Dictionary) -> void:
	if skill_meta.is_empty():
		hide_tip()
		return
	var sid := str(skill_meta.get("id", ""))
	add_theme_stylebox_override("panel", MetinUITheme.make_window_style(MetinUITheme.COL_SYSTEM_CYAN, MetinUITheme.COL_OBSIDIAN, 6))
	_icon_rect.texture = MetinUITheme.load_icon(sid)
	_title_lbl.text = str(skill_meta.get("name", sid))
	_title_lbl.add_theme_color_override("font_color", MetinUITheme.COL_SYSTEM_CYAN)
	_meta_lbl.text = "Slot [%d]  |  %s" % [int(skill_meta.get("slot", 0)), str(skill_meta.get("type", "")).capitalize()]

	var lines: Array[String] = [
		"[color=#5cb8ff]Costo MP:[/color] %d MP" % int(skill_meta.get("mp_cost", 0)),
		"[color=#ffd166]Ricarica:[/color] %.0fs" % float(skill_meta.get("cooldown_sec", 0.0))
	]
	var mult := float(skill_meta.get("multiplier", 0.0))
	if mult > 0.0:
		lines.append("[color=#ff9f43]Moltiplicatore:[/color] %.2fx x%d" % [mult, int(skill_meta.get("hit_count", 1))])
	var dur := float(skill_meta.get("duration_sec", 0.0))
	if dur > 0.0:
		lines.append("[color=#70ff94]Durata Buff:[/color] %.0fs" % dur)

	_body_lbl.text = "\n".join(lines)
	visible = true
	reset_size()
	_reposition_near_cursor()

func hide_tip() -> void:
	visible = false

func _process(_delta: float) -> void:
	if visible:
		_reposition_near_cursor()

func _reposition_near_cursor() -> void:
	var mp := get_viewport().get_mouse_position()
	var vp := get_viewport_rect().size
	var pos := mp + Vector2(18.0, 14.0)
	if pos.x + size.x > vp.x - 10.0:
		pos.x = mp.x - size.x - 14.0
	if pos.y + size.y > vp.y - 10.0:
		pos.y = mp.y - size.y - 14.0
	position = Vector2(clampf(pos.x, 8.0, maxf(8.0, vp.x - size.x - 8.0)), clampf(pos.y, 8.0, maxf(8.0, vp.y - size.y - 8.0)))
