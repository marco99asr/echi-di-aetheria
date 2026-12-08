extends Control
class_name GuildUI

# ============================================================================
# GUILD UI - Sistema clan/gilde
# ============================================================================
# Collegato a: server/packages/services/src/guild-service.ts
# Hotkey: G
# ============================================================================

signal guild_created(guild_name: String)
signal guild_joined(guild_id: int)
signal guild_left(guild_id: int)

@export var hotkey: String = "G"
@export var default_position: Vector2 = Vector2(300, 200)
@export var default_size: Vector2 = Vector2(500, 600)

var ui_enhancements
var network: NetworkManager
var is_visible_state := false

var guild_panel: Panel
var guild_tabs: TabBar
var members_list: ItemList
var details_panel: Panel

var current_guild: Dictionary = {}
var guild_members: Array = []
var is_guild_leader := false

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
		guild_panel.visible = true
		if ui_enhancements:
			ui_enhancements.animate_panel_open(guild_panel)
		_load_guild_data()
	else:
		if ui_enhancements:
			ui_enhancements.animate_panel_close(guild_panel)
		else:
			guild_panel.visible = false

func _build_ui() -> void:
	guild_panel = Panel.new()
	guild_panel.name = "GuildPanel"
	guild_panel.custom_minimum_size = default_size
	guild_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	guild_panel.offset_left = default_position.x
	guild_panel.offset_top = default_position.y
	guild_panel.offset_right = default_position.x + default_size.x
	guild_panel.offset_bottom = default_position.y + default_size.y
	guild_panel.visible = false
	add_child(guild_panel)
	
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(guild_panel)
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 12
	vbox.offset_top = 12
	vbox.offset_right = -12
	vbox.offset_bottom = -12
	vbox.add_theme_constant_override("separation", 10)
	guild_panel.add_child(vbox)
	
	# Titolo con nome gilda
	var title_hbox = HBoxContainer.new()
	vbox.add_child(title_hbox)
	
	var title_label = Label.new()
	title_label.text = "CLAN"
	title_label.add_theme_font_size_override("font_size", 16)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	title_hbox.add_child(title_label)
	
	# Info gilda rapida
	var info_label = Label.new()
	info_label.text = "[Not in guild]"
	info_label.bbcode_enabled = true
	info_label.add_theme_font_size_override("font_size", 11)
	title_hbox.add_child(info_label)
	
	# Tab bar
	guild_tabs = TabBar.new()
	guild_tabs.add_tab("Membri")
	guild_tabs.add_tab("Banca")
	guild_tabs.add_tab("Guerra")
	guild_tabs.add_tab("Info")
	guild_tabs.tab_changed.connect(_on_guild_tab_changed)
	vbox.add_child(guild_tabs)
	
	vbox.add_child(HSeparator.new())
	
	# Content area
	var content_vbox = VBoxContainer.new()
	content_vbox.custom_minimum_size = Vector2(0, 400)
	vbox.add_child(content_vbox)
	
	# Tab 0: Membri
	members_list = ItemList.new()
	members_list.item_selected.connect(_on_member_selected)
	content_vbox.add_child(members_list)
	
	# Details panel (mostra info membro/gilda)
	details_panel = Panel.new()
	details_panel.custom_minimum_size = Vector2(0, 150)
	details_panel.visible = false
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(details_panel, Color(0.5, 0.3, 0.1))
	content_vbox.add_child(details_panel)
	
	var details_vbox = VBoxContainer.new()
	details_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	details_vbox.offset_left = 10
	details_vbox.offset_top = 10
	details_vbox.offset_right = -10
	details_vbox.offset_bottom = -10
	details_panel.add_child(details_vbox)
	
	var details_text = RichTextLabel.new()
	details_text.bbcode_enabled = true
	details_text.fit_content = true
	details_text.add_theme_font_size_override("normal_font_size", 10)
	details_text.text = "[i]Seleziona un membro per i dettagli...[/i]"
	details_vbox.add_child(details_text)
	
	# Bottone azioni gilda
	var action_hbox = HBoxContainer.new()
	action_hbox.add_theme_constant_override("separation", 6)
	vbox.add_child(action_hbox)
	
	var create_btn = Button.new()
	create_btn.text = "CREA CLAN"
	create_btn.pressed.connect(_on_create_guild)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(create_btn, Color(0.2, 0.8, 0.2))
	action_hbox.add_child(create_btn)
	
	var leave_btn = Button.new()
	leave_btn.text = "ESCI"
	leave_btn.pressed.connect(_on_leave_guild)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(leave_btn, Color(0.9, 0.3, 0.3))
	action_hbox.add_child(leave_btn)

func _on_guild_tab_changed(tab: int) -> void:
	match tab:
		0: _show_members_tab()
		1: _show_bank_tab()
		2: _show_war_tab()
		3: _show_info_tab()

func _show_members_tab() -> void:
	"""Tab Membri della gilda"""
	members_list.visible = true
	details_panel.visible = true
	_load_guild_members()

func _show_bank_tab() -> void:
	"""Tab Banca di gilda (storage condiviso)"""
	members_list.visible = false
	details_panel.visible = true
	# TODO: Mostrare inventory della banca con permessi ruoli
	print("[WIP] Bank tab")

func _show_war_tab() -> void:
	"""Tab Guerra tra gilde"""
	members_list.visible = false
	details_panel.visible = true
	# TODO: Mostrare punti guerra, ultimi kill, etc.
	print("[WIP] War tab")

func _show_info_tab() -> void:
	"""Tab Info generali della gilda"""
	members_list.visible = false
	details_panel.visible = true
	# TODO: Mostrare info generali
	print("[WIP] Info tab")

func _load_guild_data() -> void:
	"""Carica i dati della gilda dal server"""
	# TODO: GET /guilds/my-guild
	print("Caricamento dati gilda...")

func _load_guild_members() -> void:
	"""Carica l'elenco membri"""
	# TODO: GET /guilds/:id/members
	
	members_list.clear()
	
	var mock_members = [
		{"name": "Leader", "level": 50, "role": "Master", "joined_at": 0},
		{"name": "Officer1", "level": 45, "role": "Officer", "joined_at": 0},
		{"name": "Officer2", "level": 42, "role": "Officer", "joined_at": 0},
		{"name": "Membro1", "level": 38, "role": "Member", "joined_at": 0},
		{"name": "Membro2", "level": 35, "role": "Member", "joined_at": 0},
	]
	
	for member in mock_members:
		var display_text = "%s [%s] Lv.%d" % [member.name, member.role, member.level]
		members_list.add_item(display_text)

func _on_member_selected(index: int) -> void:
	"""Seleziona un membro per i dettagli"""
	# TODO: Mostrare dettagli membro nel details_panel
	print("Membro selezionato: index %d" % index)

func _on_create_guild() -> void:
	"""Avvia il processo di creazione della gilda"""
	# TODO: Aprire dialog per input nome gilda
	print("Creazione gilda...")

func _on_leave_guild() -> void:
	"""Esce dalla gilda"""
	# TODO: POST /guilds/:id/leave
	
	guild_left.emit(current_guild.get("id", -1))
	if ui_enhancements:
		ui_enhancements.show_notification("Hai lasciato il clan", "warning")
	current_guild.clear()

func _on_server_message(message: Dictionary) -> void:
	"""Risponde a messaggi dal server"""
	match message.get("type", ""):
		"GUILD_CREATED":
			guild_created.emit(message.get("guild_name", ""))
			_load_guild_data()
		"GUILD_JOINED":
			guild_joined.emit(message.get("guild_id", -1))
			_load_guild_data()
		"GUILD_MEMBER_JOINED":
			_load_guild_members()
		"GUILD_MEMBER_LEFT":
			_load_guild_members()
