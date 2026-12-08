extends RefCounted
class_name NpcModelBuilder
# Upgraded met1n2 x alone leveling 3D NPC silhouettes for each npcs.json role:
# - blacksmith: broad torso, riveted leather apron, headband, beard, red-hot glowing forge hammer
# - alchemist: layered jade-gold robes, conical mystic hat, staff with luminous cyan-emerald crystal orb
# - instructor: dark-obsidian martial haori, gold collar, topknot, twin crossed katanas on back
# - guard: crimson lamellar armor, gold-rimmed steel pauldrons, horned helmet + plume, halberd + shield
# - merchant: royal brocade cloak, wide oriental hat, gold-clasp satchel & warm waist lantern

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

static func build_npc_model(role: String, root: Node3D) -> void:
	var skin_mat := _make_mat(Color(0.85, 0.66, 0.52), 0.72)
	var cloth_mat := _make_mat(Color(0.24, 0.20, 0.16), 0.84)
	var leather_mat := _make_mat(Color(0.32, 0.20, 0.12), 0.76)
	var steel_mat := _make_mat(Color(0.46, 0.50, 0.58), 0.26, 0.92)
	var dark_steel := _make_mat(Color(0.14, 0.16, 0.20), 0.30, 0.90)
	var gold_mat := _make_mat(Color(0.92, 0.74, 0.24), 0.24, 0.90, 0.18)
	var crimson_mat := _make_mat(Color(0.68, 0.12, 0.12), 0.68, 0.08)
	var wood_mat := _make_mat(Color(0.38, 0.25, 0.14), 0.80)
	var hair_mat := _make_mat(Color(0.08, 0.07, 0.07), 0.55)
	var eye_mat := _make_mat(Color(0.08, 0.08, 0.10), 0.20)

	# Shared base: Legs, Knee Trim, Boots
	for sx in [-0.16, 0.16]:
		var leg := CylinderMesh.new()
		leg.top_radius = 0.105
		leg.bottom_radius = 0.09
		leg.height = 0.62
		_add_mesh(root, leg, cloth_mat, Vector3(sx, 0.34, 0.0))
		var boot := BoxMesh.new()
		boot.size = Vector3(0.17, 0.13, 0.28)
		_add_mesh(root, boot, leather_mat, Vector3(sx, 0.065, -0.04))

	# Torso + Belt
	var torso := CylinderMesh.new()
	torso.top_radius = 0.25
	torso.bottom_radius = 0.20
	torso.height = 0.64
	var torso_mi := _add_mesh(root, torso, cloth_mat, Vector3(0.0, 0.96, 0.0))

	var belt := CylinderMesh.new()
	belt.top_radius = 0.22
	belt.bottom_radius = 0.23
	belt.height = 0.10
	_add_mesh(root, belt, gold_mat, Vector3(0.0, 0.70, 0.0))

	# Arms + Cuffs
	for sx in [-0.31, 0.31]:
		var arm := CylinderMesh.new()
		arm.top_radius = 0.078
		arm.bottom_radius = 0.064
		arm.height = 0.56
		_add_mesh(root, arm, cloth_mat, Vector3(sx, 0.96, 0.0), Vector3(0.0, 0.0, sx * 20.0))

	# Head + Eyes
	var head := SphereMesh.new()
	head.radius = 0.155
	head.height = 0.32
	_add_mesh(root, head, skin_mat, Vector3(0.0, 1.47, 0.0))
	for sx in [-0.052, 0.052]:
		var eye := SphereMesh.new()
		eye.radius = 0.016
		eye.height = 0.032
		_add_mesh(root, eye, eye_mat, Vector3(sx, 1.48, -0.145))

	match role:
		"blacksmith":
			torso_mi.scale = Vector3(1.28, 1.0, 0.88)
			torso_mi.material_override = _make_mat(Color(0.20, 0.16, 0.14), 0.82)
			# Heavy leather forge apron + bronze rivets
			var apron := BoxMesh.new()
			apron.size = Vector3(0.42, 0.62, 0.06)
			_add_mesh(root, apron, leather_mat, Vector3(0.0, 0.84, -0.21))
			for rx in [-0.14, 0.14]:
				var rivet := SphereMesh.new()
				rivet.radius = 0.024
				rivet.height = 0.048
				_add_mesh(root, rivet, gold_mat, Vector3(rx, 1.08, -0.24))
			# Crimson headband + thick beard
			var band := CylinderMesh.new()
			band.top_radius = 0.165
			band.bottom_radius = 0.165
			band.height = 0.055
			_add_mesh(root, band, crimson_mat, Vector3(0.0, 1.53, 0.0))
			var beard := BoxMesh.new()
			beard.size = Vector3(0.18, 0.16, 0.10)
			_add_mesh(root, beard, hair_mat, Vector3(0.0, 1.36, -0.12))
			# Forging hammer with red-hot glowing tip
			var hammer_handle := CylinderMesh.new()
			hammer_handle.top_radius = 0.032
			hammer_handle.bottom_radius = 0.032
			hammer_handle.height = 0.68
			_add_mesh(root, hammer_handle, wood_mat, Vector3(0.36, 1.30, 0.04), Vector3(0.0, 0.0, -34.0))
			var hammer_head := BoxMesh.new()
			hammer_head.size = Vector3(0.16, 0.24, 0.16)
			_add_mesh(root, hammer_head, dark_steel, Vector3(0.54, 1.56, 0.04), Vector3(0.0, 0.0, -34.0))
			var ember_face := BoxMesh.new()
			ember_face.size = Vector3(0.17, 0.06, 0.17)
			_add_mesh(root, ember_face, _make_mat(Color(1.0, 0.36, 0.08), 0.3, 0.1, 3.6), Vector3(0.58, 1.64, 0.04), Vector3(0.0, 0.0, -34.0))

		"alchemist":
			var robe_mat := _make_mat(Color(0.12, 0.32, 0.28), 0.78)
			torso_mi.material_override = robe_mat
			var robe := CylinderMesh.new()
			robe.top_radius = 0.23
			robe.bottom_radius = 0.38
			robe.height = 0.72
			_add_mesh(root, robe, robe_mat, Vector3(0.0, 0.40, 0.0))
			# Wide traditional oriental bamboo/jade conical hat
			var hat := CylinderMesh.new()
			hat.top_radius = 0.02
			hat.bottom_radius = 0.36
			hat.height = 0.18
			_add_mesh(root, hat, _make_mat(Color(0.46, 0.38, 0.22), 0.80), Vector3(0.0, 1.64, 0.0))
			# Mystic Staff + Floating Glowing Alchemy Crystal Orb
			var staff := CylinderMesh.new()
			staff.top_radius = 0.028
			staff.bottom_radius = 0.026
			staff.height = 1.48
			_add_mesh(root, staff, wood_mat, Vector3(-0.40, 0.78, -0.06))
			var orb_mat := _make_mat(Color(0.22, 0.96, 0.78), 0.15, 0.1, 4.0)
			var vial := SphereMesh.new()
			vial.radius = 0.095
			vial.height = 0.19
			_add_mesh(root, vial, orb_mat, Vector3(-0.40, 1.60, -0.06))

		"instructor":
			var haori_mat := _make_mat(Color(0.10, 0.14, 0.24), 0.72, 0.15)
			torso_mi.material_override = haori_mat
			var collar := BoxMesh.new()
			collar.size = Vector3(0.36, 0.10, 0.34)
			_add_mesh(root, collar, gold_mat, Vector3(0.0, 1.26, 0.0))
			var sash := BoxMesh.new()
			sash.size = Vector3(0.46, 0.12, 0.32)
			_add_mesh(root, sash, crimson_mat, Vector3(0.0, 0.72, 0.0))
			# Topknot hair
			var topknot := CylinderMesh.new()
			topknot.top_radius = 0.04
			topknot.bottom_radius = 0.075
			topknot.height = 0.22
			_add_mesh(root, topknot, hair_mat, Vector3(0.0, 1.66, 0.08), Vector3(-30.0, 0.0, 0.0))
			# Twin crossed katanas on back
			for sx in [-1.0, 1.0]:
				var katana := BoxMesh.new()
				katana.size = Vector3(0.05, 1.15, 0.05)
				_add_mesh(root, katana, dark_steel, Vector3(0.0, 1.05, 0.22), Vector3(0.0, 0.0, sx * 36.0))
				var hilt := BoxMesh.new()
				hilt.size = Vector3(0.08, 0.18, 0.08)
				_add_mesh(root, hilt, gold_mat, Vector3(sx * 0.34, 1.52, 0.22), Vector3(0.0, 0.0, sx * 36.0))

		"guard":
			torso_mi.material_override = crimson_mat
			# Gold-trimmed steel pauldrons
			for sx in [-0.32, 0.32]:
				var pauldron := SphereMesh.new()
				pauldron.radius = 0.15
				pauldron.height = 0.18
				_add_mesh(root, pauldron, dark_steel, Vector3(sx, 1.24, 0.0))
				var trim := BoxMesh.new()
				trim.size = Vector3(0.18, 0.04, 0.18)
				_add_mesh(root, trim, gold_mat, Vector3(sx, 1.32, 0.0))
			# Horned Oriental Steel Helmet + Crimson Plume
			var helm := SphereMesh.new()
			helm.radius = 0.18
			helm.height = 0.24
			_add_mesh(root, helm, dark_steel, Vector3(0.0, 1.54, 0.0))
			var plume := PrismMesh.new()
			plume.size = Vector3(0.07, 0.24, 0.20)
			_add_mesh(root, plume, crimson_mat, Vector3(0.0, 1.72, 0.02))
			# Halberd with steel crescent blade + warm lantern
			var spear := CylinderMesh.new()
			spear.top_radius = 0.028
			spear.bottom_radius = 0.028
			spear.height = 1.95
			_add_mesh(root, spear, wood_mat, Vector3(0.42, 1.02, 0.0))
			var blade := PrismMesh.new()
			blade.size = Vector3(0.14, 0.34, 0.04)
			_add_mesh(root, blade, steel_mat, Vector3(0.42, 2.08, 0.0))
			var lantern := SphereMesh.new()
			lantern.radius = 0.065
			lantern.height = 0.13
			_add_mesh(root, lantern, _make_mat(Color(1.0, 0.62, 0.22), 0.2, 0.0, 3.2), Vector3(0.42, 1.76, -0.09))
			# Gold-rimmed Dragon Tower Shield
			var shield := BoxMesh.new()
			shield.size = Vector3(0.07, 0.68, 0.44)
			_add_mesh(root, shield, dark_steel, Vector3(-0.40, 0.90, -0.04))
			var sh_gold := BoxMesh.new()
			sh_gold.size = Vector3(0.09, 0.56, 0.34)
			_add_mesh(root, sh_gold, gold_mat, Vector3(-0.41, 0.90, -0.04))

		"merchant":
			var brocade_mat := _make_mat(Color(0.22, 0.16, 0.38), 0.76, 0.12)
			torso_mi.material_override = brocade_mat
			var cloak := CylinderMesh.new()
			cloak.top_radius = 0.27
			cloak.bottom_radius = 0.40
			cloak.height = 0.96
			var cloak_mi := _add_mesh(root, cloak, brocade_mat, Vector3(0.0, 0.68, 0.05))
			cloak_mi.scale = Vector3(1.0, 1.0, 0.78)
			# Wide Merchant Hat
			var hat := CylinderMesh.new()
			hat.top_radius = 0.14
			hat.bottom_radius = 0.32
			hat.height = 0.14
			_add_mesh(root, hat, gold_mat, Vector3(0.0, 1.62, 0.0))
			# Gold-clasp Coin Satchel + Warm Waist Lantern
			var satchel := BoxMesh.new()
			satchel.size = Vector3(0.22, 0.20, 0.12)
			_add_mesh(root, satchel, leather_mat, Vector3(-0.30, 0.64, -0.04))
			var clasp := BoxMesh.new()
			clasp.size = Vector3(0.08, 0.08, 0.14)
			_add_mesh(root, clasp, gold_mat, Vector3(-0.30, 0.68, -0.04))
			var w_lantern := SphereMesh.new()
			w_lantern.radius = 0.06
			w_lantern.height = 0.12
			_add_mesh(root, w_lantern, _make_mat(Color(1.0, 0.72, 0.28), 0.2, 0.0, 3.0), Vector3(0.32, 0.70, -0.10))
