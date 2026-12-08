extends RefCounted
class_name GatePortalBuilder
# Builds 3D alone leveling x met1n2 Dimensional Gate Portals driven by GateDefinition:
# { id, rank ("E".."S+"), variant ("BLUE_NORMAL"|"RED_CHAOS"|"PURPLE_MONARCH"), seed, stabilityTimer, biomeTag }

static func _variant_palette(variant: String) -> Dictionary:
	match variant:
		"RED_CHAOS":
			return {
				"outer": Color(1.0, 0.16, 0.12, 1.0),
				"core": Color(1.0, 0.78, 0.42, 1.0),
				"light": Color(1.0, 0.24, 0.16),
				"label": "RED GATE · CAOS",
			}
		"PURPLE_MONARCH":
			return {
				"outer": Color(0.62, 0.18, 1.0, 1.0),
				"core": Color(0.88, 0.76, 1.0, 1.0),
				"light": Color(0.68, 0.28, 1.0),
				"label": "MONARCH GATE",
			}
		_:
			return {
				"outer": Color(0.16, 0.74, 1.0, 1.0),
				"core": Color(0.86, 0.98, 1.0, 1.0),
				"light": Color(0.24, 0.82, 1.0),
				"label": "AETHER GATE",
			}

static func build_gate_portal(parent: Node3D, gate_def: Dictionary) -> Node3D:
	if not is_instance_valid(parent):
		return null

	var variant := str(gate_def.get("variant", "BLUE_NORMAL"))
	var rank := str(gate_def.get("rank", "E"))
	var stability := float(gate_def.get("stabilityTimer", 1800.0))
	var pal := _variant_palette(variant)

	var root := Node3D.new()
	root.name = "GatePortal_%s" % str(gate_def.get("id", variant))
	root.set_meta("gate_id", str(gate_def.get("id", "")))
	root.set_meta("gate_rank", rank)
	root.set_meta("gate_variant", variant)
	parent.add_child(root)

	# 1. Sculpted Obsidian Gate Ring Frame
	var arch_mat := StandardMaterial3D.new()
	arch_mat.albedo_color = Color(0.08, 0.08, 0.12)
	arch_mat.metallic = 0.45
	arch_mat.roughness = 0.52
	arch_mat.emission_enabled = true
	arch_mat.emission = pal["outer"]
	arch_mat.emission_energy_multiplier = 0.45

	var frame := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.95
	torus.outer_radius = 2.42
	torus.rings = 24
	torus.ring_segments = 14
	frame.mesh = torus
	frame.material_override = arch_mat
	frame.position = Vector3(0.0, 2.55, 0.0)
	frame.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(frame)

	# 2. Swirling Dimensional Vortex Disc
	var vortex := MeshInstance3D.new()
	vortex.name = "VortexMesh"
	var quad := QuadMesh.new()
	quad.size = Vector2(4.25, 4.25)
	vortex.mesh = quad
	vortex.position = Vector3(0.0, 2.55, 0.0)
	var vshader := load("res://assets/shaders/gate_portal_vortex.gdshader") as Shader
	if vshader:
		var smat := ShaderMaterial.new()
		smat.shader = vshader
		smat.set_shader_parameter("outer_color", pal["outer"])
		smat.set_shader_parameter("core_color", pal["core"])
		smat.set_shader_parameter("instability", 0.75 if variant == "RED_CHAOS" else 0.15)
		vortex.material_override = smat
	root.add_child(vortex)

	# 3. Flanking Rune Crystals (count scales subtly with rank)
	var crystal_mat := StandardMaterial3D.new()
	crystal_mat.albedo_color = pal["outer"]
	crystal_mat.emission_enabled = true
	crystal_mat.emission = pal["outer"]
	crystal_mat.emission_energy_multiplier = 3.8
	for sx in [-1.0, 1.0]:
		var shard := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.42, 1.15, 0.42)
		shard.mesh = pm
		shard.material_override = crystal_mat
		shard.position = Vector3(sx * 2.75, 1.45, 0.0)
		shard.rotation_degrees = Vector3(0.0, 24.0 * sx, -12.0 * sx)
		root.add_child(shard)

	# 4. Portal Illumination
	var light := OmniLight3D.new()
	light.light_color = pal["light"]
	light.light_energy = 2.6 if variant != "BLUE_NORMAL" else 2.0
	light.omni_range = 14.0
	light.position = Vector3(0.0, 2.55, 0.6)
	root.add_child(light)

	# 5. Floating System Rank + Stability Label
	var lbl := Label3D.new()
	lbl.name = "GateStatusLabel"
	var mins := int(maxf(0.0, stability) / 60.0)
	lbl.text = "[ RANGO %s · %s ]\nStabilità: %dm" % [rank, pal["label"], mins]
	lbl.font_size = 32
	lbl.outline_size = 10
	lbl.modulate = pal["core"]
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0.0, 5.45, 0.0)
	root.add_child(lbl)

	root.set_meta("gate_max_stability", maxf(1.0, stability))
	return root

static func update_gate_stability(portal_root: Node3D, remaining_sec: float, max_sec: float = -1.0) -> void:
	# Deterministic local countdown update: drives shader instability & label without per-frame network spam.
	if not is_instance_valid(portal_root):
		return
	var cap := max_sec if max_sec > 0.0 else float(portal_root.get_meta("gate_max_stability", 1800.0))
	var ratio := clampf(remaining_sec / maxf(1.0, cap), 0.0, 1.0)
	var variant := str(portal_root.get_meta("gate_variant", "BLUE_NORMAL"))
	var rank := str(portal_root.get_meta("gate_rank", "E"))
	var pal := _variant_palette(variant)

	var base_instab := 0.35 if variant == "RED_CHAOS" else 0.12
	var instab := clampf(base_instab + (1.0 - ratio) * 0.65, 0.0, 1.0)
	var vortex := portal_root.get_node_or_null("VortexMesh") as MeshInstance3D
	if is_instance_valid(vortex) and vortex.material_override is ShaderMaterial:
		(vortex.material_override as ShaderMaterial).set_shader_parameter("instability", instab)

	var lbl := portal_root.get_node_or_null("GateStatusLabel") as Label3D
	if is_instance_valid(lbl):
		if remaining_sec <= 0.0:
			lbl.text = "[ RANGO %s · %s ]\nBRECCIA ATTIVA!" % [rank, pal["label"]]
		else:
			var mins := int(remaining_sec) / 60
			var secs := int(remaining_sec) % 60
			lbl.text = "[ RANGO %s · %s ]\nStabilità: %02d:%02d" % [rank, pal["label"], mins, secs]
