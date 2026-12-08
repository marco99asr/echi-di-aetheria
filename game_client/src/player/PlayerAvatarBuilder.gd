extends RefCounted
class_name PlayerAvatarBuilder
# Sculpted met1n2-style Oriental Warrior 3D armor silhouette & SurfaceTool-forged Greatsword builder.

static func _make_mat(col: Color, metallic: float, roughness: float, emit_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metallic
	m.roughness = roughness
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_energy
	return m

static func _add_part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, node_name: String, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func _create_forged_blade_mesh() -> ArrayMesh:
	# Builds a beveled diamond cross-section broad greatsword blade (UV y: 0..1 from guard to tip)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Profile stations along Y: [y, half_width, half_thick]
	var stations := [
		[0.00, 0.095, 0.030],
		[0.18, 0.112, 0.032],
		[0.90, 0.092, 0.026],
		[1.38, 0.125, 0.024],
		[1.56, 0.068, 0.018],
		[1.82, 0.004, 0.004]
	]

	for i in range(stations.size() - 1):
		var y0 := float(stations[i][0])
		var w0 := float(stations[i][1])
		var t0 := float(stations[i][2])
		var y1 := float(stations[i + 1][0])
		var w1 := float(stations[i + 1][1])
		var t1 := float(stations[i + 1][2])
		var v0 := y0 / 1.82
		var v1 := y1 / 1.82

		var l0 := Vector3(-w0, y0, 0.0)
		var r0 := Vector3(w0, y0, 0.0)
		var f0 := Vector3(0.0, y0, -t0)
		var b0 := Vector3(0.0, y0, t0)

		var l1 := Vector3(-w1, y1, 0.0)
		var r1 := Vector3(w1, y1, 0.0)
		var f1 := Vector3(0.0, y1, -t1)
		var b1 := Vector3(0.0, y1, t1)

		var facets := [
			[l0, Vector2(0.0, v0), f0, Vector2(0.5, v0), f1, Vector2(0.5, v1), l1, Vector2(0.0, v1)],
			[f0, Vector2(0.5, v0), r0, Vector2(1.0, v0), r1, Vector2(1.0, v1), f1, Vector2(0.5, v1)],
			[r0, Vector2(1.0, v0), b0, Vector2(0.5, v0), b1, Vector2(0.5, v1), r1, Vector2(1.0, v1)],
			[b0, Vector2(0.5, v0), l0, Vector2(0.0, v0), l1, Vector2(0.0, v1), b1, Vector2(0.5, v1)]
		]
		for quad: Array in facets:
			st.set_uv(quad[1])
			st.add_vertex(quad[0])
			st.set_uv(quad[3])
			st.add_vertex(quad[2])
			st.set_uv(quad[5])
			st.add_vertex(quad[4])

			st.set_uv(quad[1])
			st.add_vertex(quad[0])
			st.set_uv(quad[5])
			st.add_vertex(quad[4])
			st.set_uv(quad[7])
			st.add_vertex(quad[6])

	st.generate_normals()
	st.generate_tangents()
	return st.commit()

static func build_warrior_rig(parent: Node3D) -> Dictionary:
	if not is_instance_valid(parent):
		return {}
	if parent.has_node("WarriorRig"):
		var old_rig := parent.get_node_or_null("WarriorRig") as Node3D
		if old_rig:
			old_rig.queue_free()

	var rig := Node3D.new()
	rig.name = "WarriorRig"
	parent.add_child(rig)

	var skin := _make_mat(Color(0.87, 0.70, 0.54), 0.0, 0.70)
	var black_steel := _make_mat(Color(0.14, 0.16, 0.21), 0.90, 0.26)
	var dark_plate := _make_mat(Color(0.09, 0.10, 0.13), 0.85, 0.34)
	var silver_steel := _make_mat(Color(0.76, 0.80, 0.86), 0.95, 0.18)
	var gold := _make_mat(Color(0.92, 0.72, 0.24), 0.92, 0.22, 0.35)
	var crimson := _make_mat(Color(0.56, 0.09, 0.10), 0.08, 0.82)
	var dark_hair := _make_mat(Color(0.07, 0.06, 0.06), 0.14, 0.58)
	var leather := _make_mat(Color(0.22, 0.13, 0.08), 0.15, 0.78)
	var blade_mat := _make_mat(Color(0.84, 0.89, 0.96), 0.96, 0.15, 0.30)

	# 1. Articulated Legs + Knee Cops + Plated Greaves + War Boots
	var leg_l := Node3D.new()
	leg_l.name = "LegL"
	leg_l.position = Vector3(-0.17, 0.88, 0.0)
	rig.add_child(leg_l)

	var leg_r := Node3D.new()
	leg_r.name = "LegR"
	leg_r.position = Vector3(0.17, 0.88, 0.0)
	rig.add_child(leg_r)

	for leg_pivot: Node3D in [leg_l, leg_r]:
		var thigh := CylinderMesh.new()
		thigh.top_radius = 0.135
		thigh.bottom_radius = 0.112
		thigh.height = 0.44
		_add_part(leg_pivot, thigh, crimson, Vector3(0.0, -0.22, 0.0), "Thigh")

		var knee := SphereMesh.new()
		knee.radius = 0.115
		knee.height = 0.16
		_add_part(leg_pivot, knee, gold, Vector3(0.0, -0.43, -0.04), "KneeGuard")

		var greave := CylinderMesh.new()
		greave.top_radius = 0.112
		greave.bottom_radius = 0.092
		greave.height = 0.42
		_add_part(leg_pivot, greave, black_steel, Vector3(0.0, -0.62, 0.0), "Greave")

		var boot := BoxMesh.new()
		boot.size = Vector3(0.18, 0.14, 0.30)
		_add_part(leg_pivot, boot, leather, Vector3(0.0, -0.82, -0.05), "Boot")
		var boot_toe := PrismMesh.new()
		boot_toe.size = Vector3(0.17, 0.12, 0.12)
		_add_part(leg_pivot, boot_toe, black_steel, Vector3(0.0, -0.83, -0.21), "BootToe", Vector3(-90.0, 0.0, 0.0))

	# 2. Tapered Heroic Cuirass, Dragon Pectoral Emblem, Lamellar Belt & Tassets
	var waist := CylinderMesh.new()
	waist.top_radius = 0.25
	waist.bottom_radius = 0.23
	waist.height = 0.32
	_add_part(rig, waist, dark_plate, Vector3(0.0, 1.06, 0.0), "Waistplate")

	var chest := CylinderMesh.new()
	chest.top_radius = 0.33
	chest.bottom_radius = 0.25
	chest.height = 0.44
	var ch_m := _add_part(rig, chest, black_steel, Vector3(0.0, 1.38, 0.0), "Cuirass")
	ch_m.scale = Vector3(1.05, 1.0, 0.68)

	var crest := BoxMesh.new()
	crest.size = Vector3(0.32, 0.34, 0.08)
	_add_part(rig, crest, gold, Vector3(0.0, 1.38, -0.19), "DragonCrest", Vector3(0.0, 0.0, 45.0))

	# alone leveling System Aether Core embedded in Dragon Crest
	var aether_cyan := _make_mat(Color(0.22, 0.86, 1.0), 0.10, 0.12, 4.2)
	var monarch_violet := _make_mat(Color(0.66, 0.28, 1.0), 0.10, 0.15, 3.6)
	var core_gem := SphereMesh.new()
	core_gem.radius = 0.055
	core_gem.height = 0.11
	_add_part(rig, core_gem, aether_cyan, Vector3(0.0, 1.38, -0.235), "AetherCoreGem")

	var belt := CylinderMesh.new()
	belt.top_radius = 0.27
	belt.bottom_radius = 0.28
	belt.height = 0.12
	var blt := _add_part(rig, belt, gold, Vector3(0.0, 0.94, 0.0), "Belt")
	blt.scale = Vector3(1.12, 1.0, 0.72)

	var tasset_front := BoxMesh.new()
	tasset_front.size = Vector3(0.32, 0.44, 0.06)
	_add_part(rig, tasset_front, crimson, Vector3(0.0, 0.72, -0.18), "TassetFront", Vector3(-10.0, 0.0, 0.0))

	var tasset_side := BoxMesh.new()
	tasset_side.size = Vector3(0.07, 0.40, 0.30)
	_add_part(rig, tasset_side, black_steel, Vector3(-0.31, 0.74, 0.0), "TassetLeft", Vector3(0.0, 0.0, 12.0))
	_add_part(rig, tasset_side, black_steel, Vector3( 0.31, 0.74, 0.0), "TassetRight", Vector3(0.0, 0.0, -12.0))

	# 3. Winged Layered Dragon Pauldrons
	for sx in [-1.0, 1.0]:
		var p_base := CylinderMesh.new()
		p_base.top_radius = 0.16
		p_base.bottom_radius = 0.22
		p_base.height = 0.24
		var pb := _add_part(rig, p_base, black_steel, Vector3(sx * 0.41, 1.48, 0.0), "PauldronBase", Vector3(0.0, 0.0, -sx * 36.0))
		pb.scale = Vector3(1.0, 1.0, 1.15)

		var p_wing := PrismMesh.new()
		p_wing.size = Vector3(0.22, 0.22, 0.38)
		_add_part(rig, p_wing, gold, Vector3(sx * 0.48, 1.59, 0.0), "PauldronWing", Vector3(0.0, 0.0, -sx * 42.0))

		var p_rune := BoxMesh.new()
		p_rune.size = Vector3(0.04, 0.16, 0.26)
		_add_part(rig, p_rune, monarch_violet, Vector3(sx * 0.46, 1.52, -0.02), "PauldronRuneGlow", Vector3(0.0, 0.0, -sx * 36.0))

	# 4. Head, Oriental Circlet Crest & Flowing Ponytail
	var neck := CylinderMesh.new()
	neck.top_radius = 0.09
	neck.bottom_radius = 0.11
	neck.height = 0.14
	_add_part(rig, neck, skin, Vector3(0.0, 1.62, 0.0), "Neck")

	var head := SphereMesh.new()
	head.radius = 0.195
	head.height = 0.42
	_add_part(rig, head, skin, Vector3(0.0, 1.77, 0.0), "Head")

	var hair_cap := SphereMesh.new()
	hair_cap.radius = 0.205
	hair_cap.height = 0.28
	_add_part(rig, hair_cap, dark_hair, Vector3(0.0, 1.85, 0.03), "HairCap")

	var topknot := CylinderMesh.new()
	topknot.top_radius = 0.045
	topknot.bottom_radius = 0.085
	topknot.height = 0.34
	_add_part(rig, topknot, dark_hair, Vector3(0.0, 1.98, 0.16), "Topknot", Vector3(-42.0, 0.0, 0.0))

	var headband := CylinderMesh.new()
	headband.top_radius = 0.21
	headband.bottom_radius = 0.21
	headband.height = 0.065
	_add_part(rig, headband, gold, Vector3(0.0, 1.83, 0.0), "Headband")

	var brow_gem := BoxMesh.new()
	brow_gem.size = Vector3(0.07, 0.09, 0.05)
	_add_part(rig, brow_gem, aether_cyan, Vector3(0.0, 1.85, -0.20), "BrowGem", Vector3(0.0, 0.0, 45.0))

	# Glowing alone leveling Hunter Eyes
	for sx in [-0.068, 0.068]:
		var eye := SphereMesh.new()
		eye.radius = 0.022
		eye.height = 0.044
		_add_part(rig, eye, aether_cyan, Vector3(sx, 1.78, -0.185), "HunterEye")

	# Equipable Oriental Iron War Helmet (toggled by apply_equipment_visuals)
	var helmet_group := Node3D.new()
	helmet_group.name = "HelmetGroup"
	helmet_group.visible = false
	rig.add_child(helmet_group)
	var helm_dome := SphereMesh.new()
	helm_dome.radius = 0.225
	helm_dome.height = 0.30
	_add_part(helmet_group, helm_dome, black_steel, Vector3(0.0, 1.86, 0.01), "HelmDome")
	var helm_brim := CylinderMesh.new()
	helm_brim.top_radius = 0.22
	helm_brim.bottom_radius = 0.28
	helm_brim.height = 0.09
	_add_part(helmet_group, helm_brim, gold, Vector3(0.0, 1.79, 0.02), "HelmBrim")
	var helm_plume := PrismMesh.new()
	helm_plume.size = Vector3(0.08, 0.28, 0.24)
	_add_part(helmet_group, helm_plume, crimson, Vector3(0.0, 2.04, 0.04), "HelmPlume", Vector3(-18.0, 0.0, 0.0))

	# 5. Double-Layered Flowing Crimson War Cape
	var cape := Node3D.new()
	cape.name = "CapePivot"
	cape.position = Vector3(0.0, 1.50, 0.18)
	rig.add_child(cape)
	var cape_mesh := BoxMesh.new()
	cape_mesh.size = Vector3(0.58, 1.12, 0.04)
	_add_part(cape, cape_mesh, crimson, Vector3(0.0, -0.54, 0.04), "CapeMesh", Vector3(9.0, 0.0, 0.0))
	var cape_trim := BoxMesh.new()
	cape_trim.size = Vector3(0.60, 0.10, 0.05)
	_add_part(cape, cape_trim, gold, Vector3(0.0, -1.06, 0.12), "CapeTrim", Vector3(9.0, 0.0, 0.0))

	# 6. Articulated Arms + SurfaceTool-Forged Oriental Greatsword
	var arm_l := Node3D.new()
	arm_l.name = "ArmL"
	arm_l.position = Vector3(-0.39, 1.44, 0.0)
	rig.add_child(arm_l)

	var arm_r := Node3D.new()
	arm_r.name = "ArmR"
	arm_r.position = Vector3(0.39, 1.44, 0.0)
	rig.add_child(arm_r)

	# Equipable Pentagonal Dragon Shield on Left Forearm
	var shield_group := Node3D.new()
	shield_group.name = "ShieldGroup"
	shield_group.position = Vector3(-0.14, -0.36, -0.06)
	shield_group.rotation_degrees = Vector3(0.0, -18.0, 8.0)
	shield_group.visible = false
	arm_l.add_child(shield_group)
	var sh_body := BoxMesh.new()
	sh_body.size = Vector3(0.07, 0.64, 0.48)
	_add_part(shield_group, sh_body, black_steel, Vector3.ZERO, "ShieldPlate")
	var sh_rim := BoxMesh.new()
	sh_rim.size = Vector3(0.09, 0.56, 0.40)
	_add_part(shield_group, sh_rim, gold, Vector3(-0.015, 0.0, 0.0), "ShieldTrim")
	var sh_core := SphereMesh.new()
	sh_core.radius = 0.085
	sh_core.height = 0.17
	_add_part(shield_group, sh_core, aether_cyan, Vector3(-0.05, 0.02, 0.0), "ShieldCore")

	for arm_pivot: Node3D in [arm_l, arm_r]:
		var sleeve := CylinderMesh.new()
		sleeve.top_radius = 0.095
		sleeve.bottom_radius = 0.082
		sleeve.height = 0.48
		_add_part(arm_pivot, sleeve, black_steel, Vector3(0.0, -0.24, 0.0), "Arm")

		var vambrace := CylinderMesh.new()
		vambrace.top_radius = 0.095
		vambrace.bottom_radius = 0.085
		vambrace.height = 0.22
		_add_part(arm_pivot, vambrace, gold, Vector3(0.0, -0.45, 0.0), "Gauntlet")

	var weapon_pivot := Node3D.new()
	weapon_pivot.name = "GreatswordPivot"
	weapon_pivot.position = Vector3(0.04, -0.52, -0.10)
	weapon_pivot.rotation_degrees = Vector3(-32.0, 0.0, -8.0)
	arm_r.add_child(weapon_pivot)

	var grip := CylinderMesh.new()
	grip.top_radius = 0.036
	grip.bottom_radius = 0.036
	grip.height = 0.44
	_add_part(weapon_pivot, grip, leather, Vector3(0.0, -0.14, 0.0), "Grip")

	var pommel := SphereMesh.new()
	pommel.radius = 0.068
	pommel.height = 0.14
	_add_part(weapon_pivot, pommel, gold, Vector3(0.0, -0.37, 0.0), "Pommel")

	# Winged Dragon Crossguard
	var guard := BoxMesh.new()
	guard.size = Vector3(0.46, 0.09, 0.11)
	_add_part(weapon_pivot, guard, gold, Vector3(0.0, 0.09, 0.0), "Crossguard")
	for sx in [-1.0, 1.0]:
		var wing := PrismMesh.new()
		wing.size = Vector3(0.16, 0.16, 0.08)
		_add_part(weapon_pivot, wing, gold, Vector3(sx * 0.25, 0.15, 0.0), "GuardWing", Vector3(0.0, 0.0, -sx * 32.0))

	# Sculpted Forged Beveled Blade + Central Fuller Spine
	var blade_mesh := _add_part(weapon_pivot, _create_forged_blade_mesh(), blade_mat, Vector3(0.0, 0.11, 0.0), "BladeMain")

	var spine := BoxMesh.new()
	spine.size = Vector3(0.045, 1.24, 0.065)
	_add_part(weapon_pivot, spine, silver_steel, Vector3(0.0, 0.80, 0.0), "BladeSpine")

	var tip := PrismMesh.new()
	tip.size = Vector3(0.11, 0.22, 0.04)
	var blade_tip := _add_part(weapon_pivot, tip, blade_mat, Vector3(0.0, 1.84, 0.0), "BladeTip")

	# Sparks emitter activated at weapon upgrade +9
	var sparks := GPUParticles3D.new()
	sparks.name = "BladeSparks"
	sparks.amount = 28
	sparks.lifetime = 0.85
	sparks.emitting = false
	sparks.position = Vector3(0.0, 0.98, 0.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.09, 0.78, 0.06)
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 36.0
	pm.initial_velocity_min = 0.45
	pm.initial_velocity_max = 1.25
	pm.gravity = Vector3(0.0, 0.30, 0.0)
	sparks.process_material = pm
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.032
	spark_mesh.height = 0.064
	spark_mesh.material = _make_mat(Color(1.0, 0.80, 0.25), 0.2, 0.2, 4.2)
	sparks.draw_pass_1 = spark_mesh
	weapon_pivot.add_child(sparks)

	return {
		"rig": rig,
		"leg_l": leg_l,
		"leg_r": leg_r,
		"arm_l": arm_l,
		"arm_r": arm_r,
		"cape": cape,
		"helmet_group": helmet_group,
		"shield_group": shield_group,
		"weapon_pivot": weapon_pivot,
		"blade_mesh": blade_mesh,
		"blade_tip": blade_tip,
		"blade_mat": blade_mat,
		"blade_sparks": sparks,
		"spark_mesh": spark_mesh
	}

static func apply_equipment_visuals(rig_refs: Dictionary, weapon_id: String, weapon_upg: int, armor_id: String, helmet_id: String, shield_id: String, weapon_shader_mat: ShaderMaterial = null) -> void:
	var rig := rig_refs.get("rig") as Node3D
	if not is_instance_valid(rig):
		return

	# 1. Helmet & Shield visibility
	var helm := rig_refs.get("helmet_group") as Node3D
	if is_instance_valid(helm):
		helm.visible = (helmet_id != "")
	var shield := rig_refs.get("shield_group") as Node3D
	if is_instance_valid(shield):
		shield.visible = (shield_id != "")

	# 2. Armor Tier visual transformation (Black Steel Plate vs Monk Martial Tunic)
	var is_black_steel := (armor_id == "armor_black_steel")
	var cuirass := rig.get_node_or_null("Cuirass") as MeshInstance3D
	if is_instance_valid(cuirass):
		cuirass.material_override = _make_mat(
			Color(0.08, 0.10, 0.15) if is_black_steel else Color(0.22, 0.18, 0.16),
			0.94 if is_black_steel else 0.35,
			0.20 if is_black_steel else 0.68
		)
	var core_gem := rig.get_node_or_null("AetherCoreGem") as Node3D
	if is_instance_valid(core_gem):
		core_gem.visible = is_black_steel or weapon_upg >= 7

	# 3. Weapon silhouette & color by equipped weapon_id
	var wp := rig_refs.get("weapon_pivot") as Node3D
	var base_col := Color(0.84, 0.89, 0.96, 1.0)
	if is_instance_valid(wp):
		match weapon_id:
			"greatsword_crescent":
				wp.scale = Vector3(1.22, 1.24, 1.15)
				base_col = Color(0.92, 0.86, 0.72, 1.0)
			"blade_runic_sura":
				wp.scale = Vector3(0.95, 1.14, 1.05)
				base_col = Color(0.56, 0.34, 0.96, 1.0)
			"daggers_shadow":
				wp.scale = Vector3(0.68, 0.56, 0.85)
				base_col = Color(0.24, 0.78, 0.98, 1.0)
			"fan_jade":
				wp.scale = Vector3(2.10, 0.48, 0.55)
				base_col = Color(0.28, 0.90, 0.62, 1.0)
			"sword_broad":
				wp.scale = Vector3(1.08, 1.04, 1.05)
				base_col = Color(0.86, 0.90, 0.96, 1.0)
			_:
				wp.scale = Vector3(0.88, 0.92, 0.92)
				base_col = Color(0.76, 0.80, 0.86, 1.0)

	if weapon_shader_mat:
		weapon_shader_mat.set_shader_parameter("base_color", base_col)
		weapon_shader_mat.set_shader_parameter("upgrade_level", weapon_upg)

	# 4. Upgrade aura sparks (+7 Cyan, +8 Monarch Violet, +9 Sovereign Gold)
	var sparks := rig_refs.get("blade_sparks") as GPUParticles3D
	var spark_mesh := rig_refs.get("spark_mesh") as SphereMesh
	if is_instance_valid(sparks):
		sparks.emitting = (weapon_upg >= 7)
		if is_instance_valid(spark_mesh):
			var scol := Color(1.0, 0.82, 0.24) if weapon_upg >= 9 else (Color(0.72, 0.32, 1.0) if weapon_upg == 8 else Color(0.24, 0.86, 1.0))
			spark_mesh.material = _make_mat(scol, 0.2, 0.2, 4.6)
