extends RefCounted
class_name WorldRegionPresets
# Catalogo completo delle 10 Regioni interconnesse di Aetheria (ispirato a piccion 2, vov, met1n2, alone leveling)
# Include: grafo delle connessioni (portali fisici tra mappe), profilo topografico 3D, atmosfera e bioma shader.

static var active_region_id: String = "solaris_valley"

static func get_all_regions() -> Array[Dictionary]:
	return [
		{
			"id": "solaris_valley",
			"index": 1,
			"name": "Valle di Solaris",
			"subtitle": "Culla dell'Impero d'Oro e dei Ciliegi",
			"level_range": "Lv. 1 - 15",
			"rank": "E",
			"terrain_profile": "solaris",
			"map_uv": Vector2(0.415, 0.475),
			"concept_path": "res://assets/ui/concepts/region_01_solaris.png",
			"spawn_pos": Vector3(0.0, 0.0, 2.0),
			"lore": "Pianure dorate circondate da ciliegi in fiore, templi Hanok e il torrente di Solaris. Hub centrale da cui partono le vie per tutto il continente.",
			"connections": [
				{"target_id": "kharun_steppe", "label": "Ovest → Steppa di Kharun", "pos": Vector3(-118.0, 0.0, -2.0)},
				{"target_id": "lunaris_sanctuary", "label": "Est → Santuario di Lunaris", "pos": Vector3(118.0, 0.0, -2.0)},
				{"target_id": "crimson_forest", "label": "Nord-Ovest → Foresta Cremisi", "pos": Vector3(-72.0, 0.0, -110.0)},
				{"target_id": "frozen_peaks", "label": "Nord → Picchi del Drago Celeste", "pos": Vector3(0.0, 0.0, -122.0)},
				{"target_id": "aether_desert", "label": "Sud-Ovest → Deserto d'Aether", "pos": Vector3(-76.0, 0.0, 114.0)},
				{"target_id": "sura_marsh", "label": "Sud → Palude di Sura", "pos": Vector3(8.0, 0.0, 122.0)},
			],
			"sky_top": Color(0.10, 0.20, 0.44),
			"sky_horizon": Color(0.94, 0.64, 0.36),
			"sun_color": Color(1.0, 0.88, 0.68),
			"sun_energy": 1.68,
			"sun_rot": Vector3(-30.0, 38.0, 0.0),
			"fog_color": Color(0.76, 0.68, 0.62),
			"fog_density": 0.00095,
			"vol_fog_density": 0.00145,
			"vol_fog_albedo": Color(0.84, 0.78, 0.74),
			"biome_tint": Vector3(1.0, 1.0, 1.0),
			"snow_amount": 0.0,
			"magma_glow": 0.0,
			"fissure_color": Vector3(1.0, 0.30, 0.08),
		},
		{
			"id": "kharun_steppe",
			"index": 2,
			"name": "Steppa di Kharun",
			"subtitle": "Canyon di Ferro Cremisi e Fortezza d'Acciaio",
			"level_range": "Lv. 1 - 15",
			"rank": "E",
			"terrain_profile": "canyon",
			"map_uv": Vector2(0.215, 0.470),
			"concept_path": "res://assets/ui/concepts/region_02_kharun_steppe.png",
			"spawn_pos": Vector3(0.0, 0.0, 46.0),
			"lore": "Altipiani di roccia ferrosa scavati dal vento e sorvegliati dalla Fortezza Orientale di Kharun. Terra di fabbri, bracieri e legioni d'assalto.",
			"connections": [
				{"target_id": "solaris_valley", "label": "Est → Valle di Solaris", "pos": Vector3(112.0, 0.0, 6.0)},
				{"target_id": "crimson_forest", "label": "Nord → Foresta Cremisi", "pos": Vector3(24.0, 0.0, -112.0)},
				{"target_id": "aether_desert", "label": "Sud → Deserto d'Aether", "pos": Vector3(18.0, 0.0, 114.0)},
			],
			"sky_top": Color(0.24, 0.11, 0.12),
			"sky_horizon": Color(0.96, 0.44, 0.22),
			"sun_color": Color(1.0, 0.68, 0.44),
			"sun_energy": 1.80,
			"sun_rot": Vector3(-22.0, -52.0, 0.0),
			"fog_color": Color(0.78, 0.48, 0.34),
			"fog_density": 0.00105,
			"vol_fog_density": 0.0016,
			"vol_fog_albedo": Color(0.85, 0.56, 0.42),
			"biome_tint": Vector3(1.26, 0.76, 0.58),
			"snow_amount": 0.0,
			"magma_glow": 0.22,
			"fissure_color": Vector3(1.0, 0.36, 0.10),
		},
		{
			"id": "lunaris_sanctuary",
			"index": 3,
			"name": "Santuario di Lunaris",
			"subtitle": "Foresta di Bambù di Giada e Pagode Lunari",
			"level_range": "Lv. 1 - 15",
			"rank": "D",
			"terrain_profile": "lake",
			"map_uv": Vector2(0.620, 0.480),
			"concept_path": "res://assets/ui/concepts/region_03_lunaris_sanctuary.png",
			"spawn_pos": Vector3(0.0, 0.0, 52.0),
			"lore": "Santuario avvolto nella luce argentea della luna crescente, tra laghi riflettenti, pagode di giada, boschetti di bambù e lanterne ciano.",
			"connections": [
				{"target_id": "solaris_valley", "label": "Ovest → Valle di Solaris", "pos": Vector3(-112.0, 0.0, 4.0)},
				{"target_id": "aetherion_sky", "label": "Est → Isole Sospese di Aetherion", "pos": Vector3(114.0, 0.0, 0.0)},
				{"target_id": "monarch_rift", "label": "Nord-Est → Fenditura del Monarca", "pos": Vector3(68.0, 0.0, -108.0)},
				{"target_id": "obsidian_caldera", "label": "Sud-Est → Caldera Ossidiana", "pos": Vector3(62.0, 0.0, 108.0)},
			],
			"sky_top": Color(0.04, 0.10, 0.22),
			"sky_horizon": Color(0.20, 0.52, 0.58),
			"sun_color": Color(0.66, 0.88, 1.0),
			"sun_energy": 1.18,
			"sun_rot": Vector3(-42.0, 128.0, 0.0),
			"fog_color": Color(0.26, 0.54, 0.58),
			"fog_density": 0.00115,
			"vol_fog_density": 0.0018,
			"vol_fog_albedo": Color(0.38, 0.72, 0.74),
			"biome_tint": Vector3(0.76, 1.08, 0.98),
			"snow_amount": 0.0,
			"magma_glow": 0.14,
			"fissure_color": Vector3(0.20, 0.92, 0.88),
		},
		{
			"id": "crimson_forest",
			"index": 4,
			"name": "Foresta delle Ombre Cremisi",
			"subtitle": "Pini Antichi e Monoliti d'Ossidiana Corrotti",
			"level_range": "Lv. 15 - 30",
			"rank": "C",
			"terrain_profile": "forest",
			"map_uv": Vector2(0.315, 0.285),
			"concept_path": "res://assets/ui/concepts/region_04_crimson_forest.png",
			"spawn_pos": Vector3(0.0, 0.0, 48.0),
			"lore": "Boschi secolari dal fogliame scarlatto squarciati da monoliti viola pulsanti. Qui si manifestano i primi Gate corrotti di rango C.",
			"connections": [
				{"target_id": "solaris_valley", "label": "Sud-Est → Valle di Solaris", "pos": Vector3(68.0, 0.0, 108.0)},
				{"target_id": "kharun_steppe", "label": "Sud-Ovest → Steppa di Kharun", "pos": Vector3(-68.0, 0.0, 108.0)},
				{"target_id": "frozen_peaks", "label": "Nord-Est → Picchi del Drago Celeste", "pos": Vector3(106.0, 0.0, -32.0)},
			],
			"sky_top": Color(0.14, 0.07, 0.22),
			"sky_horizon": Color(0.68, 0.26, 0.34),
			"sun_color": Color(0.95, 0.62, 0.72),
			"sun_energy": 1.32,
			"sun_rot": Vector3(-26.0, 15.0, 0.0),
			"fog_color": Color(0.42, 0.24, 0.42),
			"fog_density": 0.00135,
			"vol_fog_density": 0.0021,
			"vol_fog_albedo": Color(0.56, 0.32, 0.52),
			"biome_tint": Vector3(1.06, 0.66, 0.74),
			"snow_amount": 0.0,
			"magma_glow": 0.45,
			"fissure_color": Vector3(0.72, 0.26, 1.0),
		},
		{
			"id": "aether_desert",
			"index": 5,
			"name": "Deserto d'Aether e Rovine di Sabba",
			"subtitle": "Dune Dorate, Oasi e Obelischi Sommersi",
			"level_range": "Lv. 30 - 45",
			"rank": "C",
			"terrain_profile": "desert",
			"map_uv": Vector2(0.320, 0.710),
			"concept_path": "res://assets/ui/concepts/region_05_aether_desert.png",
			"spawn_pos": Vector3(0.0, 0.0, 48.0),
			"lore": "Distese infinite di sabbia dorata, solcate da antiche linee ley d'Aether, un'oasi turchese e le rovine monumentali di Sabba.",
			"connections": [
				{"target_id": "solaris_valley", "label": "Nord-Est → Valle di Solaris", "pos": Vector3(58.0, 0.0, -108.0)},
				{"target_id": "kharun_steppe", "label": "Nord-Ovest → Steppa di Kharun", "pos": Vector3(-68.0, 0.0, -104.0)},
				{"target_id": "sura_marsh", "label": "Est → Palude di Sura", "pos": Vector3(114.0, 0.0, 18.0)},
			],
			"sky_top": Color(0.20, 0.34, 0.58),
			"sky_horizon": Color(0.98, 0.78, 0.42),
			"sun_color": Color(1.0, 0.92, 0.70),
			"sun_energy": 2.05,
			"sun_rot": Vector3(-48.0, -25.0, 0.0),
			"fog_color": Color(0.92, 0.78, 0.52),
			"fog_density": 0.00095,
			"vol_fog_density": 0.0014,
			"vol_fog_albedo": Color(0.96, 0.84, 0.60),
			"biome_tint": Vector3(1.36, 1.14, 0.68),
			"snow_amount": 0.0,
			"magma_glow": 0.22,
			"fissure_color": Vector3(0.24, 0.88, 1.0),
		},
		{
			"id": "frozen_peaks",
			"index": 6,
			"name": "Picchi Ghiacciati del Drago Celeste",
			"subtitle": "Vette Alpine, Ghiacciai e Cittadella di Giada",
			"level_range": "Lv. 45 - 60",
			"rank": "B",
			"terrain_profile": "glacier",
			"map_uv": Vector2(0.532, 0.220),
			"concept_path": "res://assets/ui/concepts/region_06_frozen_peaks.png",
			"spawn_pos": Vector3(0.0, 0.0, 56.0),
			"lore": "Catena montuosa glaciale coronata dalla Cittadella di Giada e Ghiaccio. Dimora dei Guardiani del Gelo e del Drago Celeste.",
			"connections": [
				{"target_id": "solaris_valley", "label": "Sud → Valle di Solaris", "pos": Vector3(0.0, 0.0, 118.0)},
				{"target_id": "crimson_forest", "label": "Ovest → Foresta Cremisi", "pos": Vector3(-112.0, 0.0, 26.0)},
				{"target_id": "monarch_rift", "label": "Est → Fenditura del Monarca", "pos": Vector3(114.0, 0.0, -18.0)},
			],
			"sky_top": Color(0.05, 0.14, 0.28),
			"sky_horizon": Color(0.42, 0.76, 0.90),
			"sun_color": Color(0.82, 0.94, 1.0),
			"sun_energy": 1.48,
			"sun_rot": Vector3(-34.0, 74.0, 0.0),
			"fog_color": Color(0.68, 0.84, 0.94),
			"fog_density": 0.00105,
			"vol_fog_density": 0.0017,
			"vol_fog_albedo": Color(0.78, 0.90, 0.98),
			"biome_tint": Vector3(0.88, 0.96, 1.12),
			"snow_amount": 0.94,
			"magma_glow": 0.12,
			"fissure_color": Vector3(0.32, 0.88, 1.0),
		},
		{
			"id": "sura_marsh",
			"index": 7,
			"name": "Palude Maledetta di Sura",
			"subtitle": "Acquitrini Bioluminescenti e Tombe Antiche",
			"level_range": "Lv. 60 - 75",
			"rank": "B",
			"terrain_profile": "marsh",
			"map_uv": Vector2(0.535, 0.735),
			"concept_path": "res://assets/ui/concepts/region_07_sura_marsh.png",
			"spawn_pos": Vector3(0.0, 0.0, -48.0),
			"lore": "Palude avvolta da nebbie spettrali smeraldo e viola, dove mausolei Sura semiaffondati custodiscono reliquie proibite.",
			"connections": [
				{"target_id": "solaris_valley", "label": "Nord → Valle di Solaris", "pos": Vector3(0.0, 0.0, -116.0)},
				{"target_id": "aether_desert", "label": "Ovest → Deserto d'Aether", "pos": Vector3(-114.0, 0.0, -12.0)},
				{"target_id": "obsidian_caldera", "label": "Est → Caldera Ossidiana", "pos": Vector3(114.0, 0.0, -8.0)},
			],
			"sky_top": Color(0.05, 0.16, 0.16),
			"sky_horizon": Color(0.24, 0.62, 0.48),
			"sun_color": Color(0.64, 0.95, 0.78),
			"sun_energy": 1.15,
			"sun_rot": Vector3(-36.0, -110.0, 0.0),
			"fog_color": Color(0.22, 0.56, 0.46),
			"fog_density": 0.00145,
			"vol_fog_density": 0.0023,
			"vol_fog_albedo": Color(0.34, 0.74, 0.58),
			"biome_tint": Vector3(0.68, 1.04, 0.82),
			"snow_amount": 0.0,
			"magma_glow": 0.55,
			"fissure_color": Vector3(0.18, 1.0, 0.62),
		},
		{
			"id": "aetherion_sky",
			"index": 8,
			"name": "Isole Sospese di Aetherion",
			"subtitle": "Arcipelago Celeste e Ponti d'Aether",
			"level_range": "Lv. 75 - 90",
			"rank": "A",
			"terrain_profile": "sky_islands",
			"map_uv": Vector2(0.875, 0.475),
			"concept_path": "res://assets/ui/concepts/region_08_aetherion_sky.png",
			"spawn_pos": Vector3(0.0, 18.5, 22.0),
			"lore": "Arcipelago di isole fluttuanti sopra un mare di nuvole, unite da ponti energetici ciano e cascate celesti in stile Aion.",
			"connections": [
				{"target_id": "lunaris_sanctuary", "label": "Ovest → Santuario di Lunaris", "pos": Vector3(-56.0, 18.0, 0.0)},
				{"target_id": "monarch_rift", "label": "Nord → Fenditura del Monarca", "pos": Vector3(0.0, 22.0, -58.0)},
				{"target_id": "obsidian_caldera", "label": "Sud → Caldera Ossidiana", "pos": Vector3(0.0, 18.0, 58.0)},
			],
			"sky_top": Color(0.12, 0.34, 0.72),
			"sky_horizon": Color(0.76, 0.92, 1.0),
			"sun_color": Color(0.96, 0.96, 1.0),
			"sun_energy": 1.92,
			"sun_rot": Vector3(-28.0, 52.0, 0.0),
			"fog_color": Color(0.66, 0.86, 0.98),
			"fog_density": 0.00075,
			"vol_fog_density": 0.0012,
			"vol_fog_albedo": Color(0.86, 0.95, 1.0),
			"biome_tint": Vector3(0.94, 1.06, 1.18),
			"snow_amount": 0.14,
			"magma_glow": 0.35,
			"fissure_color": Vector3(0.24, 0.90, 1.0),
		},
		{
			"id": "obsidian_caldera",
			"index": 9,
			"name": "Caldera Ossidiana del Re Demone",
			"subtitle": "Fiumi di Magma, Basalto e Red Gate",
			"level_range": "Lv. 90 - 115",
			"rank": "S",
			"terrain_profile": "caldera",
			"map_uv": Vector2(0.710, 0.665),
			"concept_path": "res://assets/ui/concepts/region_09_obsidian_caldera.png",
			"spawn_pos": Vector3(0.0, 0.0, 54.0),
			"lore": "Vulcano colossale spaccato da fiumi di lava, catene demoniache giganti e il Red Gate cremisi del Re Demone.",
			"connections": [
				{"target_id": "sura_marsh", "label": "Ovest → Palude di Sura", "pos": Vector3(-114.0, 0.0, 14.0)},
				{"target_id": "lunaris_sanctuary", "label": "Nord-Ovest → Santuario di Lunaris", "pos": Vector3(-54.0, 0.0, -108.0)},
				{"target_id": "aetherion_sky", "label": "Nord-Est → Isole di Aetherion", "pos": Vector3(88.0, 0.0, -72.0)},
			],
			"sky_top": Color(0.14, 0.04, 0.04),
			"sky_horizon": Color(0.86, 0.24, 0.08),
			"sun_color": Color(1.0, 0.48, 0.22),
			"sun_energy": 1.65,
			"sun_rot": Vector3(-20.0, -68.0, 0.0),
			"fog_color": Color(0.54, 0.18, 0.10),
			"fog_density": 0.00135,
			"vol_fog_density": 0.0022,
			"vol_fog_albedo": Color(0.68, 0.26, 0.14),
			"biome_tint": Vector3(0.62, 0.42, 0.38),
			"snow_amount": 0.0,
			"magma_glow": 0.95,
			"fissure_color": Vector3(1.0, 0.28, 0.05),
		},
		{
			"id": "monarch_rift",
			"index": 10,
			"name": "Fenditura del Monarca delle Ombre",
			"subtitle": "Cittadella Abissale e Trono Rango S+",
			"level_range": "Lv. 115 - 150",
			"rank": "S+",
			"terrain_profile": "rift",
			"map_uv": Vector2(0.785, 0.195),
			"concept_path": "res://assets/ui/concepts/region_10_monarch_rift.png",
			"spawn_pos": Vector3(0.0, 0.0, 56.0),
			"lore": "Squarcio dimensionale viola-nero nel cuore del cosmo dove si erge la Cittadella e il Trono del Monarca delle Ombre. Sfida Endgame Rango S+.",
			"connections": [
				{"target_id": "frozen_peaks", "label": "Ovest → Picchi del Drago Celeste", "pos": Vector3(-114.0, 0.0, 8.0)},
				{"target_id": "lunaris_sanctuary", "label": "Sud-Ovest → Santuario di Lunaris", "pos": Vector3(-64.0, 0.0, 108.0)},
				{"target_id": "aetherion_sky", "label": "Sud → Isole di Aetherion", "pos": Vector3(44.0, 0.0, 112.0)},
			],
			"sky_top": Color(0.04, 0.02, 0.10),
			"sky_horizon": Color(0.42, 0.14, 0.72),
			"sun_color": Color(0.72, 0.54, 1.0),
			"sun_energy": 1.38,
			"sun_rot": Vector3(-38.0, 145.0, 0.0),
			"fog_color": Color(0.24, 0.10, 0.44),
			"fog_density": 0.00125,
			"vol_fog_density": 0.0021,
			"vol_fog_albedo": Color(0.36, 0.18, 0.62),
			"biome_tint": Vector3(0.56, 0.50, 0.78),
			"snow_amount": 0.0,
			"magma_glow": 0.92,
			"fissure_color": Vector3(0.56, 0.22, 1.0),
		},
	]

static func get_region(region_id: String) -> Dictionary:
	for reg in get_all_regions():
		if str(reg.get("id", "")) == region_id:
			return reg
	return get_all_regions()[0]

static func apply_region_to_world(world_root: Node, region_id: String, teleport_player: bool = true) -> Dictionary:
	var reg := get_region(region_id)
	active_region_id = str(reg.get("id", "solaris_valley"))
	if world_root == null:
		return reg

	# Se la scena del mondo supporta il cambio completo di regione 3D (con architetture, terreno e portali dedicati), usalo!
	if world_root.has_method("load_region"):
		world_root.call("load_region", active_region_id, teleport_player)
		return reg

	apply_atmosphere_only(world_root, reg)

	if teleport_player:
		var player := world_root.get_node_or_null("Player") as Node3D
		if is_instance_valid(player):
			var sp: Vector3 = reg.get("spawn_pos", Vector3(0.0, 0.0, 2.0))
			var gy := ProceduralTerrain.get_height_at(sp.x, sp.z)
			player.global_position = Vector3(sp.x, maxf(gy, sp.y) + 0.15, sp.z)

	return reg

static func apply_atmosphere_only(world_root: Node, reg: Dictionary) -> void:
	if world_root == null:
		return
	var we := world_root.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if is_instance_valid(we) and we.environment != null:
		var env := we.environment
		if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			var sm := env.sky.sky_material as ProceduralSkyMaterial
			sm.sky_top_color = reg.get("sky_top", Color(0.10, 0.20, 0.44))
			sm.sky_horizon_color = reg.get("sky_horizon", Color(0.94, 0.64, 0.36))
			sm.ground_horizon_color = (reg.get("sky_horizon", Color(0.68, 0.50, 0.36)) as Color).darkened(0.28)
		env.fog_light_color = reg.get("fog_color", Color(0.76, 0.68, 0.62))
		env.fog_density = float(reg.get("fog_density", 0.00095))
		env.volumetric_fog_density = float(reg.get("vol_fog_density", 0.00145))
		env.volumetric_fog_albedo = reg.get("vol_fog_albedo", Color(0.84, 0.78, 0.74))

	var sun := world_root.get_node_or_null("SunLight") as DirectionalLight3D
	if is_instance_valid(sun):
		sun.light_color = reg.get("sun_color", Color(1.0, 0.88, 0.68))
		sun.light_energy = float(reg.get("sun_energy", 1.68))
		sun.rotation_degrees = reg.get("sun_rot", Vector3(-30.0, 38.0, 0.0))

	var ground := world_root.get_node_or_null("Ground/SculptedTerrainMesh") as MeshInstance3D
	if is_instance_valid(ground) and ground.material_override is ShaderMaterial:
		var tmat := ground.material_override as ShaderMaterial
		tmat.set_shader_parameter("biome_tint", reg.get("biome_tint", Vector3.ONE))
		tmat.set_shader_parameter("snow_amount", float(reg.get("snow_amount", 0.0)))
		tmat.set_shader_parameter("magma_glow", float(reg.get("magma_glow", 0.0)))
		tmat.set_shader_parameter("fissure_color", reg.get("fissure_color", Vector3(1.0, 0.30, 0.08)))
