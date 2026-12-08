extends CanvasLayer
class_name PerformanceProfiler

# ============================================================================
# PERFORMANCE PROFILER - FPS, memoria, debug overlay
# ============================================================================
#
# Features:
# - Real-time FPS counter
# - Memory usage (RAM, VRAM)
# - Draw calls
# - Frame time breakdown
# - Custom metrics tracking
# - Debug console commands
#
# Hotkey: F3 (toggle)
# ============================================================================

signal profiler_toggled(visible: bool)
signal fps_changed(fps: int)
signal memory_warning(memory_mb: float)

var is_visible: bool = false
var update_interval: float = 0.5
var time_since_update: float = 0.0
var current_fps: int = 0
var fps_history: Array = []
var max_history: int = 60  # 30 seconds at 2 updates/sec

@onready var overlay_panel = PanelContainer.new()
@onready var info_label = Label.new()

func _ready() -> void:
	_build_overlay()
	
	# Start hidden
	overlay_panel.visible = false

func _build_overlay() -> void:
	"""Costruisce overlay debug"""
	# Top-right corner
	overlay_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	overlay_panel.offset_right = -10
	overlay_panel.offset_top = 10
	overlay_panel.custom_minimum_size = Vector2(250, 0)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.8)
	style.border_color = Color(0.76, 0.58, 0.24)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	overlay_panel.add_theme_stylebox_override("panel", style)
	
	info_label.add_theme_font_size_override("font_size", 9)
	info_label.add_theme_color_override("font_color", Color(0.0, 1.0, 0.0))
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	
	overlay_panel.add_child(info_label)
	add_child(overlay_panel)

func _process(delta: float) -> void:
	time_since_update += delta
	
	if time_since_update >= update_interval:
		time_since_update = 0.0
		_update_metrics()

func _update_metrics() -> void:
	"""Aggiorna metriche performance"""
	if not overlay_panel.visible:
		return
	
	current_fps = Performance.get_monitor(Performance.TIME_FPS)
	fps_history.append(current_fps)
	if fps_history.size() > max_history:
		fps_history.pop_front()
	
	fps_changed.emit(current_fps)
	
	# Gather all metrics
	var fps = current_fps
	var frame_time = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var physics_time = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var draw_calls = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var vertices = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var objects = Performance.get_monitor(Performance.OBJECT_COUNT)
	var nodes = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var resources = Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
	var memory_total = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0  # MB
	var memory_max = Performance.get_monitor(Performance.MEMORY_STATIC_MAX) / 1048576.0
	
	# Color code based on performance
	var fps_color = Color(0.0, 1.0, 0.0)  # Green
	if fps < 30:
		fps_color = Color(1.0, 0.0, 0.0)  # Red
	elif fps < 45:
		fps_color = Color(1.0, 0.8, 0.0)  # Yellow
	
	var min_fps = 999
	var max_fps = 0
	var avg_fps = 0
	if fps_history.size() > 0:
		for f in fps_history:
			if f < min_fps: min_fps = f
			if f > max_fps: max_fps = f
			avg_fps += f
		avg_fps /= fps_history.size()
	
	var text = ""
	text += "[b]PERFORMANCE[/b]\n"
	text += "[color=#%s]FPS: %d[/color]\n" % [fps_color.to_html(), fps]
	text += "Frame: %.1fms | Physics: %.1fms\n" % [frame_time, physics_time]
	text += "Min/Avg/Max: %d/%d/%d\n" % [min_fps, int(avg_fps), max_fps]
	text += "\n[b]RENDERING[/b]\n"
	text += "Draw Calls: %d\n" % draw_calls
	text += "Vertices: %d\n" % vertices
	text += "\n[b]MEMORY[/b]\n"
	text += "RAM: %.1f MB (max: %.1f MB)\n" % [memory_total, memory_max]
	text += "\n[b]SCENE[/b]\n"
	text += "Objects: %d\n" % objects
	text += "Nodes: %d\n" % nodes
	text += "Resources: %d\n" % resources
	
	# Memory warning
	if memory_total > 1000:
		memory_warning.emit(memory_total)
		text += "\n[color=red]⚠️ MEMORY HIGH![/color]\n"
	
	info_label.text = text

func toggle() -> void:
	"""Toggle overlay"""
	is_visible = !is_visible
	overlay_panel.visible = is_visible
	profiler_toggled.emit(is_visible)

func is_profiler_visible() -> bool:
	return is_visible

func get_fps() -> int:
	return current_fps

func get_fps_history() -> Array:
	return fps_history.duplicate()

func get_average_fps() -> float:
	if fps_history.size() == 0:
		return 0.0
	var total = 0
	for f in fps_history:
		total += f
	return float(total) / float(fps_history.size())

func get_min_fps() -> int:
	if fps_history.size() == 0:
		return 0
	var min_val = 999
	for f in fps_history:
		if f < min_val: min_val = f
	return min_val

func get_max_fps() -> int:
	if fps_history.size() == 0:
		return 0
	var max_val = 0
	for f in fps_history:
		if f > max_val: max_val = f
	return max_val