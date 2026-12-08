extends StaticBody3D
class_name MetinStone
# Data-driven Sculpted Volcanic Metin Stone:
# Displaced craggy basalt monolith with metin_magma_rock.gdshader,
# orbiting obsidian shards, ember/ash particles, dynamic guardian waves, and terrain grounding.

@export var metin_id: String = "metin_sorrow"

var is_dead: bool = false
var spawn_position: Vector3 = Vector3.ZERO
var stone_name: String = "Monolito del Dolore"
var level: int = 5
var hp: int = 6000
var max_hp: int = 6000
var phys_def: int = 12
var mag_def: int = 12
var exp_reward: int = 650
var yang_min: int = 400
var yang_max: int = 750
var respawn_sec: float = 55.0

var wave_thresholds: Array = [0.75, 0.50, 0.25]
var wave_mobs: Array = ["wild_dog", "hungry_wolf"]
var wave_count: int = 4
var triggered_thresholds: Dictionary = {}

var _respawn_timer: float = 0.0
var _pulse_time: float = 0.0
var _visual_root: Node3D = null
var _orbit_ring: Node3D = null
var _magma_mat: StandardMaterial3D = null
var _rock_shader_mat: ShaderMaterial = null
var _light_node: OmniLight3D = null
var _beam_mat: StandardMaterial3D = null
var _nameplate: Label3D = null
var _collision_shape: CollisionShape3D = null
var _glow_col: Color = Color(1.0, 0.28, 0.08)

func setup(p_metin_id: String, p_spawn_pos: Vector3) -> void:
	metin_id = p_metin_id
	spawn_position = Vector3(p_spawn_pos.x, ProceduralTerrain.get_height_at(p_spawn_pos.x, p_spawn_pos.z), p_spawn_pos.z)
	# setup() is often called before the node enters the tree; assigning
	# global_position there emits engine errors. _ready() applies it instead.
	if is_inside_tree():
		global_position = spawn_position
		_load_metin_data()

func _ready() -> void:
	add_to_group("metins")
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1
	if spawn_position == Vector3.ZERO:
		spawn_position = Vector3(global_position.x, ProceduralTerrain.get_height_at(global_position.x, global_position.z), global_position.z)
	global_position = spawn_position
	_load_metin_data()
	_build_visuals()

func _load_metin_data() -> void:
	var meta: Dictionary = DataManager.get_mob(metin_id)
	if meta.is_empty():
		return
	stone_name = str(meta.get("name", metin_id))
	level = int(meta.get("level", 5))
	max_hp = maxi(1, int(meta.get("max_hp", 6000)))
	hp = max_hp
	phys_def = int(meta.get("phys_def", 12))
	mag_def = int(meta.get("mag_def", 12))
	exp_reward = int(meta.get("exp_reward", 650))
	yang_min = int(meta.get("yang_min", 400))
	yang_max = int(meta.get("yang_max", 750))
	respawn_sec = float(meta.get("respawn_sec", 55.0))
	wave_thresholds = meta.get("wave_thresholds", [0.75, 0.50, 0.25])
	wave_mobs = meta.get("wave_mobs", ["wild_dog", "hungry_wolf"])
	wave_count = maxi(1, int(meta.get("wave_count", 4)))
	_glow_col = Color.html(str(meta.get("tint_color", "#FF4714")))
	triggered_thresholds.clear()
	_update_nameplate()

static func _create_craggy_monolith_mesh(height: float, radius: float, seed_val: int) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = height
	sphere.radial_segments = 16
	sphere.rings = 10

	var arrays := sphere.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(verts.size()):
		var v: Vector3 = verts[i]
		var n := v.normalized()
		# Taper toward apex and sculpt vertical basalt ridge fissures
		var h_frac := clampf((v.y + height * 0.5) / maxf(height, 0.1), 0.0, 1.0)
		var ridge := 0.80 + 0.28 * absf(sin(n.x * 6.5 + float(seed_val)) * cos(n.z * 5.8 - n.y * 3.1))
		var crag := 0.12 * sin(v.y * 5.0 + float(seed_val))
		var taper := lerpf(1.22, 0.52, h_frac)
		v.x *= (ridge + crag) * taper
		v.z *= (ridge + crag) * taper
		v.y += height * 0.38
		st.set_uv(uvs[i])
		st.add_vertex(v)
	for idx in indices:
		st.add_index(idx)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

func _build_visuals() -> void:
	if not has_node("CollisionShape3D"):
		_collision_shape = CollisionShape3D.new()
		_collision_shape.name = "CollisionShape3D"
		var cyl := CylinderShape3D.new()
		cyl.radius = 1.45
		cyl.height = 3.5
		_collision_shape.shape = cyl
		_collision_shape.position = Vector3(0.0, 1.75, 0.0)
		add_child(_collision_shape)
	else:
		_collision_shape = get_node_or_null("CollisionShape3D") as CollisionShape3D

	if not has_node("VolcanicRig"):
		_visual_root = Node3D.new()
		_visual_root.name = "VolcanicRig"
		add_child(_visual_root)

		var rock_shader := load("res://assets/shaders/metin_magma_rock.gdshader") as Shader
		var rock_mat_override: Material = null
		if rock_shader:
			_rock_shader_mat = ShaderMaterial.new()
			_rock_shader_mat.shader = rock_shader
			_rock_shader_mat.set_shader_parameter("crack_color", _glow_col)
			rock_mat_override = _rock_shader_mat

		_magma_mat = StandardMaterial3D.new()
		_magma_mat.albedo_color = _glow_col
		_magma_mat.emission_enabled = true
		_magma_mat.emission = _glow_col
		_magma_mat.emission_energy_multiplier = 3.2
		_magma_mat.roughness = 0.25

		var scorched_mat := ProceduralTerrain.make_pbr_material(
			"res://assets/textures/tex_cliff_albedo.png",
			"res://assets/textures/tex_cliff_normal.png",
			"",
			Vector3(1.5, 1.5, 1.5),
			Color(0.26, 0.22, 0.24),
			false,
			0.1,
			0.92
		)

		# Jagged Impact Crater Collar
		var crater := MeshInstance3D.new()
		crater.mesh = _create_craggy_monolith_mesh(0.55, 2.45, 7)
		crater.material_override = scorched_mat
		crater.position = Vector3(0.0, -0.10, 0.0)
		_visual_root.add_child(crater)

		var fissure := MeshInstance3D.new()
		var fm := TorusMesh.new()
		fm.inner_radius = 1.65
		fm.outer_radius = 2.02
		fissure.mesh = fm
		fissure.material_override = _magma_mat
		fissure.position = Vector3(0.0, 0.08, 0.0)
		fissure.scale = Vector3(1.0, 0.14, 1.0)
		_visual_root.add_child(fissure)

		# Primary Sculpted Craggy Meteor Monolith + Flanking Obsidian Buttress Spires
		var seed_base := 13 if metin_id == "metin_sorrow" else 37
		var main_rock := MeshInstance3D.new()
		main_rock.mesh = _create_craggy_monolith_mesh(3.25, 1.28, seed_base)
		main_rock.material_override = rock_mat_override if rock_mat_override else scorched_mat
		main_rock.position = Vector3(0.0, 0.15, 0.0)
		main_rock.rotation_degrees = Vector3(4.0, 18.0, -5.0)
		_visual_root.add_child(main_rock)

		for idx in range(3):
			var ang := float(idx) * (TAU / 3.0) + 0.4
			var spire := MeshInstance3D.new()
			spire.mesh = _create_craggy_monolith_mesh(1.85, 0.62, seed_base + idx * 9 + 5)
			spire.material_override = rock_mat_override if rock_mat_override else scorched_mat
			spire.position = Vector3(cos(ang) * 0.92, 0.0, sin(ang) * 0.92)
			spire.rotation_degrees = Vector3(sin(ang) * 18.0, float(idx) * 45.0, -cos(ang) * 18.0)
			_visual_root.add_child(spire)

		# Orbiting Floating Magma Shards around the Metin Core
		_orbit_ring = Node3D.new()
		_orbit_ring.position = Vector3(0.0, 1.85, 0.0)
		_visual_root.add_child(_orbit_ring)
		for s in range(4):
			var a := float(s) * (TAU / 4.0)
			var shard := MeshInstance3D.new()
			shard.mesh = _create_craggy_monolith_mesh(0.55, 0.20, s * 11)
			shard.material_override = rock_mat_override if rock_mat_override else _magma_mat
			shard.position = Vector3(cos(a) * 1.95, float(s % 2) * 0.35 - 0.15, sin(a) * 1.95)
			shard.rotation_degrees = Vector3(22.0, float(s) * 90.0, -18.0)
			_orbit_ring.add_child(shard)

		# Rising Volcanic Ember Plume
		var embers := GPUParticles3D.new()
		embers.amount = 28
		embers.lifetime = 1.8
		embers.position = Vector3(0.0, 1.4, 0.0)
		var epm := ParticleProcessMaterial.new()
		epm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		epm.emission_sphere_radius = 1.25
		epm.direction = Vector3(0.0, 1.0, 0.0)
		epm.spread = 24.0
		epm.initial_velocity_min = 1.2
		epm.initial_velocity_max = 2.6
		epm.gravity = Vector3(0.0, 0.4, 0.0)
		embers.process_material = epm
		var e_mesh := SphereMesh.new()
		e_mesh.radius = 0.048
		e_mesh.height = 0.096
		e_mesh.material = _magma_mat
		embers.draw_pass_1 = e_mesh
		_visual_root.add_child(embers)

		_light_node = OmniLight3D.new()
		_light_node.light_color = _glow_col
		_light_node.light_energy = 3.2
		_light_node.omni_range = 14.0
		_light_node.position = Vector3(0.0, 2.3, 0.0)
		_visual_root.add_child(_light_node)

		# Fascio di luce corrotta visibile da lontano (GDD cap. 01 §C.2)
		var beam := MeshInstance3D.new()
		var beam_mesh := CylinderMesh.new()
		beam_mesh.top_radius = 0.32
		beam_mesh.bottom_radius = 0.60
		beam_mesh.height = 42.0
		beam_mesh.radial_segments = 10
		beam.mesh = beam_mesh
		_beam_mat = StandardMaterial3D.new()
		_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_beam_mat.albedo_color = Color(_glow_col.r, _glow_col.g, _glow_col.b, 0.14)
		_beam_mat.emission_enabled = true
		_beam_mat.emission = _glow_col
		_beam_mat.emission_energy_multiplier = 1.3
		_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.material_override = _beam_mat
		beam.position = Vector3(0.0, 21.0, 0.0)
		_visual_root.add_child(beam)

	if not has_node("Nameplate3D"):
		_nameplate = Label3D.new()
		_nameplate.name = "Nameplate3D"
		_nameplate.font_size = 34
		_nameplate.outline_size = 10
		_nameplate.modulate = Color(1.0, 0.65, 0.35)
		_nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_nameplate.no_depth_test = true
		_nameplate.position = Vector3(0.0, 4.15, 0.0)
		add_child(_nameplate)
		_update_nameplate()
	_sync_shader_hp()

func _sync_shader_hp() -> void:
	if _rock_shader_mat:
		var ratio := clampf(float(hp) / maxf(1.0, float(max_hp)), 0.0, 1.0)
		_rock_shader_mat.set_shader_parameter("hp_ratio", ratio)

func _update_nameplate() -> void:
	if is_instance_valid(_nameplate):
		_nameplate.text = "Lv.%d %s\n[%d / %d]" % [level, stone_name, hp, max_hp]

func _process(delta: float) -> void:
	if is_dead:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_respawn()
		return

	var hp_ratio := float(hp) / maxf(1.0, float(max_hp))
	var freq := 2.4 + (1.0 - hp_ratio) * 5.0
	_pulse_time += delta * freq
	var pulse := 0.5 + 0.5 * sin(_pulse_time)
	if _magma_mat:
		_magma_mat.emission_energy_multiplier = 2.4 + (1.0 - hp_ratio) * 2.2 + pulse * 2.1
	if _light_node:
		_light_node.light_energy = 2.4 + pulse * 1.8
	if _beam_mat:
		_beam_mat.albedo_color = Color(_glow_col.r, _glow_col.g, _glow_col.b, 0.09 + pulse * 0.09)
	if is_instance_valid(_orbit_ring):
		_orbit_ring.rotate_y(delta * (0.95 + (1.0 - hp_ratio) * 1.4))
		_orbit_ring.position.y = 1.85 + sin(_pulse_time * 0.7) * 0.14

# ==============================================================================
# COMBAT TARGET INTERFACE (Shared contract with CombatManager & PlayerController3D)
# ==============================================================================
func get_defense_stats() -> Dictionary:
	return { "phys_def": phys_def, "mag_def": mag_def }

func take_damage(amount: int, attacker: Node3D, hit_info: Dictionary = {}) -> void:
	if is_dead or amount <= 0:
		return
	hp = maxi(0, hp - amount)
	_update_nameplate()
	_sync_shader_hp()

	CombatVFXBuilder.spawn_hit_sparks(get_tree().current_scene, global_position + Vector3(0.0, 1.6, 0.0), _glow_col)

	FloatingDamageText.spawn(
		get_tree().current_scene,
		global_position + Vector3(0.0, 3.4, 0.0),
		amount,
		bool(hit_info.get("is_crit", false)),
		bool(hit_info.get("is_pierce", false)),
		false
	)

	if is_instance_valid(_visual_root):
		var tw := create_tween()
		tw.tween_property(_visual_root, "position:x", 0.14, 0.04)
		tw.tween_property(_visual_root, "position:x", -0.12, 0.04)
		tw.tween_property(_visual_root, "position:x", 0.0, 0.05)

	if hp <= 0:
		_shatter(attacker)
		return

	_check_wave_thresholds(attacker)

func get_target_info() -> Dictionary:
	return {
		"name": stone_name,
		"level": level,
		"hp": hp,
		"max_hp": max_hp,
		"archetype": "metin_stone"
	}

func _check_wave_thresholds(attacker: Node3D) -> void:
	var hp_ratio := float(hp) / maxf(1.0, float(max_hp))
	for th_val in wave_thresholds:
		var th := float(th_val)
		if hp_ratio <= th and not triggered_thresholds.has(th):
			triggered_thresholds[th] = true
			_spawn_defender_wave(attacker)

func _spawn_defender_wave(attacker: Node3D) -> void:
	var scene_root := get_tree().current_scene
	if not is_instance_valid(scene_root) or wave_mobs.is_empty():
		return

	CombatVFXBuilder.spawn_buff_aura_vfx(self, _glow_col)
	GameManager.emit_signal("system_message", "Il %s evoca guardiani a difesa!" % stone_name, "warning")
	for i in range(wave_count):
		var angle := TAU * float(i) / float(wave_count)
		var sx := global_position.x + cos(angle) * 3.5
		var sz := global_position.z + sin(angle) * 3.5
		var spawn_pos := Vector3(sx, ProceduralTerrain.get_height_at(sx, sz), sz)
		var chosen_mob_id := str(wave_mobs[i % wave_mobs.size()])
		var guard := EnemyAI.new()
		guard.setup(chosen_mob_id, spawn_pos, true, attacker)
		scene_root.add_child(guard)

func _shatter(killer: Node3D) -> void:
	is_dead = true
	if is_instance_valid(_collision_shape):
		_collision_shape.disabled = true
	if is_instance_valid(_visual_root):
		_visual_root.visible = false
	if is_instance_valid(_nameplate):
		_nameplate.visible = false

	GameManager.add_exp(exp_reward)
	var loot_rolls := CombatManager.roll_mob_loot(metin_id)
	var scene_root := get_tree().current_scene
	if is_instance_valid(scene_root):
		var yx := global_position.x
		var yz := global_position.z + 1.65
		var yang_drop := LootDrop.new()
		yang_drop.setup_yang(randi_range(yang_min, yang_max), Vector3(yx, ProceduralTerrain.get_height_at(yx, yz), yz))
		scene_root.add_child(yang_drop)
		for i in range(loot_rolls.size()):
			var roll := loot_rolls[i]
			var ang := TAU * float(i) / float(maxi(1, loot_rolls.size()))
			var lx := global_position.x + cos(ang) * 2.25
			var lz := global_position.z + sin(ang) * 2.25
			var drop := LootDrop.new()
			drop.setup_item(str(roll.get("item_id", "")), int(roll.get("qty", 1)), Vector3(lx, ProceduralTerrain.get_height_at(lx, lz), lz))
			scene_root.add_child(drop)

	CombatManager.emit_signal("entity_killed", killer, self, loot_rolls)
	GameManager.emit_signal("system_message", "%s distrutto!" % stone_name, "success")
	_respawn_timer = respawn_sec

func _respawn() -> void:
	is_dead = false
	hp = max_hp
	triggered_thresholds.clear()
	global_position = spawn_position
	if is_instance_valid(_collision_shape):
		_collision_shape.disabled = false
	if is_instance_valid(_visual_root):
		_visual_root.visible = true
	if is_instance_valid(_nameplate):
		_nameplate.visible = true
	_update_nameplate()
	_sync_shader_hp()
	GameManager.emit_signal("system_message", "Un nuovo %s e caduto dal cielo!" % stone_name, "info")
