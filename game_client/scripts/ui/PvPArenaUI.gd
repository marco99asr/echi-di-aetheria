extends Control
class_name PvPArenaUI

# ============================================================================
# PVP ARENA UI - Arena e matchmaking PvP
# ============================================================================
#
# Features:
# - Matchmaking system
# - Bracket tracking
# - Ranking ladder
# - Win/Loss record
# - Arena schedules
# - Reward display
#
# Hotkey: V
# ============================================================================

signal match_started(opponent_name: String)
signal match_ended(won: bool, reward: int)
signal queue_joined(queue_type: String)

var ui_enhancements

var current_rank: int = 1234
var win_count: int = 45
var loss_count: int = 12
var rating: int = 2850
var is_queued: bool = false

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
	main_panel.custom_minimum_size = Vector2(700, 550)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(main_panel as Panel)
	add_child(main_panel)
	
	var main_vbox = VBoxContainer.new()
	main_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_vbox.offset_left = 15
	main_vbox.offset_top = 15
	main_vbox.offset_right = -15
	main_vbox.offset_bottom = -15
	main_vbox.add_theme_constant_override("separation", 15)
	main_panel.add_child(main_vbox)
	
	# Title
	var title = Label.new()
	title.text = "⚔️ PVP ARENA"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.5, 0.0))
	main_vbox.add_child(title)
	
	# Stats panel
	var stats_panel = PanelContainer.new()
	stats_panel.custom_minimum_size = Vector2(0, 100)
	if ui_enhancements:
		ui_enhancements.apply_theme_to_panel(stats_panel as Panel)
	main_vbox.add_child(stats_panel)
	
	var stats_hbox = HBoxContainer.new()
	stats_hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stats_hbox.offset_left = 10
	stats_hbox.offset_top = 10
	stats_hbox.offset_right = -10
	stats_hbox.offset_bottom = -10
	stats_hbox.add_theme_constant_override("separation", 20)
	stats_panel.add_child(stats_hbox)
	
	# Rank info
	var rank_vbox = VBoxContainer.new()
	rank_vbox.add_theme_constant_override("separation", 3)
	stats_hbox.add_child(rank_vbox)
	
	var rank_label = Label.new()
	rank_label.text = "RANKING"
	rank_label.add_theme_font_size_override("font_size", 10)
	rank_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
	rank_vbox.add_child(rank_label)
	
	var rank_value = Label.new()
	rank_value.text = "#%d" % current_rank
	rank_value.add_theme_font_size_override("font_size", 16)
	rank_value.add_theme_color_override("font_color", Color(1.0, 0.5, 0.0))
	rank_vbox.add_child(rank_value)
	
	# Rating
	var rating_vbox = VBoxContainer.new()
	rating_vbox.add_theme_constant_override("separation", 3)
	stats_hbox.add_child(rating_vbox)
	
	var rating_label = Label.new()
	rating_label.text = "RATING"
	rating_label.add_theme_font_size_override("font_size", 10)
	rating_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
	rating_vbox.add_child(rating_label)
	
	var rating_value = Label.new()
	rating_value.text = "%d" % rating
	rating_value.add_theme_font_size_override("font_size", 16)
	rating_value.add_theme_color_override("font_color", Color(0.3, 1.0, 0.3))
	rating_vbox.add_child(rating_value)
	
	# Record
	var record_vbox = VBoxContainer.new()
	record_vbox.add_theme_constant_override("separation", 3)
	stats_hbox.add_child(record_vbox)
	
	var record_label = Label.new()
	record_label.text = "RECORD"
	record_label.add_theme_font_size_override("font_size", 10)
	record_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
	record_vbox.add_child(record_label)
	
	var record_value = Label.new()
	record_value.text = "%d - %d" % [win_count, loss_count]
	record_value.add_theme_font_size_override("font_size", 16)
	record_value.add_theme_color_override("font_color", Color(0.3, 1.0, 0.3))
	record_vbox.add_child(record_value)
	
	# Queue modes
	var queue_label = Label.new()
	queue_label.text = "MODALITÀ"
	queue_label.add_theme_font_size_override("font_size", 12)
	main_vbox.add_child(queue_label)
	
	var modes_hbox = HBoxContainer.new()
	modes_hbox.add_theme_constant_override("separation", 10)
	main_vbox.add_child(modes_hbox)
	
	for mode in ["1v1", "2v2", "3v3", "5v5"]:
		var btn = Button.new()
		btn.text = mode
		btn.pressed.connect(func(): _on_queue_joined(mode))
		if ui_enhancements:
			ui_enhancements.apply_theme_to_button(btn)
		modes_hbox.add_child(btn)
	
	# Leaderboard
	var leaderboard_label = Label.new()
	leaderboard_label.text = "TOP 5 PLAYERS"
	leaderboard_label.add_theme_font_size_override("font_size", 12)
	main_vbox.add_child(leaderboard_label)
	
	var leaderboard = ItemList.new()
	leaderboard.custom_minimum_size = Vector2(0, 150)
	
	var top_players = [
		"🥇 ShadowKing - 3500 Rating",
		"🥈 PhoenixRise - 3400 Rating",
		"🥉 IceQueen - 3300 Rating",
		"4. DarkLord - 3200 Rating",
		"5. GoldenDragon - 3100 Rating",
	]
	
	for player in top_players:
		leaderboard.add_item(player)
	
	main_vbox.add_child(leaderboard)
	
	main_panel.visible = false

func _on_queue_joined(mode: String) -> void:
	"""Entra in coda"""
	is_queued = true
	print("Queued for %s" % mode)
	queue_joined.emit(mode)

func simulate_match_found(opponent_name: String) -> void:
	"""Simula match trovato"""
	match_started.emit(opponent_name)
	print("Match found against %s" % opponent_name)

func win_match(reward: int) -> void:
	"""Registra vittoria"""
	win_count += 1
	rating += 50
	match_ended.emit(true, reward)

func lose_match() -> void:
	"""Registra sconfitta"""
	loss_count += 1
	rating -= 30
	match_ended.emit(false, 0)

func toggle_visibility() -> void:
	"""Toggle visibilità"""
	main_panel.visible = !main_panel.visible
