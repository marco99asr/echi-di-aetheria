extends Node3D
class_name EnhancedVFXBuilder

# ============================================================================
# ENHANCED VFX BUILDER - Particle effects e visual enhancements
# ============================================================================
#
# Sistema di effetti visivi migliorato con:
# - Particle effects professionali
# - Trail renderers
# - Screen shake
# - Bloom & glow effects
# - Color grading post-processing
#
# ============================================================================

# Colori tema met1n2
const COLORS = {
	"gold": Color(1.0, 0.84, 0.0),
	"red": Color(0.84, 0.0, 0.0),
	"blue": Color(0.0, 0.5, 1.0),
	"purple": Color(0.8, 0.0, 1.0),
	"green": Color(0.0, 1.0, 0.5),
	"white": Color(1.0, 1.0, 1.0),
}

# ============================================================================
# PARTICLE EFFECTS
# ============================================================================

func create_level_up_vfx(position: Vector3) -> void:
	"""VFX per livello su - particelle gold con spiral"""
	var particles = GPUParticles3D.new()
	particles.position = position
	particles.emitting = true
	
	var material = ParticleProcessMaterial.new()
	material.direction = Vector3(0, 1, 0)
	material.spread = 45.0
	material.initial_velocity_min = 2.0
	material.initial_velocity_max = 4.0
	material.angular_velocity_min = -360.0
	material.angular_velocity_max = 360.0
	material.lifetime_randomness = 0.3
	
	particles.process_material = material
	
	var emission_shape = ParticleProcessMaterial.ShapeType.SHAPE_SPHERE
	material.emission_shape = emission_shape
	material.emission_shape_scale = Vector3(0.5, 0.5, 0.5)
	
	# Gravity effect (cadono verso il basso)
	material.gravity = Vector3(0, -9.8, 0)
	
	# Color gradient
	var gradient = Gradient.new()
	gradient.set_color(0, COLORS["gold"])
	gradient.set_color(0.5, Color(1.0, 0.9, 0.0))
	gradient.set_color(1.0, Color(1.0, 0.8, 0.0, 0.0))
	material.color_ramp = gradient
	
	# Draw pass
	particles.draw_pass_1 = QuadMesh.new()
	
	add_child(particles)
	
	# Auto-remove dopo durata
	await get_tree().create_timer(2.0).timeout
	particles.queue_free()

func create_loot_drop_vfx(position: Vector3, color: Color = COLORS["gold"]) -> void:
	"""VFX per drop loot - particelle che cadono"""
	var particles = GPUParticles3D.new()
	particles.position = position + Vector3(0, 1, 0)
	
	var material = ParticleProcessMaterial.new()
	material.direction = Vector3(0, -1, 0)
	material.spread = 30.0
	material.initial_velocity_min = 1.0
	material.initial_velocity_max = 2.5
	material.gravity = Vector3(0, -15.0, 0)
	material.lifetime = 1.0
	material.lifetime_randomness = 0.4
	
	# Color gradient (fade out)
	var gradient = Gradient.new()
	gradient.set_color(0, color)
	gradient.set_color(0.7, color)
	gradient.set_color(1.0, Color(color.r, color.g, color.b, 0.0))
	material.color_ramp = gradient
	
	particles.process_material = material
	particles.draw_pass_1 = SphereMesh.new()
	particles.amount = 20
	particles.emitting = true
	
	add_child(particles)
	
	await get_tree().create_timer(1.5).timeout
	particles.queue_free()

func create_critical_hit_vfx(position: Vector3) -> void:
	"""VFX per critical hit - esplosione rossa"""
	var particles = GPUParticles3D.new()
	particles.position = position
	
	var material = ParticleProcessMaterial.new()
	material.direction = Vector3(0, 0, 1)
	material.spread = 180.0  # Omnidirectional
	material.initial_velocity_min = 3.0
	material.initial_velocity_max = 6.0
	material.gravity = Vector3(0, -5.0, 0)
	material.lifetime = 0.6
	material.lifetime_randomness = 0.3
	material.scale_min = 0.5
	material.scale_max = 1.5
	
	# Red to transparent gradient
	var gradient = Gradient.new()
	gradient.set_color(0, COLORS["red"])
	gradient.set_color(0.5, Color(1.0, 0.5, 0.5))
	gradient.set_color(1.0, Color(1.0, 0.5, 0.5, 0.0))
	material.color_ramp = gradient
	
	particles.process_material = material
	particles.draw_pass_1 = SphereMesh.new()
	particles.amount = 30
	particles.emitting = true
	
	add_child(particles)
	
	await get_tree().create_timer(1.0).timeout
	particles.queue_free()

func create_heal_vfx(position: Vector3) -> void:
	"""VFX per heal - particelle verde che salgono"""
	var particles = GPUParticles3D.new()
	particles.position = position
	
	var material = ParticleProcessMaterial.new()
	material.direction = Vector3(0, 1, 0)
	material.spread = 20.0
	material.initial_velocity_min = 2.0
	material.initial_velocity_max = 3.5
	material.gravity = Vector3(0, 2.0, 0)  # Positive = up
	material.lifetime = 1.5
	material.lifetime_randomness = 0.3
	
	# Green gradient
	var gradient = Gradient.new()
	gradient.set_color(0, COLORS["green"])
	gradient.set_color(0.5, Color(0.5, 1.0, 0.5))
	gradient.set_color(1.0, Color(0.5, 1.0, 0.5, 0.0))
	material.color_ramp = gradient
	
	particles.process_material = material
	particles.draw_pass_1 = QuadMesh.new()
	particles.amount = 25
	particles.emitting = true
	
	add_child(particles)
	
	await get_tree().create_timer(2.0).timeout
	particles.queue_free()

func create_magic_vfx(position: Vector3, color: Color = COLORS["blue"]) -> void:
	"""VFX per spell cast - anello di magia"""
	var particles = GPUParticles3D.new()
	particles.position = position
	
	var material = ParticleProcessMaterial.new()
	material.direction = Vector3(0, 1, 0)
	material.spread = 180.0  # Full sphere
	material.initial_velocity_min = 2.0
	material.initial_velocity_max = 4.0
	material.angular_velocity_min = -180.0
	material.angular_velocity_max = 180.0
	material.gravity = Vector3(0, 1.0, 0)
	material.lifetime = 1.2
	material.lifetime_randomness = 0.3
	material.scale_min = 0.3
	material.scale_max = 0.8
	
	# Color gradient
	var gradient = Gradient.new()
	gradient.set_color(0, color)
	gradient.set_color(0.5, Color(color.r * 1.2, color.g * 1.2, color.b * 1.2))
	gradient.set_color(1.0, Color(color.r, color.g, color.b, 0.0))
	material.color_ramp = gradient
	
	particles.process_material = material
	particles.draw_pass_1 = QuadMesh.new()
	particles.amount = 40
	particles.emitting = true
	
	add_child(particles)
	
	await get_tree().create_timer(1.5).timeout
	particles.queue_free()

# ============================================================================
# SCREEN EFFECTS
# ============================================================================

func apply_screen_shake(camera: Camera3D, intensity: float = 0.1, duration: float = 0.2) -> void:
	"""Screen shake per impatto/esplosione"""
	var original_pos = camera.global_position
	var shake_count = int(duration * 60)  # 60 FPS
	
	for i in range(shake_count):
		var shake_offset = Vector3(
			randf_range(-intensity, intensity),
			randf_range(-intensity, intensity),
			randf_range(-intensity, intensity)
		)
		camera.global_position = original_pos + shake_offset
		await get_tree().create_timer(1.0 / 60.0).timeout
	
	camera.global_position = original_pos

func apply_hit_flash(mesh: MeshInstance3D, color: Color = Color.RED, duration: float = 0.1) -> void:
	"""Flash rosso quando colpito"""
	var original_material = mesh.material_override
	var flash_material = StandardMaterial3D.new()
	flash_material.albedo_color = color
	
	mesh.material_override = flash_material
	await get_tree().create_timer(duration).timeout
	mesh.material_override = original_material

# ============================================================================
# TRAIL EFFECTS
# ============================================================================

func create_sword_trail(sword_mesh: MeshInstance3D, duration: float = 0.3) -> void:
	"""Trail effetto per spada - scia di luce"""
	var trail_positions: Array = []
	
	for i in range(10):
		var t = float(i) / 10.0
		var pos = sword_mesh.global_position + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
		trail_positions.append(pos)
		await get_tree().create_timer(duration / 10.0).timeout
	
	# Draw trail mesh
	var trail_mesh = Mesh.new()
	# TODO: Implementare trail rendering con LineRenderer o ribbon mesh

# ============================================================================
# COLOR GRADING / POST-PROCESSING
# ============================================================================

func apply_color_grade(world_env: WorldEnvironment, intensity: float) -> void:
	"""Applica color grading per mood atmosferico"""
	# Modifica ambient light
	if world_env:
		var env = world_env.environment
		if env:
			# Warm tint per combat intense
			env.ambient_light_energy = 1.0 + intensity * 0.3

func apply_bloom_effect(world_env: WorldEnvironment, strength: float = 1.0) -> void:
	"""Applica bloom per glow effects"""
	if world_env:
		var env = world_env.environment
		if env:
			# Adjust glow/bloom in environment
			env.ambient_light_energy_multiplier = 1.0 + strength * 0.5

# ============================================================================
# COMBINED EFFECTS
# ============================================================================

func create_level_up_complete_vfx(position: Vector3, camera: Camera3D) -> void:
	"""Effetto completo per level-up"""
	# Shake camera
	apply_screen_shake(camera, 0.08, 0.3)
	
	# Particelle
	create_level_up_vfx(position)
	
	# Flash screen (temporary)
	# TODO: implementare color overlay flash

func create_boss_defeat_vfx(position: Vector3, camera: Camera3D) -> void:
	"""Effetto completo per boss defeat"""
	apply_screen_shake(camera, 0.15, 0.5)
	create_critical_hit_vfx(position)
	create_loot_drop_vfx(position + Vector3(0, 2, 0), COLORS["gold"])
	
	await get_tree().create_timer(0.3).timeout
	create_magic_vfx(position + Vector3(0, 1, 0), COLORS["purple"])

# ============================================================================
# UTILITY
# ============================================================================

func cleanup_all_particles() -> void:
	"""Pulisce tutte le particelle attive"""
	for child in get_children():
		if child is GPUParticles3D:
			child.queue_free()
