# Authentic met1n2-Inspired Oriental Dark-Fantasy World Builder
# Builds the 5 distinct zones of Aetheria with procedural PBR textures,
# Hanok pagodas, Torii village gates, NPC figures, organic pine/cherry trees,
# stone lanterns, iron braziers, and distant mountain ridges.
extends Node3D
class_name WorldBuilder

var mat_grass: StandardMaterial3D
var mat_cobble: StandardMaterial3D
var mat_dirt: StandardMaterial3D
var mat_wood: StandardMaterial3D
var mat_crimson: StandardMaterial3D
var mat_plaster: StandardMaterial3D
var mat_roof_slate: StandardMaterial3D
var mat_roof_jade: StandardMaterial3D
var mat_roof_crimson: StandardMaterial3D
var mat_stone: StandardMaterial3D
var mat_gold: StandardMaterial3D
var mat_iron: StandardMaterial3D
var mat_lantern: StandardMaterial3D

func _ready() -> void:
	_init_pbr_materials()
	_apply_terrain_texture()
	_build_village_safe_plaza()
	_build_cardinal_roads_and_gates()
	_build_biome_sectors()
	_build_mountain_perimeter()
	_build_atmosphere_and_vfx()

# ==============================================================================
# PROCEDURAL PBR TEXTURES (Zero external dependencies, crisp Oriental materials)
# ==============================================================================
func _hash2(x: int, y: int, seed_val: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_val * 1442695041) & 0x7FFFFFFF
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xFFFF) / 65535.0

func _make_noise_texture(size: int, base_a: Color, base_b: Color, accent: Color, seed_val: int, mode: String) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		for x in range(size):
			var col := base_a
			if mode == "grass":
				var coarse := _hash2(x >> 3, y >> 3, seed_val)
				var mid := _hash2(x >> 1, y >> 1, seed_val + 17)
				var fine := _hash2(x, y, seed_val + 53)
				var t := coarse * 0.55 + mid * 0.30 + fine * 0.15
				col = base_a.lerp(base_b, t)
				if fine > 0.86:
					col = col.lerp(accent, 0.35)
			elif mode == "cobble":
				var tile_h := 16
				var row := y / tile_h
				var offset := (row % 2) * 10
				var tx := (x + offset) % 20
				var ty := y % tile_h
				var is_seam := (tx == 0 or ty == 0 or tx == 19)
				var block_var := _hash2((x + offset) / 20, row, seed_val)
				var grain := _hash2(x, y, seed_val + 9) * 0.12
				col = base_a.lerp(base_b, block_var).darkened(grain)
				if is_seam:
					col = accent
			elif mode == "dirt":
				var coarse := _hash2(x >> 2, y >> 2, seed_val)
				var fine := _hash2(x, y, seed_val + 31)
				col = base_a.lerp(base_b, coarse * 0.7 + fine * 0.3)
				if fine > 0.92:
					col = accent
			elif mode == "roof":
				var rib := sin(float(x) / 64.0 * TAU * 8.0) * 0.5 + 0.5
				var band := float(y % 12) / 12.0
				var shade := rib * 0.55 + band * 0.45
				col = base_a.lerp(base_b, shade)
				if y % 12 == 0:
					col = accent
			elif mode == "wood":
				var streak := _hash2(x >> 1, y >> 4, seed_val)
				var fine := _hash2(x, y >> 1, seed_val + 7)
				col = base_a.lerp(base_b, streak * 0.75 + fine * 0.25)
				if x % 16 == 0:
					col = accent
			elif mode == "stone":
				var row := y / 12
				var off := (row % 2) * 8
				var bx := (x + off) % 18
				var by := y % 12
				var v := _hash2((x + off) / 18, row, seed_val)
				col = base_a.lerp(base_b, v)
				if bx == 0 or by == 0:
					col = accent
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _make_textured_mat(tex: Texture2D, rough: float, uv_scale: Vector3, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = rough
	m.metallic = metallic
	m.uv1_triplanar = true
	m.uv1_scale = uv_scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m

func _make_mat(col: Color, rough: float = 0.7, emit_energy: float = 0.0, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metallic
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_energy
	return m

func _init_pbr_materials() -> void:
	var tex_grass := _make_noise_texture(64, Color(0.28, 0.36, 0.19), Color(0.42, 0.44, 0.22), Color(0.48, 0.39, 0.24), 11, "grass")
	var tex_cobble := _make_noise_texture(64, Color(0.56, 0.50, 0.41), Color(0.44, 0.39, 0.33), Color(0.24, 0.21, 0.18), 23, "cobble")
	var tex_dirt := _make_noise_texture(64, Color(0.50, 0.41, 0.29), Color(0.39, 0.31, 0.22), Color(0.62, 0.56, 0.45), 37, "dirt")
	var tex_wood := _make_noise_texture(64, Color(0.30, 0.18, 0.10), Color(0.22, 0.12, 0.07), Color(0.14, 0.08, 0.04), 41, "wood")
	var tex_roof_slate := _make_noise_texture(64, Color(0.18, 0.22, 0.28), Color(0.27, 0.32, 0.38), Color(0.10, 0.12, 0.16), 53, "roof")
	var tex_roof_jade := _make_noise_texture(64, Color(0.13, 0.34, 0.26), Color(0.20, 0.46, 0.35), Color(0.08, 0.18, 0.14), 59, "roof")
	var tex_roof_crimson := _make_noise_texture(64, Color(0.54, 0.14, 0.11), Color(0.68, 0.21, 0.15), Color(0.26, 0.06, 0.05), 67, "roof")
	var tex_stone := _make_noise_texture(64, Color(0.46, 0.43, 0.38), Color(0.35, 0.32, 0.29), Color(0.20, 0.18, 0.16), 71, "stone")

	mat_grass = _make_textured_mat(tex_grass, 0.94, Vector3(0.22, 0.22, 0.22))
	mat_cobble = _make_textured_mat(tex_cobble, 0.80, Vector3(0.42, 0.42, 0.42))
	mat_dirt = _make_textured_mat(tex_dirt, 0.92, Vector3(0.35, 0.35, 0.35))
	mat_wood = _make_textured_mat(tex_wood, 0.82, Vector3(0.5, 0.5, 0.5))
	mat_roof_slate = _make_textured_mat(tex_roof_slate, 0.58, Vector3(0.6, 0.6, 0.6), 0.12)
	mat_roof_jade = _make_textured_mat(tex_roof_jade, 0.52, Vector3(0.6, 0.6, 0.6), 0.15)
	mat_roof_crimson = _make_textured_mat(tex_roof_crimson, 0.55, Vector3(0.6, 0.6, 0.6), 0.10)
	mat_stone = _make_textured_mat(tex_stone, 0.86, Vector3(0.45, 0.45, 0.45))

	mat_crimson = _make_mat(Color(0.62, 0.13, 0.11), 0.45, 0.0, 0.08)
	mat_plaster = _make_mat(Color(0.84, 0.78, 0.66), 0.88)
	mat_gold = _make_mat(Color(0.86, 0.68, 0.24), 0.32, 0.15, 0.82)
	mat_iron = _make_mat(Color(0.18, 0.19, 0.21), 0.48, 0.0, 0.78)
	mat_lantern = _make_mat(Color(1.0, 0.52, 0.18), 0.3, 3.2)

func _apply_terrain_texture() -> void:
	var ground_mesh := get_node_or_null("Ground/GroundMesh") as MeshInstance3D
	if not ground_mesh:
		return
	var map_path := ProjectSettings.globalize_path("res://assets/ui/world_map_aetheria.png")
	if FileAccess.file_exists(map_path):
		var img := Image.load_from_file(map_path)
		if img:
			img.generate_mipmaps()
			var map_tex := ImageTexture.create_from_image(img)
			var terrain_mat := StandardMaterial3D.new()
			terrain_mat.albedo_texture = map_tex
			terrain_mat.roughness = 0.94
			terrain_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			# Keep micro-grain sharpness close to the player via procedural grass detail
			terrain_mat.detail_enabled = true
			terrain_mat.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			terrain_mat.detail_albedo = mat_grass.albedo_texture
			ground_mesh.material_override = terrain_mat
			return
	ground_mesh.material_override = mat_grass

# ==============================================================================
# PRIMITIVE HELPERS
# ==============================================================================
func _add_box_prop(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, with_collision: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if with_collision:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

func _add_cylinder_prop(parent: Node3D, pos: Vector3, top_r: float, bottom_r: float, height: float, mat: Material, radial_segs: int = 16, with_collision: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bottom_r
	cm.height = height
	cm.radial_segments = radial_segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if with_collision:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = maxf(top_r, bottom_r)
		shape.height = height
		cs.shape = shape
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

func _add_sphere_prop(parent: Node3D, pos: Vector3, radius: float, mat: Material, scale_vec: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale_vec
	parent.add_child(mi)
	return mi

func _add_omni_light(parent: Node3D, pos: Vector3, color: Color, energy: float, light_range: float, shadows: bool = false) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.shadow_enabled = shadows
	parent.add_child(light)
	return light

func _add_signpost(parent: Node3D, pos: Vector3, title: String, color: Color) -> void:
	var lbl := Label3D.new()
	lbl.text = title
	lbl.font_size = 38
	lbl.outline_size = 10
	lbl.modulate = color
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = pos
	parent.add_child(lbl)

# ==============================================================================
# ORIENTAL ARCHITECTURAL MODULES (Pagodas, Stone Lanterns, Braziers, NPCs)
# ==============================================================================
func _add_brazier(parent: Node3D, pos: Vector3, flame_color: Color = Color(1.0, 0.48, 0.14)) -> void:
	var holder := Node3D.new()
	holder.position = pos
	parent.add_child(holder)

	_add_cylinder_prop(holder, Vector3(0, 0.25, 0), 0.36, 0.48, 0.5, mat_stone, 8)
	_add_cylinder_prop(holder, Vector3(0, 0.85, 0), 0.14, 0.20, 0.75, mat_iron, 8)
	_add_cylinder_prop(holder, Vector3(0, 1.32, 0), 0.44, 0.22, 0.32, mat_iron, 10)
	_add_sphere_prop(holder, Vector3(0, 1.56, 0), 0.24, _make_mat(flame_color, 0.2, 4.5), Vector3(1.0, 1.45, 1.0))
	_add_omni_light(holder, Vector3(0, 2.0, 0), flame_color, 1.6, 10.0)

func _add_stone_lantern(parent: Node3D, pos: Vector3) -> void:
	var lamp := Node3D.new()
	lamp.position = pos
	parent.add_child(lamp)

	_add_cylinder_prop(lamp, Vector3(0, 0.15, 0), 0.42, 0.52, 0.30, mat_stone, 6)
	_add_cylinder_prop(lamp, Vector3(0, 0.85, 0), 0.16, 0.20, 1.15, mat_stone, 6)
	_add_cylinder_prop(lamp, Vector3(0, 1.48, 0), 0.38, 0.26, 0.18, mat_stone, 6)
	_add_cylinder_prop(lamp, Vector3(0, 1.76, 0), 0.24, 0.24, 0.38, mat_lantern, 6)
	_add_cylinder_prop(lamp, Vector3(0, 2.08, 0), 0.12, 0.55, 0.30, mat_roof_slate, 6)
	_add_omni_light(lamp, Vector3(0, 1.85, 0), Color(1.0, 0.72, 0.32), 1.0, 8.5)

func _add_hanging_lantern(parent: Node3D, pos: Vector3) -> void:
	_add_cylinder_prop(parent, pos + Vector3(0, 0.25, 0), 0.02, 0.02, 0.5, mat_iron, 6)
	_add_sphere_prop(parent, pos, 0.22, _make_mat(Color(1.0, 0.24, 0.14), 0.25, 3.2), Vector3(0.85, 1.25, 0.85))
	_add_cylinder_prop(parent, pos + Vector3(0, 0.25, 0), 0.12, 0.12, 0.06, mat_gold, 8)
	_add_cylinder_prop(parent, pos + Vector3(0, -0.25, 0), 0.10, 0.10, 0.06, mat_gold, 8)

func _build_pagoda_building(parent: Node3D, pos: Vector3, rot_y_deg: float, width: float, depth: float, height: float, roof_mat: Material, with_collision: bool = true) -> Node3D:
	var bldg := Node3D.new()
	bldg.position = pos
	bldg.rotation_degrees.y = rot_y_deg
	parent.add_child(bldg)

	# 1. Raised Oriental stone foundation dais + front steps
	_add_box_prop(bldg, Vector3(0, 0.25, 0), Vector3(width + 0.9, 0.5, depth + 0.9), mat_stone, with_collision)
	_add_box_prop(bldg, Vector3(0, 0.12, depth * 0.5 + 0.72), Vector3(width * 0.45, 0.24, 0.6), mat_stone)

	# 2. Main plaster walls & timber corner pillars
	var wall_y := 0.5 + height * 0.5
	_add_box_prop(bldg, Vector3(0, wall_y, 0), Vector3(width, height, depth), mat_plaster, with_collision)
	# Warm glowing shoji window panel on front
	var shoji_mat := _make_mat(Color(1.0, 0.82, 0.48), 0.4, 1.1)
	_add_box_prop(bldg, Vector3(0, wall_y + 0.15, depth * 0.5 + 0.03), Vector3(width * 0.48, height * 0.45, 0.06), shoji_mat)
	# Dark wooden window mullions
	_add_box_prop(bldg, Vector3(0, wall_y + 0.15, depth * 0.5 + 0.06), Vector3(0.10, height * 0.46, 0.05), mat_wood)
	_add_box_prop(bldg, Vector3(0, wall_y + 0.15, depth * 0.5 + 0.06), Vector3(width * 0.50, 0.10, 0.05), mat_wood)

	# 4 Crimson corner pillars + horizontal lintels
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_add_cylinder_prop(bldg, Vector3(sx * width * 0.52, wall_y, sz * depth * 0.52), 0.18, 0.20, height + 0.15, mat_crimson, 10)
	_add_box_prop(bldg, Vector3(0, 0.5 + height - 0.12, 0), Vector3(width + 0.4, 0.24, depth + 0.4), mat_wood)

	# 3. Layered Oriental curved pagoda roof (eaves + main slope + ridge beam + upturned eaves)
	var roof_base_y := 0.5 + height + 0.18
	_add_box_prop(bldg, Vector3(0, roof_base_y, 0), Vector3(width + 1.8, 0.26, depth + 1.8), roof_mat)
	var lower_roof := _add_cylinder_prop(bldg, Vector3(0, roof_base_y + 0.62, 0), maxf(width, depth) * 0.26, maxf(width, depth) * 0.82, 1.05, roof_mat, 4)
	lower_roof.rotation_degrees.y = 45.0
	# Upper pagoda tier
	_add_box_prop(bldg, Vector3(0, roof_base_y + 1.18, 0), Vector3(width * 0.62, 0.42, depth * 0.62), mat_crimson)
	var upper_roof := _add_cylinder_prop(bldg, Vector3(0, roof_base_y + 1.72, 0), 0.18, maxf(width, depth) * 0.56, 0.72, roof_mat, 4)
	upper_roof.rotation_degrees.y = 45.0
	# Golden roof finial + ridge beam
	_add_box_prop(bldg, Vector3(0, roof_base_y + 2.08, 0), Vector3(width * 0.52, 0.18, 0.22), mat_gold)
	_add_sphere_prop(bldg, Vector3(0, roof_base_y + 2.30, 0), 0.18, mat_gold)

	# 4. Hanging glowing red lanterns at front eaves
	_add_hanging_lantern(bldg, Vector3(-width * 0.46, roof_base_y - 0.58, depth * 0.5 + 0.65))
	_add_hanging_lantern(bldg, Vector3( width * 0.46, roof_base_y - 0.58, depth * 0.5 + 0.65))

	return bldg

func _add_npc_figure(parent: Node3D, pos: Vector3, rot_y_deg: float, robe_color: Color, trim_color: Color, hat_type: String = "conical") -> void:
	var npc := Node3D.new()
	npc.position = pos
	npc.rotation_degrees.y = rot_y_deg
	parent.add_child(npc)

	var robe_mat := _make_mat(robe_color, 0.78)
	var trim_mat := _make_mat(trim_color, 0.4, 0.1, 0.6)
	var skin_mat := _make_mat(Color(0.88, 0.72, 0.56), 0.68)

	# Robe body & shoulders
	_add_cylinder_prop(npc, Vector3(0, 0.68, 0), 0.24, 0.42, 1.36, robe_mat, 12)
	_add_box_prop(npc, Vector3(0, 1.24, 0), Vector3(0.76, 0.28, 0.34), trim_mat)
	# Head
	_add_sphere_prop(npc, Vector3(0, 1.62, 0), 0.21, skin_mat)
	# Traditional Oriental hat / topknot
	if hat_type == "conical":
		_add_cylinder_prop(npc, Vector3(0, 1.84, 0), 0.04, 0.48, 0.26, _make_mat(Color(0.68, 0.54, 0.30), 0.85), 14)
	elif hat_type == "scholar":
		_add_cylinder_prop(npc, Vector3(0, 1.84, 0), 0.22, 0.24, 0.24, mat_iron, 10)
		_add_cylinder_prop(npc, Vector3(0, 1.74, 0), 0.38, 0.38, 0.05, mat_iron, 12)
	else:
		_add_sphere_prop(npc, Vector3(0, 1.84, 0.04), 0.12, _make_mat(Color(0.10, 0.09, 0.08), 0.7))

# ==============================================================================
# 1. IMPERIAL SAFE VILLAGE PLAZA (met1n2 Village 1 Style)
# ==============================================================================
func _build_village_safe_plaza() -> void:
	var village := Node3D.new()
	village.name = "VillageSafeZone"
	add_child(village)

	var water_mat := _make_mat(Color(0.18, 0.68, 0.92), 0.15, 1.1)

	# Octagonal Imperial Cobblestone Courtyard + decorative bronze-stone rim
	_add_cylinder_prop(village, Vector3(0, 0.04, -2), 13.8, 14.3, 0.08, mat_cobble, 8)
	_add_cylinder_prop(village, Vector3(0, 0.06, -2), 9.6, 9.8, 0.06, mat_stone, 8)
	_add_cylinder_prop(village, Vector3(0, 0.075, -2), 8.9, 9.1, 0.05, mat_cobble, 8)

	# Central Imperial Aether Dragon Shrine / Fountain at (0, 0, -3)
	_add_cylinder_prop(village, Vector3(0, 0.32, -3), 2.55, 2.85, 0.64, mat_stone, 8, true)
	_add_cylinder_prop(village, Vector3(0, 0.60, -3), 2.15, 2.15, 0.12, water_mat, 16)
	_add_cylinder_prop(village, Vector3(0, 1.65, -3), 0.42, 0.62, 2.2, mat_gold, 8)
	_add_cylinder_prop(village, Vector3(0, 2.75, -3), 1.15, 0.40, 0.35, mat_stone, 8)
	_add_sphere_prop(village, Vector3(0, 3.35, -3), 0.48, _make_mat(Color(0.32, 0.84, 1.0), 0.15, 2.6))
	_add_signpost(village, Vector3(0, 4.65, -3), "PIAZZA IMPERIALE DI SOLARIS\n[Zona Sicura - Villaggio 1]", Color(1.0, 0.88, 0.42))
	_add_omni_light(village, Vector3(0, 3.2, -3), Color(0.45, 0.85, 1.0), 1.6, 14.0, true)

	# 4 Corner Braziers & 4 Stone Lanterns around the Plaza
	for bpos in [Vector3(-4.2, 0, -3.0), Vector3(4.2, 0, -3.0), Vector3(0, 0, 1.4), Vector3(0, 0, -7.2)]:
		_add_brazier(village, bpos)
	for lpos in [Vector3(-9.5, 0, 4.5), Vector3(9.5, 0, 4.5), Vector3(-9.5, 0, -8.5), Vector3(9.5, 0, -8.5)]:
		_add_stone_lantern(village, lpos)

	# Sakura (Cherry Blossom) decorative trees & radial Village 1 Pagoda ring matching the concept map
	var sakura_mat := _make_mat(Color(0.95, 0.62, 0.72), 0.82)
	for spos in [
		Vector3(-11.2, 0, 5.2), Vector3(11.2, 0, 5.2), Vector3(-11.5, 0, -9.5), Vector3(11.5, 0, -9.5),
		Vector3(-15.5, 0, 2.5), Vector3(15.5, 0, 2.5), Vector3(-15.5, 0, -6.5), Vector3(15.5, 0, -6.5),
		Vector3(-6.2, 0, 12.0), Vector3(6.2, 0, 12.0)
	]:
		_add_oriental_tree(village, spos, sakura_mat, 1.12, "sakura")

	# Outer radial Village 1 Hanok Pagodas (SE, SW, NE, NW sectors around the octagonal plaza)
	_build_pagoda_building(village, Vector3(13.2, 0, 9.5), -135.0, 4.2, 3.6, 3.1, mat_roof_slate)
	_build_pagoda_building(village, Vector3(-13.2, 0, 9.5), 135.0, 4.2, 3.6, 3.1, mat_roof_crimson)
	_build_pagoda_building(village, Vector3(13.5, 0, -12.0), -45.0, 4.4, 3.8, 3.2, mat_roof_jade)
	_build_pagoda_building(village, Vector3(-13.5, 0, -12.0), 45.0, 4.4, 3.8, 3.2, mat_roof_slate)

	# 1. Mastro Forgiatore (Blacksmith Pagoda) at (8.5, 0, -5.2)
	_build_pagoda_building(village, Vector3(8.5, 0, -5.2), -35.0, 4.0, 3.6, 3.0, mat_roof_crimson)
	# Glowing brick forge hearth + anvil outside
	_add_box_prop(village, Vector3(6.2, 0.65, -4.0), Vector3(1.3, 1.3, 1.3), mat_stone, true)
	_add_sphere_prop(village, Vector3(6.2, 1.15, -3.6), 0.36, _make_mat(Color(1.0, 0.38, 0.08), 0.2, 4.5))
	_add_box_prop(village, Vector3(6.6, 0.45, -2.9), Vector3(0.75, 0.45, 0.42), mat_iron, true)
	_add_npc_figure(village, Vector3(7.1, 0, -3.4), -45.0, Color(0.28, 0.16, 0.12), Color(0.65, 0.25, 0.12), "bare")
	_add_signpost(village, Vector3(7.5, 4.8, -4.6), "Mastro Forgiatore\n[Fabbro +0..+9 - Tasto B]", Color(1.0, 0.68, 0.28))
	_add_omni_light(village, Vector3(6.5, 2.2, -3.8), Color(1.0, 0.45, 0.12), 2.0, 11.0)

	# 2. Bottegaia / Mercante di Solaris at (5.4, 0, -1.8) — exact VENDOR_POSITION
	var stall := Node3D.new()
	stall.position = Vector3(5.4, 0, -1.8)
	stall.rotation_degrees.y = -25.0
	village.add_child(stall)
	_add_box_prop(stall, Vector3(0, 0.55, 0), Vector3(3.0, 1.1, 1.6), mat_wood, true)
	for sx in [-1.35, 1.35]:
		for sz in [-0.7, 0.7]:
			_add_cylinder_prop(stall, Vector3(sx, 1.45, sz), 0.08, 0.09, 2.8, mat_crimson, 8)
	_add_box_prop(stall, Vector3(0, 2.85, 0), Vector3(3.5, 0.22, 2.3), mat_roof_crimson)
	_add_box_prop(stall, Vector3(0, 3.08, 0), Vector3(3.0, 0.22, 1.7), mat_gold)
	# Potion bottles & Yang chest on counter
	_add_cylinder_prop(stall, Vector3(-0.7, 1.28, 0.1), 0.14, 0.16, 0.34, _make_mat(Color(0.95, 0.18, 0.20), 0.2, 1.2), 10)
	_add_cylinder_prop(stall, Vector3(-0.3, 1.28, 0.1), 0.14, 0.16, 0.34, _make_mat(Color(0.20, 0.48, 1.0), 0.2, 1.2), 10)
	_add_box_prop(stall, Vector3(0.65, 1.32, 0.0), Vector3(0.65, 0.45, 0.45), mat_gold)
	_add_hanging_lantern(stall, Vector3(-1.35, 2.32, 0.85))
	_add_hanging_lantern(stall, Vector3( 1.35, 2.32, 0.85))
	_add_npc_figure(stall, Vector3(0.0, 0.0, -1.15), 0.0, Color(0.76, 0.22, 0.36), Color(0.95, 0.82, 0.42), "bare")
	_add_signpost(village, Vector3(5.4, 3.85, -1.8), "Bottegaia di Solaris\n[Mercante - Tasto V]", Color(1.0, 0.86, 0.38))
	_add_omni_light(village, Vector3(5.4, 2.6, -1.5), Color(1.0, 0.78, 0.38), 1.4, 8.0)

	# 3. Biologo Chaegirab Scholar Pagoda at (-8.5, 0, -5.2)
	_build_pagoda_building(village, Vector3(-8.5, 0, -5.2), 35.0, 4.0, 3.6, 3.0, mat_roof_jade)
	_add_npc_figure(village, Vector3(-6.8, 0, -3.5), 45.0, Color(0.18, 0.42, 0.28), Color(0.85, 0.75, 0.38), "scholar")
	_add_signpost(village, Vector3(-7.6, 4.8, -4.6), "Biologo Chaegirab\n[Ricerca Botanica]", Color(0.45, 1.0, 0.62))

	# 4. Guardiano della Piazza & Torre dei Demoni Shrine at (0, 0, -10.5)
	_add_cylinder_prop(village, Vector3(-2.1, 2.5, -10.5), 0.28, 0.34, 5.0, mat_crimson, 12, true)
	_add_cylinder_prop(village, Vector3( 2.1, 2.5, -10.5), 0.28, 0.34, 5.0, mat_crimson, 12, true)
	_add_box_prop(village, Vector3(0, 4.9, -10.5), Vector3(5.6, 0.42, 0.9), mat_roof_slate)
	_add_box_prop(village, Vector3(0, 4.1, -10.5), Vector3(4.6, 0.26, 0.45), mat_gold)
	# Swirling portal disc
	var portal_ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.15
	torus.outer_radius = 1.42
	portal_ring.mesh = torus
	portal_ring.material_override = _make_mat(Color(0.55, 0.25, 1.0), 0.2, 3.6)
	portal_ring.position = Vector3(0, 2.2, -10.5)
	portal_ring.rotation_degrees.x = 90.0
	village.add_child(portal_ring)
	_add_npc_figure(village, Vector3(-2.9, 0, -9.6), 20.0, Color(0.24, 0.26, 0.34), Color(0.86, 0.70, 0.26), "conical")
	_add_signpost(village, Vector3(0, 5.9, -10.5), "Guardiano della Torre\n[Dungeon - /dungeon]", Color(0.75, 0.88, 1.0))

# ==============================================================================
# 2. ORIENTAL TORII GATES & DIRT ROADS
# ==============================================================================
func _build_torii_gate(parent: Node3D, pos: Vector3, rot_y_deg: float, label_text: String, label_col: Color) -> void:
	var gate := Node3D.new()
	gate.position = pos
	gate.rotation_degrees.y = rot_y_deg
	parent.add_child(gate)

	# Stone column bases + tall crimson cylindrical columns
	for sx in [-3.1, 3.1]:
		_add_cylinder_prop(gate, Vector3(sx, 0.4, 0), 0.46, 0.56, 0.8, mat_stone, 8, true)
		_add_cylinder_prop(gate, Vector3(sx, 3.0, 0), 0.26, 0.32, 5.2, mat_crimson, 12, true)
	# Curved kasagi top beam + lower nuki crossbeam + central plaque
	_add_box_prop(gate, Vector3(0, 5.65, 0), Vector3(8.6, 0.42, 0.95), mat_roof_slate)
	_add_box_prop(gate, Vector3(0, 5.95, 0), Vector3(9.2, 0.24, 1.15), mat_roof_slate)
	_add_box_prop(gate, Vector3(0, 4.45, 0), Vector3(7.4, 0.34, 0.42), mat_crimson)
	_add_box_prop(gate, Vector3(0, 5.05, 0), Vector3(0.9, 1.1, 0.28), mat_gold)

	# Low wooden village palisade wing walls flanking the gate
	for sx in [-5.8, 5.8]:
		_add_box_prop(gate, Vector3(sx, 0.95, 0), Vector3(4.6, 1.9, 0.55), mat_stone, true)
		_add_box_prop(gate, Vector3(sx, 1.98, 0), Vector3(4.8, 0.24, 0.85), mat_roof_slate)

	_add_brazier(gate, Vector3(-3.3, 0, 1.25))
	_add_brazier(gate, Vector3( 3.3, 0, 1.25))
	_add_signpost(gate, Vector3(0, 7.0, 0), label_text, label_col)

func _build_cardinal_roads_and_gates() -> void:
	var roads := Node3D.new()
	roads.name = "CardinalRoadsAndGates"
	add_child(roads)

	# Packed Oriental dirt roads with stone curbing
	_add_box_prop(roads, Vector3(0, 0.025, 48), Vector3(5.6, 0.05, 76), mat_dirt)
	_build_torii_gate(roads, Vector3(0, 0, 11.2), 0.0, "SUD: Prateria dei Segugi\n[Zona Lv. 1 - 10]", Color(0.55, 1.0, 0.55))

	_add_box_prop(roads, Vector3(50, 0.025, -2), Vector3(74, 0.05, 5.6), mat_dirt)
	_build_torii_gate(roads, Vector3(13.8, 0, -2), 90.0, "EST: Bosco Cremisi delle Fiere\n[Zona Lv. 11 - 24]", Color(1.0, 0.75, 0.35))

	_add_box_prop(roads, Vector3(-50, 0.025, -2), Vector3(74, 0.05, 5.6), mat_dirt)
	_build_torii_gate(roads, Vector3(-13.8, 0, -2), -90.0, "OVEST: Valle degli Orchi & Santuari\n[Zona Lv. 25 - 35]", Color(1.0, 0.52, 0.32))

	_add_box_prop(roads, Vector3(0, 0.025, -52), Vector3(5.6, 0.05, 74), mat_dirt)
	_build_torii_gate(roads, Vector3(0, 0, -14.8), 180.0, "NORD: Terre Oscure dell'Aether\n[Zona Endgame Lv. 36+]", Color(0.85, 0.45, 1.0))

	# Road-side stone lanterns leading South into the hunting plains
	for z_off in [22.0, 38.0, 56.0]:
		_add_stone_lantern(roads, Vector3(-3.8, 0, z_off))
		_add_stone_lantern(roads, Vector3( 3.8, 0, z_off))

	# Concept Art Landmark: Sparkling Oriental Stream crossing the South Plains + Arched Stone Bridge at z = 36
	_build_south_stream_and_bridge(roads)

func _build_south_stream_and_bridge(parent: Node3D) -> void:
	var water_mat := _make_mat(Color(0.14, 0.64, 0.78), 0.12, 0.55)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.albedo_color = Color(0.14, 0.64, 0.78, 0.86)

	# Winding stream segments running West-to-East across the South sector (matching world_map_aetheria.png)
	var stream_segs := [
		[Vector3(-34.0, 0.04, 42.0), Vector3(16.0, 0.08, 4.8), 14.0],
		[Vector3(-20.0, 0.04, 39.0), Vector3(16.0, 0.08, 4.6), -12.0],
		[Vector3(-6.0, 0.04, 36.5), Vector3(16.0, 0.08, 4.8), 4.0],
		[Vector3(8.0, 0.04, 35.5), Vector3(16.0, 0.08, 4.8), -10.0],
		[Vector3(22.0, 0.04, 31.5), Vector3(18.0, 0.08, 4.6), -22.0]
	]
	for seg in stream_segs:
		var w := _add_box_prop(parent, seg[0], seg[1], water_mat, false)
		w.rotation_degrees.y = seg[2]

	# Arched Oriental Stone Bridge over the South road at (0, 0, 36.0)
	var bridge := Node3D.new()
	bridge.name = "SouthArchedBridge"
	bridge.position = Vector3(0.0, 0.0, 36.0)
	parent.add_child(bridge)

	# Gently sloped ramps + central deck (walkable smoothly at ground height)
	_add_box_prop(bridge, Vector3(0.0, 0.16, 0.0), Vector3(6.4, 0.24, 7.6), mat_cobble, false)
	# Ornate stone parapets, crimson posts & glowing lanterns on both bridge sides
	for sx in [-3.1, 3.1]:
		_add_box_prop(bridge, Vector3(sx, 0.68, 0.0), Vector3(0.32, 0.85, 7.8), mat_stone, true)
		for sz in [-3.6, 0.0, 3.6]:
			_add_cylinder_prop(bridge, Vector3(sx, 1.05, sz), 0.16, 0.18, 1.5, mat_crimson, 8)
			_add_sphere_prop(bridge, Vector3(sx, 1.88, sz), 0.18, mat_lantern)
	_add_omni_light(bridge, Vector3(-3.1, 2.2, 0.0), Color(1.0, 0.68, 0.26), 1.3, 10.0)
	_add_omni_light(bridge, Vector3( 3.1, 2.2, 0.0), Color(1.0, 0.68, 0.26), 1.3, 10.0)

# ==============================================================================
# 3. ORGANIC ORIENTAL TREES, ROCKS & BIOME SECTORS
# ==============================================================================
func _add_oriental_tree(parent: Node3D, pos: Vector3, foliage_mat: Material, scale_f: float = 1.0, style: String = "pine") -> void:
	var tree := Node3D.new()
	tree.position = pos
	parent.add_child(tree)

	var bark := _make_mat(Color(0.28, 0.18, 0.11), 0.92)
	_add_cylinder_prop(tree, Vector3(0, 1.6 * scale_f, 0), 0.18 * scale_f, 0.34 * scale_f, 3.2 * scale_f, bark, 10, true)

	if style == "pine":
		# Classic met1n2 layered tiered evergreen pine
		_add_cylinder_prop(tree, Vector3(0, 2.7 * scale_f, 0), 0.35 * scale_f, 2.1 * scale_f, 1.6 * scale_f, foliage_mat, 10)
		_add_cylinder_prop(tree, Vector3(0, 3.8 * scale_f, 0), 0.25 * scale_f, 1.65 * scale_f, 1.5 * scale_f, foliage_mat, 10)
		_add_cylinder_prop(tree, Vector3(0, 4.8 * scale_f, 0), 0.05 * scale_f, 1.15 * scale_f, 1.4 * scale_f, foliage_mat, 10)
	else:
		# Broad organic Oriental cherry / crimson maple clusters
		_add_sphere_prop(tree, Vector3(0, 3.5 * scale_f, 0), 1.55 * scale_f, foliage_mat, Vector3(1.25, 0.72, 1.25))
		_add_sphere_prop(tree, Vector3(-1.05 * scale_f, 3.0 * scale_f, 0.65 * scale_f), 1.15 * scale_f, foliage_mat, Vector3(1.15, 0.68, 1.15))
		_add_sphere_prop(tree, Vector3( 1.05 * scale_f, 3.1 * scale_f, -0.55 * scale_f), 1.15 * scale_f, foliage_mat, Vector3(1.15, 0.68, 1.15))
		_add_sphere_prop(tree, Vector3(0.25 * scale_f, 4.25 * scale_f, 0.2 * scale_f), 0.95 * scale_f, foliage_mat, Vector3(1.2, 0.7, 1.2))

func _add_boulder_cluster(parent: Node3D, pos: Vector3, mat: Material, scale_f: float = 1.0) -> void:
	_add_sphere_prop(parent, pos + Vector3(0, 0.55 * scale_f, 0), 1.1 * scale_f, mat, Vector3(1.3, 0.78, 1.1))
	_add_sphere_prop(parent, pos + Vector3(0.95 * scale_f, 0.38 * scale_f, 0.5 * scale_f), 0.72 * scale_f, mat, Vector3(1.2, 0.72, 0.95))
	_add_sphere_prop(parent, pos + Vector3(-0.75 * scale_f, 0.35 * scale_f, -0.45 * scale_f), 0.65 * scale_f, mat, Vector3(1.0, 0.85, 1.2))

func _build_biome_sectors() -> void:
	var biomes := Node3D.new()
	biomes.name = "WorldBiomes"
	add_child(biomes)

	var pine_foliage := _make_mat(Color(0.16, 0.34, 0.16), 0.88)
	var crimson_foliage := _make_mat(Color(0.72, 0.22, 0.13), 0.82)
	var autumn_gold := _make_mat(Color(0.84, 0.52, 0.16), 0.82)
	var dark_crystal_mat := _make_mat(Color(0.55, 0.18, 0.88), 0.28, 1.8)

	# 1. East Sector: Autumn Crimson Maple Forest & Ruined Shrine (Lv. 11-24)
	var east_trees := [
		Vector3(30, 0, -18), Vector3(44, 0, -26), Vector3(64, 0, -22), Vector3(78, 0, -10),
		Vector3(32, 0, 18), Vector3(48, 0, 26), Vector3(68, 0, 20), Vector3(80, 0, 12),
		Vector3(40, 0, -12), Vector3(58, 0, 14), Vector3(54, 0, -28), Vector3(72, 0, -28),
		Vector3(42, 0, 32), Vector3(64, 0, 36), Vector3(78, 0, 28), Vector3(76, 0, -36)
	]
	for i in range(east_trees.size()):
		var fmat := crimson_foliage if i % 2 == 0 else autumn_gold
		_add_oriental_tree(biomes, east_trees[i], fmat, 1.15 + (i % 3) * 0.12, "maple")
	_add_boulder_cluster(biomes, Vector3(42, 0, 10), mat_stone, 1.2)
	_add_boulder_cluster(biomes, Vector3(62, 0, -12), mat_stone, 1.4)
	# Abandoned Crimson Forest Shrine
	_build_pagoda_building(biomes, Vector3(64, 0, -18), -120.0, 4.2, 3.6, 2.8, mat_roof_crimson)

	# 2. West Sector: Orc Valley Sandstone Mesas & Ancient Square Stone Ruins (Lv. 25-35)
	var mesa_mat := _make_mat(Color(0.58, 0.44, 0.28), 0.92)
	for mcfg in [
		[Vector3(-64, 3.2, -36), 5.5, 8.2, 6.4],
		[Vector3(-46, 2.8, -18), 4.8, 7.0, 5.6],
		[Vector3(-48, 3.0,  22), 5.2, 7.6, 6.0]
	]:
		_add_cylinder_prop(biomes, mcfg[0], mcfg[1], mcfg[2], mcfg[3], mesa_mat, 7, true)

	# Square ancient ruin enclosures + war totems matching the West side of the concept map
	for rcenter in [Vector3(-72, 0, -14), Vector3(-72, 0, 14), Vector3(-68, 0, 44)]:
		_add_box_prop(biomes, rcenter + Vector3(0, 1.1, -5.0), Vector3(9.5, 2.2, 0.9), mat_stone, true)
		_add_box_prop(biomes, rcenter + Vector3(-4.6, 1.0, 0.0), Vector3(0.9, 2.0, 9.2), mat_stone, true)
		_add_box_prop(biomes, rcenter + Vector3(4.6, 0.8, 2.0), Vector3(0.9, 1.6, 5.5), mat_stone, true)
		_add_brazier(biomes, rcenter + Vector3(0, 0, 0), Color(1.0, 0.36, 0.12))

	# 3. North Sector: Scorched Aether Abyss, Violet Lava Fissures & Obsidian Spires (Lv. 36+)
	var fissure_mat := _make_mat(Color(0.68, 0.18, 1.0), 0.2, 3.2)
	var lava_mat := _make_mat(Color(1.0, 0.30, 0.08), 0.2, 3.6)
	for pos in [
		Vector3(-18, 0, -36), Vector3(18, 0, -36), Vector3(-28, 0, -64),
		Vector3(28, 0, -64), Vector3(-14, 0, -78), Vector3(14, 0, -78),
		Vector3(-42, 0, -74), Vector3(42, 0, -74)
	]:
		_add_cylinder_prop(biomes, pos + Vector3(0, 3.0, 0), 0.18, 1.2, 6.0, dark_crystal_mat, 6, true)
	for fpos in [
		[Vector3(-22, 0.06, -48), Vector3(9.0, 0.08, 0.55), 24.0, fissure_mat],
		[Vector3( 24, 0.06, -50), Vector3(11.0, 0.08, 0.60), -18.0, fissure_mat],
		[Vector3(-12, 0.06, -68), Vector3(8.5, 0.08, 0.55), -32.0, lava_mat],
		[Vector3( 16, 0.06, -72), Vector3(10.0, 0.08, 0.65), 15.0, lava_mat]
	]:
		var fiss := _add_box_prop(biomes, fpos[0], fpos[1], fpos[3], false)
		fiss.rotation_degrees.y = fpos[2]

	# 4. South Sector: Starter Plains Oriental Pines, Wooden Fences & Boulders (Lv. 1-10)
	for pos in [
		Vector3(-16, 0, 18), Vector3(16, 0, 18), Vector3(-28, 0, 44), Vector3(24, 0, 44),
		Vector3(-14, 0, 56), Vector3(14, 0, 56), Vector3(-34, 0, 68), Vector3(34, 0, 68),
		Vector3(-10, 0, 68), Vector3(12, 0, 72), Vector3(-42, 0, 56), Vector3(42, 0, 52)
	]:
		_add_oriental_tree(biomes, pos, pine_foliage, 1.05, "pine")
	for rpos in [Vector3(-12, 0, 30), Vector3(16, 0, 26), Vector3(-24, 0, 64), Vector3(26, 0, 62)]:
		_add_boulder_cluster(biomes, rpos, mat_stone, 1.15)

# ==============================================================================
# 4. NATURAL MOUNTAIN RIDGES & VILLAGE HORIZON PERIMETER
# ==============================================================================
func _build_mountain_perimeter() -> void:
	var perimeter := Node3D.new()
	perimeter.name = "MountainPerimeter"
	add_child(perimeter)

	var ridge_mat := _make_mat(Color(0.32, 0.30, 0.26), 0.94)
	var peak_mat := _make_mat(Color(0.26, 0.28, 0.22), 0.92)

	# Invisible collision boundary at ±96m
	for cfg in [
		[Vector3(0, 3.0, -97), Vector3(196, 6.0, 2.0)],
		[Vector3(0, 3.0,  97), Vector3(196, 6.0, 2.0)],
		[Vector3(-97, 3.0, 0), Vector3(2.0, 6.0, 196)],
		[Vector3( 97, 3.0, 0), Vector3(2.0, 6.0, 196)]
	]:
		var sb := StaticBody3D.new()
		sb.position = cfg[0]
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = cfg[1]
		cs.shape = shape
		sb.add_child(cs)
		perimeter.add_child(sb)

	# Scenic Oriental mountain peaks framing all 4 horizons (replaces flat walls!)
	for i in range(18):
		var t := -90.0 + float(i) * 10.6
		var h1 := 14.0 + float((i * 7) % 12)
		var h2 := 16.0 + float((i * 5) % 14)
		_add_cylinder_prop(perimeter, Vector3(t, h1 * 0.45, -104.0), 1.4, 13.0, h1, ridge_mat, 7)
		_add_cylinder_prop(perimeter, Vector3(t, h2 * 0.45,  104.0), 1.6, 13.5, h2, peak_mat, 7)
		_add_cylinder_prop(perimeter, Vector3(-104.0, h2 * 0.45, t), 1.5, 13.5, h2, ridge_mat, 7)
		_add_cylinder_prop(perimeter, Vector3( 104.0, h1 * 0.45, t), 1.4, 13.0, h1, peak_mat, 7)

# ==============================================================================
# 5. ATMOSPHERIC PARTICLES & GOLDEN SUNLIGHT MOTES
# ==============================================================================
func _add_motes(parent: Node3D, center: Vector3, extents: Vector3, color: Color, amount: int) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = 10.0
	particles.preprocess = 5.0
	particles.position = center
	particles.local_coords = false
	particles.visibility_aabb = AABB(-extents * 1.8, extents * 3.6)

	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = extents
	process.direction = Vector3(0.2, 0.8, 0.1)
	process.spread = 45.0
	process.initial_velocity_min = 0.20
	process.initial_velocity_max = 0.65
	process.gravity = Vector3(0.0, -0.04, 0.0)
	process.scale_min = 0.45
	process.scale_max = 1.15
	particles.process_material = process

	var mote_mesh := SphereMesh.new()
	mote_mesh.radius = 0.06
	mote_mesh.height = 0.12
	mote_mesh.material = _make_mat(color, 0.2, 2.8)
	particles.draw_pass_1 = mote_mesh

	parent.add_child(particles)
	return particles

func _build_atmosphere_and_vfx() -> void:
	var fx := Node3D.new()
	fx.name = "AtmosphereVFX"
	add_child(fx)

	# Falling sakura petals / golden village dust motes in Solaris Plaza
	_add_motes(fx, Vector3(0, 3.2, -2), Vector3(13, 3.0, 12), Color(1.0, 0.78, 0.82), 34)
	# Autumn embers in East Crimson Forest
	_add_motes(fx, Vector3(56, 4.0, 0), Vector3(28, 5.0, 30), Color(1.0, 0.42, 0.20), 34)
	# Valley dust motes in West Orc Valley
	_add_motes(fx, Vector3(-56, 4.0, 0), Vector3(28, 5.0, 30), Color(0.86, 0.78, 0.50), 28)
	# Dark Aether sparks in North Abyss
	_add_motes(fx, Vector3(0, 5.0, -56), Vector3(30, 6.0, 26), Color(0.75, 0.30, 1.0), 42)
	# Sunlit pollen in South Starter Plains
	_add_motes(fx, Vector3(0, 3.0, 34), Vector3(30, 4.0, 26), Color(0.95, 0.92, 0.55), 26)
