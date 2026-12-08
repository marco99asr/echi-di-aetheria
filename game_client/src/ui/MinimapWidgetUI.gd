extends Control
class_name MinimapWidgetUI
# Top-right Circular Brass-Compass Minimap showing world_map_aetheria.png + live markers
# (Player heading arrow, Mobs, Metin Stones, Blacksmith) + Zone Banner & full-screen [M] World Map.

var _player: Node3D = null
var _map_tex: Texture2D = null
var _circle_rect: ColorRect = null
var _circle_mat: ShaderMaterial = null
var _marker_layer: Control = null
var _zone_lbl: Label = null
var _coords_lbl: Label = null
var _world_map_modal: WorldAtlasModalUI = null
var _world_map_pins: Control = null

const MAP_SPAN_M := 1200.0

func _ready() -> void:
	name = "MinimapWidgetUI"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -202.0
	offset_top = 10.0
	offset_right = -10.0
	offset_bottom = 228.0

	_map_tex = MetinUITheme.load_icon("world_map")
	_build_minimap()
	_build_full_world_map_modal()

func bind_player(player_node: Node3D) -> void:
	_player = player_node

func toggle_world_map() -> void:
	if is_instance_valid(_world_map_modal):
		_world_map_modal.visible = not _world_map_modal.visible
		if _world_map_modal.visible:
			_world_map_modal.move_to_front()

func is_world_map_open() -> bool:
	return is_instance_valid(_world_map_modal) and _world_map_modal.visible

func _build_minimap() -> void:
	# Zone Header Pill
	var header := Panel.new()
	header.position = Vector2(0.0, 0.0)
	header.size = Vector2(192.0, 26.0)
	header.mouse_filter = Control.MOUSE_FILTER_STOP
	header.add_theme_stylebox_override("panel", MetinUITheme.make_slot_style(MetinUITheme.COL_BRONZE, MetinUITheme.COL_MAHOGANY, 2, 4))
	add_child(header)

	_zone_lbl = Label.new()
	_zone_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_zone_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_zone_lbl.text = "Villaggio di Solaris"
	MetinUITheme.style_label_shadow(_zone_lbl, MetinUITheme.COL_GOLD, 11, 3)
	header.add_child(_zone_lbl)

	# Circular Map Frame (152x152)
	var disc_size := 152.0
	var disc_box := Control.new()
	disc_box.position = Vector2((192.0 - disc_size) * 0.5, 30.0)
	disc_box.size = Vector2(disc_size, disc_size)
	disc_box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(disc_box)

	_circle_rect = ColorRect.new()
	_circle_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_circle_rect.offset_left = 4.0
	_circle_rect.offset_top = 4.0
	_circle_rect.offset_right = -4.0
	_circle_rect.offset_bottom = -4.0
	_circle_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D map_tex : filter_linear_mipmap;
uniform vec2 map_center = vec2(0.5, 0.5);
uniform float map_zoom = 0.28;
void fragment() {
	vec2 d = UV - vec2(0.5);
	float dist = length(d);
	if (dist > 0.49) {
		discard;
	}
	vec2 sample_uv = clamp(map_center + d * map_zoom, vec2(0.01), vec2(0.99));
	vec3 tex_col = texture(map_tex, sample_uv).rgb;
	float edge_shade = 1.0 - smoothstep(0.36, 0.49, dist) * 0.45;
	COLOR = vec4(tex_col * edge_shade, 1.0);
}
"""
	_circle_mat = ShaderMaterial.new()
	_circle_mat.shader = sh
	if _map_tex:
		_circle_mat.set_shader_parameter("map_tex", _map_tex)
	_circle_rect.material = _circle_mat
	disc_box.add_child(_circle_rect)

	_marker_layer = Control.new()
	_marker_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marker_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker_layer.draw.connect(_on_draw_minimap_overlay)
	disc_box.add_child(_marker_layer)

	# Bottom Coordinates + [M] World Map Button Row
	var foot := HBoxContainer.new()
	foot.position = Vector2(6.0, 186.0)
	foot.size = Vector2(180.0, 26.0)
	foot.add_theme_constant_override("separation", 4)
	foot.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(foot)

	_coords_lbl = Label.new()
	_coords_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coords_lbl.text = "(0, 0)"
	MetinUITheme.style_label_shadow(_coords_lbl, MetinUITheme.COL_TEXT_IVORY, 10, 3)
	foot.add_child(_coords_lbl)

	var map_btn := Button.new()
	map_btn.text = "[M] Mappa"
	map_btn.focus_mode = Control.FOCUS_NONE
	map_btn.add_theme_font_size_override("font_size", 10)
	MetinUITheme.style_button(map_btn, MetinUITheme.COL_BRONZE)
	map_btn.pressed.connect(toggle_world_map)
	foot.add_child(map_btn)

func _build_full_world_map_modal() -> void:
	_world_map_modal = WorldAtlasModalUI.new()
	_world_map_modal.region_selected.connect(func(reg: Dictionary) -> void:
		if is_instance_valid(_zone_lbl):
			_zone_lbl.text = str(reg.get("name", "Valle di Solaris"))
	)
	call_deferred("_reparent_world_map")

func _reparent_world_map() -> void:
	if is_instance_valid(_world_map_modal) and is_instance_valid(get_parent()):
		if _world_map_modal.get_parent() != get_parent():
			get_parent().add_child(_world_map_modal)

func _process(_delta: float) -> void:
	if is_instance_valid(_player):
		var ppos := _player.global_position
		if _circle_mat:
			var u := clampf((ppos.x + 600.0) / MAP_SPAN_M, 0.05, 0.95)
			var v := clampf((ppos.z + 600.0) / MAP_SPAN_M, 0.05, 0.95)
			_circle_mat.set_shader_parameter("map_center", Vector2(u, v))
		if is_instance_valid(_coords_lbl):
			_coords_lbl.text = "(%d, %d)" % [int(round(ppos.x)), int(round(ppos.z))]
		if is_instance_valid(_zone_lbl):
			if WorldRegionPresets.active_region_id != "solaris_valley":
				_zone_lbl.text = str(WorldRegionPresets.get_region(WorldRegionPresets.active_region_id).get("name", "Aetheria"))
			else:
				var d_vill := Vector2(ppos.x, ppos.z + 2.0).length()
				if d_vill <= 15.5:
					_zone_lbl.text = "Villaggio di Solaris"
				elif absf(ppos.z - ProceduralTerrain.stream_center_z(ppos.x)) < 6.0:
					_zone_lbl.text = "Ponte sul Torrente"
				elif ppos.x > 16.0:
					_zone_lbl.text = "Bosco d'Acero Est"
				else:
					_zone_lbl.text = "Piana della Caccia"
	if is_instance_valid(_marker_layer):
		_marker_layer.queue_redraw()
	if is_instance_valid(_world_map_pins) and is_instance_valid(_world_map_modal) and _world_map_modal.visible:
		_world_map_pins.queue_redraw()

func _on_draw_minimap_overlay() -> void:
	var c := _marker_layer.size * 0.5
	var r := minf(_marker_layer.size.x, _marker_layer.size.y) * 0.5 - 3.0

	# Engraved Brass Bezel
	_marker_layer.draw_arc(c, r + 1.0, 0.0, TAU, 48, Color(0.10, 0.07, 0.04), 5.0, true)
	_marker_layer.draw_arc(c, r, 0.0, TAU, 48, MetinUITheme.COL_GOLD, 2.2, true)
	_marker_layer.draw_arc(c, r - 4.0, 0.0, TAU, 48, MetinUITheme.COL_BRONZE, 1.2, true)

	# Compass Cardinals
	var font := ThemeDB.fallback_font
	if font:
		_marker_layer.draw_string(font, Vector2(c.x - 4.0, 12.0), "N", HORIZONTAL_ALIGNMENT_CENTER, -1, 10, MetinUITheme.COL_GOLD)
		_marker_layer.draw_string(font, Vector2(c.x - 4.0, _marker_layer.size.y - 3.0), "S", HORIZONTAL_ALIGNMENT_CENTER, -1, 9, MetinUITheme.COL_TEXT_IVORY)

	if not is_instance_valid(_player):
		return

	var ppos := _player.global_position
	var world_radius := 28.0
	var px_per_m := (r - 6.0) / world_radius

	# Blacksmith Pin
	var smith_rel := (Vector2(9.4, -4.8) - Vector2(ppos.x, ppos.z)) * px_per_m
	if smith_rel.length() < r - 8.0:
		_marker_layer.draw_circle(c + smith_rel, 3.8, Color(1.0, 0.78, 0.22))

	# NPC del villaggio (S13, da npcs.json)
	for npc_node in get_tree().get_nodes_in_group("npcs"):
		if not is_instance_valid(npc_node) or not (npc_node is Node3D):
			continue
		var npc3d := npc_node as Node3D
		var npc_rel := (Vector2(npc3d.global_position.x, npc3d.global_position.z) - Vector2(ppos.x, ppos.z)) * px_per_m
		if npc_rel.length() < r - 7.0:
			_marker_layer.draw_circle(c + npc_rel, 3.0, Color(0.45, 0.9, 0.5))

	# Pietre del Viaggio della zona corrente (da zones.json)
	var zone_id := "village_solaris_1"
	if OnlineSessionBridge.is_online and OnlineSessionBridge.zone_id != "":
		zone_id = OnlineSessionBridge.zone_id
	for raw_stone in DataManager.get_travel_stones(zone_id):
		if typeof(raw_stone) != TYPE_DICTIONARY:
			continue
		var stone: Dictionary = raw_stone
		var sp: Dictionary = stone.get("pos", {}) as Dictionary
		var stone_rel := (Vector2(float(sp.get("x", 0.0)), float(sp.get("z", 0.0))) - Vector2(ppos.x, ppos.z)) * px_per_m
		if stone_rel.length() < r - 7.0:
			_marker_layer.draw_circle(c + stone_rel, 3.2, Color(0.42, 0.83, 1.0))
			_marker_layer.draw_arc(c + stone_rel, 4.6, 0.0, TAU, 14, Color(0.75, 0.92, 1.0), 1.2)

	# Enemies & Metin Stones
	for en in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(en) or not (en is Node3D) or bool(en.get("is_dead")):
			continue
		var en3d := en as Node3D
		var rel := (Vector2(en3d.global_position.x, en3d.global_position.z) - Vector2(ppos.x, ppos.z)) * px_per_m
		if rel.length() > r - 7.0:
			continue
		if en.is_in_group("metins"):
			_marker_layer.draw_circle(c + rel, 5.0, Color(1.0, 0.26, 0.14))
			_marker_layer.draw_arc(c + rel, 6.2, 0.0, TAU, 16, Color(1.0, 0.84, 0.30), 1.4)
		else:
			_marker_layer.draw_circle(c + rel, 2.5, Color(1.0, 0.56, 0.18))

	# Player Directional Arrow at center
	var yaw := 0.0
	var vis := _player.get_node_or_null("VisualModel") as Node3D
	if is_instance_valid(vis):
		yaw = -vis.rotation.y
	var fwd := Vector2(sin(yaw), -cos(yaw))
	var right := Vector2(fwd.y, -fwd.x)
	var pts := PackedVector2Array([
		c + fwd * 6.5,
		c - fwd * 4.0 + right * 4.5,
		c - fwd * 2.0,
		c - fwd * 4.0 - right * 4.5
	])
	_marker_layer.draw_colored_polygon(pts, Color(1.0, 1.0, 1.0))

func _on_draw_world_map_pins() -> void:
	var sz := _world_map_pins.size
	if sz.x <= 10.0 or sz.y <= 10.0:
		return
	# Center square inside aspect-kept map texture
	var side := minf(sz.x, sz.y)
	var origin := (sz - Vector2(side, side)) * 0.5

	var to_map := func(wx: float, wz: float) -> Vector2:
		return origin + Vector2(clampf((wx + 100.0) / 200.0, 0.0, 1.0) * side, clampf((wz + 100.0) / 200.0, 0.0, 1.0) * side)

	var smith_pt: Vector2 = to_map.call(9.4, -4.8)
	_world_map_pins.draw_circle(smith_pt, 5.5, Color(1.0, 0.80, 0.22))

	for en in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(en) or not (en is Node3D) or bool(en.get("is_dead")):
			continue
		var en3d := en as Node3D
		var pt: Vector2 = to_map.call(en3d.global_position.x, en3d.global_position.z)
		if en.is_in_group("metins"):
			_world_map_pins.draw_circle(pt, 7.0, Color(1.0, 0.25, 0.14))
			_world_map_pins.draw_arc(pt, 9.0, 0.0, TAU, 20, Color(1.0, 0.88, 0.35), 2.0)
		else:
			_world_map_pins.draw_circle(pt, 3.2, Color(1.0, 0.56, 0.16))

	if is_instance_valid(_player):
		var p_pt: Vector2 = to_map.call(_player.global_position.x, _player.global_position.z)
		_world_map_pins.draw_circle(p_pt, 5.8, Color.WHITE)
		_world_map_pins.draw_arc(p_pt, 7.5, 0.0, TAU, 20, Color(0.28, 0.84, 1.0), 2.0)
