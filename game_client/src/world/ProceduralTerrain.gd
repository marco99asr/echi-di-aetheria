extends RefCounted
class_name ProceduralTerrain
# Sculpted 3D terrain (560x560m giant MMORPG heightfield + exact trimesh collision),
# 4-layer PBR splatmap shader with live 10-region biome tint/snow/fissure support,
# animated mountain river water, 11,000+ wind-swaying 3D grass blades, and sweeping piccion 2 / vov vistas.

const WORLD_SIZE := 1200.0
const HALF_SIZE := 600.0
const GRID_RES := 240

static var active_profile: String = "solaris"
static var _tex_cache: Dictionary = {}

static func set_active_profile(profile: String) -> void:
	active_profile = profile

static func _sstep(edge0: float, edge1: float, x: float) -> float:
	if is_equal_approx(edge0, edge1):
		return 0.0
	var t := clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

static func load_texture_safe(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		var cached := _tex_cache[res_path] as Texture2D
		if is_instance_valid(cached):
			return cached
	if ResourceLoader.exists(res_path):
		var res_tex := ResourceLoader.load(res_path) as Texture2D
		if is_instance_valid(res_tex):
			_tex_cache[res_path] = res_tex
			return res_tex
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img:
			img.generate_mipmaps()
			var img_tex := ImageTexture.create_from_image(img)
			_tex_cache[res_path] = img_tex
			return img_tex
	return null

static func make_pbr_material(albedo_path: String, normal_path: String = "", rough_path: String = "", uv_scale: Vector3 = Vector3.ONE, tint: Color = Color.WHITE, triplanar: bool = false, metallic: float = 0.0, rough_val: float = 0.85) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.metallic = metallic
	mat.roughness = rough_val
	mat.uv1_scale = uv_scale
	mat.uv1_triplanar = triplanar
	var alb := load_texture_safe(albedo_path)
	if alb:
		mat.albedo_texture = alb
	if normal_path != "":
		var nrm := load_texture_safe(normal_path)
		if nrm:
			mat.normal_enabled = true
			mat.normal_texture = nrm
			mat.normal_scale = 1.0
	if rough_path != "":
		var rgh := load_texture_safe(rough_path)
		if rgh:
			mat.roughness_texture = rgh
	return mat

static func stream_center_z(x: float) -> float:
	return 36.0 + sin(x * 0.075) * 3.6

static func get_road_weight(x: float, z: float) -> float:
	var w := 0.0
	# South hunting highway through the Torii Gate, Stone Bridge, and Mega-Frontier Plains
	if z >= 10.5 and z <= 410.0:
		var road_x := sin(maxf(0.0, z - 44.0) * 0.022) * 18.0
		var dw := absf(x - road_x)
		w = maxf(w, 1.0 - _sstep(2.2, 4.6, dw))
	# East & West continental trade highways
	if absf(x) >= 12.0 and absf(x) <= 410.0:
		var road_z := -2.0 + sin((absf(x) - 12.0) * 0.024) * 14.0
		w = maxf(w, 1.0 - _sstep(2.1, 4.4, absf(z - road_z)))
	# North mountain pass highway
	if z <= -15.0 and z >= -400.0:
		var road_nx := sin(maxf(0.0, -z - 15.0) * 0.022) * 16.0
		w = maxf(w, 1.0 - _sstep(2.1, 4.4, absf(x - road_nx)))
	return clampf(w, 0.0, 1.0)

static func get_plaza_weight(x: float, z: float) -> float:
	var dx := absf(x)
	var dz := absf(z + 2.0)
	# Octagonal distance metric (matches octagonal plaza fountain & pavilion compound)
	var oct_dist := maxf(maxf(dx, dz), (dx + dz) * 0.7071)
	var gate_apron := 1.0 - _sstep(2.4, 3.8, dx) if (z >= 9.0 and z <= 13.5) else 0.0
	return clampf(maxf(1.0 - _sstep(13.2, 15.2, oct_dist), gate_apron), 0.0, 1.0)

static func get_height_at(x: float, z: float) -> float:
	if active_profile != "solaris":
		return _get_biome_height_at(x, z, active_profile)

	var vill_d := Vector2(x, z + 2.0).length()
	var vill_flat := 1.0 - _sstep(15.5, 24.5, vill_d)

	# Stream channel across South plains
	var s_z := stream_center_z(x)
	var s_dist := absf(z - s_z)
	var bank_flat := _sstep(3.8, 9.2, s_dist)
	var stream_trench := -1.35 * (1.0 - _sstep(1.6, 5.2, s_dist))

	# Gentle rolling hills in hunting plains
	var road_flatten := 1.0 - get_road_weight(x, z) * 0.65
	var waves := (
		sin(x * 0.052) * cos(z * 0.048) * 1.45
		+ sin(x * 0.095 + z * 0.085) * 0.65
		+ cos(x * 0.032 - z * 0.041) * 1.15
		+ 0.75
	)
	var plains_h := waves * (1.0 - vill_flat) * bank_flat * road_flatten

	# Flatten Metin craters slightly so scorched volcanic basins feel grounded
	var m1_d := Vector2(x, z - 22.0).length()
	var m2_d := Vector2(x - 24.0, z + 12.0).length()
	if m1_d < 6.0:
		var cf1 := 1.0 - _sstep(2.2, 6.0, m1_d)
		plains_h = lerpf(plains_h, -0.18, cf1 * 0.78)
	if m2_d < 6.5:
		var cf2 := 1.0 - _sstep(2.4, 6.5, m2_d)
		plains_h = lerpf(plains_h, plains_h * 0.45 - 0.15, cf2 * 0.78)

	# Sweeping piccion 2 / vov 1.2km macro-valleys & terraced frontier plateaus outside the core hunting plains
	var radial := Vector2(x, z).length()
	var outer_t := _sstep(68.0, 210.0, radial)
	var macro_hills := (
		sin(x * 0.011 + 0.6) * cos(z * 0.012 - 0.4) * 14.5
		+ cos(x * 0.007 - z * 0.009) * 10.5
		+ sin((x + z) * 0.018) * 5.2
	) * outer_t * bank_flat * (1.0 - get_road_weight(x, z) * 0.55)

	# Colossal distant Alpine / Dragon-Spine mountain ranges (1.2km mega-region horizon)
	var box_edge := maxf(absf(x), absf(z))
	var rim_t := clampf(maxf(_sstep(390.0, 582.0, radial), _sstep(380.0, 582.0, box_edge)), 0.0, 1.0)
	var ridge_noise := 0.52 + 0.48 * absf(sin(x * 0.020 + cos(z * 0.018)) * cos(z * 0.021 - sin(x * 0.016)))
	var alpine_spire := pow(absf(sin(x * 0.014 - z * 0.013)), 1.6) * 44.0
	var detail_crag := sin(x * 0.085) * cos(z * 0.08) * 4.8
	var mountain_h := (rim_t * rim_t) * (102.0 * ridge_noise + alpine_spire + detail_crag)

	return plains_h + macro_hills + stream_trench + mountain_h

static func _get_biome_height_at(x: float, z: float, profile: String) -> float:
	var radial := Vector2(x, z).length()
	var box_edge := maxf(absf(x), absf(z))
	var rim_t := clampf(maxf(_sstep(385.0, 582.0, radial), _sstep(375.0, 582.0, box_edge)), 0.0, 1.0)
	var ridge := 0.52 + 0.48 * absf(sin(x * 0.019 + cos(z * 0.017)) * cos(z * 0.020 - sin(x * 0.016)))
	var crag := sin(x * 0.08) * cos(z * 0.075) * 4.2

	match profile:
		"canyon":
			# Steppa di Kharun: altopiano fortezza al centro, canyon scolpito est-ovest e pareti a terrazza
			var center_flat := 1.0 - _sstep(24.0, 40.0, radial)
			var road_corridor := 1.0 - _sstep(10.0, 22.0, absf(x)) if (z >= -10.0 and z <= 80.0) else 0.0
			var mesa_step: float = floorf(clampf((absf(x) - 34.0) / 26.0, 0.0, 3.0)) * 5.2
			var canyon_walls: float = _sstep(34.0, 88.0, absf(x)) * (14.0 + mesa_step) * (1.0 - center_flat)
			var rolls := sin(x * 0.035) * cos(z * 0.038) * 3.2 * (1.0 - center_flat) * (1.0 - road_corridor)
			return rolls + canyon_walls + (rim_t * rim_t) * (54.0 * ridge + crag)
		"lake":
			# Santuario di Lunaris: isola del tempio al centro (r<24), bacino lago lunare (24..54), colline di bambù fuori
			var island := 1.0 - _sstep(18.0, 26.0, radial)
			var lake_dip := -2.8 * (_sstep(20.0, 28.0, radial) * (1.0 - _sstep(48.0, 62.0, radial)))
			# Passerella sud verso il santuario
			var causeway := (1.0 - _sstep(4.2, 7.5, absf(x))) if (z >= 16.0 and z <= 64.0) else 0.0
			lake_dip *= (1.0 - causeway * 0.96)
			var hills := (sin(x * 0.028) * cos(z * 0.030) * 6.5 + 3.5) * _sstep(54.0, 92.0, radial)
			return island * 0.6 + lake_dip + hills + (rim_t * rim_t) * (58.0 * ridge + crag)
		"forest":
			# Foresta delle Ombre Cremisi: radura dei monoliti al centro + colline fitte e avvallamenti
			var clear_flat := 1.0 - _sstep(18.0, 32.0, radial)
			var forest_rolls := (sin(x * 0.032) * cos(z * 0.029) * 5.8 + cos(x * 0.065 + z * 0.055) * 2.4) * (1.0 - clear_flat)
			return forest_rolls + (rim_t * rim_t) * (56.0 * ridge + crag)
		"desert":
			# Deserto d'Aether: dune sinuose modellate dal vento + oasi centrale + rovine
			var oasis_d := Vector2(x + 26.0, z - 12.0).length()
			var oasis_dip := -2.4 * (1.0 - _sstep(10.0, 22.0, oasis_d))
			var plaza_flat := 1.0 - _sstep(18.0, 32.0, radial)
			var dunes := (sin(x * 0.040 + sin(z * 0.024) * 2.1) * 4.4 + cos(z * 0.032 - x * 0.018) * 3.1) * (1.0 - plaza_flat)
			return dunes + oasis_dip + (rim_t * rim_t) * (48.0 * ridge + crag)
		"glacier":
			# Picchi Ghiacciati del Drago Celeste: bastione centrale rialzato + creste alpine maestose fino a 82m
			var citadel_plat := (1.0 - _sstep(24.0, 42.0, Vector2(x, z + 18.0).length())) * 4.2
			var approach := (1.0 - _sstep(6.0, 12.0, absf(x))) * _sstep(65.0, 12.0, z) * 4.0 if (z >= 8.0 and z <= 68.0) else 0.0
			var alpine := (sin(x * 0.025) * cos(z * 0.027) * 8.5 + absf(sin(x * 0.045 - z * 0.04)) * 5.5) * _sstep(36.0, 110.0, radial)
			var dragon_peaks := (rim_t * rim_t) * (76.0 * ridge + pow(absf(sin(x * 0.026 + z * 0.024)), 1.5) * 24.0 + crag)
			return maxf(citadel_plat, approach) + alpine + dragon_peaks
		"marsh":
			# Palude Maledetta di Sura: specchi d'acqua bassi e isolotti rialzati per mausolei e sentieri
			var center_mound := (1.0 - _sstep(18.0, 30.0, radial)) * 1.1
			var path_n := (1.0 - _sstep(4.5, 8.0, absf(x))) if (absf(z) < 120.0) else 0.0
			var path_ew := (1.0 - _sstep(4.5, 8.0, absf(z))) if (absf(x) < 120.0) else 0.0
			var causeway := maxf(path_n, path_ew)
			var bog := (sin(x * 0.055) * cos(z * 0.052) * 2.2 - 1.2) * (1.0 - center_mound) * (1.0 - causeway * 0.85)
			return center_mound + bog + (rim_t * rim_t) * (46.0 * ridge + crag)
		"sky_islands":
			# Isole Sospese di Aetherion: mare di nuvole in basso (-18m), il gioco avviene sulle 7 isole 3D fluttuanti
			return -18.0 + sin(x * 0.02) * cos(z * 0.02) * 3.0 + (rim_t * rim_t) * 22.0
		"caldera":
			# Caldera Ossidiana del Re Demone: sentiero rialzato di basalto circondato da lago di magma (-2.6m) e cresta vulcanica
			var core_island := (1.0 - _sstep(20.0, 32.0, Vector2(x, z + 16.0).length())) * 2.2
			var bridge_strip := (1.0 - _sstep(5.5, 9.5, absf(x))) * 1.4 if (z >= -18.0 and z <= 78.0) else 0.0
			var outer_ring := _sstep(68.0, 108.0, radial) * 9.5
			var lava_dip := -3.2 * (1.0 - _sstep(62.0, 82.0, radial)) * (1.0 - clampf(core_island + bridge_strip, 0.0, 1.0))
			var volcano_rim := (rim_t * rim_t) * (74.0 * ridge + absf(sin(x * 0.04 - z * 0.035)) * 18.0 + crag)
			return maxf(core_island, bridge_strip) + lava_dip + outer_ring + volcano_rim
		"rift":
			# Fenditura del Monarca delle Ombre: cittadella centrale di ossidiana e abisso frantumato intorno
			var citadel := (1.0 - _sstep(24.0, 38.0, Vector2(x, z + 14.0).length())) * 2.5
			var grand_road := (1.0 - _sstep(6.5, 11.0, absf(x))) * 1.6 if (z >= -16.0 and z <= 82.0) else 0.0
			var abyss := -10.5 * _sstep(34.0, 68.0, radial) * (1.0 - _sstep(96.0, 132.0, radial)) * (1.0 - clampf(grand_road, 0.0, 1.0))
			var outer_shatter := (rim_t * rim_t) * (66.0 * ridge + crag * 1.5)
			return maxf(citadel, grand_road) + abyss + outer_shatter
		_:
			return (rim_t * rim_t) * (48.0 * ridge + crag)

static func get_normal_at(x: float, z: float) -> Vector3:
	var eps := 0.35
	var hl := get_height_at(x - eps, z)
	var hr := get_height_at(x + eps, z)
	var hd := get_height_at(x, z - eps)
	var hu := get_height_at(x, z + eps)
	return Vector3(hl - hr, 2.0 * eps, hd - hu).normalized()

static func build_environment_and_ground(parent: Node3D) -> void:
	_build_sculpted_terrain_and_water(parent)
	if active_profile in ["solaris", "lake", "forest", "marsh"]:
		_build_3d_grass_field(parent)
	_build_golden_hour_atmosphere(parent)

static func _build_sculpted_terrain_and_water(parent: Node3D) -> void:
	var ground_body := StaticBody3D.new()
	ground_body.name = "Ground"
	ground_body.collision_layer = 1
	ground_body.collision_mask = 0
	parent.add_child(ground_body)

	# Build sculpted heightfield ArrayMesh with tangents & smooth analytic normals
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var verts_per_side := GRID_RES + 1
	var step := WORLD_SIZE / float(GRID_RES)

	for gz in range(verts_per_side):
		var z := -HALF_SIZE + float(gz) * step
		var v := float(gz) / float(GRID_RES)
		for gx in range(verts_per_side):
			var x := -HALF_SIZE + float(gx) * step
			var u := float(gx) / float(GRID_RES)
			var y := get_height_at(x, z)
			var nrm := get_normal_at(x, z)
			st.set_normal(nrm)
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(x, y, z))

	for gz in range(GRID_RES):
		for gx in range(GRID_RES):
			var i00 := gz * verts_per_side + gx
			var i10 := i00 + 1
			var i01 := (gz + 1) * verts_per_side + gx
			var i11 := i01 + 1
			st.add_index(i00)
			st.add_index(i10)
			st.add_index(i11)
			st.add_index(i00)
			st.add_index(i11)
			st.add_index(i01)

	st.generate_tangents()
	var terrain_mesh := st.commit()

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "SculptedTerrainMesh"
	mesh_inst.mesh = terrain_mesh
	mesh_inst.material_override = _create_terrain_splat_material()
	ground_body.add_child(mesh_inst)

	var col_shape := CollisionShape3D.new()
	col_shape.name = "TerrainCollision"
	col_shape.shape = terrain_mesh.create_trimesh_shape()
	ground_body.add_child(col_shape)

	# Animated Mountain Stream ribbon sitting inside the carved southern channel (Solaris only)
	if active_profile == "solaris":
		_build_water_stream(parent)

static func _create_terrain_splat_material() -> Material:
	var splat_res := 256
	var splat_img := Image.create(splat_res, splat_res, false, Image.FORMAT_RGBA8)
	for py in range(splat_res):
		var v := float(py) / float(splat_res - 1)
		var z := -HALF_SIZE + v * WORLD_SIZE
		for px in range(splat_res):
			var u := float(px) / float(splat_res - 1)
			var x := -HALF_SIZE + u * WORLD_SIZE
			var cobble_w := get_plaza_weight(x, z)
			var road_w := get_road_weight(x, z)
			var s_dist := absf(z - stream_center_z(x))
			var bank_gravel := (1.0 - _sstep(2.6, 5.4, s_dist)) * (1.0 - cobble_w) * 0.72
			var dirt_w := clampf(maxf(road_w, bank_gravel), 0.0, 1.0)
			var radial := Vector2(x, z).length()
			var cliff_w := _sstep(380.0, 520.0, radial)
			var macro_var := 0.5 + 0.5 * sin(x * 0.022) * cos(z * 0.020)
			splat_img.set_pixel(px, py, Color(cobble_w, dirt_w, cliff_w, macro_var))
	var splat_tex := ImageTexture.create_from_image(splat_img)

	var shader := load("res://assets/shaders/terrain_pbr_splat.gdshader") as Shader
	if not shader:
		return make_pbr_material("res://assets/textures/tex_grass_albedo.png", "res://assets/textures/tex_grass_normal.png")

	var smat := ShaderMaterial.new()
	smat.shader = shader
	smat.set_shader_parameter("splat_map", splat_tex)
	smat.set_shader_parameter("grass_albedo", load_texture_safe("res://assets/textures/tex_grass_albedo.png"))
	smat.set_shader_parameter("grass_normal", load_texture_safe("res://assets/textures/tex_grass_normal.png"))
	smat.set_shader_parameter("cobble_albedo", load_texture_safe("res://assets/textures/tex_cobble_albedo.png"))
	smat.set_shader_parameter("cobble_normal", load_texture_safe("res://assets/textures/tex_cobble_normal.png"))
	smat.set_shader_parameter("dirt_albedo", load_texture_safe("res://assets/textures/tex_dirt_albedo.png"))
	smat.set_shader_parameter("dirt_normal", load_texture_safe("res://assets/textures/tex_dirt_normal.png"))
	smat.set_shader_parameter("cliff_albedo", load_texture_safe("res://assets/textures/tex_cliff_albedo.png"))
	smat.set_shader_parameter("cliff_normal", load_texture_safe("res://assets/textures/tex_cliff_normal.png"))
	smat.set_shader_parameter("metin_pos_1", Vector3(0.0, 0.0, 22.0))
	smat.set_shader_parameter("metin_pos_2", Vector3(24.0, 0.0, -12.0))
	return smat

static func _build_water_stream(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs_x := 220
	var half_w := 5.2
	var water_y := -0.44

	for i in range(segs_x + 1):
		var u := float(i) / float(segs_x)
		var x := lerpf(-560.0, 560.0, u)
		var cz := stream_center_z(x)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(u, 0.0))
		st.add_vertex(Vector3(x, water_y, cz - half_w))
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(u, 1.0))
		st.add_vertex(Vector3(x, water_y, cz + half_w))

	for i in range(segs_x):
		var i0 := i * 2
		var i1 := i0 + 1
		var i2 := i0 + 2
		var i3 := i0 + 3
		st.add_index(i0)
		st.add_index(i2)
		st.add_index(i3)
		st.add_index(i0)
		st.add_index(i3)
		st.add_index(i1)

	st.generate_tangents()
	var w_inst := MeshInstance3D.new()
	w_inst.name = "SouthStreamWater"
	w_inst.mesh = st.commit()
	w_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var wshader := load("res://assets/shaders/water_stream.gdshader") as Shader
	if wshader:
		var wmat := ShaderMaterial.new()
		wmat.shader = wshader
		w_inst.material_override = wmat
	parent.add_child(w_inst)

static func _create_grass_tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 3 crossed slightly arched blades per tuft for dense lush silhouettes
	for b in range(3):
		var ang := float(b) * PI / 3.0
		var dir_x := cos(ang)
		var dir_z := sin(ang)
		var nrm := Vector3(-dir_z, 0.35, dir_x).normalized()
		var w0 := 0.075
		var w1 := 0.048
		var h1 := 0.24
		var h2 := 0.46
		var lean := 0.08
		var perp := Vector3(-dir_z, 0.0, dir_x) * lean

		var v0 := Vector3(-dir_x * w0, 0.0, -dir_z * w0)
		var v1 := Vector3(dir_x * w0, 0.0, dir_z * w0)
		var v2 := Vector3(-dir_x * w1, h1, -dir_z * w1) + perp * 0.45
		var v3 := Vector3(dir_x * w1, h1, dir_z * w1) + perp * 0.45
		var v4 := Vector3(0.0, h2, 0.0) + perp

		for tri: Array in [[v0, 0.0, v1, 0.0, v3, 0.52], [v0, 0.0, v3, 0.52, v2, 0.52], [v2, 0.52, v3, 0.52, v4, 1.0]]:
			st.set_normal(nrm)
			st.set_uv(Vector2(0.0, float(tri[1])))
			st.add_vertex(tri[0])
			st.set_normal(nrm)
			st.set_uv(Vector2(1.0, float(tri[3])))
			st.add_vertex(tri[2])
			st.set_normal(nrm)
			st.set_uv(Vector2(0.5, float(tri[5])))
			st.add_vertex(tri[4])
	return st.commit()

static func _build_3d_grass_field(parent: Node3D) -> void:
	var positions: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261202

	var target_count := 11500
	var attempts := 0
	while positions.size() < target_count and attempts < target_count * 4:
		attempts += 1
		var x := rng.randf_range(-162.0, 162.0)
		var z := rng.randf_range(-158.0, 166.0)
		if Vector2(x, z).length() > 164.0:
			continue
		if get_plaza_weight(x, z) > 0.08:
			continue
		if get_road_weight(x, z) > 0.14:
			continue
		if absf(z - stream_center_z(x)) < 4.9:
			continue
		if Vector2(x, z - 22.0).length() < 4.2 or Vector2(x - 24.0, z + 12.0).length() < 4.4:
			continue
		if get_normal_at(x, z).y < 0.85:
			continue

		var y := get_height_at(x, z)
		var yaw := rng.randf_range(0.0, TAU)
		var sc := rng.randf_range(0.78, 1.45)
		var basis := Basis.from_euler(Vector3(0.0, yaw, 0.0)).scaled(Vector3(sc, sc * rng.randf_range(0.85, 1.25), sc))
		positions.append(Transform3D(basis, Vector3(x, y - 0.02, z)))

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _create_grass_tuft_mesh()
	mm.instance_count = positions.size()
	for idx in range(positions.size()):
		mm.set_instance_transform(idx, positions[idx])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "WindGrassField"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gshader := load("res://assets/shaders/grass_wind.gdshader") as Shader
	if gshader:
		var gmat := ShaderMaterial.new()
		gmat.shader = gshader
		mmi.material_override = gmat
	parent.add_child(mmi)

static func _build_golden_hour_atmosphere(parent: Node3D) -> void:
	# Warm Late-Afternoon Golden-Hour Sun matching Solaris concept art
	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.rotation_degrees = Vector3(-30.0, 38.0, 0.0)
	sun.position = Vector3(0.0, 32.0, 0.0)
	sun.light_color = Color(1.0, 0.88, 0.68)
	sun.light_energy = 1.68
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = 360.0
	sun.shadow_bias = 0.035
	sun.shadow_blur = 1.4
	parent.add_child(sun)

	# Cool indigo sky fill light from opposing horizon to enrich shadowed valleys
	var fill_sun := DirectionalLight3D.new()
	fill_sun.name = "SkyFillLight"
	fill_sun.rotation_degrees = Vector3(-50.0, -142.0, 0.0)
	fill_sun.light_color = Color(0.54, 0.66, 0.88)
	fill_sun.light_energy = 0.28
	fill_sun.shadow_enabled = false
	parent.add_child(fill_sun)

	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.10, 0.20, 0.44)
	sky_mat.sky_horizon_color = Color(0.94, 0.64, 0.36)
	sky_mat.sky_curve = 0.13
	sky_mat.ground_bottom_color = Color(0.10, 0.09, 0.12)
	sky_mat.ground_horizon_color = Color(0.68, 0.50, 0.36)
	sky_mat.sun_angle_max = 24.0
	sky_mat.sun_curve = 0.11

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.74, 0.70, 0.66)
	env.ambient_light_sky_contribution = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.ssao_enabled = true
	env.ssao_radius = 1.40
	env.ssao_intensity = 1.45
	env.ssil_enabled = true
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.02
	env.glow_intensity = 0.78
	env.glow_strength = 0.96
	env.glow_bloom = 0.22
	# Crisp piccion 2 x vov 1.2km epic sightlines (clear mega-valleys, towering distant alpine peaks)
	env.fog_enabled = true
	env.fog_light_color = Color(0.76, 0.68, 0.62)
	env.fog_light_energy = 0.82
	env.fog_density = 0.00055
	env.fog_sky_affect = 0.22
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.00085
	env.volumetric_fog_albedo = Color(0.84, 0.78, 0.74)
	env.volumetric_fog_emission = Color(0.08, 0.07, 0.12)
	env.volumetric_fog_emission_energy = 0.10

	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	parent.add_child(we)
