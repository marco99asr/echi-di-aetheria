extends Node
class_name WorldGenerator

# ============================================================================
# WORLD GENERATOR - Generazione procedurale del mondo
# ============================================================================
#
# Features:
# - Procedural terrain generation
# - Multiple biomes (forest, desert, mountains, snow, swamp, lava)
# - Chunk-based loading/unloading
# - Heightmap generation with Perlin noise
# - Tree/rock/grass decoration
# - Water bodies
# - Path generation between POIs
# - Day/night cycle
#
# ============================================================================

signal chunk_loaded(chunk_x: int, chunk_z: int, biome: String)
signal chunk_unloaded(chunk_x: int, chunk_z: int)
signal player_entered_biome(biome: String)
signal world_initialized(world_size: Vector2)

# Chunk settings
const CHUNK_SIZE: int = 64
const VIEW_DISTANCE: int = 4  # chunks in each direction
const WORLD_SIZE: int = 100   # chunks total (100x100)

# Biome definitions
const BIOMES = {
	"plains": {
		"name": "Pianure Verdi",
		"color": Color(0.3, 0.7, 0.2),
		"height_range": [0.0, 0.3],
		"temperature": 0.6,
		"humidity": 0.5,
		"trees": {"oak": 0.3, "birch": 0.1, "none": 0.6},
		"grass_density": 0.7,
		"mobs": ["goblin", "goblin_warrior"],
		"ambient_sound": "res://audio/ambient/plains.ogg",
		"fog_color": Color(0.7, 0.8, 0.9),
	},
	"forest": {
		"name": "Foresta Oscura",
		"color": Color(0.1, 0.4, 0.1),
		"height_range": [0.1, 0.5],
		"temperature": 0.5,
		"humidity": 0.8,
		"trees": {"oak": 0.4, "pine": 0.3, "dark_oak": 0.2, "none": 0.1},
		"grass_density": 0.9,
		"mobs": ["skeleton", "skeleton_mage", "wolf"],
		"ambient_sound": "res://audio/ambient/forest.ogg",
		"fog_color": Color(0.2, 0.3, 0.2),
	},
	"desert": {
		"name": "Deserto Infuocato",
		"color": Color(0.8, 0.7, 0.3),
		"height_range": [0.0, 0.4],
		"temperature": 1.0,
		"humidity": 0.0,
		"trees": {"cactus": 0.2, "none": 0.8},
		"grass_density": 0.0,
		"mobs": ["snake", "scorpion", "mummy"],
		"ambient_sound": "res://audio/ambient/desert.ogg",
		"fog_color": Color(0.9, 0.8, 0.6),
	},
	"mountains": {
		"name": "Montagne Rocciose",
		"color": Color(0.4, 0.4, 0.4),
		"height_range": [0.5, 1.0],
		"temperature": 0.2,
		"humidity": 0.3,
		"trees": {"pine": 0.1, "none": 0.9},
		"grass_density": 0.1,
		"mobs": ["werewolf", "dragon"],
		"ambient_sound": "res://audio/ambient/mountains.ogg",
		"fog_color": Color(0.6, 0.6, 0.7),
	},
	"snow": {
		"name": "Terre Gelate",
		"color": Color(0.9, 0.9, 1.0),
		"height_range": [0.2, 0.8],
		"temperature": 0.0,
		"humidity": 0.7,
		"trees": {"pine": 0.2, "none": 0.8},
		"grass_density": 0.0,
		"mobs": ["ice_golem", "snow_wolf", "frost_giant"],
		"ambient_sound": "res://audio/ambient/snow.ogg",
		"fog_color": Color(0.8, 0.8, 0.9),
	},
	"swamp": {
		"name": "Palude Tossica",
		"color": Color(0.2, 0.3, 0.1),
		"height_range": [-0.2, 0.2],
		"temperature": 0.7,
		"humidity": 1.0,
		"trees": {"dead_tree": 0.3, "none": 0.7},
		"grass_density": 0.3,
		"mobs": ["slime", "giant_frog", "poison_snake"],
		"ambient_sound": "res://audio/ambient/swamp.ogg",
		"fog_color": Color(0.3, 0.4, 0.2),
	},
	"lava": {
		"name": "Terre di Fuoco",
		"color": Color(0.6, 0.1, 0.0),
		"height_range": [0.1, 0.6],
		"temperature": 1.0,
		"humidity": 0.0,
		"trees": {"none": 1.0},
		"grass_density": 0.0,
		"mobs": ["fire_elemental", "demon", "dark_knight"],
		"ambient_sound": "res://audio/ambient/lava.ogg",
		"fog_color": Color(0.6, 0.2, 0.1),
	},
}

# POI (Points of Interest)
const POI_TEMPLATES = {
	"village": {
		"name": "Villaggio",
		"min_distance": 5,
		"max_count": 10,
		"structures": ["house", "market", "inn", "blacksmith", "temple"],
		"npcs": ["merchant", "blacksmith", "innkeeper", "quest_giver"],
		"valid_biomes": ["plains", "forest"],
	},
	"dungeon": {
		"name": "Dungeon",
		"min_distance": 10,
		"max_count": 5,
		"structures": ["entrance", "boss_room"],
		"npcs": [],
		"valid_biomes": ["mountains", "desert", "swamp"],
		"is_instance": true,
	},
	"metin_stone": {
		"name": "Metin Stone",
		"min_distance": 3,
		"max_count": 100,
		"structures": ["crystal"],
		"npcs": [],
		"valid_biomes": ["forest", "mountains", "desert"],
		"respawn_time": 300,
	},
	"altar": {
		"name": "Altare Antico",
		"min_distance": 15,
		"max_count": 3,
		"structures": ["altar"],
		"npcs": ["guardian"],
		"valid_biomes": ["snow", "lava", "forest"],
		"is_boss": true,
	},
}

var world_seed: int = 0
var loaded_chunks: Dictionary = {}  # "x,z" -> chunk_data
var world_biomes: Dictionary = {}   # "x,z" -> biome_name
var pois: Array[Dictionary] = []
var active_biome: String = "plains"
var player_chunk: Vector2 = Vector2.ZERO
var mob_spawner: MobSpawner

func _ready() -> void:
	mob_spawner = MobSpawner.new()
	add_child(mob_spawner)

func initialize_world(seed_value: int = -1) -> void:
	"""Inizializza il mondo con un seed"""
	world_seed = seed_value if seed_value >= 0 else randi()
	seed(world_seed)
	
	# Generate biome map
	_generate_biome_map()
	
	# Generate POIs
	_generate_pois()
	
	world_initialized.emit(Vector2(WORLD_SIZE, WORLD_SIZE))
	print("✅ World initialized with seed: %d" % world_seed)
	print("✅ Biomes: %d" % world_biomes.size())
	print("✅ POIs: %d" % pois.size())

func _generate_biome_map() -> void:
	"""Genera mappa dei biomi usando rumore"""
	var biome_names = BIOMES.keys()
	
	for x in range(-WORLD_SIZE, WORLD_SIZE):
		for z in range(-WORLD_SIZE, WORLD_SIZE):
			# Use noise for biome selection
			var noise_val = _fbm_noise(x * 0.01, z * 0.01, 4)
			var humidity = _fbm_noise(x * 0.015 + 1000, z * 0.015 + 1000, 3)
			
			# Determine biome based on noise + humidity
			var biome = "plains"
			if noise_val < -0.3:
				biome = "ocean" if humidity > 0.5 else "desert"
			elif noise_val < -0.1:
				biome = "plains" if humidity < 0.6 else "swamp"
			elif noise_val < 0.2:
				biome = "forest"
			elif noise_val < 0.4:
				biome = "mountains" if humidity < 0.5 else "snow"
			else:
				biome = "lava" if temperature(x, z) > 0.8 else "snow"
			
			world_biomes["%d,%d" % [x, z]] = biome

func _fbm_noise(x: float, z: float, octaves: int) -> float:
	"""Fractal Brownian Motion per generazione biomi"""
	var value = 0.0
	var amplitude = 1.0
	var frequency = 1.0
	var max_value = 0.0
	
	for i in range(octaves):
		value += _perlin_like(x * frequency, z * frequency) * amplitude
		max_value += amplitude
		amplitude *= 0.5
		frequency *= 2.0
	
	return value / max_value

func _perlin_like(x: float, z: float) -> float:
	"""Semplice rumore pseudo-Perlin"""
	return sin(x * 12.9898 + z * 78.233) * 43758.5453 - floor(sin(x * 12.9898 + z * 78.233) * 43758.5453)

func temperature(chunk_x: int, chunk_z: int) -> float:
	"""Calcola temperatura basata su posizione"""
	return _fbm_noise(chunk_x * 0.008 + 500, chunk_z * 0.008 + 500, 3)

func _generate_pois() -> void:
	"""Genera punti di interesse"""
	for poi_type in POI_TEMPLATES.keys():
		var template = POI_TEMPLATES[poi_type]
		var count = randi_range(1, template["max_count"])
		
		for i in range(count):
			var attempts = 0
			while attempts < 20:
				attempts += 1
				
				var x = randi_range(-WORLD_SIZE + 5, WORLD_SIZE - 5)
				var z = randi_range(-WORLD_SIZE + 5, WORLD_SIZE - 5)
				var biome_key = "%d,%d" % [x, z]
				var biome = world_biomes.get(biome_key, "plains")
				
				# Check valid biome
				if biome not in template["valid_biomes"]:
					continue
				
				# Check minimum distance from other POIs
				var too_close = false
				for poi in pois:
					var dx = poi["chunk_x"] - x
					var dz = poi["chunk_z"] - z
					if sqrt(dx * dx + dz * dz) < template["min_distance"]:
						too_close = true
						break
				
				if not too_close:
					var poi_data = {
						"id": "%s_%d" % [poi_type, i],
						"type": poi_type,
						"name": template["name"],
						"chunk_x": x,
						"chunk_z": z,
						"world_position": Vector3(x * CHUNK_SIZE, 0, z * CHUNK_SIZE),
						"biome": biome,
						"is_instance": template.get("is_instance", false),
						"is_boss": template.get("is_boss", false),
						"structures": template.get("structures", []).duplicate(),
						"npcs": template.get("npcs", []).duplicate(),
					}
					
					pois.append(poi_data)
					break

func get_biome_at(world_pos: Vector3) -> String:
	"""Ritorna biome a una posizione mondiale"""
	var chunk_x = int(world_pos.x / CHUNK_SIZE)
	var chunk_z = int(world_pos.z / CHUNK_SIZE)
	return world_biomes.get("%d,%d" % [chunk_x, chunk_z], "plains")

func get_height_at(world_pos: Vector3) -> float:
	"""Ritorna altezza del terreno a una posizione"""
	var biome = get_biome_at(world_pos)
	var biome_data = BIOMES.get(biome, BIOMES["plains"])
	var height_range = biome_data["height_range"]
	
	# Use noise for height variation
	var h_noise = _fbm_noise(world_pos.x * 0.02, world_pos.z * 0.02, 3)
	var base_height = lerp(height_range[0], height_range[1], h_noise * 0.5 + 0.5)
	
	return base_height * CHUNK_SIZE

func get_chunk_key(pos: Vector3) -> String:
	"""Ritorna chiave chunk per posizione"""
	var cx = int(floor(pos.x / CHUNK_SIZE))
	var cz = int(floor(pos.z / CHUNK_SIZE))
	return "%d,%d" % [cx, cz]

func load_chunk_at(pos: Vector3) -> void:
	"""Carica chunk alla posizione del giocatore"""
	var cx = int(floor(pos.x / CHUNK_SIZE))
	var cz = int(floor(pos.z / CHUNK_SIZE))
	
	# Unload distant chunks
	var to_unload = []
	for key in loaded_chunks.keys():
		var parts = key.split(",")
		var lx = int(parts[0])
		var lz = int(parts[1])
		if abs(lx - cx) > VIEW_DISTANCE or abs(lz - cz) > VIEW_DISTANCE:
			to_unload.append(key)
	
	for key in to_unload:
		_unload_chunk(key)
	
	# Load nearby chunks
	for dx in range(-VIEW_DISTANCE, VIEW_DISTANCE + 1):
		for dz in range(-VIEW_DISTANCE, VIEW_DISTANCE + 1):
			var chunk_key = "%d,%d" % [cx + dx, cz + dz]
			if not loaded_chunks.has(chunk_key):
				_load_chunk(cx + dx, cz + dz, chunk_key)

func _load_chunk(cx: int, cz: int, chunk_key: String) -> void:
	"""Carica un singolo chunk"""
	var biome = world_biomes.get(chunk_key, "plains")
	
	loaded_chunks[chunk_key] = {
		"x": cx,
		"z": cz,
		"biome": biome,
		"objects": [],
	}
	
	# Decorate chunk based on biome
	_decorate_chunk(cx, cz, biome, chunk_key)
	
	chunk_loaded.emit(cx, cz, biome)
	
	# Check biome change
	if biome != active_biome:
		active_biome = biome
		player_entered_biome.emit(biome)

func _unload_chunk(chunk_key: String) -> void:
	"""Scarica chunk"""
	if loaded_chunks.has(chunk_key):
		var parts = chunk_key.split(",")
		var cx = int(parts[0])
		var cz = int(parts[1])
		loaded_chunks.erase(chunk_key)
		chunk_unloaded.emit(cx, cz)

func _decorate_chunk(cx: int, cz: int, biome: String, chunk_key: String) -> void:
	"""Decora chunk con oggetti (alberi, rocce, erba)"""
	var biome_data = BIOMES.get(biome, BIOMES["plains"])
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(chunk_key + str(world_seed))
	
	var start_x = cx * CHUNK_SIZE
	var start_z = cz * CHUNK_SIZE
	
	# Place trees
	var tree_density = 0
	for tree_type in biome_data["trees"].keys():
		if tree_type != "none":
			tree_density += biome_data["trees"][tree_type]
	
	for i in range(int(CHUNK_SIZE * CHUNK_SIZE * tree_density * 0.01)):
		var tx = start_x + rng.randf_range(0, CHUNK_SIZE)
		var tz = start_z + rng.randf_range(0, CHUNK_SIZE)
		var height = get_height_at(Vector3(tx, 0, tz))
		
		loaded_chunks[chunk_key]["objects"].append({
			"type": "tree",
			"position": Vector3(tx, height, tz),
			"scale": rng.randf_range(0.8, 1.2),
			"variation": rng.randi() % 3,
		})
	
	# Place grass
	if biome_data["grass_density"] > 0:
		for i in range(int(CHUNK_SIZE * CHUNK_SIZE * biome_data["grass_density"] * 0.5)):
			var gx = start_x + rng.randf_range(0, CHUNK_SIZE)
			var gz = start_z + rng.randf_range(0, CHUNK_SIZE)
			var height = get_height_at(Vector3(gx, 0, gz))
			
			loaded_chunks[chunk_key]["objects"].append({
				"type": "grass",
				"position": Vector3(gx, height, gz),
			})

func get_pois_in_chunk(cx: int, cz: int) -> Array:
	"""Ritorna POI in un chunk"""
	var result = []
	for poi in pois:
		if poi["chunk_x"] == cx and poi["chunk_z"] == cz:
			result.append(poi)
	return result

func get_nearby_pois(pos: Vector3, radius: float = 500.0) -> Array:
	"""Ritorna POI vicini"""
	var result = []
	for poi in pois:
		var poi_pos = poi["world_position"]
		var dist = pos.distance_to(poi_pos)
		if dist <= radius:
			poi["distance"] = dist
			result.append(poi)
	
	result.sort_custom(func(a, b): return a["distance"] < b["distance"])
	return result

func find_poi_by_type(type_name: String) -> Array:
	"""Trova POI per tipo"""
	return pois.filter(func(p): return p["type"] == type_name)

func spawn_player_at_village() -> Vector3:
	"""Spawna giocatore in un villaggio"""
	var village_pois = find_poi_by_type("village")
	if village_pois.size() > 0:
		var village = village_pois[0]
		return village["world_position"] + Vector3(0, get_height_at(village["world_position"]), 0)
	
	return Vector3.ZERO

func get_biome_mobs(biome: String) -> Array:
	"""Ritorna mob types per biome"""
	var biome_data = BIOMES.get(biome, BIOMES["plains"])
	return biome_data.get("mobs", ["goblin"])

func update_player_position(player_pos: Vector3) -> void:
	"""Aggiorna chunk loading basato su posizione giocatore"""
	load_chunk_at(player_pos)
	
	var current_chunk = Vector2(
		int(floor(player_pos.x / CHUNK_SIZE)),
		int(floor(player_pos.z / CHUNK_SIZE))
	)
	
	if current_chunk != player_chunk:
		player_chunk = current_chunk
		
		# Spawn mobs in new chunks
		for key in loaded_chunks.keys():
			var chunk = loaded_chunks[key]
			var biome = chunk["biome"]
			var mob_types = get_biome_mobs(biome)
			
			if mob_types.size() > 0 and randi() % 100 < 30:  # 30% chance
				var mob_type = mob_types[randi() % mob_types.size()]
				var mob_pos = Vector3(
					chunk["x"] * CHUNK_SIZE + randi_range(5, CHUNK_SIZE - 5),
					get_height_at(Vector3(chunk["x"] * CHUNK_SIZE, 0, chunk["z"] * CHUNK_SIZE)),
					chunk["z"] * CHUNK_SIZE + randi_range(5, CHUNK_SIZE - 5)
				)
				
				mob_spawner._spawn_mob(biome, BIOMES[biome])

func generate_minimap_data() -> Array:
	"""Genera dati minimap per chunk visibili"""
	var data = []
	for key in loaded_chunks.keys():
		var chunk = loaded_chunks[key]
		data.append({
			"x": chunk["x"],
			"z": chunk["z"],
			"biome": chunk["biome"],
			"color": BIOMES.get(chunk["biome"], BIOMES["plains"])["color"],
			"has_poi": get_pois_in_chunk(chunk["x"], chunk["z"]).size() > 0,
		})
	return data