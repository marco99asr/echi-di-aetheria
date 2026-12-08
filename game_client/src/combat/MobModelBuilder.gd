extends RefCounted
class_name MobModelBuilder
# Builds distinct articulated 3D silhouettes for each enemy archetype in mobs.json:
# - wild_dog / hungry_wolf: sculpted quadruped hound/wolf with snout, ears, bushy tail & 4 legs
# - alpha_boar: tusked wild boar with ridged mane crest, snout, curved ivory tusks & 4 legs
# - orc_raider: looming horned bipedal orc warrior with steel armor & forged cleaver battleaxe

static func _make_mat(col: Color, rough: float = 0.74, metallic: float = 0.0, emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metallic
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit
	return m

static func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func build_mob_model(mob_id: String, root: Node3D, base_tint: Color) -> Dictionary:
	var fur_mat := _make_mat(base_tint, 0.80)
	var belly_mat := _make_mat(base_tint.lightened(0.22), 0.84)
	var dark_mat := _make_mat(base_tint.darkened(0.42), 0.86)
	var steel_mat := _make_mat(Color(0.32, 0.34, 0.38), 0.36, 0.88)
	var ivory_mat := _make_mat(Color(0.95, 0.90, 0.74), 0.42, 0.05)
	var eye_mat := _make_mat(Color(1.0, 0.24, 0.12), 0.2, 0.0, 3.0)

	var legs: Array[Node3D] = []
	var tail_pivot: Node3D = null
	var weapon_arm: Node3D = null
	var is_biped := false

	if mob_id == "bandit_recruit":
		# Distinct Oriental Shadow Bandit silhouette: hooded assassin cloak, red mask, bronze pauldron, curved scimitar
		is_biped = true
		var cloak_mat := _make_mat(Color(0.14, 0.12, 0.20), 0.78, 0.10)
		var scarf_mat := _make_mat(Color(0.72, 0.12, 0.14), 0.72)
		var bronze_mat := _make_mat(Color(0.78, 0.56, 0.22), 0.30, 0.85)
		var blade_mat := _make_mat(Color(0.84, 0.88, 0.94), 0.18, 0.95, 0.35)
		for sx in [-0.16, 0.16]:
			var lp := Node3D.new()
			lp.position = Vector3(sx, 0.74, 0.0)
			root.add_child(lp)
			var th := CylinderMesh.new()
			th.top_radius = 0.10
			th.bottom_radius = 0.085
			th.height = 0.72
			_add_mesh(lp, th, cloak_mat, Vector3(0.0, -0.36, 0.0))
			var boot := BoxMesh.new()
			boot.size = Vector3(0.16, 0.14, 0.26)
			_add_mesh(lp, boot, dark_mat, Vector3(0.0, -0.68, -0.04))
			legs.append(lp)

		var chest := CylinderMesh.new()
		chest.top_radius = 0.26
		chest.bottom_radius = 0.20
		chest.height = 0.68
		_add_mesh(root, chest, cloak_mat, Vector3(0.0, 1.08, 0.0))
		var sash := BoxMesh.new()
		sash.size = Vector3(0.46, 0.12, 0.32)
		_add_mesh(root, sash, scarf_mat, Vector3(0.0, 0.78, 0.0))
		var pauldron := SphereMesh.new()
		pauldron.radius = 0.15
		pauldron.height = 0.18
		_add_mesh(root, pauldron, bronze_mat, Vector3(-0.32, 1.34, 0.0))

		# Hooded Masked Head + Glowing Crimson Eyes
		var head := SphereMesh.new()
		head.radius = 0.16
		head.height = 0.32
		_add_mesh(root, head, cloak_mat, Vector3(0.0, 1.56, -0.02))
		var mask := BoxMesh.new()
		mask.size = Vector3(0.24, 0.14, 0.16)
		_add_mesh(root, mask, scarf_mat, Vector3(0.0, 1.50, -0.10))
		var hood := PrismMesh.new()
		hood.size = Vector3(0.36, 0.24, 0.38)
		_add_mesh(root, hood, cloak_mat, Vector3(0.0, 1.72, 0.02))
		for sx in [-0.055, 0.055]:
			var eye := SphereMesh.new()
			eye.radius = 0.024
			eye.height = 0.048
			_add_mesh(root, eye, eye_mat, Vector3(sx, 1.58, -0.17))

		var arm_l := Node3D.new()
		arm_l.position = Vector3(-0.32, 1.32, 0.0)
		root.add_child(arm_l)
		var am := CylinderMesh.new()
		am.top_radius = 0.075
		am.bottom_radius = 0.06
		am.height = 0.52
		_add_mesh(arm_l, am, cloak_mat, Vector3(0.0, -0.25, 0.0))

		weapon_arm = Node3D.new()
		weapon_arm.position = Vector3(0.32, 1.32, 0.0)
		root.add_child(weapon_arm)
		_add_mesh(weapon_arm, am, cloak_mat, Vector3(0.0, -0.25, 0.0))
		var scimitar := BoxMesh.new()
		scimitar.size = Vector3(0.04, 0.92, 0.11)
		_add_mesh(weapon_arm, scimitar, blade_mat, Vector3(0.02, -0.42, -0.44), Vector3(-62.0, 0.0, 0.0))
		var guard := BoxMesh.new()
		guard.size = Vector3(0.18, 0.05, 0.10)
		_add_mesh(weapon_arm, guard, bronze_mat, Vector3(0.02, -0.44, -0.14), Vector3(-62.0, 0.0, 0.0))

	elif mob_id == "orc_raider":
		is_biped = true
		var armor_mat := _make_mat(Color(0.24, 0.16, 0.12), 0.68, 0.25)
		# Articulated Legs
		for sx in [-0.20, 0.20]:
			var lp := Node3D.new()
			lp.position = Vector3(sx, 0.78, 0.0)
			root.add_child(lp)
			var th := CylinderMesh.new()
			th.top_radius = 0.14
			th.bottom_radius = 0.11
			th.height = 0.76
			_add_mesh(lp, th, dark_mat, Vector3(0.0, -0.38, 0.0))
			var boot := BoxMesh.new()
			boot.size = Vector3(0.20, 0.16, 0.32)
			_add_mesh(lp, boot, steel_mat, Vector3(0.0, -0.70, -0.05))
			legs.append(lp)

		# Heavy Muscular Orc Torso + Iron Shoulder Pauldron
		var chest := CylinderMesh.new()
		chest.top_radius = 0.38
		chest.bottom_radius = 0.28
		chest.height = 0.78
		var c_mi := _add_mesh(root, chest, fur_mat, Vector3(0.0, 1.18, 0.0))
		c_mi.scale = Vector3(1.12, 1.0, 0.78)

		var harness := BoxMesh.new()
		harness.size = Vector3(0.64, 0.48, 0.46)
		_add_mesh(root, harness, armor_mat, Vector3(0.0, 1.12, 0.0))

		var pauldron := SphereMesh.new()
		pauldron.radius = 0.24
		pauldron.height = 0.30
		_add_mesh(root, pauldron, steel_mat, Vector3(-0.44, 1.48, 0.0))

		# Horned Orc Skull/Helmet + Tusks
		var head := BoxMesh.new()
		head.size = Vector3(0.32, 0.34, 0.34)
		_add_mesh(root, head, fur_mat, Vector3(0.0, 1.72, -0.05))
		var helm := CylinderMesh.new()
		helm.top_radius = 0.16
		helm.bottom_radius = 0.24
		helm.height = 0.22
		_add_mesh(root, helm, steel_mat, Vector3(0.0, 1.86, -0.05))
		for sx in [-1.0, 1.0]:
			var horn := PrismMesh.new()
			horn.size = Vector3(0.08, 0.28, 0.08)
			_add_mesh(root, horn, ivory_mat, Vector3(sx * 0.22, 1.98, -0.04), Vector3(12.0, 0.0, -sx * 38.0))
			var eye := SphereMesh.new()
			eye.radius = 0.04
			eye.height = 0.08
			_add_mesh(root, eye, eye_mat, Vector3(sx * 0.09, 1.74, -0.22))

		# Left Arm & Right Weapon Arm holding Carved War Cleaver
		var arm_l := Node3D.new()
		arm_l.position = Vector3(-0.44, 1.42, 0.0)
		root.add_child(arm_l)
		var am_l := CylinderMesh.new()
		am_l.top_radius = 0.11
		am_l.bottom_radius = 0.09
		am_l.height = 0.58
		_add_mesh(arm_l, am_l, fur_mat, Vector3(0.0, -0.28, 0.0))

		weapon_arm = Node3D.new()
		weapon_arm.position = Vector3(0.44, 1.42, 0.0)
		root.add_child(weapon_arm)
		_add_mesh(weapon_arm, am_l, fur_mat, Vector3(0.0, -0.28, 0.0))
		var haft := CylinderMesh.new()
		haft.top_radius = 0.035
		haft.bottom_radius = 0.035
		haft.height = 1.25
		_add_mesh(weapon_arm, haft, armor_mat, Vector3(0.04, -0.45, -0.35), Vector3(-68.0, 0.0, 0.0))
		var axe_head := PrismMesh.new()
		axe_head.size = Vector3(0.08, 0.44, 0.34)
		_add_mesh(weapon_arm, axe_head, steel_mat, Vector3(0.04, -0.32, -0.92), Vector3(-18.0, 0.0, 90.0))

	elif mob_id == "alpha_boar" or mob_id == "thorn_boar" or mob_id == "corrupted_stag":
		# Heavy Barrel Boar Body + Dorsal Bristle Crest + Curved Tusks + 4 Legs
		var torso := CylinderMesh.new()
		torso.top_radius = 0.36
		torso.bottom_radius = 0.40
		torso.height = 1.18
		_add_mesh(root, torso, fur_mat, Vector3(0.0, 0.58, 0.05), Vector3(84.0, 0.0, 0.0))

		var crest := BoxMesh.new()
		crest.size = Vector3(0.14, 0.24, 1.05)
		_add_mesh(root, crest, dark_mat, Vector3(0.0, 0.94, 0.08), Vector3(-8.0, 0.0, 0.0))

		# alone leveling corrupted Aether dorsal crystal spines on Thorn Boar
		if mob_id == "thorn_boar":
			var spine_mat := _make_mat(Color(0.76, 0.24, 1.0), 0.18, 0.15, 3.4)
			for iz in [-0.30, 0.0, 0.30]:
				var sp := PrismMesh.new()
				sp.size = Vector3(0.10, 0.32, 0.14)
				_add_mesh(root, sp, spine_mat, Vector3(0.0, 1.08, iz), Vector3(-16.0, 0.0, 0.0))

		var head := SphereMesh.new()
		head.radius = 0.30
		head.height = 0.56
		_add_mesh(root, head, fur_mat, Vector3(0.0, 0.62, -0.58))

		var snout := CylinderMesh.new()
		snout.top_radius = 0.14
		snout.bottom_radius = 0.18
		snout.height = 0.28
		_add_mesh(root, snout, belly_mat, Vector3(0.0, 0.54, -0.84), Vector3(90.0, 0.0, 0.0))

		for sx in [-1.0, 1.0]:
			var tusk := PrismMesh.new()
			tusk.size = Vector3(0.07, 0.26, 0.07)
			_add_mesh(root, tusk, ivory_mat, Vector3(sx * 0.14, 0.58, -0.88), Vector3(-28.0, 0.0, -sx * 24.0))
			var eye := SphereMesh.new()
			eye.radius = 0.045
			eye.height = 0.09
			_add_mesh(root, eye, eye_mat, Vector3(sx * 0.15, 0.72, -0.74))

		for lpos: Vector3 in [
			Vector3(-0.22, 0.44, -0.35), Vector3(0.22, 0.44, -0.35),
			Vector3(-0.22, 0.44,  0.38), Vector3(0.22, 0.44,  0.38)
		]:
			var lp := Node3D.new()
			lp.position = lpos
			root.add_child(lp)
			var leg_m := CylinderMesh.new()
			leg_m.top_radius = 0.10
			leg_m.bottom_radius = 0.07
			leg_m.height = 0.44
			_add_mesh(lp, leg_m, dark_mat, Vector3(0.0, -0.22, 0.0))
			legs.append(lp)

	elif mob_id == "lake_wisp":
		# Floating spectral ember-orb with trailing tail cone
		var core := SphereMesh.new()
		core.radius = 0.26
		core.height = 0.52
		var core_mat := _make_mat(base_tint, 0.30, 0.0, 2.8)
		var core_mi := _add_mesh(root, core, core_mat, Vector3(0.0, 0.72, 0.0))
		core_mi.scale = Vector3(1.0, 1.0, 1.0)
		var halo := SphereMesh.new()
		halo.radius = 0.40
		halo.height = 0.80
		var halo_mat := _make_mat(base_tint.lightened(0.3), 0.5, 0.0, 1.2)
		halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		halo_mat.albedo_color = Color(base_tint.r, base_tint.g, base_tint.b, 0.35)
		_add_mesh(root, halo, halo_mat, Vector3(0.0, 0.72, 0.0))
		var tail := CylinderMesh.new()
		tail.top_radius = 0.20
		tail.bottom_radius = 0.02
		tail.height = 0.55
		_add_mesh(root, tail, halo_mat, Vector3(0.0, 0.34, 0.0), Vector3(180.0, 0.0, 0.0))
		is_biped = false
	elif mob_id == "steppe_kestrel":
		# Small hunting bird: streamlined body, swept wings, forked tail
		var body := SphereMesh.new()
		body.radius = 0.16
		body.height = 0.42
		var body_mi := _add_mesh(root, body, fur_mat, Vector3(0.0, 0.62, 0.0), Vector3(78.0, 0.0, 0.0))
		body_mi.scale = Vector3(0.8, 1.0, 0.8)
		var beak := CylinderMesh.new()
		beak.top_radius = 0.0
		beak.bottom_radius = 0.04
		beak.height = 0.14
		_add_mesh(root, beak, ivory_mat, Vector3(0.0, 0.68, -0.26), Vector3(-90.0, 0.0, 0.0))
		for sx in [-1.0, 1.0]:
			var wing := BoxMesh.new()
			wing.size = Vector3(0.52, 0.03, 0.20)
			_add_mesh(root, wing, dark_mat, Vector3(sx * 0.32, 0.66, 0.0), Vector3(0.0, 0.0, sx * 24.0))
		var tail_f := BoxMesh.new()
		tail_f.size = Vector3(0.10, 0.02, 0.26)
		_add_mesh(root, tail_f, dark_mat, Vector3(0.0, 0.60, 0.26), Vector3(-14.0, 0.0, 0.0))
		is_biped = false
	else:
		# Wolf / Wild Dog / Shadow Hound / Ember Wolf articulated quadruped
		var is_wolf := (mob_id == "hungry_wolf")
		var rib := CylinderMesh.new()
		rib.top_radius = 0.28
		rib.bottom_radius = 0.22
		rib.height = 1.08
		_add_mesh(root, rib, fur_mat, Vector3(0.0, 0.62, 0.04), Vector3(86.0, 0.0, 0.0))

		if is_wolf:
			var ruff := SphereMesh.new()
			ruff.radius = 0.34
			ruff.height = 0.56
			_add_mesh(root, ruff, belly_mat, Vector3(0.0, 0.72, -0.32))

		var head := SphereMesh.new()
		head.radius = 0.22
		head.height = 0.42
		_add_mesh(root, head, fur_mat, Vector3(0.0, 0.80, -0.56))

		var snout := BoxMesh.new()
		snout.size = Vector3(0.16, 0.14, 0.30)
		_add_mesh(root, snout, belly_mat, Vector3(0.0, 0.74, -0.78))
		var nose := SphereMesh.new()
		nose.radius = 0.05
		nose.height = 0.08
		_add_mesh(root, nose, dark_mat, Vector3(0.0, 0.77, -0.94))

		for sx in [-1.0, 1.0]:
			var ear := PrismMesh.new()
			ear.size = Vector3(0.09, 0.18, 0.08)
			_add_mesh(root, ear, dark_mat, Vector3(sx * 0.12, 1.00, -0.52), Vector3(8.0, 0.0, -sx * 16.0))
			var eye := SphereMesh.new()
			eye.radius = 0.042
			eye.height = 0.084
			_add_mesh(root, eye, eye_mat, Vector3(sx * 0.09, 0.85, -0.72))

		tail_pivot = Node3D.new()
		tail_pivot.position = Vector3(0.0, 0.68, 0.56)
		root.add_child(tail_pivot)
		var tail_m := CylinderMesh.new()
		tail_m.top_radius = 0.05
		tail_m.bottom_radius = 0.10
		tail_m.height = 0.48
		_add_mesh(tail_pivot, tail_m, dark_mat if not is_wolf else belly_mat, Vector3(0.0, 0.06, 0.22), Vector3(-62.0, 0.0, 0.0))

		for lpos: Vector3 in [
			Vector3(-0.16, 0.50, -0.34), Vector3(0.16, 0.50, -0.34),
			Vector3(-0.16, 0.50,  0.38), Vector3(0.16, 0.50,  0.38)
		]:
			var lp := Node3D.new()
			lp.position = lpos
			root.add_child(lp)
			var leg_m := CylinderMesh.new()
			leg_m.top_radius = 0.075
			leg_m.bottom_radius = 0.055
			leg_m.height = 0.50
			_add_mesh(lp, leg_m, dark_mat, Vector3(0.0, -0.25, 0.0))
			legs.append(lp)

	return {
		"legs": legs,
		"tail": tail_pivot,
		"weapon_arm": weapon_arm,
		"is_biped": is_biped,
		"fur_mat": fur_mat
	}
