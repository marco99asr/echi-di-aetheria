extends Control
class_name PartyUI

# ============================================================================
# PARTY UI - Gestione gruppo/party\\n# ============================================================================
#
# Features:
# - Party member list (max 6)
# - Member HP/MP bars
# - Buff/debuff icons
# - Invite system
# - Leader controls
# - Experience sharing
# - Loot distribution
#
# Hotkey: P
# ============================================================================

signal member_invited(player_name: String)
signal member_kicked(player_name: String)
signal party_disbanded()
signal loot_distributed(item_id: String, member_name: String)

var ui_enhancements

var party_members: Array[Dictionary] = []
var party_leader: String = "Me"
var max_members: int = 6

@onready var main_panel = PanelContainer.new()
@onready var members_list = VBoxContainer.new()

func _ready() -> void:
	ui_enhancements = UIEnhancements
	
	set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Background
	var bg = ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.3)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	# Main panel (left side)
	main_panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	main_panel.offset_left = 20
	main_panel.custom_minimum_size = Vector2(300, 450)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(main_panel as Panel)
	add_child(main_panel)
	
	var main_vbox = VBoxContainer.new()
	main_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_vbox.offset_left = 10
	main_vbox.offset_top = 10
	main_vbox.offset_right = -10
	main_vbox.offset_bottom = -10
	main_vbox.add_theme_constant_override("separation", 8)
	main_panel.add_child(main_vbox)
	
	# Title
	var title = Label.new()
	title.text = "👥 PARTY"
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
	main_vbox.add_child(title)
	
	# Members list
	members_list.add_theme_constant_override("separation", 10)
	main_vbox.add_child(members_list)
	
	# Buttons
	var buttons_hbox = HBoxContainer.new()
	buttons_hbox.add_theme_constant_override("separation", 5)
	main_vbox.add_child(buttons_hbox)
	
	var invite_btn = Button.new()
	invite_btn.text = "INVITA"
	invite_btn.pressed.connect(_on_invite_pressed)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(invite_btn)
	buttons_hbox.add_child(invite_btn)
	
	var disband_btn = Button.new()
	disband_btn.text = "SCIOGLI"
	disband_btn.pressed.connect(_on_disband_pressed)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(disband_btn, Color(1.0, 0.5, 0.5))
	buttons_hbox.add_child(disband_btn)
	
	# Load sample party
	_load_sample_party()
	_refresh_members_list()
	
	main_panel.visible = false

func _load_sample_party() -> void:
	"""Carica party di prova"""
	party_members = [
		{"name": "Me", "level": 50, "hp": 10000, "hp_max": 10000, "mp": 5000, "mp_max": 5000, "class": "warrior"},
		{"name": "Healer", "level": 50, "hp": 7000, "hp_max": 7000, "mp": 8000, "mp_max": 8000, "class": "priest"},
		{"name": "DPS1", "level": 49, "hp": 8000, "hp_max": 8000, "mp": 4000, "mp_max": 4000, "class": "archer"},
		{"name": "DPS2", "level": 48, "hp": 6500, "hp_max": 7500, "mp": 3000, "mp_max": 3000, "class": "mage"},
	]

func _refresh_members_list() -> void:
	"""Aggiorna lista membri"""
	for child in members_list.get_children():
		child.queue_free()
	
	for member in party_members:
		var member_panel = PanelContainer.new()
		member_panel.custom_minimum_size = Vector2(0, 50)
		
		var member_vbox = VBoxContainer.new()
		member_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		member_vbox.offset_left = 8
		member_vbox.offset_top = 5
		member_vbox.offset_right = -8
		member_vbox.offset_bottom = -5
		member_vbox.add_theme_constant_override("separation", 2)
		member_panel.add_child(member_vbox)
		
		# Name + Level
		var name_label = Label.new()
		name_label.text = "%s (Lv. %d)" % [member["name"], member["level"]]
		name_label.add_theme_font_size_override("font_size", 10)
		name_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
		member_vbox.add_child(name_label)
		
		# HP bar
		var hp_bar = ProgressBar.new()
		hp_bar.value = float(member["hp"]) / float(member["hp_max"]) * 100
		hp_bar.custom_minimum_size = Vector2(0, 10)
		if ui_enhancements and ui_enhancements.has_method("create_enhanced_progress_bar"):
			ui_enhancements.create_enhanced_progress_bar(hp_bar, Color(0.2, 1.0, 0.2), Color(0.0, 0.2, 0.0))
		member_vbox.add_child(hp_bar)
		
		members_list.add_child(member_panel)

func add_member(player_name: String, level: int, player_class: String) -> bool:
	"""Aggiungi membro al party"""
	if party_members.size() >= max_members:
		return false
	
	party_members.append({
		"name": player_name,
		"level": level,
		"hp": 1000,
		"hp_max": 1000,
		"mp": 500,
		"mp_max": 500,
		"class": player_class,
	})
	
	_refresh_members_list()
	member_invited.emit(player_name)
	return true

func remove_member(player_name: String) -> bool:
	"""Rimuovi membro dal party"""
	for i in range(party_members.size()):
		if party_members[i]["name"] == player_name:
			party_members.remove_at(i)
			_refresh_members_list()
			member_kicked.emit(player_name)
			return true
	return false

func _on_invite_pressed() -> void:
	"""Invita giocatore"""
	print("TODO: Implement invite dialog")

func _on_disband_pressed() -> void:
	"""Sciogli party"""
	party_members.clear()
	_refresh_members_list()
	party_disbanded.emit()

func toggle_visibility() -> void:
	"""Toggle visibilità"""
	main_panel.visible = !main_panel.visible

func get_party_size() -> int:
	"""Ritorna numero di membri"""
	return party_members.size()

func is_full() -> bool:
	"""Controlla se party è pieno"""
	return party_members.size() >= max_members
