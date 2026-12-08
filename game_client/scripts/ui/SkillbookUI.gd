extends Control
class_name SkillbookUI

# ============================================================================
# SKILLBOOK UI - Spellbook e gestione abilità
# ============================================================================
#
# Features:
# - Skill categories (warrior, mage, archer, etc)
# - Skill trees with progression
# - Cooldown timers
# - Mana cost display
# - Skill upgrades
# - Hotbar configuration
#
# Hotkey: K
# ============================================================================

signal skill_learned(skill_id: String)
signal skill_upgraded(skill_id: String, level: int)
signal skill_added_to_hotbar(slot: int, skill_id: String)

var network: NetworkManager
var ui_enhancements

var character_class: String = "warrior"  # warrior, mage, archer, priest
var skills: Dictionary = {}
var hotbar_skills: Array[String] = []

@onready var main_panel = PanelContainer.new()
@onready var skill_tree = ItemList.new()
@onready var skill_details = VBoxContainer.new()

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
	main_panel.custom_minimum_size = Vector2(900, 650)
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
	
	# Left - Skill categories
	var left_vbox = VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 10)
	main_hbox.add_child(left_vbox)
	
	# Title
	var title = Label.new()
	title.text = "📖 SPELLBOOK"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
	left_vbox.add_child(title)
	
	# Class indicator
	var class_label = Label.new()
	class_label.text = "Classe: %s" % character_class.to_upper()
	class_label.add_theme_font_size_override("font_size", 10)
	left_vbox.add_child(class_label)
	
	# Category tabs
	var tabs_hbox = HBoxContainer.new()
	tabs_hbox.add_theme_constant_override("separation", 5)
	left_vbox.add_child(tabs_hbox)
	
	for category in ["active", "passive", "utility"]:
		var btn = Button.new()
		btn.text = category.to_upper()
		btn.toggle_mode = true
		btn.button_pressed = (category == "active")
		btn.pressed.connect(func(): _on_category_selected(category))
		if ui_enhancements:
			ui_enhancements.apply_theme_to_button(btn)
		tabs_hbox.add_child(btn)
	
	# Skills list
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(300, 450)
	left_vbox.add_child(scroll)
	
	skill_tree.custom_minimum_size = Vector2(300, 450)
	scroll.add_child(skill_tree)
	
	# Right - Skill details
	skill_details.add_theme_constant_override("separation", 10)
	skill_details.custom_minimum_size = Vector2(400, 0)
	main_hbox.add_child(skill_details)
	
	# Load sample skills
	_load_sample_skills()
	_refresh_skill_tree()
	
	main_panel.visible = false

func _load_sample_skills() -> void:
	"""Carica abilità di prova"""
	skills = {
		"skill_1": {
			"name": "Attacco Base",
			"description": "Un attacco semplice",
			"category": "active",
			"cost": 0,
			"cooldown": 0,
			"level": 1,
			"max_level": 5,
			"damage": 100,
			"icon": "⚔️",
		},
		"skill_2": {
			"name": "Colpo Potente",
			"description": "Un attacco devastante",
			"category": "active",
			"cost": 20,
			"cooldown": 5,
			"level": 1,
			"max_level": 10,
			"damage": 250,
			"icon": "💥",
		},
		"skill_3": {
			"name": "Difesa",
			"description": "Aumenta armatura",
			"category": "active",
			"cost": 15,
			"cooldown": 3,
			"level": 1,
			"max_level": 5,
			"armor_bonus": 50,
			"icon": "🛡️",
		},
		"skill_4": {
			"name": "Guerriero Esperto",
			"description": "Aumenta danno +10%",
			"category": "passive",
			"cost": 0,
			"cooldown": 0,
			"level": 1,
			"max_level": 5,
			"damage_bonus": 0.1,
			"icon": "🎖️",
		},
	}

func _refresh_skill_tree() -> void:
	"""Aggiorna albero abilità"""
	skill_tree.clear()
	
	for skill_id in skills.keys():
		var skill = skills[skill_id]
		var text = "%s %s (Lv. %d/%d)" % [
			skill["icon"],
			skill["name"],
			skill["level"],
			skill["max_level"]
		]
		skill_tree.add_item(text)

func _on_category_selected(category: String) -> void:
	"""Categoria selezionata"""
	_refresh_skill_tree()

func toggle_visibility() -> void:
	"""Toggle visibilità"""
	main_panel.visible = !main_panel.visible

func learn_skill(skill_id: String) -> void:
	"""Impara nuova abilità"""
	if skill_id in skills:
		skills[skill_id]["level"] += 1
		skill_learned.emit(skill_id)
		_refresh_skill_tree()

func upgrade_skill(skill_id: String) -> void:
	"""Upgrade abilità"""
	if skill_id in skills and skills[skill_id]["level"] < skills[skill_id]["max_level"]:
		skills[skill_id]["level"] += 1
		skill_upgraded.emit(skill_id, skills[skill_id]["level"])
		_refresh_skill_tree()
