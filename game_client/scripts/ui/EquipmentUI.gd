extends Control
class_name EquipmentUI

# ============================================================================
# EQUIPMENT UI - Gestione equipaggiamento e stat bonus
# ============================================================================
#
# Features:
# - Equipment slots (head, chest, legs, feet, hands, back)
# - Item stats display
# - Set bonuses
# - Upgrade materials
# - Transmog support
# - Comparison view
#
# Hotkey: E
# ============================================================================

signal item_equipped(slot: String, item_id: String)
signal item_unequipped(slot: String)
signal transmog_applied(slot: String)

var network: NetworkManager
var ui_enhancements

var equipped_items: Dictionary = {}
var equipment_slots: Array[String] = ["head", "chest", "legs", "feet", "hands", "back", "weapon", "shield"]

@onready var main_panel = PanelContainer.new()
@onready var equipment_grid = GridContainer.new()
@onready var stats_panel = VBoxContainer.new()

func _ready() -> void:
	# Use autoload directly (don't get_node)
	ui_enhancements = UIEnhancements
	
	set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Background
	var bg = ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.3)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	# Main panel
	main_panel.set_anchors_preset(Control.PRESET_CENTER)
	main_panel.custom_minimum_size = Vector2(900, 700)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(main_panel as Panel)
	add_child(main_panel)
	
	var main_hbox = HBoxContainer.new()
	main_hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_hbox.offset_left = 15
	main_hbox.offset_top = 15
	main_hbox.offset_right = -15
	main_hbox.offset_bottom = -15
	main_hbox.add_theme_constant_override("separation", 15)
	main_panel.add_child(main_hbox)
	
	# Left - Character model preview (placeholder)
	var left_vbox = VBoxContainer.new()
	left_vbox.custom_minimum_size = Vector2(200, 0)
	main_hbox.add_child(left_vbox)
	
	var char_label = Label.new()
	char_label.text = "👤 CHARACTER"
	char_label.add_theme_font_size_override("font_size", 12)
	char_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
	left_vbox.add_child(char_label)
	
	var char_preview = ColorRect.new()
	char_preview.color = Color(0.1, 0.07, 0.04)
	char_preview.custom_minimum_size = Vector2(200, 400)
	left_vbox.add_child(char_preview)
	
	# Center - Equipment slots
	var center_vbox = VBoxContainer.new()
	center_vbox.add_theme_constant_override("separation", 10)
	main_hbox.add_child(center_vbox)
	
	var title = Label.new()
	title.text = "⚔️ EQUIPAGGIAMENTO"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
	center_vbox.add_child(title)
	
	# Equipment grid (2 columns)
	equipment_grid.columns = 2
	equipment_grid.add_theme_constant_override("h_separation", 10)
	equipment_grid.add_theme_constant_override("v_separation", 10)
	center_vbox.add_child(equipment_grid)
	
	# Create slot buttons
	for slot in equipment_slots:
		var slot_panel = PanelContainer.new()
		slot_panel.custom_minimum_size = Vector2(120, 120)
		
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.1, 0.07, 0.04, 0.95)
		style.border_color = Color(0.76, 0.58, 0.24)
		style.set_border_width_all(2)
		style.set_corner_radius_all(4)
		slot_panel.add_theme_stylebox_override("panel", style)
		
		var slot_label = Label.new()
		slot_label.text = slot.to_upper()
		slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot_label.add_theme_font_size_override("font_size", 10)
		slot_label.add_theme_color_override("font_color", Color(0.98, 0.94, 0.85))
		slot_panel.add_child(slot_label)
		
		equipment_grid.add_child(slot_panel)
	
	# Right - Stats panel
	stats_panel.add_theme_constant_override("separation", 8)
	stats_panel.custom_minimum_size = Vector2(250, 0)
	main_hbox.add_child(stats_panel)
	
	var stats_title = Label.new()
	stats_title.text = "📊 STAT TOTALI"
	stats_title.add_theme_font_size_override("font_size", 12)
	stats_title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
	stats_panel.add_child(stats_title)
	
	# Sample stats
	var stats_to_display = [
		"ATK: 500",
		"DEF: 300",
		"HP: 10.000",
		"MP: 5.000",
		"SPD: 150",
		"CRI: 25%",
		"ACC: 95%",
		"EVA: 15%",
	]
	
	for stat in stats_to_display:
		var stat_label = Label.new()
		stat_label.text = stat
		stat_label.add_theme_font_size_override("font_size", 10)
		stats_panel.add_child(stat_label)
	
	# Load sample equipment
	_load_sample_equipment()
	
	main_panel.visible = false

func _load_sample_equipment() -> void:
	"""Carica equipaggiamento di prova"""
	equipped_items = {
		"head": "Iron Helmet",
		"chest": "Dragon Armor",
		"legs": "Dragon Leggins",
		"feet": "Iron Boots",
		"hands": "Iron Gloves",
		"weapon": "Excalibur",
	}

func equip_item(slot: String, item_id: String) -> void:
	"""Equipaggia item"""
	if slot in equipment_slots:
		equipped_items[slot] = item_id
		item_equipped.emit(slot, item_id)

func unequip_item(slot: String) -> void:
	"""Togli item"""
	if slot in equipped_items:
		equipped_items.erase(slot)
		item_unequipped.emit(slot)

func get_set_bonus(set_name: String) -> Dictionary:
	"""Ritorna bonus set"""
	var sets = {
		"dragon": {
			"2pc": {"def": 50},
			"3pc": {"def": 100, "hp": 1000},
		},
		"demon": {
			"2pc": {"atk": 100},
			"3pc": {"atk": 200, "cri": 10},
		},
	}
	return sets.get(set_name, {})

func toggle_visibility() -> void:
	"""Toggle visibilità"""
	main_panel.visible = !main_panel.visible
