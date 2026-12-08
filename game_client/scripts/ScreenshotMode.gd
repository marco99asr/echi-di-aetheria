extends Node
class_name ScreenshotMode

# ============================================================================
# SCREENSHOT MODE - Cattura schermo con effetti
# ============================================================================
#
# Features:
# - UI hide/show per screenshot puliti
# - Multiple resolutions
# - Timestamp naming
# - Zoom effect
# - Grid overlay per composition
# - Batch screenshot
#
# Hotkey: F12
# ============================================================================

signal screenshot_taken(path: String, resolution: Vector2)
signal screenshot_mode_toggled(enabled: bool)

var is_active: bool = false
var screenshot_count: int = 0
var auto_hide_ui: bool = true
var save_path: String = "user://screenshots/"
var resolution_options: Array[Vector2] = [
	Vector2(1920, 1080),
	Vector2(2560, 1440),
	Vector2(3840, 2160),
	Vector2(1280, 720),
]
var current_resolution_index: int = 0
var original_viewport_size: Vector2 = Vector2.ZERO

func _ready() -> void:
	# Create screenshot directory
	DirAccess.make_dir_recursive_absolute(save_path)

func take_screenshot(resolution_scale: float = 1.0) -> String:
	"""Cattura screenshot"""
	var viewport = get_viewport()
	var image = viewport.get_texture().get_image()
	
	# Scale if needed
	if resolution_scale != 1.0:
		var new_size = image.get_size() * resolution_scale
		image.resize(new_size.x, new_size.y, Image.INTERPOLATE_LANCZOS)
	
	# Generate filename
	var time = Time.get_datetime_dict_from_system()
	var filename = "AETHERIA_%04d%02d%02d_%02d%02d%02d_%03d.png" % [
		time.year, time.month, time.day,
		time.hour, time.minute, time.second,
		screenshot_count
	]
	
	var path = save_path + filename
	
	# Save image
	image.save_png(path)
	screenshot_count += 1
	
	screenshot_taken.emit(path, image.get_size())
	print("📸 Screenshot salvato: %s (%dx%d)" % [filename, image.get_width(), image.get_height()])
	
	return path

func take_high_res_screenshot() -> String:
	"""Cattura screenshot in alta risoluzione"""
	# Temporarily increase viewport size
	var viewport = get_viewport()
	original_viewport_size = viewport.size
	
	var target_size = resolution_options[current_resolution_index]
	viewport.size = target_size
	await get_tree().process_frame  # Wait for render
	
	var path = take_screenshot(1.0)
	
	# Restore original size
	viewport.size = original_viewport_size
	
	return path

func toggle_screenshot_mode() -> void:
	"""Toggle screenshot mode (nasconde UI)"""
	is_active = !is_active
	
	if is_active:
		_enter_screenshot_mode()
	else:
		_exit_screenshot_mode()
	
	screenshot_mode_toggled.emit(is_active)

func _enter_screenshot_mode() -> void:
	"""Entra in modalità screenshot"""
	# Hide all UIs
	var ui_manager = get_tree().root.get_node_or_null("UIManager")
	if ui_manager and auto_hide_ui:
		ui_manager.hide_all_ui()
	
	# Add grid overlay
	var grid = _create_grid_overlay()
	get_tree().root.add_child(grid)
	
	print("📷 Screenshot mode: ON")

func _exit_screenshot_mode() -> void:
	"""Esce da modalità screenshot"""
	# Show all UIs
	var ui_manager = get_tree().root.get_node_or_null("UIManager")
	if ui_manager and auto_hide_ui:
		for ui_name in ["minimap", "buff_debuff", "notifications"]:
			var ui = ui_manager.get_ui_system(ui_name)
			if ui:
				ui.visible = true
	
	# Remove grid overlay
	var existing_grid = get_tree().root.get_node_or_null("ScreenshotGrid")
	if existing_grid:
		existing_grid.queue_free()
	
	print("📷 Screenshot mode: OFF")

func _create_grid_overlay() -> Control:
	"""Crea overlay griglia per composition"""
	var grid = Control.new()
	grid.name = "ScreenshotGrid"
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Draw grid lines
	grid.draw.connect(func():
		var size = grid.size
		var thirds_x = size.x / 3
		var thirds_y = size.y / 3
		var color = Color(1.0, 1.0, 1.0, 0.15)
		
		# Rule of thirds lines
		grid.draw_line(Vector2(thirds_x, 0), Vector2(thirds_x, size.y), color, 1)
		grid.draw_line(Vector2(thirds_x * 2, 0), Vector2(thirds_x * 2, size.y), color, 1)
		grid.draw_line(Vector2(0, thirds_y), Vector2(size.x, thirds_y), color, 1)
		grid.draw_line(Vector2(0, thirds_y * 2), Vector2(size.x, thirds_y * 2), color, 1)
		
		# Center cross
		grid.draw_line(Vector2(size.x / 2, 0), Vector2(size.x / 2, size.y), Color(1.0, 0.84, 0.0, 0.1))
		grid.draw_line(Vector2(0, size.y / 2), Vector2(size.x, size.y / 2), Color(1.0, 0.84, 0.0, 0.1))
	)
	
	return grid

func cycle_resolution() -> void:
	"""Cicla tra le risoluzioni disponibili"""
	current_resolution_index = (current_resolution_index + 1) % resolution_options.size()
	var res = resolution_options[current_resolution_index]
	print("📷 Resolution: %dx%d" % [res.x, res.y])

func get_current_resolution() -> Vector2:
	return resolution_options[current_resolution_index]

func get_resolution_name() -> String:
	var res = resolution_options[current_resolution_index]
	if res.x == 1920: return "Full HD"
	if res.x == 2560: return "2K"
	if res.x == 3840: return "4K"
	if res.x == 1280: return "HD"
	return "%dx%d" % [res.x, res.y]

func get_screenshot_path() -> String:
	return save_path

func get_screenshot_count() -> int:
	return screenshot_count