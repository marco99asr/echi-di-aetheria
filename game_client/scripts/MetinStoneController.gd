extends StaticBody3D
class_name MetinStoneController

var entity_id: int = 0
var template_id: int = 8001
var stone_name: String = "Roccia Metin del Dolore"
var level: int = 5
var hp: int = 10000
var max_hp: int = 10000
var is_dead: bool = false
var _pulse_time: float = 0.0
var _magma_mat: StandardMaterial3D = null
var _metin_light: OmniLight3D = null
var _metin_core: Node3D = null

@onready var hp_bar: ProgressBar = $Nameplate/SubViewport/VBoxContainer/HPBar
@onready var name_label: Label = $Nameplate/SubViewport/VBoxContainer/NameLabel
@onready var crystal_mesh: MeshInstance3D = $VisualMesh/Crystal

func _ready() -> void:
	add_to_group("metins")
	update_nameplate()
	_style_nameplate()
	_build_volcanic_metin_stone()
	_load_3d_glb_model()

func _build_volcanic_metin_stone() -> void:
	# Authentic met1n2 volcanic meteor rock: scorched crater, dark basalt shards,
	# glowing molten magma veins, pulsing crimson-violet light & rising embers!
	if has_node("VolcanicMetinRig"):
		return
	var base_vis := get_node_or_null("VisualMesh") as Node3D
	if base_vis:
		base_vis.visible = false

	var rig := Node3D.new()
	rig.name = "VolcanicMetinRig"
	add_child(rig)
	_metin_core = rig

	var basalt := StandardMaterial3D.new()
	basalt.albedo_color = Color(0.11, 0.09, 0.10)
	basalt.roughness = 0.88
	basalt.metallic = 0.18

	var scorched := StandardMaterial3D.new()
	scorched.albedo_color = Color(0.08, 0.06, 0.06)
	scorched.roughness = 0.96

	_magma_mat = StandardMaterial3D.new()
	_magma_mat.albedo_color = Color(1.0, 0.28, 0.08)
	_magma_mat.emission_enabled = true
	_magma_mat.emission = Color(1.0, 0.25, 0.06)
	_magma_mat.emission_energy_multiplier = 3.2
	_magma_mat.roughness = 0.25

	# 1. Scorched impact crater disc & glowing fissure ring on ground
	var crater := MeshInstance3D.new()
	var cmesh := CylinderMesh.new()
	cmesh.top_radius = 2.6
	cmesh.bottom_radius = 2.85
	cmesh.height = 0.12
	cmesh.radial_segments = 14
	crater.mesh = cmesh
	crater.material_override = scorched
	crater.position = Vector3(0.0, 0.06, 0.0)
	rig.add_child(crater)

	var fissure := MeshInstance3D.new()
	var ftorus := TorusMesh.new()
	ftorus.inner_radius = 1.55
	ftorus.outer_radius = 1.95
	fissure.mesh = ftorus
	fissure.material_override = _magma_mat
	fissure.position = Vector3(0.0, 0.10, 0.0)
	fissure.scale = Vector3(1.0, 0.15, 1.0)
	rig.add_child(fissure)

	# 2. Central jagged volcanic meteor core (layered angled basalt monolith blocks)
	var chunks := [
		[Vector3(0.0, 1.45, 0.0), Vector3(1.75, 2.75, 1.65), Vector3(8.0, 18.0, -6.0)],
		[Vector3(-0.65, 1.05, 0.45), Vector3(1.15, 1.95, 1.05), Vector3(-16.0, 42.0, 18.0)],
		[Vector3(0.70, 1.15, -0.35), Vector3(1.10, 2.05, 1.10), Vector3(14.0, -32.0, -15.0)],
		[Vector3(0.05, 2.55, 0.08), Vector3(1.05, 1.35, 0.95), Vector3(-10.0, 28.0, 12.0)]
	]
	for ch in chunks:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = ch[1]
		mi.mesh = bm
		mi.material_override = basalt
		mi.position = ch[0]
		mi.rotation_degrees = ch[2]
		rig.add_child(mi)

	# 3. Molten magma veins piercing out of the volcanic rock
	for rot_y in [0.0, 58.0, 122.0, 195.0, 265.0]:
		var vein := MeshInstance3D.new()
		var vm := BoxMesh.new()
		vm.size = Vector3(0.18, 2.4, 1.92)
		vein.mesh = vm
		vein.material_override = _magma_mat
		vein.position = Vector3(0.0, 1.35, 0.0)
		vein.rotation_degrees = Vector3(12.0, rot_y, -10.0)
		rig.add_child(vein)

	# 4. Ring of scattered basalt impact debris boulders around crater rim
	for i in range(8):
		var angle := float(i) * TAU / 8.0
		var r := 2.15 + float(i % 2) * 0.35
		var rock := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.36 + float(i % 3) * 0.12
		sm.height = sm.radius * 1.6
		rock.mesh = sm
		rock.material_override = basalt
		rock.position = Vector3(cos(angle) * r, 0.28, sin(angle) * r)
		rock.scale = Vector3(1.2, 0.72, 0.95)
		rig.add_child(rock)

	# 5. Pulsing molten light & rising volcanic embers
	_metin_light = OmniLight3D.new()
	_metin_light.light_color = Color(1.0, 0.35, 0.12)
	_metin_light.light_energy = 2.6
	_metin_light.omni_range = 12.0
	_metin_light.position = Vector3(0.0, 2.2, 0.0)
	rig.add_child(_metin_light)

	var embers := GPUParticles3D.new()
	embers.amount = 36
	embers.lifetime = 2.4
	embers.position = Vector3(0.0, 1.2, 0.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.4
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 28.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 2.4
	pm.gravity = Vector3(0.0, 0.35, 0.0)
	embers.process_material = pm
	var em := SphereMesh.new()
	em.radius = 0.08
	em.height = 0.16
	em.material = _magma_mat
	embers.draw_pass_1 = em
	rig.add_child(embers)

func _load_3d_glb_model() -> void:
	# Keep our richer VolcanicMetinRig visible so Metin Stones always look
	# unmistakably like molten met1n2 meteor rocks; only load .glb if rig is absent.
	if has_node("VolcanicMetinRig"):
		return
	var mob_info: Dictionary = GameData.get_mob(template_id)
	var model_res_path: String = str(mob_info.get("model_path", "res://assets/models/metin_stone_" + str(template_id) + ".glb"))
	var abs_path: String = ProjectSettings.globalize_path(model_res_path)
	if not FileAccess.file_exists(abs_path):
		return

	var gltf_doc := GLTFDocument.new()
	var gltf_state := GLTFState.new()
	var err := gltf_doc.append_from_file(abs_path, gltf_state)
	if err == OK:
		var generated_node := gltf_doc.generate_scene(gltf_state)
		if generated_node:
			generated_node.name = "GeneratedGLBMonolith"
			var old_glb = get_node_or_null("GeneratedGLBMonolith")
			if old_glb:
				old_glb.queue_free()
			add_child(generated_node)
			var base_vis := get_node_or_null("VisualMesh") as Node3D
			if base_vis:
				base_vis.visible = false

func _style_nameplate() -> void:
	if hp_bar:
		var bg_style := StyleBoxFlat.new()
		bg_style.bg_color = Color(0.07, 0.03, 0.12, 0.92)
		bg_style.set_corner_radius_all(3)
		hp_bar.add_theme_stylebox_override("background", bg_style)
		var fill_style := StyleBoxFlat.new()
		fill_style.bg_color = Color(0.60, 0.22, 0.88)
		fill_style.set_corner_radius_all(3)
		hp_bar.add_theme_stylebox_override("fill", fill_style)
		hp_bar.show_percentage = false
	if name_label:
		name_label.add_theme_font_size_override("font_size", 12)
		name_label.add_theme_color_override("font_color", Color(0.86, 0.68, 1.0))
		name_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.92))
		name_label.add_theme_constant_override("outline_size", 4)

func setup_data(data: Dictionary) -> void:
	entity_id = int(data.get("entity_id", 0))
	template_id = int(data.get("template_id", 8001))
	stone_name = str(data.get("name", "Roccia Metin del Dolore"))
	level = int(data.get("level", 5))
	hp = int(data.get("hp", 10000))
	max_hp = int(data.get("max_hp", 10000))
	var pos = data.get("position", {})
	global_position = Vector3(pos.get("x", 0.0), pos.get("y", 0.0), pos.get("z", 15.0))
	update_nameplate()
	_load_3d_glb_model()

func update_nameplate() -> void:
	if name_label:
		name_label.text = "Lv." + str(level) + " " + stone_name
	if hp_bar:
		hp_bar.max_value = max_hp
		hp_bar.value = hp

func _process(delta: float) -> void:
	if is_dead:
		return
	_pulse_time += delta * 2.6
	var pulse := 0.5 + 0.5 * sin(_pulse_time)
	if _magma_mat:
		_magma_mat.emission_energy_multiplier = 2.4 + pulse * 2.2
	if _metin_light:
		_metin_light.light_energy = 2.0 + pulse * 1.4

func on_hit(damage: int, remaining_hp: int, is_crit: bool, is_pierce: bool) -> void:
	hp = remaining_hp
	update_nameplate()
	_spawn_floating_damage(damage, is_crit, is_pierce)

	# Hit impact quake on the volcanic meteor rock
	var target_vis: Node3D = _metin_core if is_instance_valid(_metin_core) else crystal_mesh
	if target_vis:
		var tween = create_tween()
		tween.tween_property(target_vis, "position:x", 0.14, 0.04)
		tween.tween_property(target_vis, "position:x", -0.12, 0.04)
		tween.tween_property(target_vis, "position:x", 0.0, 0.06)

func _spawn_floating_damage(damage: int, is_crit: bool, is_pierce: bool) -> void:
	if damage <= 0:
		return
	var lbl := Label3D.new()
	var prefix := ""
	var col := Color(0.92, 0.78, 1.0)
	var fsize := 38
	if is_crit:
		prefix = "CRIT! "
		col = Color(1.0, 0.24, 0.24)
		fsize = 54
	elif is_pierce:
		prefix = "TRAF! "
		col = Color(0.35, 0.92, 1.0)
		fsize = 46
	lbl.text = prefix + "-" + str(damage)
	lbl.font_size = fsize
	lbl.outline_size = 12
	lbl.modulate = col
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position = Vector3(randf_range(-0.5, 0.5), 3.2, 0.0)
	add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", 4.8, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.85).set_delay(0.15)
	tw.chain().tween_callback(lbl.queue_free)

func on_wave_spawn(wave_index: int, message: String) -> void:
	print("[MetinStone] Wave ", wave_index, " spawned: ", message)
	if crystal_mesh:
		var tween = create_tween()
		tween.tween_property(crystal_mesh, "scale", Vector3(1.3, 1.3, 1.3), 0.2)
		tween.tween_property(crystal_mesh, "scale", Vector3(1.0, 1.0, 1.0), 0.3)

func on_death() -> void:
	is_dead = true
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector3.ZERO, 0.6)
	tween.tween_callback(queue_free)
