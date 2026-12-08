extends Control
class_name BuffDebuffUI

# ============================================================================
# BUFF/DEBUFF UI - Tracker visivo per buff e debuff
# ============================================================================
#
# Features:
# - Buff icons con durata
# - Debuff icons con durata
# - Color-coded by type
# - Hoverable per info
# - Auto-refresh
# - Sound notifications
#
# Top center, sopra character HP
# ============================================================================

signal buff_applied(buff_id: String, duration: float)
signal buff_expired(buff_id: String)
signal debuff_applied(debuff_id: String, duration: float)

var ui_enhancements

var active_buffs: Array[Dictionary] = []
var active_debuffs: Array[Dictionary] = []

@onready var buffs_container = HBoxContainer.new()
@onready var debuffs_container = HBoxContainer.new()

func _ready() -> void:
	ui_enhancements = UIEnhancements
	
	set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Top center panel
	var main_vbox = VBoxContainer.new()
	main_vbox.set_anchors_preset(Control.PRESET_TOP_CENTER)
	main_vbox.offset_top = 100
	main_vbox.add_theme_constant_override("separation", 5)
	add_child(main_vbox)
	
	# Buffs
	var buffs_label = Label.new()
	buffs_label.text = "✅ BUFF"
	buffs_label.add_theme_font_size_override("font_size", 10)
	buffs_label.add_theme_color_override("font_color", Color(0.2, 1.0, 0.2))
	main_vbox.add_child(buffs_label)
	
	buffs_container.add_theme_constant_override("separation", 5)
	main_vbox.add_child(buffs_container)
	
	# Debuffs
	var debuffs_label = Label.new()
	debuffs_label.text = "❌ DEBUFF"
	debuffs_label.add_theme_font_size_override("font_size", 10)
	debuffs_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.5))
	main_vbox.add_child(debuffs_label)
	
	debuffs_container.add_theme_constant_override("separation", 5)
	main_vbox.add_child(debuffs_container)
	
	# Load sample buffs/debuffs
	_load_sample_effects()
	_refresh_display()

func _load_sample_effects() -> void:
	"""Carica buff/debuff di prova"""
	active_buffs = [
		{"id": "haste", "name": "Haste", "icon": "⚡", "duration": 45.0, "max_duration": 60.0, "color": Color(0.2, 1.0, 1.0)},
		{"id": "shield", "name": "Shield", "icon": "🛡️", "duration": 30.0, "max_duration": 60.0, "color": Color(0.5, 0.8, 1.0)},
		{"id": "blessing", "name": "Blessing", "icon": "✨", "duration": 60.0, "max_duration": 120.0, "color": Color(1.0, 0.84, 0.0)},
	]
	
	active_debuffs = [
		{"id": "poison", "name": "Poison", "icon": "☠️", "duration": 15.0, "max_duration": 30.0, "color": Color(0.5, 1.0, 0.2)},
		{"id": "curse", "name": "Curse", "icon": "👿", "duration": 20.0, "max_duration": 60.0, "color": Color(1.0, 0.2, 1.0)},
	]

func _refresh_display() -> void:
	"""Aggiorna display"""
	# Clear buffs
	for child in buffs_container.get_children():
		child.queue_free()
	
	# Add buff icons
	for buff in active_buffs:
		var buff_icon = _create_effect_icon(buff, true)
		buffs_container.add_child(buff_icon)
	
	# Clear debuffs
	for child in debuffs_container.get_children():
		child.queue_free()
	
	# Add debuff icons
	for debuff in active_debuffs:
		var debuff_icon = _create_effect_icon(debuff, false)
		debuffs_container.add_child(debuff_icon)

func _create_effect_icon(effect: Dictionary, is_buff: bool) -> Control:
	"""Crea icona effetto"""
	var container = VBoxContainer.new()
	container.custom_minimum_size = Vector2(40, 50)
	
	# Background
	var bg_panel = PanelContainer.new()
	bg_panel.custom_minimum_size = Vector2(40, 40)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(effect["color"].r * 0.3, effect["color"].g * 0.3, effect["color"].b * 0.3, 0.8)
	style.border_color = effect["color"]
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	bg_panel.add_theme_stylebox_override("panel", style)
	
	# Icon
	var icon_label = Label.new()
	icon_label.text = effect["icon"]
	icon_label.add_theme_font_size_override("font_size", 16)
	icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bg_panel.add_child(icon_label)
	
	container.add_child(bg_panel)
	
	# Duration
	var duration_label = Label.new()
	var remaining = int(effect["duration"])
	duration_label.text = str(remaining) + "s"
	duration_label.add_theme_font_size_override("font_size", 8)
	duration_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	duration_label.add_theme_color_override("font_color", effect["color"])
	container.add_child(duration_label)
	
	# Tooltip on hover
	container.mouse_entered.connect(func():
		print("Buff/Debuff: %s - %s" % [effect["name"], effect["duration"]])
	)
	
	return container

func apply_buff(buff_id: String, buff_name: String, duration: float, icon: String, color: Color = Color.WHITE) -> void:
	"""Applica buff"""
	active_buffs.append({
		"id": buff_id,
		"name": buff_name,
		"icon": icon,
		"duration": duration,
		"max_duration": duration,
		"color": color,
	})
	
	_refresh_display()
	buff_applied.emit(buff_id, duration)

func apply_debuff(debuff_id: String, debuff_name: String, duration: float, icon: String, color: Color = Color.WHITE) -> void:
	"""Applica debuff"""
	active_debuffs.append({
		"id": debuff_id,
		"name": debuff_name,
		"icon": icon,
		"duration": duration,
		"max_duration": duration,
		"color": color,
	})
	
	_refresh_display()
	debuff_applied.emit(debuff_id, duration)

func remove_buff(buff_id: String) -> bool:
	"""Rimuovi buff"""
	for i in range(active_buffs.size()):
		if active_buffs[i]["id"] == buff_id:
			active_buffs.remove_at(i)
			_refresh_display()
			buff_expired.emit(buff_id)
			return true
	return false

func remove_debuff(debuff_id: String) -> bool:
	"""Rimuovi debuff"""
	for i in range(active_debuffs.size()):
		if active_debuffs[i]["id"] == debuff_id:
			active_debuffs.remove_at(i)
			_refresh_display()
			return true
	return false

func clear_all_buffs() -> void:
	"""Rimuovi tutti i buff"""
	active_buffs.clear()
	_refresh_display()

func clear_all_debuffs() -> void:
	"""Rimuovi tutti i debuff"""
	active_debuffs.clear()
	_refresh_display()

func _process(delta: float) -> void:
	"""Aggiorna durate"""
	var buffs_to_remove = []
	for buff in active_buffs:
		buff["duration"] -= delta
		if buff["duration"] <= 0:
			buffs_to_remove.append(buff["id"])
	
	for buff_id in buffs_to_remove:
		remove_buff(buff_id)
	
	var debuffs_to_remove = []
	for debuff in active_debuffs:
		debuff["duration"] -= delta
		if debuff["duration"] <= 0:
			debuffs_to_remove.append(debuff["id"])
	
	for debuff_id in debuffs_to_remove:
		remove_debuff(debuff_id)
	
	if buffs_to_remove.size() > 0 or debuffs_to_remove.size() > 0:
		_refresh_display()
