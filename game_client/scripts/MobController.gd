extends CharacterBody3D
class_name MobController

var entity_id: int = 0
var template_id: int = 101
var mob_name: String = "Segugio d'Ombra"
var level: int = 1
var hp: int = 240
var max_hp: int = 240
var is_dead: bool = false

var target_position: Vector3 = Vector3.ZERO
var target_rotation_y: float = 0.0
var _anim_phase: float = 0.0

@onready var visual_mesh: MeshInstance3D = $VisualMesh
@onready var hp_bar: ProgressBar = $Nameplate/SubViewport/VBoxContainer/HPBar
@onready var name_label: Label = $Nameplate/SubViewport/VBoxContainer/NameLabel

func _ready() -> void:
	add_to_group("mobs")
	target_position = global_position
	update_nameplate()
	_style_nameplate()
	_load_3d_glb_model()

func _style_nameplate() -> void:
	if hp_bar:
		var bg_style := StyleBoxFlat.new()
		bg_style.bg_color = Color(0.10, 0.03, 0.03, 0.9)
		bg_style.set_corner_radius_all(3)
		hp_bar.add_theme_stylebox_override("background", bg_style)
		var fill_style := StyleBoxFlat.new()
		fill_style.bg_color = Color(0.82, 0.16, 0.18)
		fill_style.set_corner_radius_all(3)
		hp_bar.add_theme_stylebox_override("fill", fill_style)
		hp_bar.show_percentage = false
	if name_label:
		name_label.add_theme_font_size_override("font_size", 11)
		name_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.70))
		name_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
		name_label.add_theme_constant_override("outline_size", 4)

func setup_data(data: Dictionary) -> void:
	entity_id = int(data.get("entity_id", 0))
	template_id = int(data.get("template_id", 101))
	mob_name = str(data.get("name", "Segugio d'Ombra"))
	level = int(data.get("level", 1))
	hp = int(data.get("hp", 240))
	max_hp = int(data.get("max_hp", 240))
	var pos = data.get("position", {})
	global_position = Vector3(pos.get("x", 0.0), pos.get("y", 0.0), pos.get("z", 0.0))
	target_position = global_position
	update_nameplate()
	_load_3d_glb_model()

func _load_3d_glb_model() -> void:
	var mob_info: Dictionary = GameData.get_mob(template_id)
	var model_res_path: String = str(mob_info.get("model_path", "res://assets/models/mob_" + str(template_id) + ".glb"))
	var abs_path: String = ProjectSettings.globalize_path(model_res_path)
	if not FileAccess.file_exists(abs_path):
		return

	var gltf_doc := GLTFDocument.new()
	var gltf_state := GLTFState.new()
	var err := gltf_doc.append_from_file(abs_path, gltf_state)
	if err == OK:
		var generated_node := gltf_doc.generate_scene(gltf_state)
		if generated_node:
			generated_node.name = "GeneratedGLBMesh"
			var old_glb = get_node_or_null("GeneratedGLBMesh")
			if old_glb:
				old_glb.queue_free()
			add_child(generated_node)
			if visual_mesh:
				visual_mesh.visible = false

func update_nameplate() -> void:
	if name_label:
		name_label.text = "Lv." + str(level) + " " + mob_name
	if hp_bar:
		hp_bar.max_value = max_hp
		hp_bar.value = hp

func update_server_position(pos: Vector3, rot_y: float) -> void:
	target_position = pos
	target_rotation_y = rot_y

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	var dist_to_target := global_position.distance_to(target_position)
	global_position = global_position.lerp(target_position, 10.0 * delta)
	rotation.y = lerp_angle(rotation.y, target_rotation_y, 10.0 * delta)

	var target_vis := get_node_or_null("GeneratedGLBMesh") as Node3D
	if not target_vis:
		target_vis = visual_mesh
	if target_vis:
		var moving := dist_to_target > 0.08
		_anim_phase += delta * (10.5 if moving else 2.8)
		if moving:
			target_vis.position.y = absf(sin(_anim_phase)) * 0.14
			target_vis.rotation.z = sin(_anim_phase) * 0.07
		else:
			target_vis.position.y = lerpf(target_vis.position.y, sin(_anim_phase) * 0.03, 8.0 * delta)
			target_vis.rotation.z = lerpf(target_vis.rotation.z, 0.0, 8.0 * delta)

func on_hit(damage: int, remaining_hp: int, is_crit: bool, is_pierce: bool) -> void:
	hp = remaining_hp
	update_nameplate()
	_spawn_floating_damage(damage, is_crit, is_pierce)
	
	var target_vis: Node3D = get_node_or_null("GeneratedGLBMesh")
	if not target_vis:
		target_vis = get_node_or_null("VisualMesh")
	if target_vis:
		var tween = create_tween()
		tween.tween_property(target_vis, "scale", Vector3(1.2, 0.8, 1.2), 0.08)
		tween.tween_property(target_vis, "scale", Vector3(1.0, 1.0, 1.0), 0.1)

func _spawn_floating_damage(damage: int, is_crit: bool, is_pierce: bool) -> void:
	if damage <= 0:
		return
	var lbl := Label3D.new()
	var prefix := ""
	var col := Color(1.0, 0.94, 0.65)
	var fsize := 34
	if is_crit:
		prefix = "CRIT! "
		col = Color(1.0, 0.24, 0.24)
		fsize = 48
	elif is_pierce:
		prefix = "TRAF! "
		col = Color(0.35, 0.92, 1.0)
		fsize = 42
	lbl.text = prefix + "-" + str(damage)
	lbl.font_size = fsize
	lbl.outline_size = 10
	lbl.modulate = col
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	var jitter_x := randf_range(-0.35, 0.35)
	lbl.position = Vector3(jitter_x, 2.0, 0.0)
	add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", 3.3, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.75).set_delay(0.15)
	tw.chain().tween_callback(lbl.queue_free)

func on_death() -> void:
	is_dead = true
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector3.ZERO, 0.4)
	tween.tween_callback(queue_free)
