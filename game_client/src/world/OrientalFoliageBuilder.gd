extends RefCounted
class_name OrientalFoliageBuilder
# Organic multi-segment sculpted Sakura, Twisted Oriental Pines, Autumn Maples,
# drifting sakura petals, and displaced basalt river boulders.

static func _create_canopy_shader_mat(col_main: Color, col_hi: Color, col_sub: Color, sway_amp: float = 0.09) -> Material:
	var shader := load("res://assets/shaders/foliage_wind.gdshader") as Shader
	if not shader:
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = col_main
		fallback.roughness = 0.82
		return fallback
	var smat := ShaderMaterial.new()
	smat.shader = shader
	smat.set_shader_parameter("foliage_color", col_main)
	smat.set_shader_parameter("highlight_color", col_hi)
	smat.set_shader_parameter("subsurface_color", col_sub)
	smat.set_shader_parameter("sway_amp", sway_amp)
	return smat

static func _create_craggy_boulder_mesh(radius: float, seed_val: int) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 1.45
	sphere.radial_segments = 12
	sphere.rings = 8

	var arrays := sphere.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(verts.size()):
		var v: Vector3 = verts[i]
		var n := v.normalized()
		var disp := 0.82 + 0.24 * sin(n.x * 5.2 + float(seed_val)) * cos(n.z * 4.7 - float(seed_val) * 0.6)
		disp += 0.12 * cos(n.y * 7.3 + n.x * 4.1)
		v *= disp
		if v.y < 0.0:
			v.y *= 0.62
		st.set_uv(uvs[i] * 1.8)
		st.add_vertex(v)
	for idx in indices:
		st.add_index(idx)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

static func _spawn_organic_tree(parent: Node3D, world_pos: Vector3, style: String, bark_mat: Material, canopy_mat: Material, rng: RandomNumberGenerator) -> void:
	var tree := Node3D.new()
	tree.position = world_pos
	tree.rotation.y = rng.randf_range(0.0, TAU)
	parent.add_child(tree)

	var scale_f := rng.randf_range(0.92, 1.32)
	var lean_x := rng.randf_range(-6.0, 6.0)
	var lean_z := rng.randf_range(-6.0, 6.0)

	# Lower gnarled trunk + collision cylinder
	var h1 := 1.85 * scale_f
	var trunk1 := MeshInstance3D.new()
	var cm1 := CylinderMesh.new()
	cm1.top_radius = 0.22 * scale_f
	cm1.bottom_radius = 0.36 * scale_f
	cm1.height = h1
	cm1.radial_segments = 10
	trunk1.mesh = cm1
	trunk1.material_override = bark_mat
	trunk1.position = Vector3(0.0, h1 * 0.48, 0.0)
	trunk1.rotation_degrees = Vector3(lean_x, 0.0, lean_z)
	tree.add_child(trunk1)

	var col_sb := StaticBody3D.new()
	col_sb.collision_layer = 1
	var col_cs := CollisionShape3D.new()
	var col_cyl := CylinderShape3D.new()
	col_cyl.radius = 0.32 * scale_f
	col_cyl.height = 2.6 * scale_f
	col_cs.shape = col_cyl
	col_sb.add_child(col_cs)
	trunk1.add_child(col_sb)

	# Upper curved trunk section + 3 spreading structural limbs
	var h2 := 1.65 * scale_f
	var mid_top := Vector3(sin(deg_to_rad(lean_z)) * h1 * 0.45, h1 * 0.92, sin(deg_to_rad(lean_x)) * h1 * 0.45)
	var trunk2 := MeshInstance3D.new()
	var cm2 := CylinderMesh.new()
	cm2.top_radius = 0.13 * scale_f
	cm2.bottom_radius = 0.22 * scale_f
	cm2.height = h2
	cm2.radial_segments = 8
	trunk2.mesh = cm2
	trunk2.material_override = bark_mat
	trunk2.position = mid_top + Vector3(0.0, h2 * 0.48, 0.0)
	trunk2.rotation_degrees = Vector3(-lean_x * 0.8, 12.0, lean_z * 1.4)
	tree.add_child(trunk2)

	var crown_centers: Array[Vector3] = [
		mid_top + Vector3(0.0, h2 + 0.18 * scale_f, 0.0)
	]

	for b in range(3):
		var ang := float(b) * (TAU / 3.0) + rng.randf_range(-0.35, 0.35)
		var br_len := rng.randf_range(1.25, 1.85) * scale_f
		var dir := Vector3(cos(ang), 0.72, sin(ang)).normalized()
		var br := MeshInstance3D.new()
		var brm := CylinderMesh.new()
		brm.top_radius = 0.06 * scale_f
		brm.bottom_radius = 0.13 * scale_f
		brm.height = br_len
		brm.radial_segments = 7
		br.mesh = brm
		br.material_override = bark_mat
		var br_base := mid_top + Vector3(0.0, rng.randf_range(0.35, 0.95) * scale_f, 0.0)
		br.position = br_base + dir * (br_len * 0.48)
		br.look_at_from_position(br.position, br_base + dir * br_len, Vector3.UP)
		br.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		tree.add_child(br)
		crown_centers.append(br_base + dir * (br_len * 0.92))

	# Organic layered foliage clusters (Sakura / Oriental Pine pads / Maple tufts)
	for center in crown_centers:
		var lobe_count := 2 if style == "pine" else 3
		for l in range(lobe_count):
			var puff := MeshInstance3D.new()
			var sph := SphereMesh.new()
			var r_xy := rng.randf_range(1.05, 1.55) * scale_f
			sph.radius = r_xy
			sph.height = r_xy * (0.72 if style == "pine" else 1.05)
			sph.radial_segments = 11
			sph.rings = 7
			puff.mesh = sph
			puff.material_override = canopy_mat
			var offset := Vector3(
				rng.randf_range(-0.65, 0.65) * scale_f,
				rng.randf_range(-0.22, 0.45) * scale_f,
				rng.randf_range(-0.65, 0.65) * scale_f
			)
			puff.position = center + offset
			puff.scale = Vector3(1.12, 0.74 if style == "pine" else 0.90, 1.06)
			tree.add_child(puff)

	# Falling Cherry Blossom Petals for Village Sakura Trees
	if style == "sakura":
		var petals := GPUParticles3D.new()
		petals.amount = 14
		petals.lifetime = 3.8
		petals.position = mid_top + Vector3(0.0, h2 + 0.4, 0.0)
		var ppm := ParticleProcessMaterial.new()
		ppm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		ppm.emission_box_extents = Vector3(1.9, 0.6, 1.9)
		ppm.direction = Vector3(0.5, -0.4, 0.3)
		ppm.spread = 35.0
		ppm.initial_velocity_min = 0.25
		ppm.initial_velocity_max = 0.65
		ppm.gravity = Vector3(0.0, -0.35, 0.0)
		petals.process_material = ppm
		var p_mesh := BoxMesh.new()
		p_mesh.size = Vector3(0.08, 0.02, 0.06)
		var p_mat := StandardMaterial3D.new()
		p_mat.albedo_color = Color(1.0, 0.72, 0.82)
		p_mat.emission_enabled = true
		p_mat.emission = Color(1.0, 0.56, 0.72)
		p_mat.emission_energy_multiplier = 0.55
		p_mesh.material = p_mat
		petals.draw_pass_1 = p_mesh
		tree.add_child(petals)

static func populate_world(parent: Node3D) -> void:
	var foliage_root := Node3D.new()
	foliage_root.name = "HuntingScenery"
	parent.add_child(foliage_root)

	var bark_mat := ProceduralTerrain.make_pbr_material(
		"res://assets/textures/tex_wood_bark_albedo.png",
		"res://assets/textures/tex_wood_bark_normal.png",
		"res://assets/textures/tex_wood_bark_roughness.png",
		Vector3(1.8, 2.2, 1.8),
		Color(0.92, 0.86, 0.80),
		false,
		0.0,
		0.88
	)
	var cliff_mat := ProceduralTerrain.make_pbr_material(
		"res://assets/textures/tex_cliff_albedo.png",
		"res://assets/textures/tex_cliff_normal.png",
		"res://assets/textures/tex_cliff_roughness.png",
		Vector3(1.2, 1.2, 1.2),
		Color(0.86, 0.84, 0.82),
		false,
		0.04,
		0.86
	)

	var sakura_mat := _create_canopy_shader_mat(Color(0.84, 0.42, 0.56), Color(1.0, 0.76, 0.84), Color(1.0, 0.58, 0.70), 0.11)
	var pine_mat := _create_canopy_shader_mat(Color(0.11, 0.28, 0.12), Color(0.22, 0.44, 0.18), Color(0.32, 0.48, 0.14), 0.06)
	var maple_mat := _create_canopy_shader_mat(Color(0.66, 0.18, 0.10), Color(0.95, 0.48, 0.14), Color(0.92, 0.42, 0.12), 0.09)

	var rng := RandomNumberGenerator.new()
	rng.seed = 42088

	# 1. Village Cherry Blossoms framing Plaza & Shrine
	for pt: Vector2 in [
		Vector2(-13.8, -11.5), Vector2(13.8, -11.5),
		Vector2(-13.5,   8.0), Vector2(13.5,   8.0),
		Vector2( -6.2,  10.8), Vector2( 6.2,  10.8),
		Vector2(-15.5,  -2.2), Vector2(15.5,  -2.2)
	]:
		var y := ProceduralTerrain.get_height_at(pt.x, pt.y)
		_spawn_organic_tree(foliage_root, Vector3(pt.x, y, pt.y), "sakura", bark_mat, sakura_mat, rng)

	# 2. Hunting Field Oriental Pines & East Autumn Maples
	var tree_spots: Array[Vector2] = [
		Vector2(-14.5, 16.5), Vector2(14.5, 16.5), Vector2(-21.5, 26.0), Vector2(21.5, 25.5),
		Vector2(-12.5, 46.0), Vector2(12.8, 45.5), Vector2(-26.0, 44.0), Vector2(26.5, 46.5),
		Vector2(-32.0, 20.0), Vector2(-36.0, 6.0), Vector2(-28.0, -14.0), Vector2(-18.0, 54.0),
		Vector2( 18.0, 56.0), Vector2(-36.0, 34.0), Vector2( 36.0, 32.0), Vector2(  0.0, 62.0),
		Vector2( 20.5, -2.5), Vector2( 32.0,  2.0), Vector2( 36.0, -14.0), Vector2( 28.0, 12.0),
		Vector2( 42.0,  6.0), Vector2( 18.0, -24.0), Vector2(-18.0, -24.0)
	]
	for pt: Vector2 in tree_spots:
		if absf(pt.y - ProceduralTerrain.stream_center_z(pt.x)) < 5.2:
			continue
		var y := ProceduralTerrain.get_height_at(pt.x, pt.y)
		var is_maple := pt.x >= 18.0
		_spawn_organic_tree(
			foliage_root,
			Vector3(pt.x, y, pt.y),
			"maple" if is_maple else "pine",
			bark_mat,
			maple_mat if is_maple else pine_mat,
			rng
		)

	# 3. Sculpted Craggy Boulders along stream embankments & frontier hills
	for idx in range(28):
		var bx := lerpf(-48.0, 48.0, float(idx) / 27.0) + rng.randf_range(-1.8, 1.8)
		if absf(bx) < 4.5:
			continue
		var side := -1.0 if (idx % 2 == 0) else 1.0
		var bz := ProceduralTerrain.stream_center_z(bx) + side * rng.randf_range(4.4, 7.2)
		var by := ProceduralTerrain.get_height_at(bx, bz)
		var rad := rng.randf_range(0.65, 1.55)
		var rock_mi := MeshInstance3D.new()
		rock_mi.mesh = _create_craggy_boulder_mesh(rad, idx * 17 + 5)
		rock_mi.material_override = cliff_mat
		rock_mi.position = Vector3(bx, by + rad * 0.25, bz)
		rock_mi.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.2, 0.2))
		foliage_root.add_child(rock_mi)

		var r_sb := StaticBody3D.new()
		r_sb.collision_layer = 1
		var r_cs := CollisionShape3D.new()
		var r_sph := SphereShape3D.new()
		r_sph.radius = rad * 0.78
		r_cs.shape = r_sph
		r_sb.add_child(r_cs)
		rock_mi.add_child(r_sb)

	# 4. Drifting Sakura Blossom Petals across Solaris Village Plaza
	var petals := GPUParticles3D.new()
	petals.name = "SakuraPetalDrift"
	petals.amount = 64
	petals.lifetime = 5.5
	petals.position = Vector3(0.0, 5.2, 0.0)
	var ppm := ParticleProcessMaterial.new()
	ppm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	ppm.emission_box_extents = Vector3(18.0, 1.5, 16.0)
	ppm.direction = Vector3(0.4, -0.8, 0.2)
	ppm.spread = 35.0
	ppm.initial_velocity_min = 0.4
	ppm.initial_velocity_max = 1.1
	ppm.gravity = Vector3(0.18, -0.35, 0.08)
	petals.process_material = ppm
	var pmesh := QuadMesh.new()
	pmesh.size = Vector2(0.11, 0.07)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(1.0, 0.76, 0.86, 0.92)
	pmat.emission_enabled = true
	pmat.emission = Color(1.0, 0.62, 0.78)
	pmat.emission_energy_multiplier = 0.75
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmesh.material = pmat
	petals.draw_pass_1 = pmesh
	petals.emitting = true
	foliage_root.add_child(petals)

	# 5. alone leveling x met1n2 Aether Crystal Outcrops near hunting grounds & river
	var cyan_cry := StandardMaterial3D.new()
	cyan_cry.albedo_color = Color(0.20, 0.84, 1.0)
	cyan_cry.emission_enabled = true
	cyan_cry.emission = Color(0.22, 0.86, 1.0)
	cyan_cry.emission_energy_multiplier = 2.8
	cyan_cry.roughness = 0.16
	var violet_cry := StandardMaterial3D.new()
	violet_cry.albedo_color = Color(0.62, 0.24, 1.0)
	violet_cry.emission_enabled = true
	violet_cry.emission = Color(0.66, 0.28, 1.0)
	violet_cry.emission_energy_multiplier = 3.0
	violet_cry.roughness = 0.16

	for c_idx in range(8):
		var c_spots: Array[Vector2] = [
			Vector2(-24.0, -34.0), Vector2(-10.0, -38.0),
			Vector2( 32.0, -14.0), Vector2( 36.0,   4.0),
			Vector2(-22.0,  40.0), Vector2( 14.0,  44.0),
			Vector2(-30.0,  16.0), Vector2( 26.0,  28.0)
		]
		var cp: Vector2 = c_spots[c_idx]
		var cy := ProceduralTerrain.get_height_at(cp.x, cp.y)
		var c_node := Node3D.new()
		c_node.position = Vector3(cp.x, cy, cp.y)
		foliage_root.add_child(c_node)
		var cmat := cyan_cry if (c_idx % 2 == 0) else violet_cry
		for sh_i in range(3):
			var sh := MeshInstance3D.new()
			var pm := PrismMesh.new()
			var h_s := rng.randf_range(0.65, 1.35)
			pm.size = Vector3(0.32, h_s, 0.32)
			sh.mesh = pm
			sh.material_override = cmat
			sh.position = Vector3(rng.randf_range(-0.35, 0.35), h_s * 0.42, rng.randf_range(-0.35, 0.35))
			sh.rotation_degrees = Vector3(rng.randf_range(-18.0, 18.0), rng.randf_range(0.0, 360.0), rng.randf_range(-18.0, 18.0))
			c_node.add_child(sh)

	# 6. Giant piccion 2 / vov Frontier Forest Ring (62m..170m) + Colossal Aether Landmark Spires
	var frontier_placed := 0
	var frontier_attempts := 0
	while frontier_placed < 84 and frontier_attempts < 420:
		frontier_attempts += 1
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(62.0, 168.0)
		var fx := cos(ang) * dist
		var fz := sin(ang) * dist
		if ProceduralTerrain.get_road_weight(fx, fz) > 0.15:
			continue
		if absf(fz - ProceduralTerrain.stream_center_z(fx)) < 6.0:
			continue
		if ProceduralTerrain.get_normal_at(fx, fz).y < 0.80:
			continue
		var fy := ProceduralTerrain.get_height_at(fx, fz)
		var pick := frontier_placed % 3
		var f_style := "pine" if pick == 0 else ("maple" if pick == 1 else "sakura")
		var f_mat := pine_mat if pick == 0 else (maple_mat if pick == 1 else sakura_mat)
		_spawn_organic_tree(foliage_root, Vector3(fx, fy, fz), f_style, bark_mat, f_mat, rng)
		frontier_placed += 1

	var obs_mat := StandardMaterial3D.new()
	obs_mat.albedo_color = Color(0.08, 0.09, 0.14)
	obs_mat.metallic = 0.45
	obs_mat.roughness = 0.32
	for sp_idx in range(10):
		var sp_ang := float(sp_idx) * (TAU / 10.0) + 0.28
		var sp_dist := 118.0 + float(sp_idx % 3) * 28.0
		var sx := cos(sp_ang) * sp_dist
		var sz := sin(sp_ang) * sp_dist
		var sy := ProceduralTerrain.get_height_at(sx, sz)
		var spire := Node3D.new()
		spire.name = "AetherLandmarkSpire_%02d" % (sp_idx + 1)
		spire.position = Vector3(sx, sy, sz)
		spire.rotation.y = sp_ang + PI * 0.5
		foliage_root.add_child(spire)

		var h_spire := rng.randf_range(9.5, 16.0)
		var body_mi := MeshInstance3D.new()
		var body_pm := PrismMesh.new()
		body_pm.size = Vector3(2.8, h_spire, 2.2)
		body_mi.mesh = body_pm
		body_mi.material_override = obs_mat
		body_mi.position = Vector3(0.0, h_spire * 0.46, 0.0)
		spire.add_child(body_mi)

		var core_mi := MeshInstance3D.new()
		var core_bm := BoxMesh.new()
		core_bm.size = Vector3(0.32, h_spire * 0.72, 2.35)
		core_mi.mesh = core_bm
		core_mi.material_override = cyan_cry if (sp_idx % 2 == 0) else violet_cry
		core_mi.position = Vector3(0.0, h_spire * 0.48, 0.0)
		spire.add_child(core_mi)
