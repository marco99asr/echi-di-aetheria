extends RefCounted
class_name ZoneBreachAtmosphereFX
# Visual atmosphere & origin VFX controller for ZONE_BREACH_STARTED (Red Gate / Dungeon Break, Contract §3.2).
# Idempotent transitions prevent fog/glow flicker; origin breach VFX adds rising rift particles + pulse ring.

const BREACH_VFX_NODE_NAME := "ZoneBreachOriginVFX"

static func apply_breach_state(world_env: WorldEnvironment, active: bool, variant: String = "RED_CHAOS") -> void:
	if not is_instance_valid(world_env) or not is_instance_valid(world_env.environment):
		return
	var prev_active := bool(world_env.get_meta("breach_active", false))
	var prev_variant := str(world_env.get_meta("breach_variant", ""))
	if prev_active == active and (not active or prev_variant == variant):
		return
	world_env.set_meta("breach_active", active)
	world_env.set_meta("breach_variant", variant if active else "")

	var env := world_env.environment
	var is_red := (variant == "RED_CHAOS")
	var target_fog := Color(0.38, 0.06, 0.11) if is_red else Color(0.20, 0.08, 0.36)
	var target_ambient := Color(0.58, 0.16, 0.20) if is_red else Color(0.38, 0.20, 0.64)

	var tw := world_env.create_tween()
	tw.set_parallel(true)
	if active:
		env.fog_enabled = true
		tw.tween_property(env, "fog_light_color", target_fog, 1.6)
		tw.tween_property(env, "fog_density", 0.016, 1.6)
		tw.tween_property(env, "ambient_light_color", target_ambient, 1.6)
		tw.tween_property(env, "glow_intensity", 1.18, 1.6)
	else:
		tw.tween_property(env, "fog_light_color", Color(0.62, 0.72, 0.84), 1.6)
		tw.tween_property(env, "fog_density", 0.0045, 1.6)
		tw.tween_property(env, "ambient_light_color", Color(0.76, 0.80, 0.88), 1.6)
		tw.tween_property(env, "glow_intensity", 0.65, 1.6)

static func spawn_breach_origin_vfx(parent: Node3D, origin: Vector3, variant: String = "RED_CHAOS", radius: float = 28.0) -> Node3D:
	# Spawns breach particles, unstable fissure ring, and crimson/violet beacon at the Gate origin.
	if not is_instance_valid(parent):
		return null
	clear_breach_origin_vfx(parent)

	var is_red := (variant == "RED_CHAOS")
	var main_col := Color(1.0, 0.16, 0.12) if is_red else Color(0.64, 0.22, 1.0)
	var accent_col := Color(1.0, 0.68, 0.24) if is_red else Color(0.24, 0.86, 1.0)

	var root := Node3D.new()
	root.name = BREACH_VFX_NODE_NAME
	root.position = origin
	parent.add_child(root)

	# 1. Rising Rift Ember / Shadow Particles
	var gp := GPUParticles3D.new()
	gp.name = "BreachParticles"
	gp.amount = 48
	gp.lifetime = 2.4
	gp.explosiveness = 0.05
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_radius = clampf(radius * 0.25, 2.5, 8.0)
	pm.emission_ring_inner_radius = 1.2
	pm.emission_ring_height = 0.6
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 22.0
	pm.initial_velocity_min = 2.4
	pm.initial_velocity_max = 5.6
	pm.gravity = Vector3(0.0, 0.4, 0.0)
	gp.process_material = pm

	var sm := SphereMesh.new()
	sm.radius = 0.08
	sm.height = 0.16
	var smat := StandardMaterial3D.new()
	smat.albedo_color = main_col
	smat.emission_enabled = true
	smat.emission = accent_col
	smat.emission_energy_multiplier = 4.6
	sm.material = smat
	gp.draw_pass_1 = sm
	gp.emitting = true
	root.add_child(gp)

	# 2. Ground Fissure Pulse Ring
	var ring := MeshInstance3D.new()
	ring.name = "BreachPulseRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 2.6
	torus.outer_radius = 3.25
	torus.rings = 24
	ring.mesh = torus
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(main_col.r, main_col.g, main_col.b, 0.85)
	rmat.emission_enabled = true
	rmat.emission = main_col
	rmat.emission_energy_multiplier = 4.2
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = rmat
	ring.position = Vector3(0.0, 0.16, 0.0)
	root.add_child(ring)

	# 3. Breach Beacon Light
	var light := OmniLight3D.new()
	light.light_color = main_col
	light.light_energy = 3.2
	light.omni_range = clampf(radius * 0.85, 12.0, 26.0)
	light.position = Vector3(0.0, 3.2, 0.0)
	root.add_child(light)

	return root

static func clear_breach_origin_vfx(parent: Node3D) -> void:
	if not is_instance_valid(parent):
		return
	var existing := parent.get_node_or_null(BREACH_VFX_NODE_NAME)
	if is_instance_valid(existing):
		existing.queue_free()
