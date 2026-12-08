extends Control
class_name DeathOverlayUI
# Online death overlay: shown when the authoritative server kills the local player.
# The Respawn button sends RESPAWN; the server answers with RESPAWNED.

signal respawn_pressed

var _respawn_btn: Button = null

func _ready() -> void:
	name = "DeathOverlayUI"
	add_to_group("ui_panels")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.0, 0.0, 0.72)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.offset_left = -220.0
	center.offset_right = 220.0
	center.offset_top = -90.0
	center.offset_bottom = 90.0
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 12)
	add_child(center)

	var title := Label.new()
	title.text = "SEI CADUTO IN BATTAGLIA"
	title.add_theme_color_override("font_color", Color(0.78, 0.14, 0.14))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Le Pie di Solaris attendono il tuo risveglio."
	subtitle.add_theme_color_override("font_color", Color(0.94, 0.89, 0.79))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(subtitle)

	_respawn_btn = Button.new()
	_respawn_btn.text = "Respawn alla Piazza di Solaris"
	_respawn_btn.pressed.connect(func() -> void:
		respawn_pressed.emit()
	)
	center.add_child(_respawn_btn)

func show_overlay() -> void:
	visible = true
	if _respawn_btn != null:
		_respawn_btn.disabled = false
		_respawn_btn.text = "Respawn alla Piazza di Solaris"

func hide_overlay() -> void:
	visible = false

func set_respawn_pending() -> void:
	if _respawn_btn != null:
		_respawn_btn.disabled = true
		_respawn_btn.text = "Il fato ti chiama…"
