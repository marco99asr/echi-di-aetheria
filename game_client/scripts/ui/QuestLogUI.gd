extends Control
class_name QuestLogUI

# ============================================================================
# QUEST LOG UI - Sistema di missioni interfaccia
# ============================================================================
# Collegato a: server/packages/services/src/quest-service.ts
# Hotkey: L
# ============================================================================

signal quest_accepted(quest_id: int)
signal quest_abandoned(quest_id: int)
signal quest_completed(quest_id: int)

@export var hotkey: String = "L"
@export var default_position: Vector2 = Vector2(200, 200)
@export var default_size: Vector2 = Vector2(400, 600)

var ui_enhancements
var network: NetworkManager
var is_visible_state := false

var quest_panel: Panel
var quest_tabs: TabBar
var quest_list: ItemList
var quest_detail_panel: Panel
var quest_detail_text: RichTextLabel
var accept_button: Button
var abandon_button: Button
var track_button: Button

# Cache dei dati
var active_quests: Array = []
var completed_quests: Array = []
var available_quests: Array = []
var current_selected_quest: Dictionary = {}

func _ready() -> void:
	ui_enhancements = UIEnhancements
	network = get_tree().root.get_node_or_null("NetworkManager")
	
	_build_ui()
	
	if network:
		network.message_received.connect(_on_server_message)
	
	Input.action_just_pressed.connect(_on_input_action)

func _on_input_action(action: String) -> void:
	if action.to_lower() == hotkey.to_lower():
		toggle_visibility()

func toggle_visibility() -> void:
	is_visible_state = !is_visible_state
	if is_visible_state:
		quest_panel.visible = true
		if ui_enhancements:
			ui_enhancements.animate_panel_open(quest_panel)
		_refresh_quest_lists()
	else:
		if ui_enhancements:
			ui_enhancements.animate_panel_close(quest_panel)
		else:
			quest_panel.visible = false

func _build_ui() -> void:
	# Pannello principale
	quest_panel = Panel.new()
	quest_panel.name = "QuestLogPanel"
	quest_panel.custom_minimum_size = default_size
	quest_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	quest_panel.offset_left = default_position.x
	quest_panel.offset_top = default_position.y
	quest_panel.offset_right = default_position.x + default_size.x
	quest_panel.offset_bottom = default_position.y + default_size.y
	quest_panel.visible = false
	add_child(quest_panel)
	
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(quest_panel)
	
	# VBox principale
	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 12
	vbox.offset_top = 12
	vbox.offset_right = -12
	vbox.offset_bottom = -12
	vbox.add_theme_constant_override("separation", 10)
	quest_panel.add_child(vbox)
	
	# Titolo con bottone chiudi
	var title_hbox = HBoxContainer.new()
	title_hbox.add_theme_constant_override("separation", 300)
	vbox.add_child(title_hbox)
	
	var title_label = Label.new()
	title_label.text = "DIARIO MISSIONI"
	title_label.add_theme_font_size_override("font_size", 16)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	title_hbox.add_child(title_label)
	
	var close_button = Button.new()
	close_button.text = "✕"
	close_button.custom_minimum_size = Vector2(28, 28)
	close_button.pressed.connect(toggle_visibility)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(close_button)
	title_hbox.add_child(close_button)
	
	# Tab bar (Attive, Completate, Disponibili)
	quest_tabs = TabBar.new()
	quest_tabs.add_tab("Attive")
	quest_tabs.add_tab("Completate")
	quest_tabs.add_tab("Disponibili")
	quest_tabs.tab_changed.connect(_on_tab_changed)
	vbox.add_child(quest_tabs)
	
	# Divisore
	var separator = HSeparator.new()
	vbox.add_child(separator)
	
	# HBox contenuto (lista + dettagli)
	var content_hbox = HBoxContainer.new()
	content_hbox.add_theme_constant_override("separation", 8)
	vbox.add_child(content_hbox)
	
	# Lista quest (sinistra)
	quest_list = ItemList.new()
	quest_list.custom_minimum_size = Vector2(150, 300)
	quest_list.item_selected.connect(_on_quest_selected)
	content_hbox.add_child(quest_list)
	
	# Dettagli quest (destra)
	quest_detail_panel = Panel.new()
	quest_detail_panel.custom_minimum_size = Vector2(200, 300)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(quest_detail_panel, Color(0.6, 0.4, 0.1))
	content_hbox.add_child(quest_detail_panel)
	
	var detail_vbox = VBoxContainer.new()
	detail_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail_vbox.offset_left = 10
	detail_vbox.offset_top = 10
	detail_vbox.offset_right = -10
	detail_vbox.offset_bottom = -10
	detail_vbox.add_theme_constant_override("separation", 6)
	quest_detail_panel.add_child(detail_vbox)
	
	quest_detail_text = RichTextLabel.new()
	quest_detail_text.bbcode_enabled = true
	quest_detail_text.fit_content = true
	quest_detail_text.add_theme_font_size_override("normal_font_size", 11)
	quest_detail_text.add_theme_color_override("default_color", Color(0.95, 0.90, 0.80))
	detail_vbox.add_child(quest_detail_text)
	
	# Bottoni azioni
	var button_hbox = HBoxContainer.new()
	button_hbox.add_theme_constant_override("separation", 6)
	detail_vbox.add_child(button_hbox)
	
	accept_button = Button.new()
	accept_button.text = "Accetta"
	accept_button.pressed.connect(_on_accept_quest)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(accept_button)
	button_hbox.add_child(accept_button)
	
	track_button = Button.new()
	track_button.text = "Traccia"
	track_button.pressed.connect(_on_track_quest)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(track_button, Color(0.3, 0.7, 1.0))
	button_hbox.add_child(track_button)
	
	abandon_button = Button.new()
	abandon_button.text = "Abbandona"
	abandon_button.pressed.connect(_on_abandon_quest)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(abandon_button, Color(0.9, 0.3, 0.3))
	button_hbox.add_child(abandon_button)

func _on_tab_changed(tab: int) -> void:
	_refresh_quest_lists()

func _refresh_quest_lists() -> void:
	"""Ricarica le liste di missioni dal server"""
	if not network:
		return
	
	# TODO: Collegare a NetworkManager per ricevere:
	# - GET /quests/active
	# - GET /quests/completed
	# - GET /quests/available
	# 
	# Per ora mock data per testing UI
	
	var current_tab = quest_tabs.get_current_tab()
	quest_list.clear()
	
	match current_tab:
		0: # Attive
			_populate_quest_list(active_quests)
		1: # Completate
			_populate_quest_list(completed_quests)
		2: # Disponibili
			_populate_quest_list(available_quests)

func _populate_quest_list(quests: Array) -> void:
	for quest in quests:
		var display_text = quest.get("name", "?")
		if quest.get("progress_current") and quest.get("progress_max"):
			var progress = quest.get("progress_current", 0)
			var max_progress = quest.get("progress_max", 1)
			display_text += " (%d/%d)" % [progress, max_progress]
		quest_list.add_item(display_text)

func _on_quest_selected(index: int) -> void:
	var current_tab = quest_tabs.get_current_tab()
	var quests = []
	
	match current_tab:
		0: quests = active_quests
		1: quests = completed_quests
		2: quests = available_quests
	
	if index < 0 or index >= quests.size():
		return
	
	current_selected_quest = quests[index]
	_display_quest_details()
	_update_button_states()

func _display_quest_details() -> void:
	if current_selected_quest.is_empty():
		quest_detail_text.text = ""
		return
	
	var text = ""
	text += "[b]%s[/b]\n" % current_selected_quest.get("name", "?")
	text += "[i]Livello: %d[/i]\n\n" % current_selected_quest.get("level_requirement", 1)
	
	if current_selected_quest.get("description"):
		text += current_selected_quest.get("description", "")
		text += "\n\n"
	
	if current_selected_quest.get("objectives"):
		text += "[b]Obiettivi:[/b]\n"
		for objective in current_selected_quest.get("objectives", []):
			text += "• %s\n" % objective.get("description", "")
	
	if current_selected_quest.get("rewards"):
		var rewards = current_selected_quest.get("rewards", {})
		text += "\n[b][color=gold]Ricompense:[/color][/b]\n"
		if rewards.get("xp"): text += "• XP: %s\n" % UIEnhancements().format_number(rewards.get("xp", 0))
		if rewards.get("yang"): text += "• Yang: %s\n" % UIEnhancements().format_number(rewards.get("yang", 0))
		if rewards.get("items"): text += "• Oggetti: %s\n" % str(rewards.get("items", []).size())
	
	quest_detail_text.text = text

func _update_button_states() -> void:
	var current_tab = quest_tabs.get_current_tab()
	
	accept_button.disabled = current_tab != 2  # Solo su Disponibili
	track_button.disabled = current_tab != 0   # Solo su Attive
	abandon_button.disabled = current_tab != 0 # Solo su Attive

func _on_accept_quest() -> void:
	if current_selected_quest.is_empty():
		return
	
	# TODO: Inviare al server POST /quests/accept
	# network.send_message({"action": "quest_accept", "quest_id": current_selected_quest.id})
	
	quest_accepted.emit(current_selected_quest.get("id", -1))
	if ui_enhancements:
		ui_enhancements.show_notification("Missione accettata!", "success")

func _on_abandon_quest() -> void:
	if current_selected_quest.is_empty():
		return
	
	# TODO: Inviare al server DELETE /quests/:id
	# network.send_message({"action": "quest_abandon", "quest_id": current_selected_quest.id})
	
	quest_abandoned.emit(current_selected_quest.get("id", -1))
	if ui_enhancements:
		ui_enhancements.show_notification("Missione abbandonata", "warning")

func _on_track_quest() -> void:
	if current_selected_quest.is_empty():
		return
	
	# TODO: Emettere segnale per aggiornare quest tracker
	print("Tracciamento missione: ", current_selected_quest.get("name", "?"))

func _on_server_message(message: Dictionary) -> void:
	# Rispondere a messaggi dal server relativi a quest
	if message.get("type") == "QUEST_UPDATED":
		_refresh_quest_lists()
	elif message.get("type") == "QUEST_COMPLETED":
		if ui_enhancements:
			ui_enhancements.show_notification("Missione completata!", "success")
		_refresh_quest_lists()
