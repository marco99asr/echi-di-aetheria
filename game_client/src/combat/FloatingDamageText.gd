extends Label3D
class_name FloatingDamageText
# Animated 3D floating combat text (Normal, CRIT! x2, TRAF!, and Player damage).

static func spawn(parent: Node, world_pos: Vector3, amount: int, is_crit: bool = false, is_pierce: bool = false, is_player_hit: bool = false) -> void:
	if not is_instance_valid(parent) or amount <= 0:
		return

	var lbl := FloatingDamageText.new()
	var prefix := ""
	var col := Color(1.0, 0.92, 0.56)
	var fsize := 34

	if is_player_hit:
		col = Color(1.0, 0.24, 0.30)
		fsize = 34
	elif is_crit:
		prefix = "CRIT! ★ "
		col = Color(1.0, 0.80, 0.18)
		fsize = 54
	elif is_pierce:
		prefix = "TRAF! "
		col = Color(0.24, 0.90, 1.0)
		fsize = 44

	lbl.text = prefix + "-" + str(amount)
	lbl.font_size = fsize
	lbl.outline_size = 12 if is_crit else 10
	lbl.outline_modulate = Color(0.45, 0.04, 0.06, 0.96) if is_crit else Color(0.02, 0.03, 0.06, 0.95)
	lbl.modulate = col
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	var drift_x := randf_range(-0.48, 0.48)
	var drift_z := randf_range(-0.24, 0.24)
	lbl.position = world_pos + Vector3(drift_x * 0.5, 0.12, drift_z * 0.5)
	lbl.scale = Vector3.ONE * (0.55 if is_crit else 0.72)
	parent.add_child(lbl)

	var pop_scale := 1.42 if is_crit else (1.22 if is_pierce else 1.10)
	var rise_h := 1.85 if is_crit else 1.50
	var dur := 0.88 if is_crit else 0.76
	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "scale", Vector3.ONE * pop_scale, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector3.ONE, 0.18).set_delay(0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(lbl, "position:x", lbl.position.x + drift_x * 0.7, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", lbl.position.y + rise_h, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, dur * 0.65).set_delay(dur * 0.35)
	tw.chain().tween_callback(lbl.queue_free)
