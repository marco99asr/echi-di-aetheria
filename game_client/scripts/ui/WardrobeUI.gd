extends Control
class_name WardrobeUI

# ============================================================================
# WARDROBE & TRANSMOG UI - Sistema cosmetico e cambio aspetto
# ============================================================================
# Collegato a: server/packages/services/src/cosmetic-shop.ts
# Hotkey: B
# ============================================================================

signal transmog_applied(item_id: int)
signal cosmetic_dyed(item_id: int, color: Color)

@export var hotkey: String = "B"
@export var default_position: Vector2 = Vector2(400, 150)
@export var default_size: Vector2 = Vector2(550, 650)

var ui_enhancements
var network: NetworkManager
var is_visible_state := false

var wardrobe_panel: Panel
var wardrobe_tabs: TabBar
var item_grid: GridContainer
var preview_panel: Panel
var color_picker_panel: Panel

# Dati
var cosmetic_items: Array = []  # Array di item cosmetici sbloccati
var current_preview_item: Dictionary = {}
var current_color: Color = Color.WHITE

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
		wardrobe_panel.visible = true
		if ui_enhancements:
			ui_enhancements.animate_panel_open(wardrobe_panel)
		_load_cosmetics()
	else:
		if ui_enhancements:
			ui_enhancements.animate_panel_close(wardrobe_panel)
		else:
			wardrobe_panel.visible = false

func _build_ui() -> void:
	wardrobe_panel = Panel.new()
	wardrobe_panel.name = "WardrobePanel"
	wardrobe_panel.custom_minimum_size = default_size
	wardrobe_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	wardrobe_panel.offset_left = default_position.x
	wardrobe_panel.offset_top = default_position.y
	wardrobe_panel.offset_right = default_position.x + default_size.x
	wardrobe_panel.offset_bottom = default_position.y + default_size.y
	wardrobe_panel.visible = false
	add_child(wardrobe_panel)
	
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(wardrobe_panel)
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 12
	vbox.offset_top = 12
	vbox.offset_right = -12
	vbox.offset_bottom = -12
	vbox.add_theme_constant_override("separation", 10)
	wardrobe_panel.add_child(vbox)
	
	# Titolo
	var title = Label.new()
	title.text = "GUARDAROBA"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	vbox.add_child(title)
	
	# Tab bar
	wardrobe_tabs = TabBar.new()
	wardrobe_tabs.add_tab("Costumi")
	wardrobe_tabs.add_tab("Tinture")
	wardrobe_tabs.tab_changed.connect(_on_tab_changed)
	vbox.add_child(wardrobe_tabs)
	
	vbox.add_child(HSeparator.new())
	
	# HBox: Grid + Preview
	var content_hbox = HBoxContainer.new()
	content_hbox.add_theme_constant_override("separation", 10)
	vbox.add_child(content_hbox)
	
	# Grid sinistra (Costumi/Tinture)
	var scroll_left = ScrollContainer.new()
	scroll_left.custom_minimum_size = Vector2(250, 400)
	content_hbox.add_child(scroll_left)
	
	item_grid = GridContainer.new()
	item_grid.columns = 3
	item_grid.add_theme_constant_override("h_separation", 8)
	item_grid.add_theme_constant_override("v_separation", 8)
	scroll_left.add_child(item_grid)
	
	# Preview panel destra
	var preview_vbox = VBoxContainer.new()
	preview_vbox.custom_minimum_size = Vector2(240, 0)
	content_hbox.add_child(preview_vbox)
	
	var preview_label = Label.new()
	preview_label.text = "ANTEPRIMA"
	preview_label.add_theme_font_size_override("font_size", 12)
	preview_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
	preview_vbox.add_child(preview_label)
	
	preview_panel = Panel.new()
	preview_panel.custom_minimum_size = Vector2(240, 300)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(preview_panel, Color(0.5, 0.3, 0.1))
	preview_vbox.add_child(preview_panel)
	
	var preview_placeholder = Label.new()
	preview_placeholder.text = "[WIP]\nAnteprima\n3D"
	preview_placeholder.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	preview_placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_placeholder.bbcode_enabled = true
	preview_placeholder.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	preview_panel.add_child(preview_placeholder)
	
	# Colore picker (per tinture)
	color_picker_panel = VBoxContainer.new()
	color_picker_panel.visible = false
	preview_vbox.add_child(color_picker_panel)
	
	var color_label = Label.new()
	color_label.text = "COLORE"
	color_label.add_theme_font_size_override("font_size", 11)
	color_picker_panel.add_child(color_label)
	
	var color_buttons_hbox = HBoxContainer.new()
	color_buttons_hbox.add_theme_constant_override("separation", 6)
	color_picker_panel.add_child(color_buttons_hbox)
	
	for color_name in ["Rosso", "Blu", "Verde", "Oro", "Nero"]:
		var color_btn = Button.new()
		color_btn.text = color_name
		color_btn.custom_minimum_size = Vector2(44, 44)
		color_btn.pressed.connect(func(): _on_color_selected(color_name))
		if ui_enhancements:
			ui_enhancements.apply_theme_to_button(color_btn)
		color_buttons_hbox.add_child(color_btn)
	
	# Bottone applica
	var apply_btn = Button.new()
	apply_btn.text = "APPLICA"
	apply_btn.pressed.connect(_on_apply_cosmetic)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(apply_btn, Color(0.2, 0.8, 0.2))
	preview_vbox.add_child(apply_btn)

func _on_tab_changed(tab: int) -> void:
	if tab == 0:
		color_picker_panel.visible = false
		_load_cosmetics()
	else:
		color_picker_panel.visible = true
		_load_dyes()

func _load_cosmetics() -> void:
	"""Carica i costumi dal server"""
	# TODO: GET /cosmetics/wardrobe
	
	var mock_cosmetics = [
		{"id": 1, "name": "Mantello Reale", "type": "cloak", "category": "back"},
		{"id": 2, "name": "Stivali Dracone", "type": "armor", "category": "feet"},
		{"id": 3, "name": "Elmo Guerriero", "type": "armor", "category": "head"},
		{"id": 4, "name": "Veste Maga", "type": "armor", "category": "body"},
		{"id": 5, "name": "Guanti Mistici", "type": "armor", "category": "hands"},
		{"id": 6, "name": "Collana Regale", "type": "jewelry", "category": "neck"},
	]
	
	item_grid.clear()
	for cosmetic in mock_cosmetics:
		_create_cosmetic_item(cosmetic)

func _create_cosmetic_item(cosmetic: Dictionary) -> void:
	var vbox = VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(70, 90)
	
	var item_btn = Button.new()
	item_btn.custom_minimum_size = Vector2(70, 70)
	item_btn.text = cosmetic.get("name", "?")[0]
	item_btn.pressed.connect(func(): _on_cosmetic_selected(cosmetic))
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(item_btn)
	vbox.add_child(item_btn)
	
	var label = Label.new()
	label.text = cosmetic.get("name", "?")
	label.add_theme_font_size_override("font_size", 9)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	vbox.add_child(label)
	
	item_grid.add_child(vbox)

func _load_dyes() -> void:
	"""Carica le tinture disponibili"""
	# TODO: GET /cosmetics/dyes
	pass

func _on_cosmetic_selected(cosmetic: Dictionary) -> void:
	"""Seleziona un costume per l'anteprima"""
	current_preview_item = cosmetic
	print("Costume selezionato: ", cosmetic.get("name", "?"))

func _on_color_selected(color_name: String) -> void:
	"""Seleziona un colore per la tintura"""
	match color_name:
		"Rosso": current_color = Color.RED
		"Blu": current_color = Color.BLUE
		"Verde": current_color = Color.GREEN
		"Oro": current_color = Color.GOLD
		"Nero": current_color = Color.BLACK

func _on_apply_cosmetic() -> void:
	"""Applica il costume/colore al personaggio"""
	if current_preview_item.is_empty():
		if ui_enhancements:
			ui_enhancements.show_notification("Seleziona prima un elemento!", "warning")
		return
	
	# TODO: POST /cosmetics/apply
	
	transmog_applied.emit(current_preview_item.get("id", -1))
	if ui_enhancements:
		ui_enhancements.show_notification("Aspetto aggiornato!", "success")

func _on_server_message(message: Dictionary) -> void:
	"""Risponde a messaggi dal server"""
	if message.get("type") == "COSMETIC_APPLIED":
		_load_cosmetics()
