extends CharacterBody3D
class_name EnemyAI
# Data-driven Enemy FSM supporting aggro sight, chase, melee attacks,
# sculpted articulated mob silhouettes, terrain adherence, knockback, LootDrop, and respawn.

enum State { IDLE, PATROL, CHASE, ATTACK, KNOCKBACK, RETURN, DEAD }

@export var mob_id: String = "wild_dog"
@export var leash_radius_m: float = 22.0

var state: int = State.IDLE
var is_dead: bool = false
var is_wave_mob: bool = false
var spawn_position: Vector3 = Vector3.ZERO

var mob_name: String = "Cane Selvaggio"
var level: int = 1
var hp: int = 180
var max_hp: int = 180
var phys_atk: int = 16
var phys_def: int = 4
var mag_def: int = 3
var move_speed: float = 4.2
var aggro_range: float = 8.5
var attack_range: float = 2.1
var attack_cooldown_sec: float = 1.35
var exp_reward: int = 45
var yang_min: int = 18
var yang_max: int = 42
var respawn_sec: float = 18.0

var target_player: Node3D = null
var _patrol_target: Vector3 = Vector3.ZERO
var _patrol_wait_timer: float = 1.5
var _attack_timer: float = 0.0
var _stagger_timer: float = 0.0
var _knockback_vel: Vector3 = Vector3.ZERO
var _respawn_timer: float = 0.0
var _walk_phase: float = 0.0

var _visual_root: Node3D = null
var _body_mat: StandardMaterial3D = null
var _base_tint: Color = Color(0.62, 0.47, 0.34)
var _mob_rig: Dictionary = {}
var _nameplate: Label3D = null
var _collision_shape: CollisionShape3D = null

func setup(p_mob_id: String, p_spawn_pos: Vector3, p_is_wave_mob: bool = false, p_initial_target: Node3D = null) -> void:
	mob_id = p_mob_id
	spawn_position = Vector3(p_spawn_pos.x, ProceduralTerrain.get_height_at(p_spawn_pos.x, p_spawn_pos.z), p_spawn_pos.z)
	# setup() is often called before the node enters the tree; assigning
	# global_position there emits engine errors. _ready() applies it instead.
	if is_inside_tree():
		global_position = spawn_position
	is_wave_mob = p_is_wave_mob
	target_player = p_initial_target
	if is_inside_tree():
		_load_mob_stats()
		if is_instance_valid(target_player):
			state = State.CHASE

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.45
	if spawn_position == Vector3.ZERO:
		spawn_position = Vector3(global_position.x, ProceduralTerrain.get_height_at(global_position.x, global_position.z), global_position.z)
	global_position = spawn_position
	_load_mob_stats()
	_build_visuals()
	if is_instance_valid(target_player):
		state = State.CHASE

func _load_mob_stats() -> void:
	var meta: Dictionary = DataManager.get_mob(mob_id)
	if meta.is_empty():
		return
	mob_name = str(meta.get("name", mob_id))
	level = int(meta.get("level", 1))
	max_hp = maxi(1, int(meta.get("max_hp", 180)))
	hp = max_hp
	phys_atk = int(meta.get("phys_atk", 16))
	phys_def = int(meta.get("phys_def", 4))
	mag_def = int(meta.get("mag_def", 3))
	move_speed = float(meta.get("move_speed", 4.2))
	aggro_range = float(meta.get("aggro_range", 8.5))
	attack_range = float(meta.get("attack_range", 2.1))
	attack_cooldown_sec = float(meta.get("attack_cooldown_sec", 1.35))
	exp_reward = int(meta.get("exp_reward", 45))
	yang_min = int(meta.get("yang_min", 18))
	yang_max = int(meta.get("yang_max", 42))
	respawn_sec = float(meta.get("respawn_sec", 18.0))
	_update_nameplate()

func _build_visuals() -> void:
	if not has_node("CollisionShape3D"):
		_collision_shape = CollisionShape3D.new()
		_collision_shape.name = "CollisionShape3D"
		var cap := CapsuleShape3D.new()
		cap.radius = 0.48
		cap.height = 1.5
		_collision_shape.shape = cap
		_collision_shape.position = Vector3(0.0, 0.75, 0.0)
		add_child(_collision_shape)
	else:
		_collision_shape = get_node_or_null("CollisionShape3D") as CollisionShape3D

	if not has_node("VisualRoot"):
		_visual_root = Node3D.new()
		_visual_root.name = "VisualRoot"
		add_child(_visual_root)

		var meta: Dictionary = DataManager.get_mob(mob_id)
		_base_tint = Color.html(str(meta.get("tint_color", "#9E7856")))
		var sc := float(meta.get("scale", 1.0))
		_visual_root.scale = Vector3.ONE * sc
		_mob_rig = MobModelBuilder.build_mob_model(mob_id, _visual_root, _base_tint)
		_body_mat = _mob_rig.get("fur_mat") as StandardMaterial3D

	if not has_node("Nameplate3D"):
		_nameplate = Label3D.new()
		_nameplate.name = "Nameplate3D"
		_nameplate.font_size = 30
		_nameplate.outline_size = 8
		_nameplate.modulate = Color(1.0, 0.86, 0.62)
		_nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_nameplate.no_depth_test = true
		_nameplate.position = Vector3(0.0, 2.25 if mob_id == "orc_raider" else 1.85, 0.0)
		add_child(_nameplate)
		_update_nameplate()

func _update_nameplate() -> void:
	if is_instance_valid(_nameplate):
		_nameplate.text = "Lv.%d %s\n[%d / %d]" % [level, mob_name, hp, max_hp]

func _find_player() -> Node3D:
	for node in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(node) and node is Node3D and not bool(node.get("is_dead")):
			return node as Node3D
	return null

func _physics_process(delta: float) -> void:
	if is_dead or state == State.DEAD:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0 and not is_wave_mob:
			_respawn()
		return

	_attack_timer = maxf(0.0, _attack_timer - delta)

	match state:
		State.KNOCKBACK:
			_stagger_timer -= delta
			velocity.x = _knockback_vel.x
			velocity.z = _knockback_vel.z
			_knockback_vel = _knockback_vel.lerp(Vector3.ZERO, 9.5 * delta)
			_apply_gravity_and_slide(delta)
			if _stagger_timer <= 0.0:
				state = State.CHASE if is_instance_valid(target_player) else State.IDLE

		State.IDLE:
			velocity.x = 0.0
			velocity.z = 0.0
			_animate_rig(delta, 0.0)
			if _scan_for_aggro():
				return
			_patrol_wait_timer -= delta
			if _patrol_wait_timer <= 0.0:
				var ang := randf() * TAU
				var dist := randf_range(1.8, 4.5)
				_patrol_target = spawn_position + Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)
				state = State.PATROL

		State.PATROL:
			if _scan_for_aggro():
				return
			var to_pat := _patrol_target - global_position
			to_pat.y = 0.0
			if to_pat.length() <= 0.45:
				_patrol_wait_timer = randf_range(1.6, 3.4)
				state = State.IDLE
			else:
				_move_towards(_patrol_target, move_speed * 0.55, delta)

		State.CHASE:
			if not is_instance_valid(target_player) or bool(target_player.get("is_dead")):
				target_player = _find_player()
				if not is_instance_valid(target_player):
					state = State.RETURN
					return
			var home_dist := global_position.distance_to(spawn_position)
			if not is_wave_mob and home_dist > leash_radius_m:
				target_player = null
				state = State.RETURN
				return
			var dist := global_position.distance_to(target_player.global_position)
			if dist <= attack_range:
				state = State.ATTACK
			else:
				_move_towards(target_player.global_position, move_speed, delta)

		State.ATTACK:
			if not is_instance_valid(target_player) or bool(target_player.get("is_dead")):
				target_player = null
				state = State.RETURN if not is_wave_mob else State.IDLE
				return
			var dist := global_position.distance_to(target_player.global_position)
			if dist > attack_range * 1.15:
				state = State.CHASE
				return
			velocity.x = 0.0
			velocity.z = 0.0
			_animate_rig(delta, 0.0)
			_face_position(target_player.global_position)
			if _attack_timer <= 0.0:
				_perform_mob_attack()

		State.RETURN:
			var to_home := spawn_position - global_position
			to_home.y = 0.0
			if to_home.length() <= 0.8:
				hp = max_hp
				_update_nameplate()
				state = State.IDLE
			else:
				_move_towards(spawn_position, move_speed * 1.15, delta)

func _scan_for_aggro() -> bool:
	var p := _find_player()
	if is_instance_valid(p) and global_position.distance_to(p.global_position) <= aggro_range:
		target_player = p
		state = State.CHASE
		return true
	return false

func _move_towards(dest: Vector3, speed: float, delta: float) -> void:
	var dir := dest - global_position
	dir.y = 0.0
	if dir.length_squared() > 0.001:
		dir = dir.normalized()
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		_face_position(dest)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	_animate_rig(delta, speed / maxf(move_speed, 0.1))
	_apply_gravity_and_slide(delta)

func _animate_rig(delta: float, spd_ratio: float) -> void:
	var legs: Array = _mob_rig.get("legs", [])
	var tail := _mob_rig.get("tail") as Node3D
	var is_biped := bool(_mob_rig.get("is_biped", false))
	if spd_ratio > 0.05:
		_walk_phase += delta * 11.5 * clampf(spd_ratio, 0.4, 1.3)
		for idx in range(legs.size()):
			var lp := legs[idx] as Node3D
			if is_instance_valid(lp):
				var phase_off := (idx % 2 == 0) if is_biped else (idx < 2)
				lp.rotation.x = sin(_walk_phase + (0.0 if phase_off else PI)) * 0.52
		if is_instance_valid(tail):
			tail.rotation.y = sin(_walk_phase * 1.4) * 0.28
	else:
		_walk_phase += delta * 2.2
		for lp_v in legs:
			var lp := lp_v as Node3D
			if is_instance_valid(lp):
				lp.rotation.x = lerpf(lp.rotation.x, 0.0, 10.0 * delta)
		if is_instance_valid(tail):
			tail.rotation.y = sin(_walk_phase) * 0.16

func _apply_gravity_and_slide(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = 0.0
	move_and_slide()

func _face_position(world_pos: Vector3) -> void:
	var dir := world_pos - global_position
	dir.y = 0.0
	if dir.length_squared() > 0.001 and is_instance_valid(_visual_root):
		_visual_root.rotation.y = atan2(-dir.x, -dir.z)

func _perform_mob_attack() -> void:
	_attack_timer = attack_cooldown_sec
	var weapon_arm := _mob_rig.get("weapon_arm") as Node3D
	if is_instance_valid(weapon_arm):
		var atw := create_tween()
		atw.tween_property(weapon_arm, "rotation_degrees:x", -95.0, 0.12)
		atw.tween_property(weapon_arm, "rotation_degrees:x", 25.0, 0.12)
		atw.tween_property(weapon_arm, "rotation_degrees:x", 0.0, 0.14)
	elif is_instance_valid(_visual_root):
		var ltw := create_tween()
		ltw.tween_property(_visual_root, "position:z", -0.22, 0.10)
		ltw.tween_property(_visual_root, "position:z", 0.0, 0.14)

	if not is_instance_valid(target_player) or not target_player.has_method("take_damage"):
		return
	var atk_stats := {
		"phys_atk_min": phys_atk,
		"phys_atk_max": int(round(float(phys_atk) * 1.15)),
		"crit_chance": 0.06,
		"pierce_chance": 0.02
	}
	var def_stats := {}
	if target_player.has_method("get_defense_stats"):
		def_stats = target_player.call("get_defense_stats")
	var dmg_res := CombatManager.calculate_physical_damage(atk_stats, def_stats, 1.0)
	target_player.call("take_damage", int(dmg_res.get("damage", 1)), self, dmg_res)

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

	if _body_mat:
		_body_mat.albedo_color = Color(1.0, 0.42, 0.36)
		var ftw := create_tween()
		ftw.tween_property(_body_mat, "albedo_color", _base_tint, 0.16)

	CombatVFXBuilder.spawn_hit_sparks(get_tree().current_scene, global_position + Vector3(0.0, 0.9, 0.0), Color(1.0, 0.72, 0.28))

	FloatingDamageText.spawn(
		get_tree().current_scene,
		global_position + Vector3(0.0, 2.1, 0.0),
		amount,
		bool(hit_info.get("is_crit", false)),
		bool(hit_info.get("is_pierce", false)),
		false
	)

	if hp <= 0:
		_die(attacker)
		return

	if is_instance_valid(attacker):
		target_player = attacker
		var kb := float(hit_info.get("knockback_m", 0.0))
		var stag := float(hit_info.get("stagger_sec", 0.0))
		if kb > 0.0 or stag > 0.0:
			var push := global_position - attacker.global_position
			push.y = 0.0
			if push.length_squared() > 0.001:
				_knockback_vel = push.normalized() * maxf(6.5, kb * 3.2)
			_stagger_timer = maxf(0.25, stag)
			state = State.KNOCKBACK
		elif state != State.ATTACK:
			state = State.CHASE

func get_target_info() -> Dictionary:
	return {
		"name": mob_name,
		"level": level,
		"hp": hp,
		"max_hp": max_hp,
		"archetype": "mob"
	}

func _die(killer: Node3D) -> void:
	is_dead = true
	state = State.DEAD
	velocity = Vector3.ZERO
	if is_instance_valid(_collision_shape):
		_collision_shape.disabled = true
	if is_instance_valid(_visual_root):
		_visual_root.visible = false
	if is_instance_valid(_nameplate):
		_nameplate.visible = false

	GameManager.add_exp(exp_reward)
	var loot_rolls := CombatManager.roll_mob_loot(mob_id)
	_spawn_loot_drops(loot_rolls)
	CombatManager.emit_signal("entity_killed", killer, self, loot_rolls)

	if is_wave_mob:
		queue_free()
	else:
		_respawn_timer = respawn_sec

func _spawn_loot_drops(loot_rolls: Array[Dictionary]) -> void:
	var scene_root := get_tree().current_scene
	if not is_instance_valid(scene_root):
		return
	var yang_drop := LootDrop.new()
	var y_amt := randi_range(yang_min, yang_max)
	var y_x := global_position.x + randf_range(-0.85, 0.85)
	var y_z := global_position.z + randf_range(-0.85, 0.85)
	yang_drop.setup_yang(y_amt, Vector3(y_x, ProceduralTerrain.get_height_at(y_x, y_z), y_z))
	scene_root.add_child(yang_drop)

	for i in range(loot_rolls.size()):
		var roll := loot_rolls[i]
		var ang := TAU * float(i + 1) / float(maxi(1, loot_rolls.size()))
		var dx := global_position.x + cos(ang) * 1.25
		var dz := global_position.z + sin(ang) * 1.25
		var drop := LootDrop.new()
		drop.setup_item(str(roll.get("item_id", "")), int(roll.get("qty", 1)), Vector3(dx, ProceduralTerrain.get_height_at(dx, dz), dz))
		scene_root.add_child(drop)

func _respawn() -> void:
	is_dead = false
	state = State.IDLE
	target_player = null
	hp = max_hp
	global_position = spawn_position
	if is_instance_valid(_collision_shape):
		_collision_shape.disabled = false
	if is_instance_valid(_visual_root):
		_visual_root.visible = true
	if is_instance_valid(_nameplate):
		_nameplate.visible = true
	_update_nameplate()
