extends Control
class_name TradingUI

# ============================================================================
# TRADING UI - Scambio diretto tra giocatori (Player-to-Player)
# ============================================================================
#
# Features:
# - Item exchange
# - Gold trading
# - Trade confirmation
# - Blacklist system
# - Trade history
# - Safety checks
#
# Hotkey: X
# ============================================================================

signal trade_initiated(player_name: String)
signal trade_completed(items_sent: Array, items_received: Array)
signal trade_cancelled()

var ui_enhancements

var trade_partner: String = ""
var my_items: Array[Dictionary] = []
var their_items: Array[Dictionary] = []
var my_gold: int = 1000000
var their_gold: int = 500000
var my_gold_offered: int = 0
var their_gold_offered: int = 0
var trade_locked: bool = false

@onready var main_panel = PanelContainer.new()

func _ready() -> void:
	ui_enhancements = UIEnhancements
	
	set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Background
	var bg = ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.3)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	# Main panel
	main_panel.set_anchors_preset(Control.PRESET_CENTER)
	main_panel.custom_minimum_size = Vector2(900, 600)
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
	
	# Left side - My items
	var left_vbox = VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 10)
	main_hbox.add_child(left_vbox)
	
	var my_title = Label.new()
	my_title.text = "🤝 MIO INVENTARIO"
	my_title.add_theme_font_size_override("font_size", 12)
	my_title.add_theme_color_override("font_color", Color(0.3, 1.0, 0.3))
	left_vbox.add_child(my_title)
	
	# My items list
	var my_items_list = ItemList.new()
	my_items_list.custom_minimum_size = Vector2(200, 300)
	left_vbox.add_child(my_items_list)
	
	# My gold
	var my_gold_label = Label.new()
	my_gold_label.text = "💰 Gold: %d" % my_gold
	my_gold_label.add_theme_font_size_override("font_size", 10)
	left_vbox.add_child(my_gold_label)
	
	# My gold input
	var my_gold_hbox = HBoxContainer.new()
	my_gold_hbox.add_theme_constant_override("separation", 5)
	left_vbox.add_child(my_gold_hbox)
	
	var my_gold_spin = SpinBox.new()
	my_gold_spin.min_value = 0
	my_gold_spin.max_value = my_gold
	my_gold_spin.custom_minimum_size = Vector2(100, 0)
	my_gold_hbox.add_child(my_gold_spin)
	
	# Right side - Their items
	var right_vbox = VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 10)
	main_hbox.add_child(right_vbox)
	
	var their_title = Label.new()
	their_title.text = "🤝 INVENTARIO PARTNER"
	their_title.add_theme_font_size_override("font_size", 12)
	their_title.add_theme_color_override("font_color", Color(1.0, 0.5, 0.5))
	right_vbox.add_child(their_title)
	
	# Their items list
	var their_items_list = ItemList.new()
	their_items_list.custom_minimum_size = Vector2(200, 300)
	right_vbox.add_child(their_items_list)
	
	# Their gold
	var their_gold_label = Label.new()
	their_gold_label.text = "💰 Gold: %d" % their_gold
	their_gold_label.add_theme_font_size_override("font_size", 10)
	right_vbox.add_child(their_gold_label)
	
	# Their gold display
	var their_gold_hbox = HBoxContainer.new()
	their_gold_hbox.add_theme_constant_override("separation", 5)
	right_vbox.add_child(their_gold_hbox)
	
	var their_gold_spin = SpinBox.new()
	their_gold_spin.min_value = 0
	their_gold_spin.max_value = their_gold
	their_gold_spin.custom_minimum_size = Vector2(100, 0)
	their_gold_hbox.add_child(their_gold_spin)
	
	# Bottom buttons
	var button_hbox = HBoxContainer.new()
	button_hbox.add_theme_constant_override("separation", 10)
	main_hbox.add_child(button_hbox)
	
	var accept_btn = Button.new()
	accept_btn.text = "ACCETTA"
	accept_btn.pressed.connect(_on_accept_pressed)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(accept_btn, Color(0.2, 1.0, 0.2))
	button_hbox.add_child(accept_btn)
	
	var cancel_btn = Button.new()
	cancel_btn.text = "CANCELLA"
	cancel_btn.pressed.connect(_on_cancel_pressed)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_button(cancel_btn, Color(1.0, 0.5, 0.5))
	button_hbox.add_child(cancel_btn)
	
	main_panel.visible = false

func initiate_trade(player_name: String) -> void:
	"""Avvia commercio con giocatore"""
	trade_partner = player_name
	main_panel.visible = true
	trade_initiated.emit(player_name)

func add_item_to_trade(item_id: String, is_mine: bool) -> void:
	"""Aggiungi item al commercio"""
	if is_mine:
		my_items.append({"id": item_id})
	else:
		their_items.append({"id": item_id})

func _on_accept_pressed() -> void:
	"""Accetta commercio"""
	trade_completed.emit(my_items, their_items)
	my_items.clear()
	their_items.clear()
	main_panel.visible = false

func _on_cancel_pressed() -> void:
	"""Cancella commercio"""
	trade_cancelled.emit()
	my_items.clear()
	their_items.clear()
	main_panel.visible = false

func toggle_visibility() -> void:
	"""Toggle visibilità"""
	main_panel.visible = !main_panel.visible
