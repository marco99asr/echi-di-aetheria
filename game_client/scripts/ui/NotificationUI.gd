extends Control
class_name NotificationUI

# ============================================================================
# NOTIFICATION UI - Sistema notifiche e toast messages
# ============================================================================
#
# Features:
# - Toast notifications (top-right)
# - Achievement unlock notifications
# - System messages
# - Quest completion notifications
# - Loot notifications
# - Auto-dismiss (3s)
# - Sound effects
#
# Always visible (top-right corner)
# ============================================================================

signal notification_shown(type: String, message: String)
signal notification_dismissed(id: int)

var ui_enhancements

var active_notifications: Array[Dictionary] = []
var notification_id_counter: int = 0

@onready var notifications_container = VBoxContainer.new()

func _ready() -> void:
	ui_enhancements = UIEnhancements
	
	set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Top-right notifications container
	notifications_container.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	notifications_container.offset_right = -20
	notifications_container.offset_top = 20
	notifications_container.add_theme_constant_override("separation", 10)
	add_child(notifications_container)
	
	# Load sample notifications
	_load_sample_notifications()

func _load_sample_notifications() -> void:
	"""Carica notifiche di prova"""
	show_notification("achievement", "🏆 Primo Sangue!", "Hai ucciso il tuo primo nemico!")
	show_notification("loot", "💰 Hai ricevuto 1000 Gold!", "")
	show_notification("quest", "✅ Quest completato!", "La ricerca è stata completata!")

func show_notification(type: String, title: String, message: String = "", duration: float = 3.0) -> int:
	"""Mostra notifica"""
	var notification_id = notification_id_counter
	notification_id_counter += 1
	
	var notification = {
		"id": notification_id,
		"type": type,
		"title": title,
		"message": message,
		"duration": duration,
		"remaining_time": duration,
	}
	
	active_notifications.append(notification)
	
	# Create UI element
	var notif_panel = _create_notification_ui(notification)
	notifications_container.add_child(notif_panel)
	
	notification_shown.emit(type, title)
	
	# Auto-remove after duration
	await get_tree().create_timer(duration).timeout
	remove_notification(notification_id)
	
	return notification_id

func remove_notification(notification_id: int) -> bool:
	"""Rimuovi notifica"""
	for i in range(active_notifications.size()):
		if active_notifications[i]["id"] == notification_id:
			active_notifications.remove_at(i)
			
			# Remove UI element
			if i < notifications_container.get_child_count():
				notifications_container.get_child(i).queue_free()
			
			notification_dismissed.emit(notification_id)
			return true
	
	return false

func _create_notification_ui(notification: Dictionary) -> PanelContainer:
	"""Crea elemento UI notifica"""
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(300, 80)
	
	# Style based on type
	var bg_color = Color(0.1, 0.07, 0.04, 0.95)
	var border_color = Color(0.76, 0.58, 0.24)
	
	match notification["type"]:
		"achievement":
			bg_color = Color(0.1, 0.1, 0.05, 0.95)
			border_color = Color(1.0, 0.84, 0.0)
		"loot":
			bg_color = Color(0.1, 0.08, 0.02, 0.95)
			border_color = Color(1.0, 0.7, 0.0)
		"quest":
			bg_color = Color(0.05, 0.1, 0.05, 0.95)
			border_color = Color(0.2, 1.0, 0.2)
		"system":
			bg_color = Color(0.05, 0.05, 0.1, 0.95)
			border_color = Color(0.5, 0.8, 1.0)
	
	var style = StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.shadow_color = Color(0, 0, 0, 0.8)
	style.shadow_size = 8
	panel.add_theme_stylebox_override("panel", style)
	
	# Content
	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 10
	vbox.offset_top = 8
	vbox.offset_right = -10
	vbox.offset_bottom = -8
	vbox.add_theme_constant_override("separation", 3)
	panel.add_child(vbox)
	
	# Title
	var title_label = Label.new()
	title_label.text = notification["title"]
	title_label.add_theme_font_size_override("font_size", 11)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0))
	vbox.add_child(title_label)
	
	# Message (if present)
	if notification["message"] != "":
		var message_label = Label.new()
		message_label.text = notification["message"]
		message_label.add_theme_font_size_override("font_size", 9)
		message_label.add_theme_color_override("font_color", Color(0.98, 0.94, 0.85))
		message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vbox.add_child(message_label)
	
	# Progress bar (remaining time)
	var progress = ProgressBar.new()
	progress.value = 100
	progress.custom_minimum_size = Vector2(0, 4)
	
	var progress_style = StyleBoxFlat.new()
	progress_style.bg_color = Color(0.2, 0.2, 0.2, 0.5)
	progress.add_theme_stylebox_override("background", progress_style)
	
	var progress_fill_style = StyleBoxFlat.new()
	progress_fill_style.bg_color = border_color
	progress.add_theme_stylebox_override("fill", progress_fill_style)
	
	vbox.add_child(progress)
	
	return panel

func show_achievement(achievement_name: String, description: String = "") -> void:
	"""Mostra notifica achievement"""
	show_notification("achievement", "🏆 " + achievement_name, description, 4.0)

func show_loot(item_name: String, quantity: int = 1, rarity: String = "common") -> void:
	"""Mostra notifica loot"""
	var icon = "💰"
	match rarity:
		"rare": icon = "💙"
		"epic": icon = "💜"
		"legendary": icon = "💛"
	
	var msg = "%s %s x%d" % [icon, item_name, quantity]
	show_notification("loot", msg, "", 3.0)

func show_quest_complete(quest_name: String) -> void:
	"""Mostra notifica quest completata"""
	show_notification("quest", "✅ Quest Completata", quest_name, 3.0)

func show_system_message(message: String) -> void:
	"""Mostra messaggio di sistema"""
	show_notification("system", "ℹ️ Sistema", message, 3.0)

func clear_all_notifications() -> void:
	"""Rimuovi tutte le notifiche"""
	for notif_id in [n["id"] for n in active_notifications]:
		remove_notification(notif_id)

func get_active_notification_count() -> int:
	"""Ritorna numero notifiche attive"""
	return active_notifications.size()
