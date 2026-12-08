extends CharacterBody3D
class_name PlayerController

@export var move_speed := 7.5
@export var acceleration := 45.0
@export var friction := 38.0
@export var rotation_speed := 14.0
@export var attack_range := 3.8

var network: NetworkManager
var is_local_player := true
var player_id := 0
var is_dead := false

# Combat & Targeting
var current_target: Node3D = null
var current_target_id := 0
var last_attack_time := 0.0
var attack_cooldown := 0.75
var target_cycle_index := 0
var target_ring: MeshInstance3D = null
var combo_step := 0

# Procedural Warrior Rig References
var walk_phase := 0.0
var rig_leg_l: Node3D = null
var rig_leg_r: Node3D = null
var rig_arm_l: Node3D = null
var rig_arm_r: Node3D = null
var rig_cape: Node3D = null
var rig_weapon_pivot: Node3D = null
var rig_blade_mat: StandardMaterial3D = null

# Visual Model & Camera Orbit (Decoupled so rotating character NEVER spins the camera!)
@onready var visual_model: Node3D = $VisualModel
@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
var mouse_sensitivity := 0.0035
var key_orbit_speed := 2.2
var is_orbiting := false

# Network sync timer
var sync_timer := 0.0
const SYNC_INTERVAL := 0.05

func _ready() -> void:
	add_to_group("players")
	if camera:
		camera.current = is_local_player
	_decorate_avatar()
	if is_local_player:
		_create_target_ring()

func _exit_tree() -> void:
	if is_instance_valid(target_ring):
		target_ring.queue_free()
		target_ring = null

func _create_target_ring() -> void:
	var ring := MeshInstance3D.new()
	ring.name = "TargetSelectionRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.08
	torus.rings = 24
	torus.ring_segments = 12
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.30, 0.20, 0.9)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.42, 0.18)
	mat.emission_energy_multiplier = 2.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	ring.visible = false
	ring.top_level = true
	add_child(ring)
	target_ring = ring

func _update_target_ring(delta: float) -> void:
	if not is_instance_valid(target_ring):
		return
	if is_dead or not is_instance_valid(current_target) or bool(current_target.get("is_dead")):
		target_ring.visible = false
		return
	target_ring.visible = true
	var ring_scale := 1.65 if current_target.is_in_group("metins") else 1.0
	target_ring.scale = Vector3(ring_scale, 0.25, ring_scale)
	target_ring.global_position = Vector3(
		current_target.global_position.x,
		current_target.global_position.y + 0.08,
		current_target.global_position.z
	)
	target_ring.rotate_y(2.2 * delta)

func _avatar_material(color: Color, metallic: float, roughness: float, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission_energy
	return mat

func _make_part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, node_name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _decorate_avatar() -> void:
	# Replace the placeholder blue capsule with a full met1n2-style Oriental Warrior
	# silhouette: Dark Steel plate armor, gold trim, lamellar pauldrons, crimson
	# battle sash & cape, Oriental warrior topknot, articulated legs/arms, and a
	# glowing two-handed Oriental greatsword.
	if not is_instance_valid(visual_model) or visual_model.has_node("WarriorRig"):
		return

	var base_body := visual_model.get_node_or_null("BodyMesh") as Node3D
	if base_body:
		base_body.visible = false
	var base_weapon := visual_model.get_node_or_null("WeaponMesh") as Node3D
	if base_weapon:
		base_weapon.visible = false

	var rig := Node3D.new()
	rig.name = "WarriorRig"
	visual_model.add_child(rig)

	var skin := _avatar_material(Color(0.87, 0.70, 0.54), 0.0, 0.72)
	var black_steel := _avatar_material(Color(0.14, 0.16, 0.20), 0.88, 0.28)
	var silver_steel := _avatar_material(Color(0.72, 0.76, 0.82), 0.94, 0.20)
	var gold := _avatar_material(Color(0.92, 0.72, 0.24), 0.90, 0.24, 0.35)
	var crimson := _avatar_material(Color(0.58, 0.10, 0.11), 0.08, 0.82)
	var dark_hair := _avatar_material(Color(0.08, 0.07, 0.07), 0.12, 0.62)
	var leather := _avatar_material(Color(0.22, 0.13, 0.08), 0.15, 0.78)
	rig_blade_mat = _avatar_material(Color(0.84, 0.89, 0.96), 0.96, 0.16, 0.45)

	# 1. Articulated Legs (Armored Greaves & Boots)
	rig_leg_l = Node3D.new()
	rig_leg_l.position = Vector3(-0.17, 0.88, 0.0)
	rig.add_child(rig_leg_l)
	rig_leg_r = Node3D.new()
	rig_leg_r.position = Vector3(0.17, 0.88, 0.0)
	rig.add_child(rig_leg_r)

	for leg_pivot: Node3D in [rig_leg_l, rig_leg_r]:
		var thigh := CylinderMesh.new()
		thigh.top_radius = 0.13
		thigh.bottom_radius = 0.11
		thigh.height = 0.44
		_make_part(leg_pivot, thigh, crimson, Vector3(0.0, -0.22, 0.0), "Thigh")
		var shin := CylinderMesh.new()
		shin.top_radius = 0.11
		shin.bottom_radius = 0.095
		shin.height = 0.42
		_make_part(leg_pivot, shin, black_steel, Vector3(0.0, -0.62, 0.0), "Greave")
		var boot := BoxMesh.new()
		boot.size = Vector3(0.18, 0.14, 0.30)
		_make_part(leg_pivot, boot, leather, Vector3(0.0, -0.82, -0.05), "Boot")

	# 2. Armored Torso (Dark Steel Cuirass + Gold Dragon Chest Emblem + Lamellar Tassets)
	var torso := BoxMesh.new()
	torso.size = Vector3(0.58, 0.64, 0.34)
	_make_part(rig, torso, black_steel, Vector3(0.0, 1.24, 0.0), "Cuirass")

	var chest_trim := BoxMesh.new()
	chest_trim.size = Vector3(0.42, 0.44, 0.38)
	_make_part(rig, chest_trim, gold, Vector3(0.0, 1.28, -0.01), "ChestTrim")

	var belt := BoxMesh.new()
	belt.size = Vector3(0.64, 0.14, 0.39)
	_make_part(rig, belt, gold, Vector3(0.0, 0.94, 0.0), "Belt")

	# Oriental armored waist skirt / tassets
	var tasset_front := BoxMesh.new()
	tasset_front.size = Vector3(0.32, 0.42, 0.07)
	var tf := _make_part(rig, tasset_front, crimson, Vector3(0.0, 0.72, -0.19), "TassetFront")
	tf.rotation_degrees.x = -8.0

	var tasset_side := BoxMesh.new()
	tasset_side.size = Vector3(0.08, 0.38, 0.28)
	_make_part(rig, tasset_side, black_steel, Vector3(-0.33, 0.74, 0.0), "TassetLeft")
	_make_part(rig, tasset_side, black_steel, Vector3( 0.33, 0.74, 0.0), "TassetRight")

	# 3. Layered Oriental Lamellar Pauldrons (Iconic met1n2 Black Steel Armor shoulders!)
	for sx in [-1.0, 1.0]:
		var p_base := BoxMesh.new()
		p_base.size = Vector3(0.30, 0.22, 0.36)
		var pb := _make_part(rig, p_base, black_steel, Vector3(sx * 0.42, 1.48, 0.0), "PauldronBase")
		pb.rotation_degrees.z = -sx * 22.0
		var p_ridge := BoxMesh.new()
		p_ridge.size = Vector3(0.34, 0.08, 0.40)
		var pr := _make_part(rig, p_ridge, gold, Vector3(sx * 0.44, 1.56, 0.0), "PauldronTrim")
		pr.rotation_degrees.z = -sx * 22.0

	# 4. Head + Warrior Topknot Hairstyle + Headband
	var head := SphereMesh.new()
	head.radius = 0.21
	head.height = 0.44
	_make_part(rig, head, skin, Vector3(0.0, 1.76, 0.0), "Head")

	var hair_cap := SphereMesh.new()
	hair_cap.radius = 0.22
	hair_cap.height = 0.28
	_make_part(rig, hair_cap, dark_hair, Vector3(0.0, 1.84, 0.03), "HairCap")

	var topknot := CylinderMesh.new()
	topknot.top_radius = 0.06
	topknot.bottom_radius = 0.09
	topknot.height = 0.26
	var tk := _make_part(rig, topknot, dark_hair, Vector3(0.0, 2.02, 0.08), "Topknot")
	tk.rotation_degrees.x = -24.0

	var headband := CylinderMesh.new()
	headband.top_radius = 0.225
	headband.bottom_radius = 0.225
	headband.height = 0.06
	_make_part(rig, headband, gold, Vector3(0.0, 1.83, 0.0), "Headband")

	# 5. Flowing Crimson Battle Cape
	rig_cape = Node3D.new()
	rig_cape.position = Vector3(0.0, 1.48, 0.19)
	rig.add_child(rig_cape)
	var cape_mesh := BoxMesh.new()
	cape_mesh.size = Vector3(0.56, 1.08, 0.05)
	var cape := _make_part(rig_cape, cape_mesh, crimson, Vector3(0.0, -0.52, 0.04), "CapeMesh")
	cape.rotation_degrees.x = 8.0

	# 6. Articulated Arms + Gauntlets + Oriental Greatsword
	rig_arm_l = Node3D.new()
	rig_arm_l.position = Vector3(-0.40, 1.42, 0.0)
	rig.add_child(rig_arm_l)
	rig_arm_r = Node3D.new()
	rig_arm_r.position = Vector3(0.40, 1.42, 0.0)
	rig.add_child(rig_arm_r)

	for arm_pivot: Node3D in [rig_arm_l, rig_arm_r]:
		var sleeve := CylinderMesh.new()
		sleeve.top_radius = 0.10
		sleeve.bottom_radius = 0.085
		sleeve.height = 0.50
		_make_part(arm_pivot, sleeve, black_steel, Vector3(0.0, -0.24, 0.0), "Arm")
		var gauntlet := BoxMesh.new()
		gauntlet.size = Vector3(0.15, 0.18, 0.16)
		_make_part(arm_pivot, gauntlet, gold, Vector3(0.0, -0.50, 0.0), "Gauntlet")

	# Iconic met1n2 Two-Handed Oriental Greatsword mounted to right arm
	rig_weapon_pivot = Node3D.new()
	rig_weapon_pivot.name = "GreatswordPivot"
	rig_weapon_pivot.position = Vector3(0.04, -0.52, -0.10)
	rig_weapon_pivot.rotation_degrees = Vector3(-32.0, 0.0, -8.0)
	rig_arm_r.add_child(rig_weapon_pivot)

	var grip := CylinderMesh.new()
	grip.top_radius = 0.035
	grip.bottom_radius = 0.035
	grip.height = 0.42
	_make_part(rig_weapon_pivot, grip, leather, Vector3(0.0, -0.12, 0.0), "Grip")

	var pommel := SphereMesh.new()
	pommel.radius = 0.065
	pommel.height = 0.13
	_make_part(rig_weapon_pivot, pommel, gold, Vector3(0.0, -0.34, 0.0), "Pommel")

	var guard := BoxMesh.new()
	guard.size = Vector3(0.44, 0.09, 0.12)
	_make_part(rig_weapon_pivot, guard, gold, Vector3(0.0, 0.10, 0.0), "Crossguard")

	var blade := BoxMesh.new()
	blade.size = Vector3(0.16, 1.48, 0.045)
	_make_part(rig_weapon_pivot, blade, rig_blade_mat, Vector3(0.0, 0.88, 0.0), "BladeMain")

	var blade_spine := BoxMesh.new()
	blade_spine.size = Vector3(0.05, 1.38, 0.07)
	_make_part(rig_weapon_pivot, blade_spine, silver_steel, Vector3(0.0, 0.84, 0.0), "BladeSpine")

	var tip := PrismMesh.new()
	tip.size = Vector3(0.16, 0.34, 0.045)
	_make_part(rig_weapon_pivot, tip, rig_blade_mat, Vector3(0.0, 1.79, 0.0), "BladeTip")

func _animate_warrior_locomotion(delta: float, speed_ratio: float) -> void:
	if not is_instance_valid(rig_leg_l) or not is_instance_valid(rig_leg_r):
		return
	if speed_ratio > 0.08:
		walk_phase += delta * (9.5 * clampf(speed_ratio, 0.4, 1.3))
		var swing := sin(walk_phase) * 0.62 * clampf(speed_ratio, 0.0, 1.0)
		rig_leg_l.rotation.x = swing
		rig_leg_r.rotation.x = -swing
		if is_instance_valid(rig_arm_l):
			rig_arm_l.rotation.x = -swing * 0.65
		if is_instance_valid(rig_cape):
			rig_cape.rotation.x = 0.25 + absf(swing) * 0.35
	else:
		walk_phase += delta * 2.0
		rig_leg_l.rotation.x = lerpf(rig_leg_l.rotation.x, 0.0, 10.0 * delta)
		rig_leg_r.rotation.x = lerpf(rig_leg_r.rotation.x, 0.0, 10.0 * delta)
		if is_instance_valid(rig_arm_l):
			rig_arm_l.rotation.x = lerpf(rig_arm_l.rotation.x, sin(walk_phase) * 0.04, 6.0 * delta)
		if is_instance_valid(rig_cape):
			rig_cape.rotation.x = lerpf(rig_cape.rotation.x, 0.08 + sin(walk_phase) * 0.03, 6.0 * delta)

func _is_typing_in_chat() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return focused is LineEdit or focused is TextEdit

func set_dead(value: bool) -> void:
	is_dead = value
	if is_dead:
		velocity = Vector3.ZERO
		current_target = null
		current_target_id = 0
		target_cycle_index = 0
		if network:
			network.send_move(global_position, rotation.y, false)

func _unhandled_input(event: InputEvent) -> void:
	if not is_local_player or is_dead:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			is_orbiting = event.pressed
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			# Release chat focus when clicking into the 3D world
			var focused := get_viewport().gui_get_focus_owner()
			if focused:
				focused.release_focus()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			if has_node("CameraPivot/SpringArm3D"):
				$CameraPivot/SpringArm3D.spring_length = clamp($CameraPivot/SpringArm3D.spring_length - 0.6, 2.5, 18.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if has_node("CameraPivot/SpringArm3D"):
				$CameraPivot/SpringArm3D.spring_length = clamp($CameraPivot/SpringArm3D.spring_length + 0.6, 2.5, 18.0)

	elif event is InputEventKey and event.pressed and not event.echo:
		if _is_typing_in_chat():
			if event.keycode == KEY_ESCAPE:
				get_viewport().gui_release_focus()
			return
		if event.keycode == KEY_1:
			cast_skill(1)
		elif event.keycode == KEY_2:
			cast_skill(2)
		elif event.keycode == KEY_3:
			cast_skill(3)
		elif event.keycode == KEY_4:
			cast_skill(4)
		elif event.keycode == KEY_R:
			use_consumable(10)  # Elisir di Vitalita
		elif event.keycode == KEY_T:
			use_consumable(20)  # Elisir di Spirito

	elif event is InputEventMouseMotion and is_orbiting:
		if camera_pivot:
			camera_pivot.rotate_y(-event.relative.x * mouse_sensitivity)
			var arm = camera_pivot.get_node_or_null("SpringArm3D")
			if arm:
				arm.rotate_x(-event.relative.y * mouse_sensitivity)
				arm.rotation.x = clamp(arm.rotation.x, deg_to_rad(-65), deg_to_rad(25))

func _get_raw_movement_input() -> Vector2:
	if is_dead or _is_typing_in_chat():
		return Vector2.ZERO

	# Combine InputMap actions AND direct physical/logical key polling so WASD + Arrows always work
	var vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")

	var kx := 0.0
	var ky := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		kx -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		kx += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		ky -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		ky += 1.0

	var direct_vec := Vector2(kx, ky)
	if direct_vec.length_squared() > vec.length_squared():
		vec = direct_vec.normalized()
	return vec

func _physics_process(delta: float) -> void:
	if not is_local_player:
		return

	if is_dead:
		velocity = Vector3.ZERO
		_update_target_ring(delta)
		return

	_update_target_ring(delta)

	if not _is_typing_in_chat():
		# Optional Q / E keyboard camera orbit
		if camera_pivot:
			if Input.is_key_pressed(KEY_Q) or Input.is_physical_key_pressed(KEY_Q):
				camera_pivot.rotate_y(key_orbit_speed * delta)
			if Input.is_key_pressed(KEY_E) or Input.is_physical_key_pressed(KEY_E):
				camera_pivot.rotate_y(-key_orbit_speed * delta)

		# Handle Tab Target
		if Input.is_action_just_pressed("tab_target"):
			cycle_tab_target()

		# Handle Attack (Spacebar)
		if Input.is_action_just_pressed("attack"):
			execute_attack()

		# Handle Pickup Drop (Z)
		if Input.is_action_just_pressed("pickup"):
			pickup_nearest_drop()

	# Camera-Relative WASD Movement (Decoupled from VisualModel rotation!)
	var input_dir := _get_raw_movement_input()
	var cam_basis: Basis = camera_pivot.global_transform.basis if camera_pivot else global_transform.basis
	var forward := -cam_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right := cam_basis.x
	right.y = 0.0
	right = right.normalized()

	var direction := (right * input_dir.x + forward * (-input_dir.y)).normalized()

	if direction != Vector3.ZERO:
		velocity.x = move_toward(velocity.x, direction.x * move_speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * move_speed, acceleration * delta)

		# IMPORTANT: Rotate ONLY visual_model (NOT self), so CameraPivot never spins!
		if visual_model:
			var target_rot := atan2(-direction.x, -direction.z)
			visual_model.rotation.y = lerp_angle(visual_model.rotation.y, target_rot, rotation_speed * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta)

	# Gravity
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = 0.0

	move_and_slide()

	# Animate Warrior walk cycle & cape flow
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	_animate_warrior_locomotion(delta, horiz_speed / maxf(move_speed, 0.1))

	# Keep player within world bounds (-95..+95)
	global_position.x = clamp(global_position.x, -95.0, 95.0)
	global_position.z = clamp(global_position.z, -95.0, 95.0)

	# Send network sync
	sync_timer += delta
	if sync_timer >= SYNC_INTERVAL:
		sync_timer = 0.0
		if network:
			var moving := Vector2(velocity.x, velocity.z).length() > 0.15
			var facing_y := visual_model.rotation.y if visual_model else rotation.y
			network.send_move(global_position, facing_y, moving)

func _face_position(target_pos: Vector3) -> void:
	if not visual_model:
		return
	var look_dir := (target_pos - global_position)
	look_dir.y = 0.0
	if look_dir.length_squared() > 0.001:
		look_dir = look_dir.normalized()
		visual_model.rotation.y = atan2(-look_dir.x, -look_dir.z)

func cycle_tab_target() -> void:
	if is_dead:
		return
	var world = get_parent()
	if not world:
		return

	var candidates := []
	for child in world.get_children():
		if (child.is_in_group("mobs") or child.is_in_group("metins")) and not child.get("is_dead"):
			var dist := global_position.distance_to(child.global_position)
			if dist <= 32.0:
				candidates.append({"node": child, "dist": dist})

	if candidates.is_empty():
		current_target = null
		current_target_id = 0
		return

	candidates.sort_custom(func(a, b): return a["dist"] < b["dist"])
	target_cycle_index = (target_cycle_index + 1) % candidates.size()
	var chosen = candidates[target_cycle_index]["node"]
	current_target = chosen
	current_target_id = int(chosen.get("entity_id"))

	print("[Player] Selected Target: ", chosen.name, " (ID: ", current_target_id, ")")
	if network:
		network.send_select_target(current_target_id)

func execute_attack() -> void:
	if is_dead:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - last_attack_time < attack_cooldown:
		return

	if not current_target or not is_instance_valid(current_target) or current_target.get("is_dead"):
		target_cycle_index = -1
		cycle_tab_target()

	last_attack_time = now
	play_attack_swing_animation()

	if not current_target or not is_instance_valid(current_target):
		return

	var dist := global_position.distance_to(current_target.global_position)
	if dist > attack_range:
		print("[Player] Target out of range (", snapped(dist, 0.1), "m > ", attack_range, "m)")
		return

	_face_position(current_target.global_position)
	if network:
		network.send_attack(current_target_id)

func use_consumable(item_id: int) -> void:
	if is_dead or not network:
		return
	network.send_use_item(item_id)

func cast_skill(skill_id: int) -> void:
	if is_dead or not network:
		return

	if skill_id == 3 or skill_id == 4: # Self Buffs (Aura della Spada / Corpo Forte)
		network.send_use_skill(skill_id, 0)
		var aura_color := Color(1.0, 0.35, 0.15) if skill_id == 3 else Color(0.25, 0.72, 1.0)
		play_buff_vfx(aura_color)
		return

	if not current_target or not is_instance_valid(current_target) or current_target.get("is_dead"):
		target_cycle_index = -1
		cycle_tab_target()

	if not current_target or not is_instance_valid(current_target):
		return

	var dist := global_position.distance_to(current_target.global_position)
	if dist > 6.5:
		return

	_face_position(current_target.global_position)

	if skill_id == 1:
		play_attack_swing_animation()
		_spawn_slash_arc_vfx(Color(1.0, 0.80, 0.28), 2.1)
	elif skill_id == 2:
		play_spin_vfx()
		_spawn_slash_arc_vfx(Color(0.35, 0.88, 1.0), 3.6)

	network.send_use_skill(skill_id, current_target_id)

func play_spin_vfx() -> void:
	if visual_model:
		var tween := create_tween()
		tween.tween_property(visual_model, "rotation:y", visual_model.rotation.y + TAU, 0.28)

func play_buff_vfx(aura_color: Color = Color(1.0, 0.35, 0.15)) -> void:
	if rig_blade_mat:
		rig_blade_mat.emission_enabled = true
		rig_blade_mat.emission = aura_color
		rig_blade_mat.emission_energy_multiplier = 3.2
	if is_instance_valid(rig_weapon_pivot):
		var tween := create_tween()
		tween.tween_property(rig_weapon_pivot, "scale", Vector3(1.32, 1.32, 1.32), 0.18)
		tween.tween_property(rig_weapon_pivot, "scale", Vector3(1.0, 1.0, 1.0), 0.28)

	var pulse := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.45
	torus.outer_radius = 0.70
	pulse.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(aura_color.r, aura_color.g, aura_color.b, 0.85)
	mat.emission_enabled = true
	mat.emission = aura_color
	mat.emission_energy_multiplier = 3.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pulse.material_override = mat
	pulse.position = Vector3(0.0, 0.3, 0.0)
	add_child(pulse)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(pulse, "scale", Vector3(2.8, 0.6, 2.8), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(pulse, "position:y", 1.8, 0.45)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(pulse.queue_free)

func _spawn_slash_arc_vfx(arc_color: Color = Color(1.0, 0.92, 0.65), radius: float = 1.6) -> void:
	if not is_instance_valid(visual_model):
		return
	var slash := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius * 0.72
	torus.outer_radius = radius
	slash.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(arc_color.r, arc_color.g, arc_color.b, 0.75)
	mat.emission_enabled = true
	mat.emission = arc_color
	mat.emission_energy_multiplier = 2.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	slash.material_override = mat
	slash.position = Vector3(0.0, 1.15, -0.4)
	slash.scale = Vector3(0.35, 0.12, 0.35)
	visual_model.add_child(slash)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(slash, "scale", Vector3(1.15, 0.12, 1.15), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tw.chain().tween_callback(slash.queue_free)

func play_attack_swing_animation() -> void:
	combo_step = (combo_step + 1) % 3
	if is_instance_valid(rig_arm_r):
		var tween := create_tween()
		if combo_step == 0:
			tween.tween_property(rig_arm_r, "rotation_degrees", Vector3(-110.0, -35.0, 20.0), 0.10)
			tween.tween_property(rig_arm_r, "rotation_degrees", Vector3(30.0, 40.0, -15.0), 0.12)
			tween.tween_property(rig_arm_r, "rotation_degrees", Vector3.ZERO, 0.16)
		elif combo_step == 1:
			tween.tween_property(rig_arm_r, "rotation_degrees", Vector3(-70.0, 55.0, -25.0), 0.10)
			tween.tween_property(rig_arm_r, "rotation_degrees", Vector3(-25.0, -55.0, 25.0), 0.12)
			tween.tween_property(rig_arm_r, "rotation_degrees", Vector3.ZERO, 0.16)
		else:
			tween.tween_property(rig_arm_r, "rotation_degrees", Vector3(-145.0, 0.0, 0.0), 0.11)
			tween.tween_property(rig_arm_r, "rotation_degrees", Vector3(38.0, 0.0, 0.0), 0.13)
			tween.tween_property(rig_arm_r, "rotation_degrees", Vector3.ZERO, 0.16)
	var slash_col := Color(1.0, 0.55, 0.22) if combo_step == 2 else Color(1.0, 0.90, 0.55)
	_spawn_slash_arc_vfx(slash_col, 1.75 if combo_step == 2 else 1.45)

func pickup_nearest_drop() -> void:
	if is_dead:
		return
	var world = get_parent()
	if not world:
		return

	var nearest_drop = null
	var min_dist := 4.5
	for child in world.get_children():
		if child.is_in_group("drops"):
			var d := global_position.distance_to(child.global_position)
			if d < min_dist:
				min_dist = d
				nearest_drop = child

	if nearest_drop and network:
		var drop_id = int(nearest_drop.get("drop_id"))
		network.send_pickup_item(drop_id)
