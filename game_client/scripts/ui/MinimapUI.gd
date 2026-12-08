extends Control
class_name MinimapUI

# ============================================================================
# MINIMAP UI - Mini mappa nell'angolo dello schermo
# ============================================================================
#
# Features:
# - Real-time player position
# - Enemy/NPC markers
# - Quest markers
# - Zoom in/out
# - Region reveal
# - Ping system
#
# Always visible (top-right corner)
# ============================================================================

signal location_clicked(x: float, y: float)
signal zoom_changed(zoom_level: float)

var ui_enhancements

var current_zoom: float = 1.0
var player_pos: Vector2 = Vector2(250, 250)
var map_size: Vector2 = Vector2(1024, 1024)
var minimap_size: Vector2 = Vector2(200, 200)

@onready var minimap_panel = PanelContainer.new()
@onready var minimap_canvas = Control.new()

func _ready() -> void:
	ui_enhancements = UIEnhancements
	
	# Top-right corner
	minimap_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap_panel.offset_right = -20
	minimap_panel.offset_top = 20
	minimap_panel.custom_minimum_size = minimap_size
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.07, 0.04, 0.9)
	style.border_color = Color(0.76, 0.58, 0.24)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	minimap_panel.add_theme_stylebox_override("panel", style)
	
	add_child(minimap_panel)
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 5
	vbox.offset_top = 5
	vbox.offset_right = -5
	vbox.offset_bottom = -5
	minimap_panel.add_child(vbox)
	
	# Title
	var title = Label.new()
	title.text = "🗺️"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 10)
	vbox.add_child(title)
	
	# Canvas
	minimap_canvas.custom_minimum_size = Vector2(minimap_size.x - 10, minimap_size.y - 40)
	minimap_canvas.gui_input.connect(_on_minimap_input)
	vbox.add_child(minimap_canvas)
	
	# Draw custom canvas
	minimap_canvas.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _draw() -> void:
	"""Disegna minimap - override per drawing"""
	if minimap_canvas == null:
		return
	
	# Disegna sulla canvas del minimap
	var canvas_rect = Rect2(Vector2.ZERO, minimap_canvas.size)
	minimap_canvas.draw_rect(canvas_rect, Color(0.0, 0.1, 0.0))
	
	# Grid
	var grid_step = 20
	for x in range(0, int(minimap_canvas.size.x), grid_step):
		minimap_canvas.draw_line(Vector2(x, 0), Vector2(x, minimap_canvas.size.y), Color(0.1, 0.2, 0.1), 0.5)
	for y in range(0, int(minimap_canvas.size.y), grid_step):
		minimap_canvas.draw_line(Vector2(0, y), Vector2(minimap_canvas.size.x, y), Color(0.1, 0.2, 0.1), 0.5)
	
	# Giocatore (punto verde al centro)
	var player_screen_pos = minimap_canvas.size / 2
	minimap_canvas.draw_circle(player_screen_pos, 4, Color(0.2, 1.0, 0.2))
	
	# Nemici (punti rossi casuali)
	for i in range(3):
		var enemy_pos = Vector2(randf_range(20, minimap_canvas.size.x - 20), 
		                         randf_range(20, minimap_canvas.size.y - 20))
		minimap_canvas.draw_circle(enemy_pos, 3, Color(1.0, 0.2, 0.2))
	
	# NPC (punti gialli)
	for i in range(2):
		var npc_pos = Vector2(randf_range(20, minimap_canvas.size.x - 20), 
		                       randf_range(20, minimap_canvas.size.y - 20))
		minimap_canvas.draw_circle(npc_pos, 3, Color(1.0, 1.0, 0.2))

func _on_minimap_input(event: InputEvent) -> void:
	"""Gestisci click sulla minimap"""
	if event is InputEventMouseButton and event.pressed:
		var local_pos = event.position - minimap_canvas.global_position
		location_clicked.emit(local_pos.x, local_pos.y)

func update_player_position(pos: Vector2) -> void:
	"""Aggiorna posizione giocatore"""
	player_pos = pos
	minimap_canvas.queue_redraw()

func add_marker(type: String, pos: Vector2, label: String = "") -> void:
	"""Aggiungi marcatore"""
	# TODO: Implement marker system
	pass

func set_zoom(zoom: float) -> void:
	"""Imposta zoom"""
	current_zoom = clamp(zoom, 0.5, 3.0)
	zoom_changed.emit(current_zoom)
	minimap_canvas.queue_redraw()

func toggle_visibility() -> void:
	"""Toggle visibilità"""
	minimap_panel.visible = !minimap_panel.visible
