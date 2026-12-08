extends RefCounted
class_name OrientalArchitectureBuilder
# Builds authentic Korean Hanok / met1n2 Oriental Village 1 architecture:
# - Swept curved-eave tiled pagoda roofs via SurfaceTool + PBR roof normal maps
# - Blacksmith Forge Compound with clickable NPC, furnace embers, anvil & weapon rack
# - Merchant Pavilion with potion shelves & silk awnings
# - Residential Hanok houses, courtyard walls, Plaza Dragon Monument & Fire Braziers
# - Grand Crimson Torii Gate (South Exit) & Arched Cobblestone Stream Bridge

static func _make_tex_mat(alb: String, nrm: String = "", rgh: String = "", uv_scale: Vector3 = Vector3.ONE, tint: Color = Color.WHITE, double_sided: bool = false, metallic: float = 0.0, rough: float = 0.78) -> StandardMaterial3D:
	var mat := ProceduralTerrain.make_pbr_material(alb, nrm, rgh, uv_scale, tint, false, metallic, rough)
	if double_sided:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

static func _make_solid_mat(col: Color, rough: float = 0.72, metallic: float = 0.0, emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metallic
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit
	return m

static func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, with_col: bool = false, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	if with_col:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

static func _add_cyl(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, h: float, mat: Material, segs: int = 12, with_col: bool = false, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	if with_col:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = maxf(top_r, bot_r)
		cyl.height = h
		cs.shape = cyl
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

static func build_curved_pagoda_roof(width: float, depth: float, height: float, corner_lift: float = 0.55) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 14
	var nz := 14
	var hx := width * 0.5
	var hz := depth * 0.5
	var ridge_half := maxf(0.0, (hx - hz) * 0.55)

	for gz in range(nz + 1):
		var v := float(gz) / float(nz)
		var z := lerpf(-hz, hz, v)
		var az := absf(z) / maxf(hz, 0.01)
		for gx in range(nx + 1):
			var u := float(gx) / float(nx)
			var x := lerpf(-hx, hx, u)
			var ax_ridge := maxf(0.0, (absf(x) - ridge_half) / maxf(hx - ridge_half, 0.01))
			var ax := absf(x) / maxf(hx, 0.01)
			var slope := clampf(1.0 - maxf(ax_ridge, az), 0.0, 1.0)
			# Concave Hanok swoop + upturned corner flying eaves
			var base_y := pow(slope, 1.38) * height
			var corner_flare := pow(ax, 2.2) * pow(az, 2.2) * corner_lift
			var edge_curl := pow(maxf(ax, az), 4.0) * (corner_lift * 0.35)
			st.set_uv(Vector2(u * (width * 0.48), v * (depth * 0.48)))
			st.add_vertex(Vector3(x, base_y + corner_flare + edge_curl, z))

	var stride := nx + 1
	for gz in range(nz):
		for gx in range(nx):
			var i00 := gz * stride + gx
			var i10 := i00 + 1
			var i01 := (gz + 1) * stride + gx
			var i11 := i01 + 1
			st.add_index(i00)
			st.add_index(i10)
			st.add_index(i11)
			st.add_index(i00)
			st.add_index(i11)
			st.add_index(i01)

	st.generate_normals()
	st.generate_tangents()
	return st.commit()

static func _add_hanok_building(parent: Node3D, pos: Vector3, yaw_deg: float, bw: float, bd: float, bh: float, two_tier: bool, mats: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	parent.add_child(root)

	var stone_mat: Material = mats["stone"]
	var plaster_mat: Material = mats["plaster"]
	var crimson_mat: Material = mats["crimson"]
	var cedar_mat: Material = mats["cedar"]
	var roof_mat: Material = mats["roof"]
	var gold_mat: Material = mats["gold"]
	var shoji_mat: Material = mats["shoji"]

	# Stepped Stone Stylobate Foundation + Front Entrance Steps
	_add_box(root, Vector3(0.0, 0.22, 0.0), Vector3(bw + 1.2, 0.44, bd + 1.2), stone_mat, true)
	_add_box(root, Vector3(0.0, 0.48, 0.0), Vector3(bw + 0.65, 0.14, bd + 0.65), stone_mat)
	_add_box(root, Vector3(0.0, 0.14, bd * 0.5 + 0.85), Vector3(1.85, 0.28, 0.65), stone_mat, true)
	_add_box(root, Vector3(0.0, 0.34, bd * 0.5 + 0.52), Vector3(1.70, 0.24, 0.45), stone_mat, true)

	# Plaster Main Body & Corner Lacquered Crimson Columns
	_add_box(root, Vector3(0.0, 0.55 + bh * 0.5, 0.0), Vector3(bw - 0.18, bh, bd - 0.18), plaster_mat, true)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_add_cyl(root, Vector3(sx * (bw * 0.5 - 0.05), 0.55 + bh * 0.5, sz * (bd * 0.5 - 0.05)), 0.16, 0.19, bh + 0.12, crimson_mat, 10)
			# Stone pillar plinth shoe
			_add_cyl(root, Vector3(sx * (bw * 0.5 - 0.05), 0.62, sz * (bd * 0.5 - 0.05)), 0.23, 0.26, 0.16, stone_mat, 8)

	# Horizontal Dark Cedar Timber Cross-Beams & Cornice Band
	_add_box(root, Vector3(0.0, 0.55 + bh * 0.94, 0.0), Vector3(bw + 0.22, 0.20, bd + 0.22), cedar_mat)
	_add_box(root, Vector3(0.0, 0.55 + bh * 0.35, 0.0), Vector3(bw + 0.06, 0.12, bd + 0.06), cedar_mat)

	# Warm Glowing Shoji Lattice Front Door & Flanking Windows
	_add_box(root, Vector3(0.0, 0.55 + bh * 0.38, bd * 0.5 - 0.02), Vector3(1.25, bh * 0.72, 0.10), shoji_mat)
	_add_box(root, Vector3(0.0, 0.55 + bh * 0.74, bd * 0.5 + 0.04), Vector3(1.38, 0.10, 0.14), cedar_mat)
	for wx in [-bw * 0.30, bw * 0.30]:
		if bw >= 3.8:
			_add_box(root, Vector3(wx, 0.55 + bh * 0.56, bd * 0.5 - 0.01), Vector3(0.85, 0.92, 0.09), shoji_mat)
			_add_box(root, Vector3(wx, 0.55 + bh * 0.56, bd * 0.5 + 0.04), Vector3(0.92, 0.08, 0.10), cedar_mat)

	# First Tier Swept Curved Hanok Roof + Ridge & Golden Finials
	var roof_y := 0.55 + bh
	var rw := bw + 2.2
	var rd := bd + 2.2
	var rh := 1.45
	var r1 := MeshInstance3D.new()
	r1.mesh = build_curved_pagoda_roof(rw, rd, rh, 0.56)
	r1.material_override = roof_mat
	r1.position = Vector3(0.0, roof_y, 0.0)
	root.add_child(r1)

	# Cedar Eave Fascia Frame Under Roof
	_add_box(root, Vector3(0.0, roof_y + 0.02, 0.0), Vector3(bw + 1.1, 0.14, bd + 1.1), crimson_mat)

	if two_tier:
		var up_w := bw * 0.58
		var up_d := bd * 0.58
		var up_h := 1.15
		var up_y := roof_y + rh * 0.55
		_add_box(root, Vector3(0.0, up_y + up_h * 0.5, 0.0), Vector3(up_w, up_h, up_d), plaster_mat)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_add_cyl(root, Vector3(sx * up_w * 0.48, up_y + up_h * 0.5, sz * up_d * 0.48), 0.11, 0.12, up_h, crimson_mat, 8)
		var r2 := MeshInstance3D.new()
		r2.mesh = build_curved_pagoda_roof(up_w + 1.8, up_d + 1.8, 1.25, 0.48)
		r2.material_override = roof_mat
		r2.position = Vector3(0.0, up_y + up_h, 0.0)
		root.add_child(r2)
		var top_ridge_y := up_y + up_h + 1.24
		var r_len := maxf(0.4, (up_w + 1.8 - (up_d + 1.8)) * 0.55)
		_add_box(root, Vector3(0.0, top_ridge_y, 0.0), Vector3(r_len + 0.35, 0.16, 0.22), gold_mat)
		for sx in [-1.0, 1.0]:
			_add_cyl(root, Vector3(sx * (r_len * 0.5 + 0.12), top_ridge_y + 0.18, 0.0), 0.04, 0.11, 0.36, gold_mat, 8)
	else:
		var ridge_y := roof_y + rh
		var r_len := maxf(0.4, (rw - rd) * 0.55)
		_add_box(root, Vector3(0.0, ridge_y, 0.0), Vector3(r_len + 0.4, 0.14, 0.20), gold_mat)
		for sx in [-1.0, 1.0]:
			_add_cyl(root, Vector3(sx * (r_len * 0.5 + 0.14), ridge_y + 0.15, 0.0), 0.04, 0.10, 0.30, gold_mat, 8)

	return root

static func _add_brazier(parent: Node3D, pos: Vector3, bronze_mat: Material, flame_mat: Material, add_light: bool = false) -> void:
	var b := Node3D.new()
	b.position = pos
	parent.add_child(b)

	_add_cyl(b, Vector3(0.0, 0.22, 0.0), 0.44, 0.52, 0.44, bronze_mat, 8, true)
	_add_cyl(b, Vector3(0.0, 0.58, 0.0), 0.54, 0.34, 0.28, bronze_mat, 8)
	var coals := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.34
	sm.height = 0.22
	coals.mesh = sm
	coals.material_override = flame_mat
	coals.position = Vector3(0.0, 0.70, 0.0)
	b.add_child(coals)

	var flames := GPUParticles3D.new()
	flames.amount = 18
	flames.lifetime = 0.75
	flames.position = Vector3(0.0, 0.76, 0.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.22
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 16.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0.0, 0.6, 0.0)
	flames.process_material = pm
	var f_mesh := SphereMesh.new()
	f_mesh.radius = 0.09
	f_mesh.height = 0.18
	f_mesh.material = flame_mat
	flames.draw_pass_1 = f_mesh
	b.add_child(flames)

	if add_light:
		var ol := OmniLight3D.new()
		ol.light_color = Color(1.0, 0.52, 0.16)
		ol.light_energy = 1.8
		ol.omni_range = 10.5
		ol.position = Vector3(0.0, 1.4, 0.0)
		b.add_child(ol)

static func _add_hanging_lantern(parent: Node3D, pos: Vector3, crimson_mat: Material, glow_mat: Material, cord_len: float = 0.45) -> void:
	var node := Node3D.new()
	node.position = pos
	parent.add_child(node)
	_add_cyl(node, Vector3(0.0, -cord_len * 0.5, 0.0), 0.02, 0.02, cord_len, crimson_mat, 6)
	_add_cyl(node, Vector3(0.0, -cord_len - 0.18, 0.0), 0.16, 0.16, 0.34, glow_mat, 10)
	_add_cyl(node, Vector3(0.0, -cord_len - 0.01, 0.0), 0.18, 0.18, 0.05, crimson_mat, 10)
	_add_cyl(node, Vector3(0.0, -cord_len - 0.36, 0.0), 0.17, 0.15, 0.05, crimson_mat, 10)

static func _build_npc_figure(parent: Node3D, pos: Vector3, yaw_deg: float, npc_group: String, title: String, robe_col: Color, hat_col: Color, is_smith: bool, mats: Dictionary) -> void:
	var npc_body := StaticBody3D.new()
	npc_body.name = npc_group.to_upper()
	npc_body.add_to_group(npc_group)
	npc_body.collision_layer = 8
	npc_body.collision_mask = 0
	npc_body.input_ray_pickable = true
	npc_body.position = pos
	npc_body.rotation_degrees.y = yaw_deg
	parent.add_child(npc_body)

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.52
	cap.height = 2.0
	col.shape = cap
	col.position = Vector3(0.0, 1.0, 0.0)
	npc_body.add_child(col)

	var robe_mat := _make_solid_mat(robe_col, 0.78)
	var hat_mat := _make_solid_mat(hat_col, 0.65, 0.15)
	var skin_mat := _make_solid_mat(Color(0.84, 0.68, 0.52), 0.72)

	_add_cyl(npc_body, Vector3(0.0, 0.45, 0.0), 0.24, 0.32, 0.90, robe_mat, 10)
	_add_cyl(npc_body, Vector3(0.0, 1.18, 0.0), 0.28, 0.25, 0.60, robe_mat, 10)
	var head := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.19
	hs.height = 0.38
	head.mesh = hs
	head.material_override = skin_mat
	head.position = Vector3(0.0, 1.64, 0.0)
	npc_body.add_child(head)

	if is_smith:
		# Leather smith apron & raised forging hammer
		_add_box(npc_body, Vector3(0.0, 0.96, 0.24), Vector3(0.42, 0.88, 0.08), _make_solid_mat(Color(0.24, 0.14, 0.09), 0.82))
		_add_cyl(npc_body, Vector3(0.32, 1.15, 0.28), 0.03, 0.03, 0.52, mats["cedar"], 6, false, Vector3(38.0, 0.0, -18.0))
		_add_box(npc_body, Vector3(0.38, 1.36, 0.42), Vector3(0.14, 0.14, 0.26), mats["steel"])
		_add_cyl(npc_body, Vector3(0.0, 1.78, 0.0), 0.21, 0.22, 0.08, hat_mat, 12)
	else:
		# Merchant ornate Oriental hairpin & silk sash
		_add_cyl(npc_body, Vector3(0.0, 1.80, -0.02), 0.22, 0.22, 0.16, hat_mat, 10)
		_add_box(npc_body, Vector3(0.0, 0.96, 0.26), Vector3(0.36, 0.18, 0.06), mats["gold"])

	var lbl := Label3D.new()
	lbl.text = title
	lbl.font_size = 32
	lbl.outline_size = 9
	lbl.modulate = Color(1.0, 0.84, 0.42)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0.0, 2.55, 0.0)
	npc_body.add_child(lbl)

static func build_village_solaris(parent: Node3D) -> void:
	var village := Node3D.new()
	village.name = "VillageSafeZone"
	parent.add_child(village)

	var mats := {
		"stone": _make_tex_mat("res://assets/textures/tex_cobble_albedo.png", "res://assets/textures/tex_cobble_normal.png", "res://assets/textures/tex_cobble_roughness.png", Vector3(2.0, 2.0, 2.0), Color(0.90, 0.86, 0.80), false, 0.04, 0.82),
		"plaster": _make_tex_mat("res://assets/textures/tex_plaster_albedo.png", "res://assets/textures/tex_plaster_normal.png", "", Vector3(2.2, 1.4, 2.2), Color(1.0, 0.96, 0.88), false, 0.0, 0.86),
		"roof": _make_tex_mat("res://assets/textures/tex_roof_albedo.png", "res://assets/textures/tex_roof_normal.png", "res://assets/textures/tex_roof_roughness.png", Vector3(1.0, 1.0, 1.0), Color(0.95, 0.98, 1.0), true, 0.10, 0.54),
		"cedar": _make_tex_mat("res://assets/textures/tex_wood_bark_albedo.png", "res://assets/textures/tex_wood_bark_normal.png", "", Vector3(2.0, 2.0, 2.0), Color(0.45, 0.26, 0.16), false, 0.05, 0.74),
		"crimson": _make_solid_mat(Color(0.58, 0.10, 0.09), 0.42, 0.10),
		"gold": _make_solid_mat(Color(0.90, 0.70, 0.22), 0.28, 0.88, 0.18),
		"steel": _make_solid_mat(Color(0.32, 0.35, 0.40), 0.35, 0.88),
		"bronze": _make_solid_mat(Color(0.28, 0.22, 0.15), 0.42, 0.78),
		"shoji": _make_solid_mat(Color(1.0, 0.82, 0.50), 0.55, 0.0, 1.15),
		"flame": _make_solid_mat(Color(1.0, 0.44, 0.10), 0.25, 0.0, 3.8),
		"lantern_glow": _make_solid_mat(Color(1.0, 0.28, 0.12), 0.35, 0.0, 2.4)
	}

	# 1. Central Plaza Dragon Monument & Ceremonial Braziers
	var mon_pos := Vector3(0.0, ProceduralTerrain.get_height_at(0.0, -3.5), -3.5)
	_add_cyl(village, mon_pos + Vector3(0.0, 0.18, 0.0), 2.85, 3.20, 0.36, mats["stone"], 8, true)
	_add_cyl(village, mon_pos + Vector3(0.0, 0.48, 0.0), 2.15, 2.40, 0.28, mats["stone"], 8, true)
	_add_cyl(village, mon_pos + Vector3(0.0, 0.74, 0.0), 1.35, 1.65, 0.28, mats["bronze"], 8, true)
	_add_cyl(village, mon_pos + Vector3(0.0, 2.15, 0.0), 0.32, 0.46, 2.60, mats["crimson"], 8, true)
	_add_cyl(village, mon_pos + Vector3(0.0, 3.55, 0.0), 0.48, 0.22, 0.42, mats["gold"], 8)
	var orb := MeshInstance3D.new()
	var osph := SphereMesh.new()
	osph.radius = 0.34
	osph.height = 0.68
	orb.mesh = osph
	orb.material_override = _make_solid_mat(Color(1.0, 0.78, 0.26), 0.15, 0.6, 2.6)
	orb.position = mon_pos + Vector3(0.0, 4.05, 0.0)
	village.add_child(orb)

	var plaza_lbl := Label3D.new()
	plaza_lbl.text = "VILLAGGIO DI SOLARIS\n[Zona Sicura]"
	plaza_lbl.font_size = 38
	plaza_lbl.outline_size = 10
	plaza_lbl.modulate = Color(1.0, 0.88, 0.46)
	plaza_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	plaza_lbl.position = mon_pos + Vector3(0.0, 5.1, 0.0)
	village.add_child(plaza_lbl)

	for bpos: Vector3 in [
		Vector3(-4.2, 0.0, -7.2), Vector3(4.2, 0.0, -7.2),
		Vector3(-4.4, 0.0,  2.5), Vector3(4.4, 0.0,  2.5)
	]:
		var by := ProceduralTerrain.get_height_at(bpos.x, bpos.z)
		_add_brazier(village, Vector3(bpos.x, by, bpos.z), mats["bronze"], mats["flame"], bpos.z > 0.0)

	# 2. Blacksmith Two-Tier Hanok Compound (East Plaza) + Forge Hearth + Anvil + NPC
	var forge_origin := Vector3(9.4, ProceduralTerrain.get_height_at(9.4, -4.8), -4.8)
	var forge := _add_hanok_building(village, forge_origin, -38.0, 4.8, 4.0, 3.0, true, mats)
	_add_hanging_lantern(forge, Vector3(-2.6, 3.45, 2.4), mats["crimson"], mats["lantern_glow"])
	_add_hanging_lantern(forge, Vector3( 2.6, 3.45, 2.4), mats["crimson"], mats["lantern_glow"])

	# Open Stone Furnace Hearth & Molten Coals outside Forge
	_add_box(forge, Vector3(-2.95, 0.75, 1.35), Vector3(1.25, 1.50, 1.25), mats["stone"], true)
	_add_box(forge, Vector3(-2.95, 1.80, 1.35), Vector3(0.68, 0.85, 0.68), mats["stone"])
	_add_box(forge, Vector3(-2.95, 0.92, 1.98), Vector3(0.62, 0.56, 0.14), mats["flame"])
	var forge_sparks := GPUParticles3D.new()
	forge_sparks.amount = 20
	forge_sparks.lifetime = 1.0
	forge_sparks.position = Vector3(-2.95, 2.28, 1.35)
	var spm := ParticleProcessMaterial.new()
	spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	spm.emission_sphere_radius = 0.20
	spm.direction = Vector3(0.0, 1.0, 0.0)
	spm.spread = 22.0
	spm.initial_velocity_min = 0.9
	spm.initial_velocity_max = 1.8
	spm.gravity = Vector3(0.0, -0.3, 0.0)
	forge_sparks.process_material = spm
	var sp_mesh := SphereMesh.new()
	sp_mesh.radius = 0.045
	sp_mesh.height = 0.09
	sp_mesh.material = mats["flame"]
	forge_sparks.draw_pass_1 = sp_mesh
	forge.add_child(forge_sparks)

	var forge_light := OmniLight3D.new()
	forge_light.light_color = Color(1.0, 0.48, 0.14)
	forge_light.light_energy = 2.6
	forge_light.omni_range = 12.0
	forge_light.position = Vector3(-2.4, 2.0, 2.2)
	forge.add_child(forge_light)

	# Anvil on timber block + hot blade + weapon rack
	_add_cyl(forge, Vector3(-1.4, 0.35, 2.45), 0.30, 0.34, 0.70, mats["cedar"], 10, true)
	_add_box(forge, Vector3(-1.4, 0.82, 2.45), Vector3(0.75, 0.24, 0.36), mats["steel"])
	_add_box(forge, Vector3(-1.4, 0.96, 2.45), Vector3(0.45, 0.04, 0.10), mats["flame"])
	_add_cyl(forge, Vector3(-2.6, 0.40, 2.6), 0.28, 0.30, 0.80, mats["cedar"], 10, true)
	_build_npc_figure(
		forge,
		Vector3(-0.35, 0.05, 2.75),
		-15.0,
		"npc_blacksmith",
		"Mastro Forgiatore\n[Click o B — Fabbro +0..+9]",
		Color(0.28, 0.18, 0.14),
		Color(0.22, 0.22, 0.26),
		true,
		mats
	)

	# 3. Merchant Pavilion (West Plaza) with Potion Shelf & Clickable NPC
	var merch_origin := Vector3(-9.4, ProceduralTerrain.get_height_at(-9.4, -4.6), -4.6)
	var merch := _add_hanok_building(village, merch_origin, 36.0, 4.4, 3.8, 2.9, false, mats)
	_add_hanging_lantern(merch, Vector3(-2.2, 3.25, 2.3), mats["crimson"], mats["lantern_glow"])
	_add_hanging_lantern(merch, Vector3( 2.2, 3.25, 2.3), mats["crimson"], mats["lantern_glow"])
	# Front Potion Market Stall Counter
	_add_box(merch, Vector3(0.0, 0.52, 2.7), Vector3(2.8, 0.95, 0.75), mats["cedar"], true)
	_add_box(merch, Vector3(0.0, 1.02, 2.7), Vector3(2.95, 0.08, 0.88), mats["crimson"])
	var p_red := _make_solid_mat(Color(0.95, 0.14, 0.18), 0.15, 0.1, 2.2)
	var p_blue := _make_solid_mat(Color(0.16, 0.48, 1.0), 0.15, 0.1, 2.2)
	for idx in range(4):
		var px := -0.9 + float(idx) * 0.6
		_add_cyl(merch, Vector3(px, 1.22, 2.7), 0.08, 0.13, 0.28, p_red if idx < 2 else p_blue, 10)
	_build_npc_figure(
		merch,
		Vector3(0.0, 0.05, 3.55),
		0.0,
		"npc_merchant",
		"Bottegaia\n[Pozioni & Provviste]",
		Color(0.62, 0.14, 0.22),
		Color(0.88, 0.68, 0.22),
		false,
		mats
	)

	# 4. Flanking Hanok Townhouses (North-West & North-East) + Village Courtyard Walls
	var h_nw := Vector3(-8.4, ProceduralTerrain.get_height_at(-8.4, -13.8), -13.8)
	_add_hanok_building(village, h_nw, 16.0, 4.6, 3.8, 2.9, false, mats)
	var h_ne := Vector3(8.4, ProceduralTerrain.get_height_at(8.4, -13.8), -13.8)
	_add_hanok_building(village, h_ne, -16.0, 4.6, 3.8, 2.9, false, mats)

	# North-center Gatehouse / Elder Shrine
	var h_n := Vector3(0.0, ProceduralTerrain.get_height_at(0.0, -16.8), -16.8)
	_add_hanok_building(village, h_n, 0.0, 5.4, 3.8, 3.1, true, mats)

	# Low Stone & Ceramic-Capped Courtyard Walls along East/West perimeter of plaza
	for side_x in [-14.2, 14.2]:
		var wy := ProceduralTerrain.get_height_at(side_x, 2.5)
		_add_box(village, Vector3(side_x, wy + 0.75, 2.5), Vector3(0.65, 1.50, 9.2), mats["stone"], true)
		_add_box(village, Vector3(side_x, wy + 1.56, 2.5), Vector3(0.92, 0.18, 9.5), mats["roof"])

	# 5. Grand South Imperial Crimson Torii Gate (opening to Hunting Grounds & Metin)
	var gate_pos := Vector3(0.0, ProceduralTerrain.get_height_at(0.0, 11.2), 11.2)
	var gate := Node3D.new()
	gate.position = gate_pos
	village.add_child(gate)

	for sx in [-3.4, 3.4]:
		_add_cyl(gate, Vector3(sx, 0.45, 0.0), 0.48, 0.56, 0.90, mats["stone"], 8, true)
		_add_cyl(gate, Vector3(sx, 3.3, 0.0), 0.28, 0.36, 5.8, mats["crimson"], 12, true)
		_add_brazier(gate, Vector3(sx * 1.32, 0.0, 0.5), mats["bronze"], mats["flame"], false)
	# Swept Kasagi top lintel & Nuki lower crossbeam
	_add_box(gate, Vector3(0.0, 4.75, 0.0), Vector3(8.4, 0.34, 0.42), mats["crimson"])
	_add_box(gate, Vector3(0.0, 5.95, 0.0), Vector3(9.4, 0.38, 0.65), mats["crimson"])
	var torii_cap := MeshInstance3D.new()
	torii_cap.mesh = build_curved_pagoda_roof(10.6, 1.75, 0.68, 0.45)
	torii_cap.material_override = mats["roof"]
	torii_cap.position = Vector3(0.0, 6.12, 0.0)
	gate.add_child(torii_cap)
	_add_box(gate, Vector3(0.0, 5.38, 0.0), Vector3(0.65, 0.85, 0.22), mats["gold"])
	_add_hanging_lantern(gate, Vector3(-2.1, 4.65, 0.28), mats["crimson"], mats["lantern_glow"], 0.35)
	_add_hanging_lantern(gate, Vector3( 2.1, 4.65, 0.28), mats["crimson"], mats["lantern_glow"], 0.35)

	# alone leveling x met1n2 Aether Gate Rune Obelisks flanking the Torii exit
	var aether_mat := _make_solid_mat(Color(0.24, 0.84, 1.0), 0.14, 0.20, 3.8)
	var monarch_mat := _make_solid_mat(Color(0.62, 0.24, 1.0), 0.18, 0.25, 3.2)
	for sx in [-1.0, 1.0]:
		var px: float = sx * 4.95
		_add_box(gate, Vector3(px, 0.45, 0.35), Vector3(1.15, 0.90, 1.15), mats["stone"], true)
		_add_cyl(gate, Vector3(px, 2.05, 0.35), 0.22, 0.36, 2.35, mats["stone"], 6, true)
		var crystal := PrismMesh.new()
		crystal.size = Vector3(0.46, 0.92, 0.46)
		var c_mi := MeshInstance3D.new()
		c_mi.mesh = crystal
		c_mi.material_override = aether_mat if sx < 0.0 else monarch_mat
		c_mi.position = Vector3(px, 3.85, 0.35)
		c_mi.rotation_degrees = Vector3(0.0, 35.0 * sx, 0.0)
		gate.add_child(c_mi)

		var ob_light := OmniLight3D.new()
		ob_light.light_color = Color(0.28, 0.84, 1.0) if sx < 0.0 else Color(0.68, 0.32, 1.0)
		ob_light.light_energy = 1.65
		ob_light.omni_range = 9.5
		ob_light.position = Vector3(px, 3.85, 0.35)
		gate.add_child(ob_light)

	var gate_lbl := Label3D.new()
	gate_lbl.text = "PORTALE DI CACCIA & MONOLITI  ▼"
	gate_lbl.font_size = 34
	gate_lbl.outline_size = 9
	gate_lbl.modulate = Color(0.32, 0.90, 1.0)
	gate_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	gate_lbl.position = Vector3(0.0, 7.6, 0.0)
	gate.add_child(gate_lbl)

static func build_south_bridge(parent: Node3D) -> void:
	# Arched Cobblestone Bridge crossing South Stream around (0, 36)
	var bridge := Node3D.new()
	bridge.name = "SouthStoneBridge"
	parent.add_child(bridge)

	var cobble_mat := _make_tex_mat("res://assets/textures/tex_cobble_albedo.png", "res://assets/textures/tex_cobble_normal.png", "res://assets/textures/tex_cobble_roughness.png", Vector3(1.6, 2.8, 1.6), Color(0.92, 0.88, 0.82), true, 0.04, 0.80)
	var crimson_mat := _make_solid_mat(Color(0.58, 0.11, 0.10), 0.44, 0.10)
	var gold_mat := _make_solid_mat(Color(0.90, 0.70, 0.22), 0.30, 0.85, 0.16)
	var lantern_mat := _make_solid_mat(Color(1.0, 0.48, 0.18), 0.3, 0.0, 2.6)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_w := 2.45
	var z_start := 29.0
	var z_end := 43.0
	var segs := 18
	var thick := 0.42

	# Arch deck top and side thickness
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var z := lerpf(z_start, z_end, t)
		var arch_y := sin(t * PI) * 1.48 + 0.06
		for sx in [-1.0, 1.0]:
			st.set_uv(Vector2(0.0 if sx < 0.0 else 1.0, t * 3.0))
			st.add_vertex(Vector3(sx * half_w, arch_y, z))
		for sx in [-1.0, 1.0]:
			st.set_uv(Vector2(0.0 if sx < 0.0 else 1.0, t * 3.0))
			st.add_vertex(Vector3(sx * half_w, arch_y - thick, z))

	for i in range(segs):
		var b0 := i * 4
		var b1 := (i + 1) * 4
		# Top walkable deck
		st.add_index(b0 + 0)
		st.add_index(b1 + 0)
		st.add_index(b1 + 1)
		st.add_index(b0 + 0)
		st.add_index(b1 + 1)
		st.add_index(b0 + 1)
		# Left cheek
		st.add_index(b0 + 2)
		st.add_index(b1 + 2)
		st.add_index(b1 + 0)
		st.add_index(b0 + 2)
		st.add_index(b1 + 0)
		st.add_index(b0 + 0)
		# Right cheek
		st.add_index(b0 + 1)
		st.add_index(b1 + 1)
		st.add_index(b1 + 3)
		st.add_index(b0 + 1)
		st.add_index(b1 + 3)
		st.add_index(b0 + 3)

	st.generate_normals()
	st.generate_tangents()
	var bridge_mesh := st.commit()

	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	bridge.add_child(sb)

	var mi := MeshInstance3D.new()
	mi.mesh = bridge_mesh
	mi.material_override = cobble_mat
	sb.add_child(mi)

	var cs := CollisionShape3D.new()
	cs.shape = bridge_mesh.create_trimesh_shape()
	sb.add_child(cs)

	# Bridge Stone Piers, Wooden Railings & Brass Lantern Finials
	for i in range(0, 7):
		var t := float(i) / 6.0
		var z := lerpf(z_start + 0.4, z_end - 0.4, t)
		var ay := sin(t * PI) * 1.48 + 0.06
		for sx in [-1.0, 1.0]:
			_add_box(bridge, Vector3(sx * (half_w - 0.14), ay + 0.48, z), Vector3(0.24, 0.96, 0.24), cobble_mat, true)
			if i == 0 or i == 3 or i == 6:
				_add_box(bridge, Vector3(sx * (half_w - 0.14), ay + 1.06, z), Vector3(0.28, 0.22, 0.28), lantern_mat)
				_add_cyl(bridge, Vector3(sx * (half_w - 0.14), ay + 1.24, z), 0.04, 0.18, 0.16, gold_mat, 6)
				if i == 3:
					var bl := OmniLight3D.new()
					bl.light_color = Color(1.0, 0.62, 0.28)
					bl.light_energy = 1.35
					bl.omni_range = 8.5
					bl.position = Vector3(sx * (half_w - 0.14), ay + 1.35, z)
					bridge.add_child(bl)
			if i == 1 or i == 5:
				_add_box(bridge, Vector3(sx * (half_w - 0.14), ay - 0.85, z), Vector3(0.42, 1.65, 0.55), cobble_mat)
		if i < 6:
			var t_next := float(i + 1) / 6.0
			var z_next := lerpf(z_start + 0.4, z_end - 0.4, t_next)
			var ay_next := sin(t_next * PI) * 1.48 + 0.06
			var mid_z := (z + z_next) * 0.5
			var mid_y := (ay + ay_next) * 0.5 + 0.72
			var dz := z_next - z
			var dy := ay_next - ay
			var pitch := rad_to_deg(atan2(dy, dz))
			var seg_len := sqrt(dz * dz + dy * dy)
			for sx in [-1.0, 1.0]:
				_add_box(bridge, Vector3(sx * (half_w - 0.14), mid_y, mid_z), Vector3(0.12, 0.10, seg_len), crimson_mat, false, Vector3(-pitch, 0.0, 0.0))
