extends Control
class_name MarketUI

# ============================================================================
# MARKET UI - Casa d'aste globale
# ============================================================================
# Collegato a: server/packages/services/src/market-service.ts
# Hotkey: Y
# ============================================================================

signal item_listed(item_id: int, price: int)
signal item_purchased(item_id: int, seller: String)

@export var hotkey: String = "Y"
@export var default_position: Vector2 = Vector2(200, 150)
@export var default_size: Vector2 = Vector2(700, 550)

var ui_enhancements
var network: NetworkManager
var is_visible_state := false

var market_panel: Panel
var market_tabs: TabBar
var listings_tree: Tree
var search_input: LineEdit
var sell_panel: Panel
var price_input: SpinBox

var current_listings: Array = []
var sell_mode_active := false
var selected_item_to_sell: Dictionary = {}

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
		market_panel.visible = true
		if ui_enhancements:
			ui_enhancements.animate_panel_open(market_panel)
		_load_listings()
	else:
		if ui_enhancements:
			ui_enhancements.animate_panel_close(market_panel)
		else:
			market_panel.visible = false

func _build_ui() -> void:
	market_panel = Panel.new()
	market_panel.name = "MarketPanel"
	market_panel.custom_minimum_size = default_size
	market_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	market_panel.offset_left = default_position.x
	market_panel.offset_top = default_position.y
	market_panel.offset_right = default_position.x + default_size.x
	market_panel.offset_bottom = default_position.y + default_size.y
	market_panel.visible = false
	add_child(market_panel)
	
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(market_panel)
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 12
	vbox.offset_top = 12
	vbox.offset_right = -12
	vbox.offset_bottom = -12
	vbox.add_theme_constant_override("separation", 10)
	market_panel.add_child(vbox)
	
	# Titolo
	var title = Label.new()
	title.text = "CASA D'ASTE GLOBALE"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	vbox.add_child(title)
	
	# Tab bar
	market_tabs = TabBar.new()
	market_tabs.add_tab("Compra")
	market_tabs.add_tab("Vendi")
	market_tabs.tab_changed.connect(_on_tab_changed)
	vbox.add_child(market_tabs)
	
	vbox.add_child(HSeparator.new())
	
	# Ricerca bar
	var search_hbox = HBoxContainer.new()
	search_hbox.add_theme_constant_override("separation", 8)
	vbox.add_child(search_hbox)
	
	var search_label = Label.new()
	search_label.text = "Cerca:"
	search_hbox.add_child(search_label)
	
	search_input = LineEdit.new()
	search_input.placeholder_text = "Nome oggetto..."
	search_input.text_changed.connect(func(_text): _refresh_listings())
	search_hbox.add_child(search_input)
	
	# Tree per listing
	listings_tree = Tree.new()
	listings_tree.columns = 4
	listings_tree.set_column_title(0, "Oggetto")
	listings_tree.set_column_title(1, "Prezzo (Yang)")
	listings_tree.set_column_title(2, "Venditore")
	listings_tree.set_column_title(3, "Scadenza")
	listings_tree.custom_minimum_size = Vector2(0, 300)
	listings_tree.item_selected.connect(_on_listing_selected)
	vbox.add_child(listings_tree)
	
	# Panel di vendita (nascosto all'inizio)
	sell_panel = Panel.new()
	sell_panel.visible = false
	sell_panel.custom_minimum_size = Vector2(0, 120)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(sell_panel, Color(0.7, 0.3, 0.3))
	vbox.add_child(sell_panel)
	
	var sell_vbox = VBoxContainer.new()
	sell_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sell_vbox.offset_left = 10
	sell_vbox.offset_top = 10
	sell_vbox.offset_right = -10
	sell_vbox.offset_bottom = -10
	sell_vbox.add_theme_constant_override("separation", 8)
	sell_panel.add_child(sell_vbox)
	
	var sell_label = Label.new()
	sell_label.text = "[b]MODALITA VENDITA[/b]"
	sell_label.bbcode_enabled = true
	sell_label.add_theme_font_size_override("font_size", 12)
	sell_vbox.add_child(sell_label)
	
	var price_hbox = HBoxContainer.new()
	price_hbox.add_theme_constant_override("separation", 10)
	sell_vbox.add_child(price_hbox)
	
	var price_label = Label.new()
	price_label.text = "Prezzo (Yang):"
	price_hbox.add_child(price_label)
	
	price_input = SpinBox.new()
	price_input.min_value = 1
	price_input.max_value = 1000000
	price_input.step = 1000
	price_input.custom_minimum_size = Vector2(150, 0)
	price_hbox.add_child(price_input)
	
	var list_btn = Button.new()
	list_btn.text = "VENDI"
	list_btn.pressed.connect(_on_list_item)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(list_btn, Color(0.2, 0.8, 0.2))
	price_hbox.add_child(list_btn)

func _on_tab_changed(tab: int) -> void:
	if tab == 0:
		listings_tree.visible = true
		search_input.visible = true
		sell_panel.visible = false
		_load_listings()
	else:
		listings_tree.visible = false
		search_input.visible = false
		sell_panel.visible = true
		# TODO: Mostrare inventario per selezionare item

func _load_listings() -> void:
	"""Carica i listing dal server"""
	# TODO: GET /market/listings?search=...
	
	var mock_listings = [
		{"id": 1, "name": "Spada di Ferro +5", "price": 150000, "seller": "Guerriero123", "expires_at": 86400},
		{"id": 2, "name": "Armatura Dracone +3", "price": 320000, "seller": "Maga456", "expires_at": 172800},
		{"id": 3, "name": "Stivali del Vento +2", "price": 85000, "seller": "Ranger789", "expires_at": 43200},
		{"id": 4, "name": "Collana Regale", "price": 450000, "seller": "Ricco999", "expires_at": 259200},
	]
	
	current_listings = mock_listings
	_refresh_listings()

func _refresh_listings() -> void:
	"""Filtra e mostra i listing"""
	listings_tree.clear()
	var root = listings_tree.create_item()
	
	var search_text = search_input.text.to_lower()
	
	for listing in current_listings:
		if search_text and search_text not in listing.get("name", "").to_lower():
			continue
		
		var item = listings_tree.create_item(root)
		item.set_text(0, listing.get("name", "?"))
		item.set_text(1, UIEnhancements().format_number(listing.get("price", 0)))
		item.set_text(2, listing.get("seller", "?"))
		
		var hours_left = listing.get("expires_at", 0) / 3600
		item.set_text(3, "%dh" % hours_left)
		
		# Colore basato su rarità simulata
		if "+" in listing.get("name", ""):
			item.set_custom_color(0, Color(1.0, 0.84, 0.0))

func _on_listing_selected() -> void:
	"""Seleziona un listing per l'acquisto"""
	var selected = listings_tree.get_selected()
	if not selected:
		return
	
	# TODO: Mostrare dettagli + bottone compra

func _on_list_item() -> void:
	"""Mette in vendita un item"""
	# TODO: POST /market/listings con item_id e price
	
	item_listed.emit(selected_item_to_sell.get("id", -1), int(price_input.value))
	if ui_enhancements:
		ui_enhancements.show_notification("Item messo in vendita!", "success")

func _on_server_message(message: Dictionary) -> void:
	"""Risponde a messaggi dal server"""
	if message.get("type") == "MARKET_LISTING_SOLD":
		if ui_enhancements:
			ui_enhancements.show_notification("Hai venduto: " + message.get("item_name", "?"), "success")
		_load_listings()
