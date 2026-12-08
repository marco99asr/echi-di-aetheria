extends Control
class_name AchievementsUI

# ============================================================================
# ACHIEVEMENTS & LEADERBOARDS UI
# ============================================================================
# Colleato a: server/packages/services/src/leaderboard-service.ts
# Hotkey: H (Collections)
# ============================================================================

signal achievement_unlocked(achievement_id: String)

@export var hotkey: String = "H"
@export var default_position: Vector2 = Vector2(250, 200)
@export var default_size: Vector2 = Vector2(600, 500)

var ui_enhancements
var network: NetworkManager
var is_visible_state := false

var achievements_panel: Panel
var achievement_tabs: TabBar
var achievement_grid: GridContainer
var leaderboard_tree: TabContainer

var achievements: Dictionary = {}  # achievement_id -> { name, description, unlocked_at, etc. }
var leaderboards: Dictionary = {}  # category -> Array of entries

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
		achievements_panel.visible = true
		if ui_enhancements:
			ui_enhancements.animate_panel_open(achievements_panel)
		_load_achievements()
	else:
		if ui_enhancements:
			ui_enhancements.animate_panel_close(achievements_panel)
		else:
			achievements_panel.visible = false

func _build_ui() -> void:
	achievements_panel = Panel.new()
	achievements_panel.name = "AchievementsPanel"
	achievements_panel.custom_minimum_size = default_size
	achievements_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	achievements_panel.offset_left = default_position.x
	achievements_panel.offset_top = default_position.y
	achievements_panel.offset_right = default_position.x + default_size.x
	achievements_panel.offset_bottom = default_position.y + default_size.y
	achievements_panel.visible = false
	add_child(achievements_panel)
	
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(achievements_panel)
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 12
	vbox.offset_top = 12
	vbox.offset_right = -12
	vbox.offset_bottom = -12
	vbox.add_theme_constant_override("separation", 10)
	achievements_panel.add_child(vbox)
	
	# Titolo
	var title = Label.new()
	title.text = "OBIETTIVI E CLASSIFICHE"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	vbox.add_child(title)
	
	# Tab bar
	achievement_tabs = TabBar.new()
	achievement_tabs.add_tab("Obiettivi")
	achievement_tabs.add_tab("Classifiche")
	achievement_tabs.tab_changed.connect(_on_tab_changed)
	vbox.add_child(achievement_tabs)
	
	vbox.add_child(HSeparator.new())
	
	# Content area
	var content_scroll = ScrollContainer.new()
	content_scroll.custom_minimum_size = Vector2(0, 400)
	vbox.add_child(content_scroll)
	
	# Grid per gli achievement
	achievement_grid = GridContainer.new()
	achievement_grid.columns = 3
	achievement_grid.add_theme_constant_override("h_separation", 10)
	achievement_grid.add_theme_constant_override("v_separation", 10)
	content_scroll.add_child(achievement_grid)
	
	# Leaderboard tree
	leaderboard_tree = TabContainer.new()
	leaderboard_tree.visible = false
	content_scroll.add_child(leaderboard_tree)

func _on_tab_changed(tab: int) -> void:
	if tab == 0:
		achievement_grid.visible = true
		leaderboard_tree.visible = false
		_load_achievements()
	else:
		achievement_grid.visible = false
		leaderboard_tree.visible = true
		_load_leaderboards()

func _load_achievements() -> void:
	"""Carica gli obiettivi dal server"""
	# TODO: GET /achievements
	# Mock data per test
	var mock_achievements = [
		{"id": "first_kill", "name": "Primo Sangue", "description": "Sconfiggi il primo nemico", "unlocked_at": 0, "icon": "res://assets/icons/achievement_blood.png"},
		{"id": "level_10", "name": "Apprendista", "description": "Raggiungi livello 10", "unlocked_at": 0, "icon": "res://assets/icons/achievement_level.png"},
		{"id": "rich", "name": "Miliardario", "description": "Accumula 1.000.000 Yang", "unlocked_at": 0, "icon": "res://assets/icons/achievement_gold.png"},
	]
	
	achievement_grid.clear()
	for achievement in mock_achievements:
		_create_achievement_item(achievement)

func _create_achievement_item(achievement: Dictionary) -> void:
	"""Crea un item visuale per un achievement"""
	var vbox = VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(150, 180)
	
	# Background panel
	var item_panel = Panel.new()
	item_panel.custom_minimum_size = Vector2(150, 180)
	if ui_enhancements:
		if achievement.get("unlocked_at", 0) > 0:
			ui_enhancements.apply_theme_to_panel(item_panel, Color(1.0, 0.84, 0.0))
		else:
			ui_enhancements.apply_theme_to_panel(item_panel, Color(0.3, 0.3, 0.3))
	vbox.add_child(item_panel)
	
	var item_vbox = VBoxContainer.new()
	item_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	item_vbox.offset_left = 8
	item_vbox.offset_top = 8
	item_vbox.offset_right = -8
	item_vbox.offset_bottom = -8
	item_vbox.add_theme_constant_override("separation", 6)
	item_panel.add_child(item_vbox)
	
	# Icon placeholder
	var icon_placeholder = Control.new()
	icon_placeholder.custom_minimum_size = Vector2(0, 60)
	icon_placeholder.modulate = Color(0.5, 0.5, 0.5)
	item_vbox.add_child(icon_placeholder)
	
	# Nome
	var name_label = Label.new()
	name_label.text = achievement.get("name", "?")
	name_label.add_theme_font_size_override("font_size", 11)
	name_label.bbcode_enabled = true
	name_label.text = "[b]%s[/b]" % name_label.text
	item_vbox.add_child(name_label)
	
	# Descrizione
	var desc_label = Label.new()
	desc_label.text = achievement.get("description", "")
	desc_label.add_theme_font_size_override("font_size", 9)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.modulate = Color(0.8, 0.8, 0.8)
	item_vbox.add_child(desc_label)
	
	achievement_grid.add_child(vbox)

func _load_leaderboards() -> void:
	"""Carica le classifiche dal server"""
	# TODO: GET /leaderboards
	
	# Mock data
	var categories = ["PvP Kills", "Raid DPS", "Ricchezza", "Livello"]
	
	for category in categories:
		var tree_item = VBoxContainer.new()
		tree_item.name = category
		leaderboard_tree.add_child(tree_item)
		
		# Header con colonne
		var header_hbox = HBoxContainer.new()
		header_hbox.add_theme_constant_override("separation", 10)
		tree_item.add_child(header_hbox)
		
		for col_name in ["Posizione", "Giocatore", "Valore"]:
			var col_label = Label.new()
			col_label.text = "[b]%s[/b]" % col_name
			col_label.bbcode_enabled = true
			col_label.add_theme_font_size_override("font_size", 11)
			header_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
			header_hbox.add_child(col_label)
		
		tree_item.add_child(HSeparator.new())
		
		# Mock leaderboard entries
		for rank in range(1, 6):
			var entry_hbox = HBoxContainer.new()
			entry_hbox.add_theme_constant_override("separation", 10)
			tree_item.add_child(entry_hbox)
			
			var rank_label = Label.new()
			rank_label.text = "#%d" % rank
			rank_label.custom_minimum_size = Vector2(60, 0)
			entry_hbox.add_child(rank_label)
			
			var player_label = Label.new()
			player_label.text = "Giocatore%d" % rank
			player_label.custom_minimum_size = Vector2(150, 0)
			entry_hbox.add_child(player_label)
			
			var value_label = Label.new()
			value_label.text = str(100 - rank * 10)
			entry_hbox.add_child(value_label)

func _on_server_message(message: Dictionary) -> void:
	"""Risponde a messaggi dal server"""
	if message.get("type") == "ACHIEVEMENT_UNLOCKED":
		achievement_unlocked.emit(message.get("achievement_id", ""))
		if ui_enhancements:
			ui_enhancements.show_notification("Obiettivo sbloccato: " + message.get("achievement_name", "?"), "success")
		_load_achievements()
