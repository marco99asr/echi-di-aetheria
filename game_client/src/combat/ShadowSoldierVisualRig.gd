extends Node3D
class_name ShadowSoldierVisualRig
# Procedural idle/walk animator for summoned Shadow Soldiers (1-3 pet followers, Contract §3.3).
# Automatically detects movement from global_position delta so systems don't need to push animation state.

var _body: Node3D = null
var _cloak: Node3D = null
var _aura_ring: Node3D = null
var _phase: float = 0.0
var _last_pos: Vector3 = Vector3.ZERO
var _initialized: bool = false

func setup_parts(body_node: Node3D, cloak_node: Node3D, ring_node: Node3D) -> void:
	_body = body_node
	_cloak = cloak_node
	_aura_ring = ring_node
	_phase = randf() * TAU

func _process(delta: float) -> void:
	if not _initialized:
		_last_pos = global_position
		_initialized = true
		return
	var disp := global_position - _last_pos
	disp.y = 0.0
	var speed := disp.length() / maxf(delta, 0.001)
	_last_pos = global_position

	var is_moving := speed > 0.25
	_phase += delta * (8.5 if is_moving else 2.8)

	if is_instance_valid(_body):
		# Smooth hover idle bob vs forward-leaning stride bob when following owner
		_body.position.y = 0.88 + sin(_phase) * (0.09 if is_moving else 0.05)
		_body.rotation_degrees.x = lerpf(_body.rotation_degrees.x, 12.0 if is_moving else 0.0, clampf(delta * 8.0, 0.0, 1.0))
		_body.rotation_degrees.z = sin(_phase * 0.5) * (5.5 if is_moving else 1.8)
	if is_instance_valid(_cloak):
		_cloak.rotation_degrees.x = 18.0 + sin(_phase) * (10.0 if is_moving else 3.5)
	if is_instance_valid(_aura_ring):
		_aura_ring.rotate_y(delta * (3.2 if is_moving else 1.4))
