extends Control
class_name LiquidOrbWidget
# Classic met1n2/ARPG glass sphere with animated liquid shader (Crimson HP or Sapphire MP),
# antique engraved brass collar drawn on top, and crisp numeric overlay.

var target_ratio: float = 1.0
var displayed_ratio: float = 1.0
var _shader_mat: ShaderMaterial = null
var _orb_rect: ColorRect = null
var _value_lbl: Label = null
var _rim_col: Color = Color(0.78, 0.60, 0.24)

func configure(is_mp: bool, diameter: float = 64.0) -> void:
	custom_minimum_size = Vector2(diameter, diameter)
	size = Vector2(diameter, diameter)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_orb_rect = ColorRect.new()
	_orb_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_orb_rect.offset_left = 3.0
	_orb_rect.offset_top = 3.0
	_orb_rect.offset_right = -3.0
	_orb_rect.offset_bottom = -3.0
	_orb_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sh := load("res://assets/shaders/liquid_orb.gdshader") as Shader
	if sh:
		_shader_mat = ShaderMaterial.new()
		_shader_mat.shader = sh
		if is_mp:
			_shader_mat.set_shader_parameter("liquid_dark", Color(0.02, 0.14, 0.48, 1.0))
			_shader_mat.set_shader_parameter("liquid_bright", Color(0.14, 0.56, 1.0, 1.0))
			_shader_mat.set_shader_parameter("meniscus_color", Color(0.62, 0.88, 1.0, 1.0))
			_shader_mat.set_shader_parameter("seed_offset", 2.4)
		else:
			_shader_mat.set_shader_parameter("liquid_dark", Color(0.40, 0.02, 0.04, 1.0))
			_shader_mat.set_shader_parameter("liquid_bright", Color(0.92, 0.12, 0.15, 1.0))
			_shader_mat.set_shader_parameter("meniscus_color", Color(1.0, 0.62, 0.45, 1.0))
			_shader_mat.set_shader_parameter("seed_offset", 0.0)
		_orb_rect.material = _shader_mat
	else:
		_orb_rect.color = Color(0.14, 0.42, 0.92) if is_mp else Color(0.84, 0.14, 0.16)
	add_child(_orb_rect)

	_value_lbl = Label.new()
	_value_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_value_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_value_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	MetinUITheme.style_label_shadow(_value_lbl, Color(1.0, 0.97, 0.90), 10, 4)
	add_child(_value_lbl)

	draw.connect(_on_draw_bezel)

func set_vitals(cur_val: int, max_val: int, short_tag: String) -> void:
	var m := maxi(1, max_val)
	target_ratio = clampf(float(cur_val) / float(m), 0.0, 1.0)
	if is_instance_valid(_value_lbl):
		_value_lbl.text = "%s\n%d" % [short_tag, cur_val]
	tooltip_text = "%s: %d / %d" % [short_tag, cur_val, m]

func _process(delta: float) -> void:
	displayed_ratio = lerpf(displayed_ratio, target_ratio, clampf(delta * 9.0, 0.0, 1.0))
	if _shader_mat:
		_shader_mat.set_shader_parameter("fill_ratio", displayed_ratio)

func _on_draw_bezel() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 1.5
	draw_arc(c, r, 0.0, TAU, 36, Color(0.12, 0.08, 0.05), 4.0, true)
	draw_arc(c, r - 1.0, 0.0, TAU, 36, _rim_col, 2.2, true)
	draw_arc(c, r - 3.0, deg_to_rad(-145.0), deg_to_rad(-35.0), 16, Color(1.0, 0.92, 0.68, 0.45), 1.4, true)
