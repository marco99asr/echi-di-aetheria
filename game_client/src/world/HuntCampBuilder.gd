extends RefCounted
class_name HuntCampBuilder
# Rustic hunter camps for the S13 grind fields: bonfire with embers, canvas tent,
# supply crates and a partial palisade — sells the "hunting ground" feel around
# the data-driven mob packs.

static func _make_mat(col: Color, rough: float = 0.82, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metallic
	return m

static func build_camp(root: Node3D, at: Vector3, rotation_deg: float = 0.0) -> Node3D:
	var camp := Node3D.new()
	camp.name = "HuntCamp"
	camp.position = at
	camp.rotation_degrees = Vector3(0.0, rotation_deg, 0.0)
	root.add_child(camp)

	var wood_mat := _make_mat(Color(0.36, 0.26, 0.16))
	var dark_wood := _make_mat(Color(0.24, 0.17, 0.11))
	var stone_mat := _make_mat(Color(0.42, 0.40, 0.38), 0.90)
	var canvas_mat := _make_mat(Color(0.52, 0.44, 0.30), 0.88)

	# Ring di pietre + ceppi del falò
	for i in range(7):
		var ang := float(i) * (TAU / 7.0)
		var stone := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.14
		sm.height = 0.22
		stone.mesh = sm
		stone.material_override = stone_mat
		stone.position = Vector3(cos(ang) * 0.62, 0.08, sin(ang) * 0.62)
		camp.add_child(stone)

	for i in range(3):
		var log := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.07
		lm.bottom_radius = 0.08
		lm.height = 0.72
		log.mesh = lm
		log.material_override = dark_wood
		log.position = Vector3(0.0, 0.14, 0.0)
		log.rotation_degrees = Vector3(90.0, float(i) * 60.0, 0.0)
		camp.add_child(log)

	# Fiamme del falò (particelle) + luce calda
	var fire := GPUParticles3D.new()
	fire.amount = 22
	fire.lifetime = 0.9
	fire.position = Vector3(0.0, 0.25, 0.0)
	var ppm := ParticleProcessMaterial.new()
	ppm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	ppm.emission_sphere_radius = 0.16
	ppm.direction = Vector3(0.0, 1.0, 0.0)
	ppm.spread = 16.0
	ppm.initial_velocity_min = 0.8
	ppm.initial_velocity_max = 1.6
	ppm.gravity = Vector3(0.0, 0.6, 0.0)
	fire.process_material = ppm
	var flame_mat := StandardMaterial3D.new()
	flame_mat.vertex_color_use_as_albedo = true
	var fm := SphereMesh.new()
	fm.radius = 0.05
	fm.height = 0.1
	var flame_col_mat := _make_mat(Color(1.0, 0.55, 0.15), 0.4)
	flame_col_mat.emission_enabled = true
	flame_col_mat.emission = Color(1.0, 0.45, 0.10)
	flame_col_mat.emission_energy_multiplier = 2.4
	fm.material = flame_col_mat
	fire.draw_pass_1 = fm
	camp.add_child(fire)

	var fire_light := OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.55, 0.22)
	fire_light.light_energy = 1.6
	fire_light.omni_range = 9.0
	fire_light.position = Vector3(0.0, 0.6, 0.0)
	camp.add_child(fire_light)

	# Tenda di tela a falde (piramide a 4 lati)
	var tent := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.02
	tm.bottom_radius = 1.25
	tm.height = 1.5
	tm.radial_segments = 4
	tent.mesh = tm
	tent.material_override = canvas_mat
	tent.position = Vector3(2.1, 0.75, 1.2)
	tent.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	camp.add_child(tent)

	# Casse e bidoni del bottino
	for cpos: Vector3 in [Vector3(-1.6, 0.22, 1.0), Vector3(-1.2, 0.22, 1.5), Vector3(-1.4, 0.62, 1.2)]:
		var crate := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.42, 0.42, 0.42)
		crate.mesh = cm
		crate.material_override = wood_mat
		crate.position = cpos
		crate.rotation_degrees = Vector3(0.0, randf() * 40.0 - 20.0, 0.0)
		camp.add_child(crate)

	# Palizzata parziale (3 steerzi)
	for i in range(3):
		var stake := MeshInstance3D.new()
		var stm := CylinderMesh.new()
		stm.top_radius = 0.05
		stm.bottom_radius = 0.06
		stm.height = 1.3
		stake.mesh = stm
		stake.material_override = dark_wood
		stake.position = Vector3(-2.4 + float(i) * 0.55, 0.65, -1.4)
		stake.rotation_degrees = Vector3(6.0, 0.0, 0.0)
		camp.add_child(stake)
	var rail := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(1.7, 0.09, 0.09)
	rail.mesh = rm
	rail.material_override = wood_mat
	rail.position = Vector3(-1.85, 1.05, -1.4)
	camp.add_child(rail)

	return camp
