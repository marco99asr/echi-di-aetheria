extends Area3D
class_name LootDrop
# Physical ground loot drop (sculpted Yang coin stack or ornate item coffer)
# collectable via [Z] or left-click.

@export var item_id: String = ""
@export var qty: int = 1
@export var yang_amount: int = 0
@export var lifetime_sec: float = 90.0

# Online: se valorizzato, la raccolta invia PICKUP_LOOT al server (autoritativo).
var server_drop_id: String = ""
var net_ref: NetClient = null

var _collected: bool = false
var _mesh_node: Node3D = null
var _label_node: Label3D = null

func setup_item(p_item_id: String, p_qty: int, world_pos: Vector3) -> void:
	item_id = p_item_id
	qty = maxi(1, p_qty)
	yang_amount = 0
	global_position = world_pos

func setup_yang(amount: int, world_pos: Vector3) -> void:
	item_id = ""
	qty = 1
	yang_amount = maxi(1, amount)
	global_position = world_pos

func _ready() -> void:
	add_to_group("loot_drops")
	collision_layer = 8
	collision_mask = 0
	input_ray_pickable = true
	_build_visuals()

func _build_visuals() -> void:
	if not has_node("CollisionShape3D"):
		var col := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 0.68
		col.shape = sph
		col.position = Vector3(0.0, 0.4, 0.0)
		add_child(col)

	var accent := Color(1.0, 0.88, 0.26)
	var title := "%d Yang" % yang_amount
	var show_beam := false

	if yang_amount <= 0 and item_id != "":
		var meta: Dictionary = DataManager.get_item(item_id)
		var base_name := str(meta.get("name", item_id))
		title = base_name if qty <= 1 else "%s x%d" % [base_name, qty]
		var rarity := str(meta.get("rarity", "common"))
		match rarity:
			"uncommon":
				accent = Color(0.45, 0.96, 0.55)
			"rare":
				accent = Color(0.38, 0.78, 1.0)
				show_beam = true
			"epic":
				accent = Color(0.84, 0.42, 1.0)
				show_beam = true
			_:
				accent = Color(0.95, 0.92, 0.86)

	_mesh_node = Node3D.new()
	_mesh_node.position = Vector3(0.0, 0.26, 0.0)
	add_child(_mesh_node)

	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = accent
	glow_mat.emission_enabled = true
	glow_mat.emission = accent
	glow_mat.emission_energy_multiplier = 1.65
	glow_mat.metallic = 0.72
	glow_mat.roughness = 0.24

	if yang_amount > 0:
		# Stacked Gold Yang Coins
		for i in range(3):
			var c_mi := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.20 - float(i) * 0.02
			cyl.bottom_radius = 0.21 - float(i) * 0.02
			cyl.height = 0.06
			c_mi.mesh = cyl
			c_mi.material_override = glow_mat
			c_mi.position = Vector3(sin(float(i) * 2.1) * 0.05, float(i) * 0.055, cos(float(i) * 2.1) * 0.05)
			_mesh_node.add_child(c_mi)
	else:
		# Sculpted Dark-Wood Treasure Coffer with Glowing Rarity Clasp
		var oak_mat := StandardMaterial3D.new()
		oak_mat.albedo_color = Color(0.24, 0.14, 0.08)
		oak_mat.roughness = 0.72
		var chest := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.42, 0.26, 0.30)
		chest.mesh = bm
		chest.material_override = oak_mat
		_mesh_node.add_child(chest)

		var trim := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.45, 0.08, 0.33)
		trim.mesh = tm
		trim.material_override = glow_mat
		trim.position = Vector3(0.0, 0.09, 0.0)
		_mesh_node.add_child(trim)

	_label_node = Label3D.new()
	_label_node.text = title
	_label_node.font_size = 28
	_label_node.outline_size = 8
	_label_node.modulate = accent
	_label_node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label_node.no_depth_test = true
	_label_node.position = Vector3(0.0, 0.92, 0.0)
	add_child(_label_node)

	if show_beam:
		var beam := MeshInstance3D.new()
		var cyl_b := CylinderMesh.new()
		cyl_b.top_radius = 0.02
		cyl_b.bottom_radius = 0.14
		cyl_b.height = 2.6
		beam.mesh = cyl_b
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(accent.r, accent.g, accent.b, 0.32)
		bmat.emission_enabled = true
		bmat.emission = accent
		bmat.emission_energy_multiplier = 2.4
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.material_override = bmat
		beam.position = Vector3(0.0, 1.35, 0.0)
		add_child(beam)

func _process(delta: float) -> void:
	lifetime_sec -= delta
	if lifetime_sec <= 0.0:
		queue_free()
		return
	if is_instance_valid(_mesh_node):
		_mesh_node.rotate_y(1.8 * delta)
		_mesh_node.position.y = 0.26 + sin(float(Time.get_ticks_msec()) * 0.005) * 0.07

func collect() -> bool:
	if _collected:
		return false
	# Online: il server decide e risponde con LOOT_DESPAWNED + INVENTORY_SYNC.
	if server_drop_id != "" and net_ref != null:
		_collected = true
		net_ref.send_pickup_loot(server_drop_id)
		visible = false
		return true
	if yang_amount > 0:
		_collected = true
		GameManager.add_yang(yang_amount)
		GameManager.emit_signal("system_message", "+%d Yang raccolti." % yang_amount, "info")
		queue_free()
		return true

	if item_id != "":
		var added := InventoryManager.add_item(item_id, qty, 0)
		if not added.is_empty():
			_collected = true
			var meta: Dictionary = DataManager.get_item(item_id)
			GameManager.emit_signal("system_message", "Ottenuto: %s x%d" % [str(meta.get("name", item_id)), qty], "success")
			queue_free()
			return true
	return false
