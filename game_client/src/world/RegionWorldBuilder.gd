extends RefCounted
class_name RegionWorldBuilder
# Costruttore modulare 3D per tutte le 10 Regioni di Aetheria:
# - Architetture, landmark, vegetazione e props distribuiti in modo coerente per ogni bioma
# - Portali fisici di confine (RegionBorderGate) che collegano tutte le 10 mappe tra loro.

static func _mat(col: Color, rough: float = 0.78, met: float = 0.05, em_col: Color = Color.BLACK, em_energy: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = met
	if em_energy > 0.0:
		m.emission_enabled = true
		m.emission = em_col
		m.emission_energy_multiplier = em_energy
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

static func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, with_col: bool = false, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	if with_col:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = sz
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

static func _add_cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material, segs: int = 12, with_col: bool = false, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	if with_col:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = maxf(top_r, bot_r)
		sh.height = h
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

static func _add_prism(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = sz
	mi.mesh = pm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func _add_sphere(parent: Node3D, r: float, pos: Vector3, mat: Material, scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 14
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale_v
	parent.add_child(mi)
	return mi

static func _add_brazier(parent: Node3D, pos: Vector3, flame_col: Color = Color(1.0, 0.48, 0.12)) -> void:
	var iron := _mat(Color(0.14, 0.13, 0.15), 0.45, 0.72)
	var fire := _mat(flame_col, 0.2, 0.0, flame_col, 3.8)
	_add_cyl(parent, 0.42, 0.55, 1.35, pos + Vector3(0.0, 0.68, 0.0), iron, 8)
	_add_cyl(parent, 0.65, 0.35, 0.45, pos + Vector3(0.0, 1.50, 0.0), iron, 8)
	_add_sphere(parent, 0.38, pos + Vector3(0.0, 1.85, 0.0), fire, Vector3(1.0, 1.45, 1.0))

static func _add_tree_pine(parent: Node3D, pos: Vector3, leaf_col: Color, h_scale: float = 1.0, snow_cap: bool = false) -> void:
	var bark := _mat(Color(0.24, 0.16, 0.11), 0.90)
	var leaf := _mat(leaf_col, 0.82)
	_add_cyl(parent, 0.18 * h_scale, 0.34 * h_scale, 3.2 * h_scale, pos + Vector3(0.0, 1.6 * h_scale, 0.0), bark, 8)
	for tier in range(3):
		var ty := (2.6 + float(tier) * 1.9) * h_scale
		var rad := (2.4 - float(tier) * 0.52) * h_scale
		_add_cyl(parent, 0.06, rad, 2.4 * h_scale, pos + Vector3(0.0, ty, 0.0), leaf, 9)
		if snow_cap:
			var snow := _mat(Color(0.90, 0.95, 1.0), 0.45)
			_add_cyl(parent, 0.05, rad * 0.84, 0.75 * h_scale, pos + Vector3(0.0, ty + 0.58 * h_scale, 0.0), snow, 9)

static func _add_pagoda_roof(parent: Node3D, pos: Vector3, width: float, roof_mat: Material, trim_mat: Material) -> void:
	_add_cyl(parent, width * 0.18, width * 0.76, width * 0.28, pos, roof_mat, 4, false, Vector3(0.0, 45.0, 0.0))
	_add_box(parent, Vector3(width * 1.06, 0.18, width * 1.06), pos - Vector3(0.0, width * 0.14, 0.0), trim_mat)

# ==============================================================================
# PORTALI FISICI DI CONFINE TRA LE 10 REGIONI
# ==============================================================================
static func build_region_border_gates(parent: Node3D, region_data: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "RegionBorderGates"
	parent.add_child(root)

	var connections: Array = region_data.get("connections", [])
	var is_sky := str(region_data.get("terrain_profile", "")) == "sky_islands"

	for conn_raw in connections:
		if not (conn_raw is Dictionary):
			continue
		var conn: Dictionary = conn_raw
		var target_id := str(conn.get("target_id", "solaris_valley"))
		var target_reg := WorldRegionPresets.get_region(target_id)
		var raw_pos: Vector3 = conn.get("pos", Vector3.ZERO)
		var gy := raw_pos.y if is_sky else ProceduralTerrain.get_height_at(raw_pos.x, raw_pos.z)
		var gate_pos := Vector3(raw_pos.x, gy, raw_pos.z)

		var gate := Node3D.new()
		gate.name = "BorderGate_%s" % target_id
		gate.position = gate_pos
		gate.set_meta("target_region_id", target_id)
		gate.set_meta("target_region_name", str(target_reg.get("name", target_id)))
		gate.add_to_group("region_border_gates")
		# Orienta il portale verso il centro della mappa
		var to_center := Vector3(-gate_pos.x, 0.0, -gate_pos.z)
		if to_center.length() > 0.1:
			gate.rotation.y = atan2(to_center.x, to_center.z)
		root.add_child(gate)

		var accent := _rank_accent_color(str(target_reg.get("rank", "E")))
		var stone_m := _mat(Color(0.16, 0.17, 0.22), 0.58, 0.28)
		var trim_m := _mat(accent, 0.22, 0.4, accent, 2.8)
		var veil_m := _mat(accent, 0.12, 0.0, accent, 2.2, 0.42)

		# Basamento + 2 pilastri monumentali + architrave + velo portale
		_add_box(gate, Vector3(7.4, 0.6, 3.2), Vector3(0.0, 0.3, 0.0), stone_m)
		_add_box(gate, Vector3(1.15, 7.2, 1.15), Vector3(-2.8, 3.8, 0.0), stone_m, true)
		_add_box(gate, Vector3(1.15, 7.2, 1.15), Vector3(2.8, 3.8, 0.0), stone_m, true)
		_add_box(gate, Vector3(7.6, 1.0, 1.45), Vector3(0.0, 7.5, 0.0), stone_m)
		_add_box(gate, Vector3(0.26, 6.2, 1.28), Vector3(-2.8, 3.8, 0.0), trim_m)
		_add_box(gate, Vector3(0.26, 6.2, 1.28), Vector3(2.8, 3.8, 0.0), trim_m)
		_add_box(gate, Vector3(4.5, 6.4, 0.18), Vector3(0.0, 3.8, 0.0), veil_m)

		# Cartello 3D luminoso visibile a distanza
		var lbl := Label3D.new()
		lbl.text = "%s\n[%s · Rango %s]" % [str(conn.get("label", target_reg.get("name", ""))), str(target_reg.get("level_range", "")), str(target_reg.get("rank", "E"))]
		lbl.font_size = 56
		lbl.outline_size = 12
		lbl.modulate = Color(1.0, 0.96, 0.85)
		lbl.outline_modulate = Color(0.04, 0.06, 0.10)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position = Vector3(0.0, 9.4, 0.0)
		gate.add_child(lbl)

static func _rank_accent_color(rank: String) -> Color:
	match rank:
		"E": return Color(0.45, 0.84, 1.0)
		"D": return Color(0.28, 0.92, 0.66)
		"C": return Color(0.30, 0.72, 1.0)
		"B": return Color(0.62, 0.44, 1.0)
		"A": return Color(1.0, 0.68, 0.22)
		"S": return Color(1.0, 0.26, 0.16)
		"S+": return Color(0.84, 0.24, 1.0)
		_: return Color(0.35, 0.85, 1.0)

# ==============================================================================
# DISPATCH PRINCIPALE PER LE 9 NUOVE REGIONI
# ==============================================================================
static func build_region_props(parent: Node3D, region_id: String) -> void:
	var root := Node3D.new()
	root.name = "RegionArchitecture_%s" % region_id
	parent.add_child(root)

	match region_id:
		"kharun_steppe":
			_build_kharun_steppe(root)
		"lunaris_sanctuary":
			_build_lunaris_sanctuary(root)
		"crimson_forest":
			_build_crimson_forest(root)
		"aether_desert":
			_build_aether_desert(root)
		"frozen_peaks":
			_build_frozen_peaks(root)
		"sura_marsh":
			_build_sura_marsh(root)
		"aetherion_sky":
			_build_aetherion_sky(root)
		"obsidian_caldera":
			_build_obsidian_caldera(root)
		"monarch_rift":
			_build_monarch_rift(root)

# ==============================================================================
# 02 · STEPPA DI KHARUN — Canyon Cremisi & Fortezza Orientale di Ferro
# ==============================================================================
static func _build_kharun_steppe(root: Node3D) -> void:
	var stone := _mat(Color(0.32, 0.26, 0.25), 0.82, 0.18)
	var iron := _mat(Color(0.16, 0.15, 0.18), 0.45, 0.75)
	var roof := _mat(Color(0.22, 0.14, 0.14), 0.62, 0.25)
	var banner := _mat(Color(0.76, 0.12, 0.10), 0.75, 0.0, Color(0.5, 0.05, 0.02), 0.25)
	var red_rock := _mat(Color(0.56, 0.26, 0.18), 0.88)

	# Fortezza Orientale di Ferro centrata a (0, y, -16)
	var fy := ProceduralTerrain.get_height_at(0.0, -16.0)
	var fort := Node3D.new()
	fort.position = Vector3(0.0, fy, -16.0)
	root.add_child(fort)

	# Mura bastionate + portale centrale
	_add_box(fort, Vector3(14.0, 7.5, 2.6), Vector3(-11.0, 3.75, 14.0), stone, true)
	_add_box(fort, Vector3(14.0, 7.5, 2.6), Vector3(11.0, 3.75, 14.0), stone, true)
	_add_box(fort, Vector3(9.0, 2.4, 3.0), Vector3(0.0, 6.8, 14.0), iron)
	_add_pagoda_roof(fort, Vector3(0.0, 9.6, 14.0), 11.5, roof, iron)
	_add_box(fort, Vector3(36.0, 7.5, 2.6), Vector3(0.0, 3.75, -16.0), stone, true)
	_add_box(fort, Vector3(2.6, 7.5, 32.0), Vector3(-18.0, 3.75, -1.0), stone, true)
	_add_box(fort, Vector3(2.6, 7.5, 32.0), Vector3(18.0, 3.75, -1.0), stone, true)

	# 4 Torri d'angolo con tetti orientali e stendardi
	for c_pos: Vector3 in [Vector3(-18, 0, 14), Vector3(18, 0, 14), Vector3(-18, 0, -16), Vector3(18, 0, -16)]:
		_add_box(fort, Vector3(5.6, 12.5, 5.6), c_pos + Vector3(0, 6.25, 0), stone, true)
		_add_pagoda_roof(fort, c_pos + Vector3(0, 13.8, 0), 7.8, roof, iron)
		_add_box(fort, Vector3(1.4, 5.2, 0.14), c_pos + Vector3(0, 8.2, 2.95), banner)

	# Cittadella interna a 2 piani
	_add_box(fort, Vector3(16.0, 9.0, 12.0), Vector3(0.0, 4.5, -4.0), stone, true)
	_add_pagoda_roof(fort, Vector3(0.0, 10.6, -4.0), 19.0, roof, iron)
	_add_box(fort, Vector3(10.0, 5.5, 8.0), Vector3(0.0, 14.5, -4.0), iron, true)
	_add_pagoda_roof(fort, Vector3(0.0, 18.6, -4.0), 13.0, roof, iron)

	# Viale d'accesso con 10 bracieri ardenti e stendardi di guerra
	for i in range(5):
		var bz := 8.0 + float(i) * 12.0
		for sx in [-5.8, 5.8]:
			var gy := ProceduralTerrain.get_height_at(sx, bz)
			_add_brazier(root, Vector3(sx, gy, bz))
			_add_cyl(root, 0.1, 0.14, 5.6, Vector3(sx * 1.35, gy + 2.8, bz), iron, 6)
			_add_box(root, Vector3(1.1, 2.8, 0.1), Vector3(sx * 1.35, gy + 4.0, bz + 0.2), banner)

	# Formazioni rocciose di canyon rosso distribuite sui fianchi
	var rng := RandomNumberGenerator.new()
	rng.seed = 202
	for i in range(26):
		var side := -1.0 if (i % 2 == 0) else 1.0
		var rx := side * rng.randf_range(34.0, 108.0)
		var rz := rng.randf_range(-105.0, 105.0)
		var ry := ProceduralTerrain.get_height_at(rx, rz)
		var rh := rng.randf_range(8.0, 24.0)
		_add_cyl(root, rng.randf_range(3.0, 6.5), rng.randf_range(5.5, 11.0), rh, Vector3(rx, ry + rh * 0.42, rz), red_rock, 7)

# ==============================================================================
# 03 · SANTUARIO DI LUNARIS — Lago Lunare, Pagode di Giada e Foreste di Bambù
# ==============================================================================
static func _build_lunaris_sanctuary(root: Node3D) -> void:
	var jade := _mat(Color(0.14, 0.56, 0.48), 0.36, 0.22, Color(0.10, 0.42, 0.38), 0.25)
	var ivory := _mat(Color(0.84, 0.88, 0.86), 0.55)
	var water_m := _mat(Color(0.10, 0.36, 0.44), 0.08, 0.35, Color(0.16, 0.52, 0.62), 0.35, 0.84)
	var cyan_glow := _mat(Color(0.32, 0.94, 1.0), 0.15, 0.0, Color(0.28, 0.92, 1.0), 3.4)
	var bamboo_m := _mat(Color(0.18, 0.54, 0.26), 0.65)
	var leaf_m := _mat(Color(0.14, 0.48, 0.28), 0.78)

	# Lago Lunare Riflettente
	_add_cyl(root, 58.0, 58.0, 0.3, Vector3(0.0, -0.85, 0.0), water_m, 40)

	# Grande Pagoda di Giada a 3 piani sull'isola centrale
	var cy := ProceduralTerrain.get_height_at(0.0, 0.0)
	var pag := Node3D.new()
	pag.position = Vector3(0.0, cy, 0.0)
	root.add_child(pag)
	_add_cyl(pag, 12.5, 13.8, 1.4, Vector3(0, 0.7, 0), ivory, 8, true)
	for tier in range(3):
		var tw := 11.0 - float(tier) * 2.6
		var th := 4.4
		var ty := 1.4 + float(tier) * 5.2
		_add_box(pag, Vector3(tw, th, tw), Vector3(0, ty + th * 0.5, 0), ivory, tier == 0)
		_add_pagoda_roof(pag, Vector3(0, ty + th + 1.1, 0), tw + 4.4, jade, cyan_glow)
	_add_cyl(pag, 0.15, 0.45, 5.2, Vector3(0, 20.4, 0), cyan_glow, 8)

	# 2 Padiglioni laterali sul lago + lanterne lungo la passerella sud
	for px in [-38.0, 38.0]:
		var py := ProceduralTerrain.get_height_at(px, -18.0)
		_add_cyl(root, 5.5, 6.2, 1.2, Vector3(px, py + 0.6, -18.0), ivory, 8)
		_add_box(root, Vector3(5.2, 4.2, 5.2), Vector3(px, py + 3.2, -18.0), ivory)
		_add_pagoda_roof(root, Vector3(px, py + 6.4, -18.0), 8.2, jade, cyan_glow)

	for i in range(6):
		var lz := 18.0 + float(i) * 8.5
		for lx in [-4.5, 4.5]:
			var ly := ProceduralTerrain.get_height_at(lx, lz)
			_add_cyl(root, 0.14, 0.18, 2.8, Vector3(lx, ly + 1.4, lz), jade, 6)
			_add_sphere(root, 0.36, Vector3(lx, ly + 3.0, lz), cyan_glow)

	# Boschetti fitti di Bambù Smeraldo lungo le rive esterne del lago
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	for i in range(85):
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(58.0, 128.0)
		var bx := cos(ang) * dist
		var bz := sin(ang) * dist
		if absf(bx) < 8.0 and bz > 0.0:
			continue
		var by := ProceduralTerrain.get_height_at(bx, bz)
		var bh := rng.randf_range(7.5, 14.5)
		_add_cyl(root, 0.14, 0.22, bh, Vector3(bx, by + bh * 0.5, bz), bamboo_m, 6)
		_add_sphere(root, rng.randf_range(1.6, 2.6), Vector3(bx, by + bh * 0.86, bz), leaf_m, Vector3(1.2, 0.65, 1.2))

# ==============================================================================
# 04 · FORESTA DELLE OMBRE CREMISI — Pini Scarlatti & Monoliti d'Ossidiana Viola
# ==============================================================================
static func _build_crimson_forest(root: Node3D) -> void:
	var obs := _mat(Color(0.08, 0.07, 0.12), 0.35, 0.55)
	var violet := _mat(Color(0.72, 0.24, 1.0), 0.15, 0.0, Color(0.76, 0.26, 1.0), 3.6)
	var ruin := _mat(Color(0.24, 0.22, 0.28), 0.85)

	# Santuario Centrale del Monolito Corrotto
	var cy := ProceduralTerrain.get_height_at(0.0, 0.0)
	_add_cyl(root, 12.0, 14.0, 1.0, Vector3(0.0, cy + 0.5, 0.0), ruin, 12, true)
	_add_prism(root, Vector3(5.8, 22.0, 4.6), Vector3(0.0, cy + 11.0, 0.0), obs)
	_add_box(root, Vector3(0.55, 17.0, 4.8), Vector3(0.0, cy + 10.5, 0.0), violet)
	_add_box(root, Vector3(4.9, 14.0, 0.55), Vector3(0.0, cy + 9.5, 0.0), violet)

	# Cerchio di 6 Monoliti Rituali inclinati verso il centro
	for i in range(6):
		var a := float(i) * (TAU / 6.0)
		var mx := cos(a) * 18.0
		var mz := sin(a) * 18.0
		var my := ProceduralTerrain.get_height_at(mx, mz)
		var h := 9.5 + float(i % 2) * 3.5
		_add_prism(root, Vector3(2.4, h, 2.0), Vector3(mx, my + h * 0.45, mz), obs, Vector3(0, rad_to_deg(-a), 10.0))
		_add_box(root, Vector3(0.25, h * 0.72, 2.15), Vector3(mx, my + h * 0.45, mz), violet, false, Vector3(0, rad_to_deg(-a), 10.0))

	# 68 Pini Giganti dal fogliame cremisi e scarlatto distribuiti in boschi coerenti
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in range(68):
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(24.0, 125.0)
		var tx := cos(ang) * dist
		var tz := sin(ang) * dist
		if absf(tx) < 7.5 and tz > 0.0 and tz < 65.0:
			continue
		var ty := ProceduralTerrain.get_height_at(tx, tz)
		var col := Color(0.62, 0.14, 0.12) if (i % 3 != 0) else Color(0.42, 0.10, 0.18)
		_add_tree_pine(root, Vector3(tx, ty, tz), col, rng.randf_range(1.15, 2.05))

# ==============================================================================
# 05 · DESERTO D'AETHER E ROVINE DI SABBA — Oasi, Colonnati & Obelischi Runici
# ==============================================================================
static func _build_aether_desert(root: Node3D) -> void:
	var sand_stone := _mat(Color(0.76, 0.60, 0.36), 0.84)
	var gold_trim := _mat(Color(0.88, 0.70, 0.28), 0.32, 0.72)
	var cyan_rune := _mat(Color(0.24, 0.90, 1.0), 0.15, 0.0, Color(0.22, 0.88, 1.0), 3.4)
	var oasis_water := _mat(Color(0.10, 0.68, 0.74), 0.08, 0.2, Color(0.14, 0.62, 0.68), 0.35, 0.86)
	var palm_trunk := _mat(Color(0.46, 0.32, 0.20), 0.9)
	var palm_leaf := _mat(Color(0.24, 0.56, 0.22), 0.78)

	# Rovine Monumentali di Sabba al centro (colonnato + Grande Obelisco d'Aether)
	var cy := ProceduralTerrain.get_height_at(0.0, -8.0)
	_add_box(root, Vector3(26.0, 1.2, 26.0), Vector3(0.0, cy + 0.6, -8.0), sand_stone, true)
	_add_prism(root, Vector3(4.6, 20.0, 4.6), Vector3(0.0, cy + 10.5, -8.0), sand_stone)
	_add_box(root, Vector3(4.8, 0.45, 4.8), Vector3(0.0, cy + 6.0, -8.0), cyan_rune)
	_add_box(root, Vector3(3.6, 0.45, 3.6), Vector3(0.0, cy + 11.0, -8.0), cyan_rune)
	_add_box(root, Vector3(2.4, 0.45, 2.4), Vector3(0.0, cy + 15.5, -8.0), gold_trim)

	for i in range(8):
		var a := float(i) * (TAU / 8.0)
		var px := cos(a) * 11.5
		var pz := -8.0 + sin(a) * 11.5
		var ph := 8.5 if (i % 3 != 0) else 4.8
		_add_cyl(root, 0.75, 0.95, ph, Vector3(px, cy + 1.2 + ph * 0.5, pz), sand_stone, 10, true)

	# Oasi Turchese a (-26, y, 12) con palme intorno alla riva
	_add_cyl(root, 16.5, 16.5, 0.35, Vector3(-26.0, -1.15, 12.0), oasis_water, 24)
	for p_i in range(12):
		var pa := float(p_i) * (TAU / 12.0) + 0.2
		var ppx := -26.0 + cos(pa) * 16.8
		var ppz := 12.0 + sin(pa) * 16.8
		var ppy := ProceduralTerrain.get_height_at(ppx, ppz)
		_add_cyl(root, 0.22, 0.38, 6.8, Vector3(ppx, ppy + 3.3, ppz), palm_trunk, 7, false, Vector3(8.0, rad_to_deg(-pa), 0.0))
		_add_sphere(root, 2.4, Vector3(ppx, ppy + 6.8, ppz), palm_leaf, Vector3(1.4, 0.42, 1.4))

	# 4 Obelischi semi-sepolti inclinati + 2 Archi di Arenaria lungo le dune
	for ob: Array in [
		[Vector3(46, 0, 28), Vector3(18, 25, -14), 16.0],
		[Vector3(-54, 0, -44), Vector3(-22, 60, 12), 18.0],
		[Vector3(58, 0, -52), Vector3(14, -30, 20), 15.0],
		[Vector3(-42, 0, 68), Vector3(-16, 15, -18), 14.0]
	]:
		var op: Vector3 = ob[0]
		var oy := ProceduralTerrain.get_height_at(op.x, op.z)
		_add_prism(root, Vector3(3.6, float(ob[2]), 3.6), Vector3(op.x, oy + float(ob[2]) * 0.35, op.z), sand_stone, ob[1])
		_add_box(root, Vector3(3.8, 0.5, 3.8), Vector3(op.x, oy + float(ob[2]) * 0.45, op.z), cyan_rune, false, ob[1])

# ==============================================================================
# 06 · PICCHI GHIACCIATI DEL DRAGO CELESTE — Cittadella di Giada e Ghiaccio
# ==============================================================================
static func _build_frozen_peaks(root: Node3D) -> void:
	var ice := _mat(Color(0.68, 0.90, 1.0), 0.18, 0.15, Color(0.24, 0.62, 0.88), 0.35, 0.92)
	var jade_ice := _mat(Color(0.20, 0.74, 0.72), 0.22, 0.35, Color(0.18, 0.82, 0.80), 0.75)
	var dark_stone := _mat(Color(0.24, 0.28, 0.36), 0.74, 0.22)
	var beacon := _mat(Color(0.32, 0.96, 1.0), 0.12, 0.0, Color(0.32, 0.96, 1.0), 4.0)

	# Cittadella di Ghiaccio e Giada sullo sperone a (0, y, -18)
	var cy := ProceduralTerrain.get_height_at(0.0, -18.0)
	var cit := Node3D.new()
	cit.position = Vector3(0.0, cy, -18.0)
	root.add_child(cit)

	_add_box(cit, Vector3(28.0, 4.0, 24.0), Vector3(0, 2.0, 0), dark_stone, true)
	_add_box(cit, Vector3(14.0, 14.0, 12.0), Vector3(0, 10.0, -2.0), jade_ice, true)
	_add_prism(cit, Vector3(12.0, 16.0, 12.0), Vector3(0, 25.0, -2.0), ice)
	_add_cyl(cit, 0.2, 0.6, 8.0, Vector3(0, 35.0, -2.0), beacon, 8)

	# 4 Guglie Glaciali con fari di giada
	for sp: Vector3 in [Vector3(-12, 0, 10), Vector3(12, 0, 10), Vector3(-13, 0, -10), Vector3(13, 0, -10)]:
		_add_cyl(cit, 2.4, 3.2, 16.0, sp + Vector3(0, 8.0, 0), dark_stone, 8, true)
		_add_prism(cit, Vector3(4.6, 10.0, 4.6), sp + Vector3(0, 20.5, 0), ice)
		_add_sphere(cit, 0.9, sp + Vector3(0, 26.0, 0), beacon)

	# Formazioni di Cristalli di Ghiaccio + 52 Pini Innevati lungo la valle
	var rng := RandomNumberGenerator.new()
	rng.seed = 606
	for i in range(18):
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(34.0, 96.0)
		var ix := cos(ang) * dist
		var iz := sin(ang) * dist
		if absf(ix) < 10.0 and iz > 0.0:
			continue
		var iy := ProceduralTerrain.get_height_at(ix, iz)
		var ih := rng.randf_range(5.0, 13.0)
		_add_prism(root, Vector3(2.4, ih, 2.4), Vector3(ix, iy + ih * 0.42, iz), ice, Vector3(rng.randf_range(-16, 16), rng.randf_range(0, 360), rng.randf_range(-16, 16)))

	for i in range(52):
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(32.0, 128.0)
		var px := cos(ang) * dist
		var pz := sin(ang) * dist
		if absf(px) < 10.0 and pz > -10.0:
			continue
		var py := ProceduralTerrain.get_height_at(px, pz)
		_add_tree_pine(root, Vector3(px, py, pz), Color(0.14, 0.28, 0.26), rng.randf_range(1.0, 1.75), true)

# ==============================================================================
# 07 · PALUDE MALEDETTA DI SURA — Acque Bioluminescenti & Mausolei Antichi
# ==============================================================================
static func _build_sura_marsh(root: Node3D) -> void:
	var swamp_w := _mat(Color(0.08, 0.28, 0.24), 0.12, 0.25, Color(0.10, 0.42, 0.30), 0.35, 0.85)
	var tomb_m := _mat(Color(0.22, 0.26, 0.25), 0.86)
	var em_glow := _mat(Color(0.16, 1.0, 0.58), 0.18, 0.0, Color(0.16, 1.0, 0.58), 3.2)
	var vi_glow := _mat(Color(0.68, 0.26, 1.0), 0.18, 0.0, Color(0.68, 0.26, 1.0), 3.2)
	var bark := _mat(Color(0.18, 0.16, 0.14), 0.92)
	var willow := _mat(Color(0.14, 0.34, 0.22), 0.82)

	# Specchio d'acqua paludosa bioluminescente
	_add_cyl(root, 140.0, 140.0, 0.25, Vector3(0.0, -0.58, 0.0), swamp_w, 36)

	# Mausoleo Sura Centrale
	var cy := ProceduralTerrain.get_height_at(0.0, 0.0)
	_add_box(root, Vector3(16.0, 1.2, 16.0), Vector3(0, cy + 0.6, 0), tomb_m, true)
	_add_box(root, Vector3(10.0, 6.2, 10.0), Vector3(0, cy + 4.2, -2.0), tomb_m, true)
	_add_prism(root, Vector3(11.5, 5.2, 11.5), Vector3(0, cy + 9.8, -2.0), tomb_m)
	_add_sphere(root, 1.2, Vector3(0, cy + 4.2, 4.5), em_glow)

	# 34 Salici Contorti + Funghi & Fuochi Fatui Bioluminescenti
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	for i in range(34):
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(22.0, 105.0)
		var wx := cos(ang) * dist
		var wz := sin(ang) * dist
		if absf(wx) < 7.5 or absf(wz) < 7.5:
			continue
		var wy := ProceduralTerrain.get_height_at(wx, wz)
		_add_cyl(root, 0.35, 0.65, 5.2, Vector3(wx, wy + 2.4, wz), bark, 7, false, Vector3(rng.randf_range(-14, 14), 0, rng.randf_range(-14, 14)))
		_add_sphere(root, 3.2, Vector3(wx, wy + 5.6, wz), willow, Vector3(1.3, 0.72, 1.3))
		# Fungo bioluminescente alla base + fuoco fatuo sospeso
		var gmat := em_glow if (i % 2 == 0) else vi_glow
		_add_sphere(root, 0.65, Vector3(wx + 1.2, wy + 0.7, wz + 0.8), gmat, Vector3(1.2, 0.55, 1.2))
		_add_sphere(root, 0.28, Vector3(wx - 1.5, wy + rng.randf_range(2.2, 4.5), wz - 1.2), gmat)

# ==============================================================================
# 08 · ISOLE SOSPESE DI AETHERION — 7 Isole Fluttuanti + Ponti d'Aether Percorribili
# ==============================================================================
static func _build_aetherion_sky(root: Node3D) -> void:
	var grass_top := _mat(Color(0.28, 0.64, 0.42), 0.78)
	var rock_under := _mat(Color(0.42, 0.46, 0.54), 0.84)
	var marble := _mat(Color(0.90, 0.93, 0.98), 0.32, 0.15)
	var aether_bridge := _mat(Color(0.26, 0.88, 1.0), 0.14, 0.2, Color(0.24, 0.86, 1.0), 2.4, 0.78)
	var waterfall := _mat(Color(0.54, 0.92, 1.0), 0.1, 0.0, Color(0.42, 0.86, 1.0), 1.8, 0.62)
	var cloud := _mat(Color(0.95, 0.97, 1.0), 0.92, 0.0, Color(0.75, 0.85, 0.98), 0.22, 0.82)

	# Mare di nuvole sotto le isole
	for c_i in range(28):
		var a := float(c_i) * (TAU / 28.0)
		var r := 32.0 + float(c_i % 4) * 28.0
		_add_sphere(root, 18.0 + float(c_i % 3) * 7.0, Vector3(cos(a) * r, -10.0, sin(a) * r), cloud, Vector3(1.6, 0.35, 1.6))

	# 7 Isole Fluttuanti 3D con collisione percorribile (StaticBody3D)
	var islands: Array = [
		{"pos": Vector3(0, 18, 0),    "rad": 26.0, "temple": true},
		{"pos": Vector3(-56, 18, 0),  "rad": 14.0, "temple": false},
		{"pos": Vector3(56, 20, 0),   "rad": 16.0, "temple": false},
		{"pos": Vector3(0, 22, -58),  "rad": 15.0, "temple": false},
		{"pos": Vector3(0, 18, 58),   "rad": 14.0, "temple": false},
		{"pos": Vector3(-42, 24, -44),"rad": 12.0, "temple": false},
		{"pos": Vector3(44, 16, 46),  "rad": 13.0, "temple": false},
	]
	for isl in islands:
		var ip: Vector3 = isl["pos"]
		var ir: float = isl["rad"]
		# Disco calpestabile superiore + cono roccioso sottostante
		_add_cyl(root, ir, ir * 0.94, 1.8, ip - Vector3(0, 0.9, 0), grass_top, 20, true)
		_add_cyl(root, ir * 0.90, 1.4, ir * 0.95, ip - Vector3(0, 1.8 + ir * 0.47, 0), rock_under, 14)
		# Cascata celeste che cade nel vuoto dal bordo
		_add_box(root, Vector3(3.2, 28.0, 0.45), ip + Vector3(ir * 0.85, -14.0, 0.0), waterfall)
		if isl["temple"]:
			# Tempio Celeste di Aetherion al centro
			_add_cyl(root, 11.0, 12.0, 1.0, ip + Vector3(0, 0.5, -4.0), marble, 12, true)
			for p_i in range(8):
				var pa := float(p_i) * (TAU / 8.0)
				_add_cyl(root, 0.55, 0.65, 8.5, ip + Vector3(cos(pa) * 9.0, 5.2, -4.0 + sin(pa) * 9.0), marble, 8, true)
			_add_cyl(root, 1.0, 10.5, 4.2, ip + Vector3(0, 11.4, -4.0), marble, 12)
			_add_prism(root, Vector3(3.2, 9.0, 3.2), ip + Vector3(0, 17.5, -4.0), aether_bridge)

	# 4 Ponti Energetici d'Aether ciano percorribili che uniscono l'isola centrale alle isole cardinali
	_add_box(root, Vector3(24.0, 0.5, 5.2), Vector3(-34.0, 17.8, 0.0), aether_bridge, true)
	_add_box(root, Vector3(24.0, 0.5, 5.2), Vector3(34.0, 18.8, 0.0), aether_bridge, true, Vector3(0, 0, 5.0))
	_add_box(root, Vector3(5.2, 0.5, 24.0), Vector3(0.0, 19.8, -34.0), aether_bridge, true, Vector3(8.5, 0, 0))
	_add_box(root, Vector3(5.2, 0.5, 24.0), Vector3(0.0, 17.8, 34.0), aether_bridge, true)

# ==============================================================================
# 09 · CALDERA OSSIDIANA DEL RE DEMONE — Magma, Catene Demoniache & Red Gate
# ==============================================================================
static func _build_obsidian_caldera(root: Node3D) -> void:
	var magma := _mat(Color(1.0, 0.28, 0.04), 0.22, 0.0, Color(1.0, 0.30, 0.04), 3.6)
	var basalt := _mat(Color(0.11, 0.10, 0.12), 0.72, 0.28)
	var chain_m := _mat(Color(0.18, 0.14, 0.14), 0.42, 0.82)
	var red_gate := _mat(Color(1.0, 0.12, 0.06), 0.12, 0.0, Color(1.0, 0.16, 0.06), 4.5, 0.84)

	# Lago di Magma Incandescente nella caldera
	_add_cyl(root, 78.0, 78.0, 0.4, Vector3(0.0, -1.35, 0.0), magma, 36)

	# Colossale Red Gate al centro (0, y, -16)
	var gy := ProceduralTerrain.get_height_at(0.0, -16.0)
	_add_box(root, Vector3(2.8, 18.0, 2.8), Vector3(-7.5, gy + 9.0, -16.0), basalt, true)
	_add_box(root, Vector3(2.8, 18.0, 2.8), Vector3(7.5, gy + 9.0, -16.0), basalt, true)
	_add_box(root, Vector3(19.0, 3.0, 3.2), Vector3(0.0, gy + 18.5, -16.0), basalt)
	_add_sphere(root, 6.2, Vector3(0.0, gy + 9.2, -16.0), red_gate, Vector3(1.0, 1.35, 0.18))

	# 4 Catene Demoniache Giganti tese dal Red Gate alle pareti vulcaniche
	for dir_v: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
		var n := dir_v.normalized()
		for seg in range(10):
			var t := float(seg) / 9.0
			var pos := Vector3(0.0, gy + 14.0, -16.0).lerp(Vector3(n.x * 86.0, 24.0, -16.0 + n.z * 86.0), t)
			pos.y -= sin(t * PI) * 5.5
			_add_box(root, Vector3(1.6, 0.85, 3.8), pos, chain_m, false, Vector3(0, rad_to_deg(atan2(n.x, n.z)), 45.0 if (seg % 2 == 0) else -45.0))

	# Guglie frastagliate di basalto lungo la caldera
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	for i in range(28):
		var a := float(i) * (TAU / 28.0) + rng.randf_range(-0.1, 0.1)
		var d := rng.randf_range(34.0, 96.0)
		var sx := cos(a) * d
		var sz := sin(a) * d
		if absf(sx) < 10.0 and sz > -14.0 and sz < 70.0:
			continue
		var sy := ProceduralTerrain.get_height_at(sx, sz)
		var sh := rng.randf_range(10.0, 28.0)
		_add_prism(root, Vector3(4.5, sh, 4.5), Vector3(sx, sy + sh * 0.42, sz), basalt, Vector3(rng.randf_range(-12, 12), rng.randf_range(0, 360), rng.randf_range(-12, 12)))

# ==============================================================================
# 10 · FENDITURA DEL MONARCA DELLE OMBRE — Cittadella Abissale & Trono Rango S+
# ==============================================================================
static func _build_monarch_rift(root: Node3D) -> void:
	var obs := _mat(Color(0.06, 0.05, 0.11), 0.30, 0.65)
	var monarch_v := _mat(Color(0.76, 0.22, 1.0), 0.12, 0.0, Color(0.78, 0.24, 1.0), 4.2)
	var sys_cyan := _mat(Color(0.24, 0.90, 1.0), 0.12, 0.0, Color(0.24, 0.90, 1.0), 3.6)

	# Cittadella Abissale + Trono del Monarca delle Ombre a (0, y, -16)
	var cy := ProceduralTerrain.get_height_at(0.0, -16.0)
	var cit := Node3D.new()
	cit.position = Vector3(0.0, cy, -16.0)
	root.add_child(cit)

	_add_box(cit, Vector3(32.0, 3.0, 26.0), Vector3(0, 1.5, 0), obs, true)
	# Trono monumentale del Monarca al centro della sala aperta
	_add_box(cit, Vector3(6.5, 2.0, 5.5), Vector3(0, 4.0, -2.0), obs, true)
	_add_box(cit, Vector3(4.2, 9.5, 1.2), Vector3(0, 9.2, -4.2), obs)
	_add_box(cit, Vector3(0.8, 8.2, 1.35), Vector3(0, 9.2, -4.2), monarch_v)
	# 5 Guglie gotiche-abissali dietro il trono
	for sp: Array in [
		[Vector3(0, 0, -11), 36.0, 6.5],
		[Vector3(-11, 0, -9), 26.0, 4.8],
		[Vector3(11, 0, -9), 26.0, 4.8],
		[Vector3(-16, 0, 5), 18.0, 3.8],
		[Vector3(16, 0, 5), 18.0, 3.8],
	]:
		var p: Vector3 = sp[0]
		var h: float = sp[1]
		var w: float = sp[2]
		_add_prism(cit, Vector3(w, h, w), p + Vector3(0, h * 0.5, 0), obs)
		_add_sphere(cit, w * 0.28, p + Vector3(0, h * 0.55, w * 0.35), monarch_v)

	# Viale dei 12 Pilastri Runici delle Ombre verso il Trono
	for i in range(6):
		var pz := 10.0 + float(i) * 11.0
		for px in [-8.5, 8.5]:
			var py := ProceduralTerrain.get_height_at(px, pz)
			_add_box(root, Vector3(1.6, 10.5, 1.6), Vector3(px, py + 5.2, pz), obs, true)
			_add_box(root, Vector3(0.28, 8.5, 1.72), Vector3(px, py + 5.2, pz), monarch_v if (i % 2 == 0) else sys_cyan)

	# 16 Monoliti d'Ossidiana Fluttuanti nel cosmo intorno alla cittadella
	var rng := RandomNumberGenerator.new()
	rng.seed = 1010
	for i in range(16):
		var a := float(i) * (TAU / 16.0)
		var dist := rng.randf_range(44.0, 102.0)
		var fx := cos(a) * dist
		var fz := sin(a) * dist
		var fy := rng.randf_range(10.0, 34.0)
		var fh := rng.randf_range(7.0, 16.0)
		_add_prism(root, Vector3(4.2, fh, 4.2), Vector3(fx, fy, fz), obs, Vector3(rng.randf_range(-18, 18), rng.randf_range(0, 360), rng.randf_range(-18, 18)))
		_add_box(root, Vector3(4.5, 0.35, 4.5), Vector3(fx, fy, fz), sys_cyan if (i % 2 == 0) else monarch_v)

# ==============================================================================
# SOTTO-DISTRETTI MEGA-REGIONE 1200x1200m (dal Mockup 2D: Avamposti, Rovine, Arena Boss)
# ==============================================================================
static func build_mega_region_subdistricts(parent: Node3D, region_data: Dictionary) -> void:
	if str(region_data.get("terrain_profile", "")) == "sky_islands":
		return
	var root := Node3D.new()
	root.name = "MegaRegionSubDistricts"
	parent.add_child(root)

	var accent := _rank_accent_color(str(region_data.get("rank", "E")))
	var wall_m := _mat(Color(0.28, 0.24, 0.22), 0.85, 0.12)
	var roof_m := _mat(Color(0.18, 0.22, 0.28), 0.65, 0.20)
	var stone_m := _mat(Color(0.42, 0.40, 0.38), 0.88)
	var glow_m := _mat(accent, 0.14, 0.0, accent, 3.2)

	# 1. Avamposto Fortificato Nord-Ovest (-210, y, -165) & 2. Guarnigione Sud-Est (215, y, 170)
	for op_pos: Vector2 in [Vector2(-210.0, -165.0), Vector2(215.0, 170.0)]:
		var oy := ProceduralTerrain.get_height_at(op_pos.x, op_pos.y)
		var outp := Node3D.new()
		outp.position = Vector3(op_pos.x, oy, op_pos.y)
		root.add_child(outp)
		_add_box(outp, Vector3(26.0, 4.2, 1.4), Vector3(0, 2.1, -13.0), wall_m, true)
		_add_box(outp, Vector3(1.4, 4.2, 26.0), Vector3(-13.0, 2.1, 0), wall_m, true)
		_add_box(outp, Vector3(1.4, 4.2, 26.0), Vector3(13.0, 2.1, 0), wall_m, true)
		_add_box(outp, Vector3(9.0, 4.2, 1.4), Vector3(-8.5, 2.1, 13.0), wall_m, true)
		_add_box(outp, Vector3(9.0, 4.2, 1.4), Vector3(8.5, 2.1, 13.0), wall_m, true)
		# 2 Torri di guardia + Caserma centrale + Braciere
		for tx in [-12.5, 12.5]:
			_add_box(outp, Vector3(3.8, 9.5, 3.8), Vector3(tx, 4.75, 12.5), wall_m, true)
			_add_pagoda_roof(outp, Vector3(tx, 10.6, 12.5), 5.6, roof_m, glow_m)
		_add_box(outp, Vector3(11.0, 5.2, 7.5), Vector3(0, 2.6, -4.0), wall_m, true)
		_add_pagoda_roof(outp, Vector3(0, 6.2, -4.0), 13.5, roof_m, glow_m)
		_add_brazier(outp, Vector3(0, 0.0, 5.0), accent)

	# 3. Rovine del Tempio Antico Est (235, y, -15)
	var ry := ProceduralTerrain.get_height_at(235.0, -15.0)
	var ruins := Node3D.new()
	ruins.position = Vector3(235.0, ry, -15.0)
	root.add_child(ruins)
	_add_box(ruins, Vector3(28.0, 1.4, 22.0), Vector3(0, 0.7, 0), stone_m, true)
	for i in range(10):
		var a := float(i) * (TAU / 10.0)
		var ph := 9.2 if (i % 3 != 0) else 4.6
		_add_cyl(ruins, 0.75, 0.95, ph, Vector3(cos(a) * 11.5, 1.4 + ph * 0.5, sin(a) * 9.0), stone_m, 10, true)
	_add_prism(ruins, Vector3(3.6, 12.0, 3.6), Vector3(0, 7.2, 0), glow_m)

	# 4. Arena del Cratere Boss Sud-Ovest (-205, y, 175)
	var ay := ProceduralTerrain.get_height_at(-205.0, 175.0)
	var arena := Node3D.new()
	arena.position = Vector3(-205.0, ay, 175.0)
	root.add_child(arena)
	_add_cyl(arena, 22.0, 23.0, 0.5, Vector3(0, 0.25, 0), stone_m, 24, true)
	_add_cyl(arena, 12.0, 12.0, 0.14, Vector3(0, 0.56, 0), glow_m, 24)
	for i in range(8):
		var a := float(i) * (TAU / 8.0)
		_add_prism(arena, Vector3(2.6, 11.5, 2.2), Vector3(cos(a) * 21.0, 5.8, sin(a) * 21.0), stone_m, Vector3(0, rad_to_deg(-a), 10.0))
		_add_box(arena, Vector3(0.3, 8.5, 2.35), Vector3(cos(a) * 21.0, 5.8, sin(a) * 21.0), glow_m, false, Vector3(0, rad_to_deg(-a), 10.0))

	# 5. Torre di Vedetta Nord-Est (165, y, -195)
	var wy := ProceduralTerrain.get_height_at(165.0, -195.0)
	_add_box(root, Vector3(4.5, 13.0, 4.5), Vector3(165.0, wy + 6.5, -195.0), wall_m, true)
	_add_pagoda_roof(root, Vector3(165.0, wy + 14.2, -195.0), 6.8, roof_m, glow_m)
	_add_brazier(root, Vector3(165.0, wy, -187.0), accent)
