extends Node3D
class_name DropItemController

var drop_id: int = 0
var item_id: int = 1
var item_name: String = "Yang"
var count: int = 1
var owner_player_id: int = 0

@onready var label: Label3D = $Label3D
@onready var prop_mesh: MeshInstance3D = $VisualMesh

var initial_y: float = 0.0

func _ready() -> void:
	add_to_group("drops")
	initial_y = global_position.y
	update_visuals()
	_load_3d_glb_model()

func setup_data(data: Dictionary) -> void:
	drop_id = int(data.get("drop_id", 0))
	item_id = int(data.get("item_id", 1))
	item_name = str(data.get("item_name", "Yang"))
	count = int(data.get("count", 1))
	owner_player_id = int(data.get("owner_player_id", 0))
	var pos = data.get("position", {})
	global_position = Vector3(pos.get("x", 0.0), pos.get("y", 0.0), pos.get("z", 0.0))
	initial_y = global_position.y
	update_visuals()
	_load_3d_glb_model()

func _load_3d_glb_model() -> void:
	var item_info: Dictionary = GameData.get_item(item_id)
	var model_res_path: String = str(item_info.get("model_path", "res://assets/models/prop_" + str(item_id) + ".glb"))
	var abs_path: String = ProjectSettings.globalize_path(model_res_path)
	if not FileAccess.file_exists(abs_path):
		return

	var gltf_doc := GLTFDocument.new()
	var gltf_state := GLTFState.new()
	var err := gltf_doc.append_from_file(abs_path, gltf_state)
	if err == OK:
		var generated_node := gltf_doc.generate_scene(gltf_state)
		if generated_node:
			generated_node.name = "GeneratedGLBProp"
			var old_glb = get_node_or_null("GeneratedGLBProp")
			if old_glb:
				old_glb.queue_free()
			add_child(generated_node)
			if prop_mesh:
				prop_mesh.visible = false

func update_visuals() -> void:
	if label:
		label.text = item_name if count <= 1 else item_name + " (" + str(count) + ")"
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.outline_size = 8
		var item_meta: Dictionary = GameData.get_item(item_id)
		var item_type := str(item_meta.get("type", ""))
		if item_id == 1:
			label.modulate = Color(1.0, 0.88, 0.30)
		elif item_type == "weapon":
			label.modulate = Color(1.0, 0.65, 0.25)
		elif item_type == "armor":
			label.modulate = Color(0.55, 0.80, 1.0)
		elif item_type == "spirit_stone":
			label.modulate = Color(0.84, 0.45, 1.0)
		elif item_type == "consumable":
			label.modulate = Color(0.50, 1.0, 0.65)
		else:
			label.modulate = Color(0.95, 0.95, 0.95)

		if item_type in ["weapon", "armor", "spirit_stone", "container"]:
			_ensure_loot_beam(label.modulate)

func _ensure_loot_beam(beam_color: Color) -> void:
	if has_node("LootBeam"):
		return
	var beam := MeshInstance3D.new()
	beam.name = "LootBeam"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.04
	cyl.bottom_radius = 0.14
	cyl.height = 2.4
	beam.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(beam_color.r, beam_color.g, beam_color.b, 0.28)
	mat.emission_enabled = true
	mat.emission = beam_color
	mat.emission_energy_multiplier = 1.8
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam.material_override = mat
	beam.position = Vector3(0.0, 1.2, 0.0)
	add_child(beam)

func _process(delta: float) -> void:
	var rot_target: Node3D = get_node_or_null("GeneratedGLBProp")
	if not rot_target:
		rot_target = prop_mesh
	if rot_target:
		rot_target.rotate_y(1.8 * delta)
		var bob = sin(Time.get_ticks_msec() * 0.005) * 0.15
		rot_target.position.y = bob + 0.2
