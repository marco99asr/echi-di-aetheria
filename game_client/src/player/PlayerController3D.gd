extends CharacterBody3D
class_name PlayerController3D
# Modular Aetheria 3rd-person tab-target player controller:
# - Primary movement: Click-to-Move (Left Click); Arrow keys immediately override auto-move (no WASD).
# - Decoupled orbital camera (Right-Click Drag + Scroll Wheel).
# - 4-hit melee Cleave combo (Spacebar) with 4th-hit knockback (3.4m) & stagger (0.35s).
# - Active class skills on Q/W/E/R and 1/2/3/4 + quickbar potions (F1-F4) + Tab-target + Loot (Z).

signal target_changed(target_node: Node3D)
signal combo_step_performed(step_number: int, is_finisher: bool)
signal npc_interacted(npc_type: String)

enum MoveMode { MANUAL_WASD, CLICK_TO_POINT, CHASE_TARGET }

@export var move_speed: float = 7.6
@export var acceleration: float = 48.0
@export var friction: float = 40.0
@export var rotation_speed: float = 15.0
@export var melee_range: float = 3.2
@export var cleave_half_angle_deg: float = 65.0
@export var world_bound_m: float = 540.0

var is_dead: bool = false
var online_authoritative: bool = false
var _net: NetClient = null
var _shake_strength: float = 0.0

# Combat feel (GDD cap. 02 §3.7): screen shake via frustum offset, sicuro con SpringArm.
func _shake_camera(strength: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)

func _apply_camera_shake(delta: float) -> void:
	if _shake_strength <= 0.001:
		return
	if is_instance_valid(camera):
		_shake_strength = maxf(0.0, _shake_strength - delta * 3.0)
		camera.h_offset = randf_range(-1.0, 1.0) * 2.4 * _shake_strength
		camera.v_offset = randf_range(-1.0, 1.0) * 2.4 * _shake_strength
	else:
		_shake_strength = 0.0
	if _shake_strength <= 0.001 and is_instance_valid(camera):
		camera.h_offset = 0.0
		camera.v_offset = 0.0

func bind_net(net: NetClient) -> void:
	_net = net
	if _net != null and not _net.combat_event_received.is_connected(_on_online_combat_event):
		_net.combat_event_received.connect(_on_online_combat_event)

func _on_online_combat_event(payload: Dictionary) -> void:
	# Danni ricevuti dai mob server: applica HP autoritativi e numeri di danno.
	if is_dead or _net == null:
		return
	if str(payload.get("targetId", "")) != _net.local_entity_id:
		return
	var dmg := int(payload.get("damage", 0))
	if dmg <= 0:
		return
	take_damage(dmg, null, {})
var spawn_position: Vector3 = Vector3.ZERO
var _respawn_timer: float = 0.0

# Clear input arbitrage
var move_mode: int = MoveMode.MANUAL_WASD
var click_move_target: Vector3 = Vector3.ZERO
var pending_pickup_drop: Node3D = null
var pending_npc_node: Node3D = null
var pending_npc_type: String = ""

# Targeting
var current_target: Node3D = null
var _target_cycle_index: int = -1
var _target_ring: MeshInstance3D = null
var _click_marker: MeshInstance3D = null

# 4-Hit Combo state
var _combo_index: int = 0
var _combo_reset_timer: float = 0.0
var _attack_cd_timer: float = 0.0
var _walk_phase: float = 0.0

# Rig & Decoupled Camera nodes
var visual_model: Node3D = null
var camera_pivot: Node3D = null
var spring_arm: SpringArm3D = null
var camera: Camera3D = null
var _rig_refs: Dictionary = {}

var _is_orbiting: bool = false
var _mouse_sensitivity: float = 0.0038
var _key_orbit_speed: float = 2.2
var _weapon_shader_mat: ShaderMaterial = null

func _ready() -> void:
	add_to_group("player")
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.45
	spawn_position = global_position
	_ensure_scene_nodes()
	_rig_refs = PlayerAvatarBuilder.build_warrior_rig(visual_model)
	_attach_weapon_upgrade_shader()
	_create_target_ring()
	_create_click_marker()
	GameManager.stats_changed.connect(_on_stats_changed)
	InventoryManager.equipment_changed.connect(_on_equipment_or_upgrade_changed)
	InventoryManager.upgrade_resolved.connect(_on_upgrade_resolved)
	_refresh_weapon_visual_tier()

func _attach_weapon_upgrade_shader() -> void:
	var shader := load("res://assets/shaders/weapon_upgrade_aura.gdshader") as Shader
	if not shader:
		return
	_weapon_shader_mat = ShaderMaterial.new()
	_weapon_shader_mat.shader = shader
	_weapon_shader_mat.set_shader_parameter("base_color", Color(0.84, 0.89, 0.96, 1.0))
	var blade := _rig_refs.get("blade_mesh") as MeshInstance3D
	var tip := _rig_refs.get("blade_tip") as MeshInstance3D
	if is_instance_valid(blade):
		blade.material_override = _weapon_shader_mat
	if is_instance_valid(tip):
		tip.material_override = _weapon_shader_mat

func _exit_tree() -> void:
	if is_instance_valid(_target_ring):
		_target_ring.queue_free()
	if is_instance_valid(_click_marker):
		_click_marker.queue_free()

func _ensure_scene_nodes() -> void:
	if not has_node("CollisionShape3D"):
		var col := CollisionShape3D.new()
		col.name = "CollisionShape3D"
		var cap := CapsuleShape3D.new()
		cap.radius = 0.42
		cap.height = 1.85
		col.shape = cap
		col.position = Vector3(0.0, 0.925, 0.0)
		add_child(col)

	visual_model = get_node_or_null("VisualModel") as Node3D
	if not visual_model:
		visual_model = Node3D.new()
		visual_model.name = "VisualModel"
		add_child(visual_model)

	camera_pivot = get_node_or_null("CameraPivot") as Node3D
	if not camera_pivot:
		camera_pivot = Node3D.new()
		camera_pivot.name = "CameraPivot"
		camera_pivot.position = Vector3(0.0, 1.45, 0.0)
		add_child(camera_pivot)

	spring_arm = camera_pivot.get_node_or_null("SpringArm3D") as SpringArm3D
	if not spring_arm:
		spring_arm = SpringArm3D.new()
		spring_arm.name = "SpringArm3D"
		spring_arm.spring_length = 7.4
		spring_arm.margin = 0.25
		spring_arm.rotation_degrees.x = -28.0
		camera_pivot.add_child(spring_arm)

	camera = spring_arm.get_node_or_null("Camera3D") as Camera3D
	if not camera:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		camera.far = 1600.0
		camera.current = true
		spring_arm.add_child(camera)
	else:
		camera.far = 1600.0

func _create_target_ring() -> void:
	var ring := MeshInstance3D.new()
	ring.name = "TargetSelectionRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.08
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.28, 0.16, 0.92)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.40, 0.16)
	mat.emission_energy_multiplier = 2.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	ring.visible = false
	ring.top_level = true
	add_child(ring)
	_target_ring = ring

func _create_click_marker() -> void:
	var marker := MeshInstance3D.new()
	marker.name = "ClickMoveMarker"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.28
	torus.outer_radius = 0.44
	marker.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.84, 0.24, 0.90)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.80, 0.22)
	mat.emission_energy_multiplier = 2.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker.material_override = mat
	marker.visible = false
	marker.top_level = true
	add_child(marker)
	_click_marker = marker

func _is_typing_in_ui() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return focused is LineEdit or focused is TextEdit

func _is_pointer_over_ui() -> bool:
	var hovered := get_viewport().gui_get_hovered_control()
	return is_instance_valid(hovered) and hovered.mouse_filter != Control.MOUSE_FILTER_IGNORE

func _is_modal_ui_open() -> bool:
	for modal in get_tree().get_nodes_in_group("blocking_modals"):
		if is_instance_valid(modal) and modal is Control and (modal as Control).visible:
			return true
	return false

func _cancel_auto_move() -> void:
	move_mode = MoveMode.MANUAL_WASD
	pending_pickup_drop = null
	pending_npc_node = null
	pending_npc_type = ""
	if is_instance_valid(_click_marker):
		_click_marker.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if is_dead:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_RIGHT:
			_is_orbiting = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed and not _is_pointer_over_ui() and is_instance_valid(spring_arm):
			spring_arm.spring_length = clampf(spring_arm.spring_length - 0.7, 3.2, 16.5)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed and not _is_pointer_over_ui() and is_instance_valid(spring_arm):
			spring_arm.spring_length = clampf(spring_arm.spring_length + 0.7, 3.2, 16.5)
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and not _is_orbiting:
			if _is_pointer_over_ui() or _is_modal_ui_open():
				return
			var focused := get_viewport().gui_get_focus_owner()
			if focused:
				focused.release_focus()
			_handle_left_click_world(mb.position)

	elif event is InputEventMouseMotion and _is_orbiting and is_instance_valid(camera_pivot):
		var mm := event as InputEventMouseMotion
		camera_pivot.rotate_y(-mm.relative.x * _mouse_sensitivity)
		if is_instance_valid(spring_arm):
			spring_arm.rotate_x(-mm.relative.y * _mouse_sensitivity)
			spring_arm.rotation.x = clampf(spring_arm.rotation.x, deg_to_rad(-65.0), deg_to_rad(-10.0))

	elif event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if _is_typing_in_ui():
			if ke.keycode == KEY_ESCAPE:
				get_viewport().gui_release_focus()
			return
		match ke.keycode:
			KEY_1:
				cast_skill_slot(1)
			KEY_2:
				cast_skill_slot(2)
			KEY_3:
				cast_skill_slot(3)
			KEY_4:
				cast_skill_slot(4)
			KEY_F1:
				_trigger_f_slot(0)
			KEY_F2:
				_trigger_f_slot(1)
			KEY_F3:
				_trigger_f_slot(2)
			KEY_F4:
				_trigger_f_slot(3)
			KEY_TAB:
				cycle_tab_target()
			KEY_Z:
				pickup_nearest_drop()

func _trigger_f_slot(slot_idx: int) -> void:
	# F1-F4: usa l'oggetto assegnato nello slot rapido, oppure attiva skill di buff/passive non d'attacco
	var assigned := ""
	if slot_idx >= 0 and slot_idx < InventoryManager.quick_slots.size():
		assigned = str(InventoryManager.quick_slots[slot_idx])
	if assigned.begins_with("skill:"):
		var skill_slot := int(assigned.substr(6))
		if skill_slot >= 1 and skill_slot <= 4:
			cast_skill_slot(skill_slot)
			return
	if assigned != "" and InventoryManager.grid.count_item_id(assigned) > 0:
		InventoryManager.use_quick_slot(slot_idx)
		return
	# Fallback met1n2: se F3/F4 sono vuoti di oggetti, attivano le skill buff/aura non d'attacco (slot 3 e 4)
	if slot_idx == 2:
		cast_skill_slot(3)
	elif slot_idx == 3:
		cast_skill_slot(4)
	else:
		InventoryManager.use_quick_slot(slot_idx)

func _handle_left_click_world(screen_pos: Vector2) -> void:
	if _is_pointer_over_ui() or _is_modal_ui_open():
		return
	if not is_instance_valid(camera):
		return
	var space := get_world_3d().direct_space_state
	if not space:
		return
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 140.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return

	var collider = hit.get("collider")
	if is_instance_valid(collider) and collider is Node3D:
		var col_node := collider as Node3D
		if col_node.is_in_group("npc_blacksmith") or col_node.is_in_group("npc_merchant"):
			var npc_kind := "blacksmith" if col_node.is_in_group("npc_blacksmith") else "merchant"
			pending_pickup_drop = null
			if global_position.distance_to(col_node.global_position) <= 5.5:
				_face_position(col_node.global_position)
				_cancel_auto_move()
				emit_signal("npc_interacted", npc_kind)
			else:
				pending_npc_node = col_node
				pending_npc_type = npc_kind
				click_move_target = col_node.global_position
				move_mode = MoveMode.CLICK_TO_POINT
			return
		if col_node.is_in_group("loot_drops"):
			pending_pickup_drop = col_node
			pending_npc_node = null
			click_move_target = col_node.global_position
			move_mode = MoveMode.CLICK_TO_POINT
			return
		if (col_node.is_in_group("enemies") or col_node.is_in_group("metins")) and not bool(col_node.get("is_dead")):
			set_target(col_node)
			pending_pickup_drop = null
			pending_npc_node = null
			move_mode = MoveMode.CHASE_TARGET
			return

	# Ground click -> Click-to-Move
	var hit_pos: Vector3 = hit.get("position", global_position)
	pending_pickup_drop = null
	pending_npc_node = null
	var clamped_x := clampf(hit_pos.x, -world_bound_m, world_bound_m)
	var clamped_z := clampf(hit_pos.z, -world_bound_m, world_bound_m)
	click_move_target = Vector3(clamped_x, hit_pos.y, clamped_z)
	move_mode = MoveMode.CLICK_TO_POINT
	if is_instance_valid(_click_marker):
		_click_marker.global_position = Vector3(clamped_x, hit_pos.y + 0.08, clamped_z)
		_click_marker.visible = true

func _get_manual_wasd_vector() -> Vector2:
	# met1n2-aligned movement: W, A, S, D and Arrow keys override Click-to-Move immediately.
	if is_dead or _is_typing_in_ui():
		return Vector2.ZERO
	var kx := 0.0
	var ky := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		kx -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		kx += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		ky -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		ky += 1.0
	var v := Vector2(kx, ky)
	return v.normalized() if v.length_squared() > 0.01 else Vector2.ZERO

func _apply_keyboard_camera_orbit(delta: float) -> void:
	if is_dead or _is_typing_in_ui() or not is_instance_valid(camera_pivot):
		return
	var yaw := 0.0
	if Input.is_key_pressed(KEY_Q):
		yaw += 1.0
	if Input.is_key_pressed(KEY_E):
		yaw -= 1.0
	if absf(yaw) > 0.01:
		camera_pivot.rotate_y(yaw * _key_orbit_speed * delta)

func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector3.ZERO
		_update_target_ring(delta)
		# Online: il respawn è autoritativo — attende RESPAWN dal server.
		if online_authoritative:
			return
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			is_dead = false
			global_position = spawn_position
			GameManager.respawn_at_village()
		return

	_attack_cd_timer = maxf(0.0, _attack_cd_timer - delta)
	_apply_camera_shake(delta)
	_apply_keyboard_camera_orbit(delta)
	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			_combo_index = 0

	# Clear input priority: Arrow keys immediately override Click-to-Move / Chase.
	var manual_dir := _get_manual_wasd_vector()
	var move_vec := Vector3.ZERO

	if manual_dir.length_squared() > 0.01:
		if move_mode != MoveMode.MANUAL_WASD:
			_cancel_auto_move()
		var cam_basis: Basis = camera_pivot.global_transform.basis if is_instance_valid(camera_pivot) else global_transform.basis
		var forward := -cam_basis.z
		forward.y = 0.0
		forward = forward.normalized()
		var right := cam_basis.x
		right.y = 0.0
		right = right.normalized()
		move_vec = (right * manual_dir.x + forward * (-manual_dir.y)).normalized()

	elif move_mode == MoveMode.CLICK_TO_POINT:
		if is_instance_valid(pending_npc_node):
			click_move_target = pending_npc_node.global_position
		elif is_instance_valid(pending_pickup_drop):
			click_move_target = pending_pickup_drop.global_position
		var to_pt := click_move_target - global_position
		to_pt.y = 0.0
		if is_instance_valid(pending_npc_node) and to_pt.length() <= 3.8:
			_face_position(pending_npc_node.global_position)
			var npc_kind := pending_npc_type
			_cancel_auto_move()
			emit_signal("npc_interacted", npc_kind)
		elif to_pt.length() <= 1.25 and is_instance_valid(pending_pickup_drop):
			if pending_pickup_drop.has_method("collect"):
				pending_pickup_drop.call("collect")
			_cancel_auto_move()
		elif to_pt.length() <= 0.45:
			_cancel_auto_move()
		else:
			move_vec = to_pt.normalized()

	elif move_mode == MoveMode.CHASE_TARGET:
		if not is_instance_valid(current_target) or bool(current_target.get("is_dead")):
			_cancel_auto_move()
		else:
			var to_tgt := current_target.global_position - global_position
			to_tgt.y = 0.0
			if to_tgt.length() <= melee_range * 0.88:
				_face_position(current_target.global_position)
				perform_melee_attack()
			else:
				move_vec = to_tgt.normalized()

	# Hold/Press Spacebar executes continuous 4-hit met1n2 Cleave combo (blocked when typing or modal open)
	if not _is_typing_in_ui() and not _is_modal_ui_open() and (Input.is_action_pressed("attack") or Input.is_key_pressed(KEY_SPACE)):
		perform_melee_attack()

	# Horizontal velocity & facing
	if move_vec != Vector3.ZERO:
		velocity.x = move_toward(velocity.x, move_vec.x * move_speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, move_vec.z * move_speed, acceleration * delta)
		if is_instance_valid(visual_model):
			var tgt_yaw := atan2(-move_vec.x, -move_vec.z)
			visual_model.rotation.y = lerp_angle(visual_model.rotation.y, tgt_yaw, rotation_speed * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta)

	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = 0.0

	move_and_slide()
	global_position.x = clampf(global_position.x, -world_bound_m, world_bound_m)
	global_position.z = clampf(global_position.z, -world_bound_m, world_bound_m)

	var horiz_spd := Vector2(velocity.x, velocity.z).length()
	_animate_locomotion(delta, horiz_spd / maxf(move_speed, 0.1))
	_update_target_ring(delta)
	if is_instance_valid(_click_marker) and _click_marker.visible:
		_click_marker.rotate_y(2.5 * delta)

func set_target(target_node: Node3D) -> void:
	current_target = target_node
	emit_signal("target_changed", target_node)

func cycle_tab_target() -> void:
	if is_dead:
		return
	var candidates: Array[Dictionary] = []
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or not (node is Node3D) or bool(node.get("is_dead")):
			continue
		var d := global_position.distance_to(node.global_position)
		if d <= 28.0:
			candidates.append({ "node": node, "dist": d })

	if candidates.is_empty():
		set_target(null)
		return

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["dist"]) < float(b["dist"])
	)
	_target_cycle_index = (_target_cycle_index + 1) % candidates.size()
	set_target(candidates[_target_cycle_index]["node"] as Node3D)

func _collect_targets_in_cone(range_m: float, half_angle_deg: float) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var forward := Vector3.FORWARD
	if is_instance_valid(visual_model):
		forward = -visual_model.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var min_dot := cos(deg_to_rad(half_angle_deg))

	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or not (node is Node3D) or bool(node.get("is_dead")):
			continue
		var n3d := node as Node3D
		var delta_vec := n3d.global_position - global_position
		delta_vec.y = 0.0
		var dist := delta_vec.length()
		if dist > range_m:
			continue
		if dist < 0.6 or half_angle_deg >= 179.0:
			out.append(n3d)
		elif forward.dot(delta_vec.normalized()) >= min_dot:
			out.append(n3d)
	return out

func perform_melee_attack() -> void:
	if is_dead or _attack_cd_timer > 0.0:
		return

	var stats := GameManager.get_combat_stats()
	var atk_spd := float(stats.get("attack_speed", 100.0))
	_attack_cd_timer = CombatManager.calculate_attack_interval(0.52, atk_spd)
	_combo_reset_timer = 1.10

	# Auto-face locked target if nearby, or nearest enemy in front
	if is_instance_valid(current_target) and not bool(current_target.get("is_dead")):
		if global_position.distance_to(current_target.global_position) <= melee_range + 0.8:
			_face_position(current_target.global_position)

	var step_idx := _combo_index
	_combo_index = (_combo_index + 1) % 4

	# Online: il danno è autoritativo — il server risponde con COMBAT_EVENT.
	if online_authoritative and _net != null:
		var server_target_id := ""
		if is_instance_valid(current_target):
			server_target_id = str(current_target.get_meta("server_entity_id", ""))
		_net.send_attack(server_target_id)
		if step_idx == 3:
			_shake_camera(0.45)
		_play_combo_swing_vfx(step_idx, false)
		emit_signal("combo_step_performed", step_idx + 1, false)
		return

	var targets := _collect_targets_in_cone(melee_range, cleave_half_angle_deg)
	if is_instance_valid(current_target) and not bool(current_target.get("is_dead")):
		if global_position.distance_to(current_target.global_position) <= melee_range + 0.35 and not targets.has(current_target):
			targets.append(current_target)

	var res := CombatManager.resolve_melee_combo_hit(self, step_idx, targets)
	var is_finisher := bool(res.get("is_finisher", false))
	if is_finisher:
		_shake_camera(0.45)
	_play_combo_swing_vfx(step_idx, is_finisher)
	emit_signal("combo_step_performed", step_idx + 1, is_finisher)

func cast_skill_slot(slot_number: int) -> void:
	if is_dead:
		return
	var skills := DataManager.get_skills_for_class(GameManager.class_id)
	var skill_meta: Dictionary = {}
	for sk in skills:
		if int(sk.get("slot", 0)) == slot_number:
			skill_meta = sk
			break
	if skill_meta.is_empty():
		return

	var skill_id := str(skill_meta.get("id", ""))
	var stype := str(skill_meta.get("type", "attack_aoe"))
	var targets: Array[Node3D] = []

	# Online: cast autoritativo — il server valida MP/CD e risponde con gli eventi.
	if online_authoritative and _net != null:
		var skill_target_id := ""
		if is_instance_valid(current_target) and not bool(current_target.get("is_dead")):
			_face_position(current_target.global_position)
			skill_target_id = str(current_target.get_meta("server_entity_id", ""))
		_net.send_cast_skill(slot_number, skill_target_id)
		var online_vfx_hex := str(skill_meta.get("vfx_color", "#FFCC47"))
		_play_buff_pulse_vfx(Color.html(online_vfx_hex))
		return

	if stype != "buff_self":
		if is_instance_valid(current_target) and not bool(current_target.get("is_dead")):
			_face_position(current_target.global_position)
		var radius := float(skill_meta.get("aoe_radius_m", skill_meta.get("range_m", 4.5)))
		var half_angle := 180.0 if stype == "attack_aoe" else 75.0
		targets = _collect_targets_in_cone(radius, half_angle)
		if targets.is_empty() and is_instance_valid(current_target) and not bool(current_target.get("is_dead")):
			if global_position.distance_to(current_target.global_position) <= radius + 0.8:
				targets.append(current_target)

	var res := CombatManager.try_cast_skill(self, skill_id, targets)
	if not bool(res.get("success", false)):
		GameManager.emit_signal("system_message", str(res.get("reason", "Impossibile usare l'abilita.")), "warning")
		return

	var vfx_hex := str(skill_meta.get("vfx_color", "#FFCC47"))
	var vfx_col := Color.html(vfx_hex)
	if stype == "buff_self":
		_play_buff_pulse_vfx(vfx_col)
	elif stype == "attack_aoe":
		if is_instance_valid(visual_model):
			var spin_tw := create_tween()
			spin_tw.tween_property(visual_model, "rotation:y", visual_model.rotation.y + TAU, 0.30)
		CombatVFXBuilder.spawn_whirlwind_vfx(visual_model, vfx_col, 4.2)
	else:
		_play_combo_swing_vfx(3, true)

func pickup_nearest_drop() -> void:
	if is_dead:
		return
	var best_drop: Node3D = null
	var min_d := 4.4
	for d_node in get_tree().get_nodes_in_group("loot_drops"):
		if not is_instance_valid(d_node) or not (d_node is Node3D):
			continue
		var dist := global_position.distance_to(d_node.global_position)
		if dist < min_d:
			min_d = dist
			best_drop = d_node as Node3D
	if best_drop and best_drop.has_method("collect"):
		best_drop.call("collect")

# ==============================================================================
# COMBAT TARGET INTERFACE (Shared contract with CombatManager & EnemyAI)
# ==============================================================================
func get_defense_stats() -> Dictionary:
	var stats := GameManager.get_combat_stats()
	return {
		"phys_def": float(stats.get("phys_def", 10.0)),
		"mag_def": float(stats.get("mag_def", 8.0))
	}

func take_damage(amount: int, attacker: Node3D, hit_info: Dictionary = {}) -> void:
	if is_dead or amount <= 0:
		return
	FloatingDamageText.spawn(
		get_tree().current_scene,
		global_position + Vector3(0.0, 2.2, 0.0),
		amount,
		bool(hit_info.get("is_crit", false)),
		bool(hit_info.get("is_pierce", false)),
		true
	)
	var kb := float(hit_info.get("knockback_m", 0.0))
	var stats := GameManager.get_combat_stats()
	if kb > 0.0 and not bool(stats.get("knockback_immune", false)) and is_instance_valid(attacker):
		var away := global_position - attacker.global_position
		away.y = 0.0
		if away.length_squared() > 0.001:
			velocity += away.normalized() * kb * 2.5

	if GameManager.apply_damage(amount):
		_shake_camera(1.1)
		is_dead = true
		_cancel_auto_move()
		_respawn_timer = 4.0
		if online_authoritative:
			GameManager.emit_signal("system_message", "Sei caduto! Usa il pulsante Respawn.", "warning")
		else:
			GameManager.emit_signal("system_message", "Sei caduto in battaglia! Respawn automatico tra 4s.", "warning")

func apply_server_respawn(server_pos: Vector3) -> void:
	is_dead = false
	_respawn_timer = 0.0
	global_position = server_pos
	GameManager.respawn_at_village()

func get_target_info() -> Dictionary:
	return {
		"name": GameManager.player_name,
		"level": GameManager.level,
		"hp": GameManager.hp,
		"max_hp": GameManager.max_hp,
		"archetype": "player"
	}

# ==============================================================================
# LOCOMOTION, ANIMATION & VFX HELPERS
# ==============================================================================
func _face_position(world_pos: Vector3) -> void:
	if not is_instance_valid(visual_model):
		return
	var dir := world_pos - global_position
	dir.y = 0.0
	if dir.length_squared() > 0.001:
		dir = dir.normalized()
		visual_model.rotation.y = atan2(-dir.x, -dir.z)

func _animate_locomotion(delta: float, speed_ratio: float) -> void:
	var leg_l := _rig_refs.get("leg_l") as Node3D
	var leg_r := _rig_refs.get("leg_r") as Node3D
	var arm_l := _rig_refs.get("arm_l") as Node3D
	var cape := _rig_refs.get("cape") as Node3D
	if not is_instance_valid(leg_l) or not is_instance_valid(leg_r):
		return
	if speed_ratio > 0.08:
		_walk_phase += delta * 10.0 * clampf(speed_ratio, 0.4, 1.3)
		var swing := sin(_walk_phase) * 0.62 * clampf(speed_ratio, 0.0, 1.0)
		leg_l.rotation.x = swing
		leg_r.rotation.x = -swing
		if is_instance_valid(arm_l):
			arm_l.rotation.x = -swing * 0.65
		if is_instance_valid(cape):
			cape.rotation.x = 0.24 + absf(swing) * 0.35
	else:
		_walk_phase += delta * 2.0
		leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.0, 10.0 * delta)
		leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.0, 10.0 * delta)
		if is_instance_valid(cape):
			cape.rotation.x = lerpf(cape.rotation.x, 0.08 + sin(_walk_phase) * 0.03, 6.0 * delta)

func _play_combo_swing_vfx(step_idx: int, is_finisher: bool) -> void:
	var arm_r := _rig_refs.get("arm_r") as Node3D
	if is_instance_valid(arm_r):
		var tw := create_tween()
		match step_idx:
			0:
				tw.tween_property(arm_r, "rotation_degrees", Vector3(-110.0, -35.0, 20.0), 0.09)
				tw.tween_property(arm_r, "rotation_degrees", Vector3(30.0, 40.0, -15.0), 0.11)
				tw.tween_property(arm_r, "rotation_degrees", Vector3.ZERO, 0.14)
			1:
				tw.tween_property(arm_r, "rotation_degrees", Vector3(-70.0, 55.0, -25.0), 0.09)
				tw.tween_property(arm_r, "rotation_degrees", Vector3(-20.0, -55.0, 25.0), 0.11)
				tw.tween_property(arm_r, "rotation_degrees", Vector3.ZERO, 0.14)
			2:
				tw.tween_property(arm_r, "rotation_degrees", Vector3(-125.0, 0.0, 0.0), 0.09)
				tw.tween_property(arm_r, "rotation_degrees", Vector3(20.0, 0.0, 0.0), 0.11)
				tw.tween_property(arm_r, "rotation_degrees", Vector3.ZERO, 0.14)
			_:
				tw.tween_property(arm_r, "rotation_degrees", Vector3(-155.0, -35.0, 0.0), 0.10)
				tw.tween_property(arm_r, "rotation_degrees", Vector3(45.0, 45.0, 0.0), 0.12)
				tw.tween_property(arm_r, "rotation_degrees", Vector3.ZERO, 0.16)

	var col := Color(1.0, 0.45, 0.14) if is_finisher else Color(1.0, 0.88, 0.46)
	var tilts := [
		Vector3(-18.0, 0.0, 16.0),
		Vector3(14.0, 0.0, -18.0),
		Vector3(-12.0, 0.0, 42.0),
		Vector3(6.0, 0.0, -8.0)
	]
	var tilt_vec: Vector3 = tilts[step_idx % 4]
	if is_instance_valid(visual_model):
		CombatVFXBuilder.spawn_slash_ribbon(visual_model, col, 2.7 if is_finisher else 1.85, tilt_vec, step_idx % 2 == 1)
	if is_finisher and is_instance_valid(camera):
		var ctw := create_tween()
		ctw.tween_property(camera, "v_offset", 0.09, 0.05)
		ctw.tween_property(camera, "v_offset", -0.05, 0.06)
		ctw.tween_property(camera, "v_offset", 0.0, 0.08)

func _spawn_slash_arc(arc_color: Color, radius: float) -> void:
	CombatVFXBuilder.spawn_slash_ribbon(visual_model, arc_color, radius, Vector3.ZERO, false)

func _play_buff_pulse_vfx(aura_color: Color) -> void:
	CombatVFXBuilder.spawn_buff_aura_vfx(self, aura_color)

func _update_target_ring(delta: float) -> void:
	if not is_instance_valid(_target_ring):
		return
	if is_dead or not is_instance_valid(current_target) or bool(current_target.get("is_dead")):
		_target_ring.visible = false
		return
	_target_ring.visible = true
	var ring_scale := 1.75 if current_target.is_in_group("metins") else 1.0
	_target_ring.scale = Vector3(ring_scale, 0.25, ring_scale)
	_target_ring.global_position = Vector3(
		current_target.global_position.x,
		current_target.global_position.y + 0.08,
		current_target.global_position.z
	)
	_target_ring.rotate_y(2.2 * delta)

func _on_stats_changed(_stats: Dictionary) -> void:
	_refresh_weapon_visual_tier()

func _on_equipment_or_upgrade_changed(_slot_name: String, _inst: Dictionary) -> void:
	_refresh_weapon_visual_tier()

func _on_upgrade_resolved(_success: bool, _destroyed: bool, _inst: Dictionary, _msg: String) -> void:
	_refresh_weapon_visual_tier()

func _refresh_weapon_visual_tier() -> void:
	var upg := int(GameManager.get_combat_stats().get("weapon_upgrade_level", 0))
	var w_raw: Variant = InventoryManager.equipment.get("weapon", {})
	var a_raw: Variant = InventoryManager.equipment.get("armor", {})
	var h_raw: Variant = InventoryManager.equipment.get("helmet", {})
	var s_raw: Variant = InventoryManager.equipment.get("shield", {})
	var w_inst: Dictionary = w_raw if w_raw is Dictionary else {}
	var a_inst: Dictionary = a_raw if a_raw is Dictionary else {}
	var h_inst: Dictionary = h_raw if h_raw is Dictionary else {}
	var s_inst: Dictionary = s_raw if s_raw is Dictionary else {}
	PlayerAvatarBuilder.apply_equipment_visuals(
		_rig_refs,
		str(w_inst.get("item_id", "sword_recruit")),
		upg,
		str(a_inst.get("item_id", "")),
		str(h_inst.get("item_id", "")),
		str(s_inst.get("item_id", "")),
		_weapon_shader_mat
	)

	var blade_mat := _rig_refs.get("blade_mat") as StandardMaterial3D
	if not blade_mat:
		return
	if upg >= 9:
		blade_mat.emission = Color(1.0, 0.72, 0.18)
		blade_mat.emission_energy_multiplier = 2.8
	elif upg == 8:
		blade_mat.emission = Color(0.72, 0.30, 1.0)
		blade_mat.emission_energy_multiplier = 2.1
	elif upg == 7:
		blade_mat.emission = Color(0.22, 0.72, 1.0)
		blade_mat.emission_energy_multiplier = 1.6
	else:
		blade_mat.emission = Color(0.84, 0.89, 0.96)
		blade_mat.emission_energy_multiplier = 0.25
