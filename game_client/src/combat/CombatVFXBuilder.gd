extends RefCounted
class_name CombatVFXBuilder
# AAA Action-RPG 3D Combat VFX using SurfaceTool crescent ribbons,
# slash_ribbon.gdshader, cyclone shockwaves, buff rune pillars, and hit sparks.

static func _create_crescent_mesh(inner_r: float, outer_r: float, sweep_deg: float = 155.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 18
	var half_rad := deg_to_rad(sweep_deg * 0.5)

	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var ang := lerpf(-half_rad, half_rad, t)
		var profile := sin(t * PI)
		var r_in := lerpf(outer_r * 0.92, inner_r, profile)
		var c := cos(ang)
		var s := sin(ang)
		var p_in := Vector3(s * r_in, 0.0, -c * r_in)
		var p_out := Vector3(s * outer_r, 0.0, -c * outer_r)

		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(t, 0.0))
		st.add_vertex(p_in)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(t, 1.0))
		st.add_vertex(p_out)

	for i in range(segs):
		var b := i * 2
		st.add_index(b + 0)
		st.add_index(b + 2)
		st.add_index(b + 3)
		st.add_index(b + 0)
		st.add_index(b + 3)
		st.add_index(b + 1)

	return st.commit()

static func spawn_slash_ribbon(parent_node: Node3D, col: Color, radius: float, tilt_deg: Vector3 = Vector3.ZERO, flip: bool = false) -> void:
	if not is_instance_valid(parent_node):
		return
	var slash := MeshInstance3D.new()
	slash.mesh = _create_crescent_mesh(radius * 0.48, radius, 165.0)
	slash.position = Vector3(0.0, 1.15, -0.25)
	slash.rotation_degrees = tilt_deg
	if flip:
		slash.scale.x = -1.0

	var shader := load("res://assets/shaders/slash_ribbon.gdshader") as Shader
	var smat: ShaderMaterial = null
	if shader:
		smat = ShaderMaterial.new()
		smat.shader = shader
		smat.set_shader_parameter("slash_color", col)
		smat.set_shader_parameter("core_color", Color(1.0, 0.97, 0.88))
		smat.set_shader_parameter("progress", 0.2)
		smat.set_shader_parameter("alpha_fade", 1.0)
		slash.material_override = smat

	parent_node.add_child(slash)

	var tw := slash.create_tween()
	tw.set_parallel(true)
	var sweep_dir := -1.15 if flip else 1.15
	tw.tween_property(slash, "rotation:y", slash.rotation.y + sweep_dir, 0.22).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(slash, "scale", Vector3(slash.scale.x * 1.18, 1.18, 1.18), 0.22)
	if smat:
		tw.tween_method(func(val: float) -> void: smat.set_shader_parameter("progress", val), 0.15, 1.0, 0.18)
		tw.tween_method(func(val: float) -> void: smat.set_shader_parameter("alpha_fade", val), 1.0, 0.0, 0.22)
	tw.chain().tween_callback(slash.queue_free)

static func spawn_whirlwind_vfx(parent_node: Node3D, col: Color, radius: float) -> void:
	if not is_instance_valid(parent_node):
		return
	# Dual counter-pitched wide 330-degree spinning blades + rising shock ring
	for idx in range(2):
		var cyc := MeshInstance3D.new()
		cyc.mesh = _create_crescent_mesh(radius * 0.35, radius * 0.95, 320.0)
		cyc.position = Vector3(0.0, 0.75 + float(idx) * 0.55, 0.0)
		cyc.rotation_degrees = Vector3(-10.0 + float(idx) * 20.0, float(idx) * 140.0, float(idx) * 14.0)
		var shader := load("res://assets/shaders/slash_ribbon.gdshader") as Shader
		var smat: ShaderMaterial = null
		if shader:
			smat = ShaderMaterial.new()
			smat.shader = shader
			smat.set_shader_parameter("slash_color", col)
			smat.set_shader_parameter("core_color", Color(0.90, 0.98, 1.0))
			smat.set_shader_parameter("progress", 0.9)
			smat.set_shader_parameter("alpha_fade", 1.0)
			cyc.material_override = smat
		parent_node.add_child(cyc)

		var tw := cyc.create_tween()
		tw.set_parallel(true)
		tw.tween_property(cyc, "rotation:y", cyc.rotation.y + TAU * 1.4, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(cyc, "scale", Vector3.ONE * 1.25, 0.42)
		if smat:
			tw.tween_method(func(v: float) -> void: smat.set_shader_parameter("alpha_fade", v), 1.0, 0.0, 0.42)
		tw.chain().tween_callback(cyc.queue_free)

	# Expanding alone leveling ground shockwave ring
	var shock := MeshInstance3D.new()
	shock.mesh = _create_crescent_mesh(radius * 0.65, radius * 1.05, 358.0)
	shock.position = Vector3(0.0, 0.08, 0.0)
	shock.scale = Vector3.ONE * 0.35
	var smat2 := StandardMaterial3D.new()
	smat2.albedo_color = Color(col.r, col.g, col.b, 0.85)
	smat2.emission_enabled = true
	smat2.emission = col.lerp(Color(0.62, 0.24, 1.0), 0.45)
	smat2.emission_energy_multiplier = 4.2
	smat2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat2.cull_mode = BaseMaterial3D.CULL_DISABLED
	shock.material_override = smat2
	parent_node.add_child(shock)
	var stw := shock.create_tween()
	stw.set_parallel(true)
	stw.tween_property(shock, "scale", Vector3.ONE * 1.38, 0.36).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	stw.tween_property(smat2, "albedo_color:a", 0.0, 0.36)
	stw.chain().tween_callback(shock.queue_free)

static func spawn_buff_aura_vfx(parent_node: Node3D, col: Color) -> void:
	if not is_instance_valid(parent_node):
		return
	var pillar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.85
	cm.bottom_radius = 1.05
	cm.height = 2.6
	cm.radial_segments = 16
	pillar.mesh = cm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(col.r, col.g, col.b, 0.55)
	pmat.emission_enabled = true
	pmat.emission = col
	pmat.emission_energy_multiplier = 3.2
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pillar.material_override = pmat
	pillar.position = Vector3(0.0, 1.25, 0.0)
	parent_node.add_child(pillar)

	var ring := MeshInstance3D.new()
	ring.mesh = _create_crescent_mesh(0.95, 1.45, 355.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(col.r, col.g, col.b, 0.92)
	rmat.emission_enabled = true
	rmat.emission = col
	rmat.emission_energy_multiplier = 3.5
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = rmat
	ring.position = Vector3(0.0, 0.14, 0.0)
	parent_node.add_child(ring)

	var tw := pillar.create_tween()
	tw.set_parallel(true)
	tw.tween_property(pillar, "scale", Vector3(1.45, 1.25, 1.45), 0.55)
	tw.tween_property(pmat, "albedo_color:a", 0.0, 0.55)
	tw.tween_property(ring, "rotation:y", TAU, 0.55)
	tw.tween_property(ring, "scale", Vector3.ONE * 1.65, 0.55)
	tw.tween_property(rmat, "albedo_color:a", 0.0, 0.55)
	tw.chain().tween_callback(pillar.queue_free)
	tw.chain().tween_callback(ring.queue_free)

static func spawn_hit_sparks(scene_root: Node, world_pos: Vector3, col: Color) -> void:
	if not is_instance_valid(scene_root):
		return
	var sp := GPUParticles3D.new()
	sp.amount = 14
	sp.lifetime = 0.28
	sp.one_shot = true
	sp.explosiveness = 0.95
	sp.position = world_pos
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 180.0
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 6.2
	pm.gravity = Vector3(0.0, -9.8, 0.0)
	sp.process_material = pm

	var sm := SphereMesh.new()
	sm.radius = 0.036
	sm.height = 0.072
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 4.2
	sm.material = mat
	sp.draw_pass_1 = sm
	scene_root.add_child(sp)
	sp.emitting = true

	# Crisp impact energy ring flash
	var flash := MeshInstance3D.new()
	flash.mesh = _create_crescent_mesh(0.08, 0.38, 355.0)
	flash.position = world_pos
	flash.rotation_degrees = Vector3(randf_range(-50.0, 50.0), randf_range(0.0, 360.0), randf_range(-50.0, 50.0))
	flash.scale = Vector3.ONE * 0.3
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(col.r, col.g, col.b, 0.9)
	fmat.emission_enabled = true
	fmat.emission = col.lightened(0.25)
	fmat.emission_energy_multiplier = 5.0
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	flash.material_override = fmat
	scene_root.add_child(flash)
	var ftw := flash.create_tween()
	ftw.set_parallel(true)
	ftw.tween_property(flash, "scale", Vector3.ONE * 1.45, 0.16).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	ftw.tween_property(fmat, "albedo_color:a", 0.0, 0.16)
	ftw.chain().tween_callback(flash.queue_free)

	var tw := sp.create_tween()
	tw.tween_interval(0.55)
	tw.tween_callback(sp.queue_free)

static func spawn_arise_extraction_vfx(scene_root: Node, world_pos: Vector3) -> void:
	# alone leveling "ARISE" Shadow Extraction VFX: dark violet shadow pillar + cyan-violet rune circle + rising wisps.
	if not is_instance_valid(scene_root):
		return
	var root := Node3D.new()
	root.position = world_pos
	scene_root.add_child(root)

	var col_v := Color(0.54, 0.14, 1.0, 0.78)
	var col_c := Color(0.22, 0.86, 1.0, 0.92)

	var pillar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 1.35
	cm.height = 4.2
	cm.radial_segments = 18
	pillar.mesh = cm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.06, 0.02, 0.14, 0.80)
	pmat.emission_enabled = true
	pmat.emission = col_v
	pmat.emission_energy_multiplier = 4.4
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pillar.material_override = pmat
	pillar.position = Vector3(0.0, 2.0, 0.0)
	root.add_child(pillar)

	var rune_ring := MeshInstance3D.new()
	rune_ring.mesh = _create_crescent_mesh(1.15, 1.85, 356.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = col_c
	rmat.emission_enabled = true
	rmat.emission = col_c
	rmat.emission_energy_multiplier = 4.5
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rune_ring.material_override = rmat
	rune_ring.position = Vector3(0.0, 0.12, 0.0)
	root.add_child(rune_ring)

	var lbl := Label3D.new()
	lbl.text = "« RIALZATI »"
	lbl.font_size = 48
	lbl.outline_size = 12
	lbl.modulate = Color(0.76, 0.48, 1.0)
	lbl.outline_modulate = Color(0.06, 0.02, 0.14)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0.0, 2.8, 0.0)
	root.add_child(lbl)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(pillar, "scale", Vector3(1.5, 1.35, 1.5), 1.15).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(pmat, "albedo_color:a", 0.0, 1.15)
	tw.tween_property(rune_ring, "rotation:y", TAU * 1.5, 1.15)
	tw.tween_property(rune_ring, "scale", Vector3.ONE * 1.6, 1.15)
	tw.tween_property(rmat, "albedo_color:a", 0.0, 1.15)
	tw.tween_property(lbl, "position:y", 4.1, 1.15)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.85).set_delay(0.30)
	tw.chain().tween_callback(root.queue_free)

static func build_shadow_soldier_visual(parent: Node3D, rank: String = "E") -> Node3D:
	# Animated smoky-obsidian Shadow Monarch summon visual (bound to owner, max 1-3, Contract §3.3).
	if not is_instance_valid(parent):
		return null
	var rig := ShadowSoldierVisualRig.new()
	rig.name = "ShadowSoldier_%s" % rank
	parent.add_child(rig)

	var rank_col := MetinUITheme.rank_color(rank)
	var shadow_mat := StandardMaterial3D.new()
	shadow_mat.albedo_color = Color(0.04, 0.02, 0.09, 0.86)
	shadow_mat.emission_enabled = true
	shadow_mat.emission = Color(0.46, 0.16, 0.96).lerp(rank_col, 0.25)
	shadow_mat.emission_energy_multiplier = 1.8
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.24, 0.88, 1.0)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.24, 0.88, 1.0)
	eye_mat.emission_energy_multiplier = 5.2

	var body_pivot := Node3D.new()
	body_pivot.name = "BodyPivot"
	body_pivot.position = Vector3(0.0, 0.88, 0.0)
	rig.add_child(body_pivot)

	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.28
	cap.height = 1.32
	body.mesh = cap
	body.material_override = shadow_mat
	body_pivot.add_child(body)

	# Horned shadow helm crest
	var crest := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.32, 0.34, 0.28)
	crest.mesh = pm
	crest.material_override = shadow_mat
	crest.position = Vector3(0.0, 0.68, 0.02)
	body_pivot.add_child(crest)

	for sx in [-0.08, 0.08]:
		var eye := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.034
		sm.height = 0.068
		eye.mesh = sm
		eye.material_override = eye_mat
		eye.position = Vector3(sx, 0.48, -0.22)
		body_pivot.add_child(eye)

	# Flowing shadow cloak behind body
	var cloak := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.52, 0.92, 0.06)
	cloak.mesh = cm
	cloak.material_override = shadow_mat
	cloak.position = Vector3(0.0, -0.05, 0.24)
	body_pivot.add_child(cloak)

	# Rotating ground shadow aura ring
	var ring := MeshInstance3D.new()
	ring.mesh = _create_crescent_mesh(0.36, 0.56, 340.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(rank_col.r, rank_col.g, rank_col.b, 0.72)
	rmat.emission_enabled = true
	rmat.emission = Color(0.54, 0.18, 1.0).lerp(rank_col, 0.4)
	rmat.emission_energy_multiplier = 3.2
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = rmat
	ring.position = Vector3(0.0, 0.06, 0.0)
	rig.add_child(ring)

	rig.setup_parts(body_pivot, cloak, ring)
	return rig
