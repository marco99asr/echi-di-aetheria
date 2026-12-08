extends Node
class_name AudioManager

# ============================================================================
# AUDIO MANAGER - Sistema audio completo per AETHERIA
# ============================================================================
#
# Features:
# - Dinamico soundtrack per zone/bioma/combattimento
# - SFX per UI, combattimento, skill, loot
# - 3D spatial audio per nemici, NPC, oggetti
# - Ambient suoni per bioma (pioggia, vento, fuoco)
# - Voice acting framework per NPC
# - Volume control per categorie
# - Audio pooling per performance
# - Crossfade tra tracce
#
# ============================================================================

signal music_changed(track_id: String, track_name: String)
signal ambient_changed(zone_id: String)
signal sfx_played(sfx_id: String, position: Vector3)
signal voice_played(npc_id: String, line_id: String)

# Audio buses
const BUS_MASTER = "Master"
const BUS_MUSIC = "Music"
const BUS_SFX = "SFX"
const BUS_AMBIENT = "Ambient"
const BUS_VOICE = "Voice"
const BUS_UI = "UI"

# Music tracks
const MUSIC_TRACKS = {
	# Title/Menu
	"title": {"path": "res://audio/music/title.ogg", "bpm": 70, "loop": true, "genre": "orchestral"},
	
	# Zone themes
	"plains": {"path": "res://audio/music/plains.ogg", "bpm": 80, "loop": true, "genre": "adventure"},
	"forest": {"path": "res://audio/music/forest.ogg", "bpm": 90, "loop": true, "genre": "mysterious"},
	"forest_dark": {"path": "res://audio/music/forest_dark.ogg", "bpm": 100, "loop": true, "genre": "dark"},
	"desert": {"path": "res://audio/music/desert.ogg", "bpm": 80, "loop": true, "genre": "arabian"},
	"mountains": {"path": "res://audio/music/mountains.ogg", "bpm": 100, "loop": true, "genre": "epic"},
	"snow": {"path": "res://audio/music/snow.ogg", "bpm": 70, "loop": true, "genre": "calm"},
	"swamp": {"path": "res://audio/music/swamp.ogg", "bpm": 85, "loop": true, "genre": "dark"},
	"lava": {"path": "res://audio/music/lava.ogg", "bpm": 120, "loop": true, "genre": "aggressive"},
	
	# Combat
	"combat_light": {"path": "res://audio/music/combat_light.ogg", "bpm": 110, "loop": true, "genre": "action"},
	"combat_medium": {"path": "res://audio/music/combat_medium.ogg", "bpm": 130, "loop": true, "genre": "intense"},
	"combat_heavy": {"path": "res://audio/music/combat_heavy.ogg", "bpm": 150, "loop": true, "genre": "epic"},
	
	# Boss
	"boss_minor": {"path": "res://audio/music/boss_minor.ogg", "bpm": 140, "loop": true, "genre": "threatening"},
	"boss_major": {"path": "res://audio/music/boss_major.ogg", "bpm": 160, "loop": true, "genre": "epic_choir"},
	"boss_final": {"path": "res://audio/music/boss_final.ogg", "bpm": 180, "loop": true, "genre": "final_battle"},
	
	# Social
	"village": {"path": "res://audio/music/village.ogg", "bpm": 75, "loop": true, "genre": "happy"},
	"tavern": {"path": "res://audio/music/tavern.ogg", "bpm": 90, "loop": true, "genre": "celtic"},
	"guild_hall": {"path": "res://audio/music/guild_hall.ogg", "bpm": 80, "loop": true, "genre": "noble"},
	
	# Events
	"level_up": {"path": "res://audio/music/level_up.ogg", "bpm": 100, "loop": false, "genre": "triumph"},
	"achievement": {"path": "res://audio/music/achievement.ogg", "bpm": 90, "loop": false, "genre": "fanfare"},
	"death": {"path": "res://audio/music/death.ogg", "bpm": 60, "loop": false, "genre": "sad"},
	"victory": {"path": "res://audio/music/victory.ogg", "bpm": 120, "loop": false, "genre": "triumph"},
}

# SFX definitions
const SFX = {
	# UI
	"ui_click": {"path": "res://audio/sfx/ui/click.ogg", "category": "ui", "volume": -3.0},
	"ui_hover": {"path": "res://audio/sfx/ui/hover.ogg", "category": "ui", "volume": -6.0},
	"ui_open": {"path": "res://audio/sfx/ui/open.ogg", "category": "ui", "volume": -5.0},
	"ui_close": {"path": "res://audio/sfx/ui/close.ogg", "category": "ui", "volume": -5.0},
	"ui_error": {"path": "res://audio/sfx/ui/error.ogg", "category": "ui", "volume": -3.0},
	"ui_success": {"path": "res://audio/sfx/ui/success.ogg", "category": "ui", "volume": -3.0},
	"ui_notification": {"path": "res://audio/sfx/ui/notification.ogg", "category": "ui", "volume": -4.0},
	"ui_level_up": {"path": "res://audio/sfx/ui/level_up.ogg", "category": "ui", "volume": -2.0},
	
	# Combat generic
	"hit_light": {"path": "res://audio/sfx/combat/hit_light.ogg", "category": "sfx", "volume": -5.0},
	"hit_medium": {"path": "res://audio/sfx/combat/hit_medium.ogg", "category": "sfx", "volume": -4.0},
	"hit_heavy": {"path": "res://audio/sfx/combat/hit_heavy.ogg", "category": "sfx", "volume": -3.0},
	"hit_critical": {"path": "res://audio/sfx/combat/hit_critical.ogg", "category": "sfx", "volume": -2.0},
	"miss": {"path": "res://audio/sfx/combat/miss.ogg", "category": "sfx", "volume": -5.0},
	"block": {"path": "res://audio/sfx/combat/block.ogg", "category": "sfx", "volume": -4.0},
	"death": {"path": "res://audio/sfx/combat/death.ogg", "category": "sfx", "volume": -3.0},
	
	# Weapon SFX
	"sword_swing": {"path": "res://audio/sfx/weapons/sword_swing.ogg", "category": "sfx", "volume": -6.0},
	"bow_shoot": {"path": "res://audio/sfx/weapons/bow_shoot.ogg", "category": "sfx", "volume": -5.0},
	"staff_cast": {"path": "res://audio/sfx/weapons/staff_cast.ogg", "category": "sfx", "volume": -4.0},
	
	# Skill SFX
	"skill_fire": {"path": "res://audio/sfx/skills/fire.ogg", "category": "sfx", "volume": -3.0},
	"skill_ice": {"path": "res://audio/sfx/skills/ice.ogg", "category": "sfx", "volume": -4.0},
	"skill_lightning": {"path": "res://audio/sfx/skills/lightning.ogg", "category": "sfx", "volume": -2.0},
	"skill_heal": {"path": "res://audio/sfx/skills/heal.ogg", "category": "sfx", "volume": -5.0},
	"skill_shield": {"path": "res://audio/sfx/skills/shield.ogg", "category": "sfx", "volume": -4.0},
	"skill_buff": {"path": "res://audio/sfx/skills/buff.ogg", "category": "sfx", "volume": -4.0},
	"skill_debuff": {"path": "res://audio/sfx/skills/debuff.ogg", "category": "sfx", "volume": -5.0},
	
	# Loot
	"loot_drop": {"path": "res://audio/sfx/loot/drop.ogg", "category": "sfx", "volume": -4.0},
	"loot_pickup": {"path": "res://audio/sfx/loot/pickup.ogg", "category": "sfx", "volume": -3.0},
	"loot_rare": {"path": "res://audio/sfx/loot/rare.ogg", "category": "sfx", "volume": -2.0},
	"loot_epic": {"path": "res://audio/sfx/loot/epic.ogg", "category": "sfx", "volume": -1.0},
	"loot_legendary": {"path": "res://audio/sfx/loot/legendary.ogg", "category": "sfx", "volume": 0.0},
	"coin_drop": {"path": "res://audio/sfx/loot/coin.ogg", "category": "sfx", "volume": -5.0},
	
	# NPC
	"npc_greet": {"path": "res://audio/sfx/npc/greet.ogg", "category": "sfx", "volume": -5.0},
	"npc_farewell": {"path": "res://audio/sfx/npc/farewell.ogg", "category": "sfx", "volume": -5.0},
	"npc_happy": {"path": "res://audio/sfx/npc/happy.ogg", "category": "sfx", "volume": -4.0},
	"npc_angry": {"path": "res://audio/sfx/npc/angry.ogg", "category": "sfx", "volume": -4.0},
	
	# Environment
	"door_open": {"path": "res://audio/sfx/environment/door_open.ogg", "category": "sfx", "volume": -5.0},
	"door_close": {"path": "res://audio/sfx/environment/door_close.ogg", "category": "sfx", "volume": -6.0},
	"chest_open": {"path": "res://audio/sfx/environment/chest.ogg", "category": "sfx", "volume": -4.0},
	"portal_open": {"path": "res://audio/sfx/environment/portal.ogg", "category": "sfx", "volume": -2.0},
	"campfire": {"path": "res://audio/sfx/environment/campfire.ogg", "category": "ambient", "volume": -10.0},
	
	# Metin Stones
	"metin_active": {"path": "res://audio/sfx/metin/active.ogg", "category": "ambient", "volume": -8.0},
	"metin_hit": {"path": "res://audio/sfx/metin/hit.ogg", "category": "sfx", "volume": -4.0},
	"metin_destroy": {"path": "res://audio/sfx/metin/destroy.ogg", "category": "sfx", "volume": -2.0},
	
	# Movement
	"footstep_grass": {"path": "res://audio/sfx/movement/footstep_grass.ogg", "category": "sfx", "volume": -10.0},
	"footstep_stone": {"path": "res://audio/sfx/movement/footstep_stone.ogg", "category": "sfx", "volume": -10.0},
	"footstep_snow": {"path": "res://audio/sfx/movement/footstep_snow.ogg", "category": "sfx", "volume": -10.0},
	"footstep_water": {"path": "res://audio/sfx/movement/footstep_water.ogg", "category": "sfx", "volume": -8.0},
	"run": {"path": "res://audio/sfx/movement/run.ogg", "category": "sfx", "volume": -8.0},
	"jump": {"path": "res://audio/sfx/movement/jump.ogg", "category": "sfx", "volume": -6.0},
}

# Ambient sounds per bioma
const AMBIENT_SOUNDS = {
	"plains": {
		"day": ["birds", "wind_light", "crickets"],
		"night": ["crickets", "owl", "wind_calm"],
		"volume": -8.0,
		"rain_chance": 0.2,
	},
	"forest": {
		"day": ["birds_forest", "wind_trees", "stream"],
		"night": ["wolf_howl", "owls", "crickets_forest"],
		"volume": -6.0,
		"rain_chance": 0.4,
	},
	"desert": {
		"day": ["wind_desert", "sand", "heat_shimmer"],
		"night": ["wind_cold", "coyote", "silence"],
		"volume": -5.0,
		"rain_chance": 0.0,
	},
	"mountains": {
		"day": ["wind_mountain", "eagle", "river_far"],
		"night": ["wind_strong", "avalanche_far"],
		"volume": -6.0,
		"rain_chance": 0.3,
	},
	"snow": {
		"day": ["wind_snow", "snow_crunch", "silence"],
		"night": ["blizzard_wind", "ice_crack"],
		"volume": -7.0,
		"rain_chance": 0.6,
		"snow_chance": 0.8,
	},
	"swamp": {
		"day": ["frog", "insect_swarm", "bubbles"],
		"night": ["frog_night", "mosquito", "owl_swamp"],
		"volume": -5.0,
		"rain_chance": 0.7,
	},
	"lava": {
		"day": ["fire_crackle", "lava_bubble", "rumble"],
		"night": ["fire_roar", "lava_flow", "distant_scream"],
		"volume": -4.0,
		"rain_chance": 0.0,
	},
}

# Voice lines (sample - per framework)
const VOICE_LINES = {
	"merchant": {
		"greeting": ["Benvenuto!", "Cosa desideri?", "Ho merci per te!"],
		"farewell": ["Torna presto!", "Buona giornata!"],
		"thank": ["Grazie!", "Ottima scelta!"],
	},
	"quest_giver": {
		"greeting": ["Ah, un avventuriero!", "Ho una missione per te!", "Sei qui per una quest?"],
		"quest_accept": ["Ottimo! Torna quando hai finito!", "Inizia la tua avventura!"],
		"quest_complete": ["Sei tornato! Ecco la ricompensa!", "Grandioso! Hai completato la missione!"],
	},
	"blacksmith": {
		"greeting": ["Allora, serve un'arma?", "Le mie lame sono le migliori!"],
		"farewell": ["Attento là fuori!", "Batti il ferro finché è caldo!"],
	},
	"innkeeper": {
		"greeting": ["Benvenuto alla locanda!", "Una birra fresca?"],
		"rest": ["Buona notte, avventuriero!"],
	},
}

# Audio pools
var music_player: AudioStreamPlayer = null
var ambient_player: AudioStreamPlayer = null
var sfx_players: Array[AudioStreamPlayer] = []
var voice_players: Array[AudioStreamPlayer] = []
var spatial_pool: Array[AudioStreamPlayer3D] = []

var current_music: String = ""
var current_ambient_zone: String = ""
var current_combat_intensity: float = 0.0
var crossfading: bool = false
var voice_enabled: bool = true
var sfx_pool_index: int = 0
var spatial_pool_index: int = 0

# Bus setup
var volume_settings: Dictionary = {
	BUS_MASTER: 1.0,
	BUS_MUSIC: 0.8,
	BUS_SFX: 1.0,
	BUS_AMBIENT: 0.6,
	BUS_VOICE: 0.7,
	BUS_UI: 1.0,
}

func _ready() -> void:
	_setup_audio_buses()
	_setup_audio_pools()

func _setup_audio_buses() -> void:
	"""Setup audio buses"""
	var buses = [BUS_MASTER, BUS_MUSIC, BUS_SFX, BUS_AMBIENT, BUS_VOICE, BUS_UI]
	
	for bus_name in buses:
		var idx = AudioServer.get_bus_index(bus_name)
		if idx == -1:
			idx = AudioServer.add_bus()
			AudioServer.set_bus_name(idx, bus_name)
		
		# Set initial volume
		var volume = volume_settings.get(bus_name, 1.0)
		_set_bus_volume(bus_name, volume)

func _setup_audio_pools() -> void:
	"""Setup audio player pools"""
	# Music player (only one)
	music_player = AudioStreamPlayer.new()
	music_player.bus = BUS_MUSIC
	add_child(music_player)
	
	# Ambient player
	ambient_player = AudioStreamPlayer.new()
	ambient_player.bus = BUS_AMBIENT
	add_child(ambient_player)
	
	# SFX pool (8 concurrent)
	for i in range(8):
		var sfx = AudioStreamPlayer.new()
		sfx.bus = BUS_SFX
		add_child(sfx)
		sfx_players.append(sfx)
	
	# Voice pool (3 concurrent)
	for i in range(3):
		var voice = AudioStreamPlayer.new()
		voice.bus = BUS_VOICE
		add_child(voice)
		voice_players.append(voice)
	
	# 3D spatial pool (6 concurrent)
	for i in range(6):
		var spatial = AudioStreamPlayer3D.new()
		spatial.bus = BUS_SFX
		add_child(spatial)
		spatial_pool.append(spatial)

# ==================== MUSIC ====================

func play_music(track_id: String, fade_time: float = 1.0) -> void:
	"""Riproduce traccia musicale con crossfade"""
	if track_id == current_music:
		return
	
	if not MUSIC_TRACKS.has(track_id):
		print("❌ Music track not found: %s" % track_id)
		return
	
	var track_data = MUSIC_TRACKS[track_id]
	# In a real implementation, load from path and play
	
	current_music = track_id
	music_changed.emit(track_id, track_data.get("name", track_id))

func play_zone_music(biome: String) -> void:
	"""Riproduce musica per bioma"""
	var music_id = biome
	if MUSIC_TRACKS.has(music_id):
		play_music(music_id)

func play_combat_music(intensity: float = 0.5) -> void:
	"""Riproduce musica da combattimento basata su intensità"""
	var track = "combat_light"
	if intensity > 0.7:
		track = "combat_heavy"
	elif intensity > 0.4:
		track = "combat_medium"
	
	play_music(track)

func play_boss_music(boss_rank: String = "minor") -> void:
	"""Riproduce musica boss"""
	var track = "boss_%s" % boss_rank
	if MUSIC_TRACKS.has(track):
		play_music(track, 0.5)

func stop_music(fade_time: float = 1.0) -> void:
	"""Ferma musica"""
	if music_player and music_player.playing:
		# Fade out logic
		music_player.stop()
	current_music = ""

# ==================== SFX ====================

func play_sfx(sfx_id: String, volume_override: float = 0.0) -> void:
	"""Riproduce SFX"""
	if not SFX.has(sfx_id):
		print("❌ SFX not found: %s" % sfx_id)
		return
	
	var sfx_data = SFX[sfx_id]
	var player = _get_sfx_player(sfx_data["category"])
	
	if player:
		var volume = sfx_data.get("volume", 0.0) + volume_override
		
		# In real implementation: load audio file and play
		player.volume_db = volume
		# player.stream = load(sfx_data["path"])
		# player.play()
		
		sfx_played.emit(sfx_id, Vector3.ZERO)

func play_sfx_3d(sfx_id: String, position: Vector3, volume_override: float = 0.0) -> void:
	"""Riproduce SFX 3D (spaziale)"""
	if not SFX.has(sfx_id):
		return
	
	var sfx_data = SFX[sfx_id]
	var player = _get_spatial_player()
	
	if player:
		player.global_position = position
		player.volume_db = sfx_data.get("volume", 0.0) + volume_override
		# player.stream = load(sfx_data["path"])
		# player.play()
		
		sfx_played.emit(sfx_id, position)

func play_ui_sfx(sfx_id: String) -> void:
	"""Riproduce SFX UI"""
	var sfx_data = SFX.get(sfx_id)
	if sfx_data and sfx_data["category"] == "ui":
		var player = sfx_players[sfx_pool_index % sfx_players.size()]
		# player.stream = load(sfx_data["path"])
		# player.play()
		sfx_pool_index += 1

func play_hit_sfx(damage_type: String, is_critical: bool = false) -> void:
	"""Riproduce SFX di colpo"""
	if is_critical:
		play_sfx("hit_critical")
	else:
		match damage_type:
			"light": play_sfx("hit_light")
			"medium": play_sfx("hit_medium")
			"heavy": play_sfx("hit_heavy")
			_: play_sfx("hit_medium")

func play_skill_sfx(element: String) -> void:
	"""Riproduce SFX per elemento skill"""
	match element:
		"fire": play_sfx("skill_fire")
		"water": play_sfx("skill_ice")
		"wind": play_sfx("skill_lightning")
		"light": play_sfx("skill_heal")
		"dark": play_sfx("skill_debuff")
		_: play_sfx("skill_buff")

func play_loot_sfx(rarity: String) -> void:
	"""Riproduce SFX per rarità loot"""
	match rarity:
		"legendary": play_sfx("loot_legendary")
		"epic": play_sfx("loot_epic")
		"rare": play_sfx("loot_rare")
		_: play_sfx("loot_pickup")

func play_footstep(surface: String = "grass") -> void:
	"""Riproduce passo in base alla superficie"""
	play_sfx("footstep_%s" % surface, -6.0)

# ==================== AMBIENT ====================

func set_ambient_zone(zone_id: String) -> void:
	"""Cambia suono ambientale per zona"""
	if zone_id == current_ambient_zone:
		return
	
	current_ambient_zone = zone_id
	ambient_changed.emit(zone_id)
	
	var ambient_data = AMBIENT_SOUNDS.get(zone_id)
	if ambient_data:
		var hour = Time.get_time_dict_from_system()["hour"]
		var is_night = hour < 6 or hour > 20
		var period = "night" if is_night else "day"
		
		var sounds = ambient_data.get(period, [])
		var volume = ambient_data.get("volume", -6.0)
		
		# In real implementation: 
		# Stop previous ambient, crossfade to new ones
		
		# Check weather
		var rain_chance = ambient_data.get("rain_chance", 0.0)
		if randf() < rain_chance:
			# Play rain ambient
			pass

func update_day_night_ambient() -> void:
	"""Aggiorna ambient basato su ora del giorno"""
	if current_ambient_zone:
		set_ambient_zone(current_ambient_zone)

# ==================== VOICE ====================

func play_voice_line(npc_type: String, line_type: String) -> void:
	"""Riproduce voice line NPC"""
	if not voice_enabled:
		return
	
	var npc_voices = VOICE_LINES.get(npc_type)
	if not npc_voices:
		return
	
	var lines = npc_voices.get(line_type)
	if not lines or lines.size() == 0:
		return
	
	var line = lines[randi() % lines.size()]
	
	# Pick voice player
	var player = voice_players[0]  # Simple: use first
	# player.stream = load("res://audio/voice/%s/%s.ogg" % [npc_type, line_type])
	# player.play()
	
	voice_played.emit(npc_type, line_type)

# ==================== 3D AUDIO ====================

func attach_3d_sound(source_node: Node3D, sfx_id: String, autoplay: bool = false) -> AudioStreamPlayer3D:
	"""Attacca suono 3D a un nodo"""
	var player = AudioStreamPlayer3D.new()
	player.bus = BUS_SFX
	
	var sfx_data = SFX.get(sfx_id)
	if sfx_data:
		player.volume_db = sfx_data.get("volume", 0.0)
		# player.stream = load(sfx_data["path"])
	
	source_node.add_child(player)
	
	if autoplay:
		player.play()
	
	return player

func play_sound_at_position(position: Vector3, sfx_id: String) -> void:
	"""Riproduce suono in posizione 3D"""
	play_sfx_3d(sfx_id, position)

# ==================== VOLUME ====================

func set_volume(bus_name: String, volume: float) -> void:
	"""Imposta volume per un bus (0.0 - 1.0)"""
	volume_settings[bus_name] = clamp(volume, 0.0, 1.0)
	_set_bus_volume(bus_name, volume)

func _set_bus_volume(bus_name: String, volume: float) -> void:
	"""Imposta volume bus audio"""
	var idx = AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		var db = linear_to_db(clamp(volume, 0.0, 1.0))
		AudioServer.set_bus_volume_db(idx, db)

func get_volume(bus_name: String) -> float:
	return volume_settings.get(bus_name, 1.0)

func set_master_volume(volume: float) -> void:
	set_volume(BUS_MASTER, volume)

func set_music_volume(volume: float) -> void:
	set_volume(BUS_MUSIC, volume)

func set_sfx_volume(volume: float) -> void:
	set_volume(BUS_SFX, volume)

func set_ambient_volume(volume: float) -> void:
	set_volume(BUS_AMBIENT, volume)

func set_voice_volume(volume: float) -> void:
	set_volume(BUS_VOICE, volume)

func toggle_mute(bus_name: String) -> bool:
	"""Toggle muto per bus"""
	var idx = AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		var muted = !AudioServer.is_bus_mute(idx)
		AudioServer.set_bus_mute(idx, muted)
		return muted
	return false

# ==================== HELPERS ====================

func _get_sfx_player(category: String) -> AudioStreamPlayer:
	"""Ottieni player SFX dal pool"""
	match category:
		"ui":
			return sfx_players[sfx_pool_index % sfx_players.size()]
		"ambient":
			return ambient_player
		_:
			var idx = sfx_pool_index % sfx_players.size()
			sfx_pool_index += 1
			return sfx_players[idx]

func _get_spatial_player() -> AudioStreamPlayer3D:
	"""Ottieni player 3D dal pool"""
	var idx = spatial_pool_index % spatial_pool.size()
	spatial_pool_index += 1
	return spatial_pool[idx]

func get_current_music() -> String:
	return current_music

func get_current_ambient() -> String:
	return current_ambient_zone

func is_voice_enabled() -> bool:
	return voice_enabled

func set_voice_enabled(enabled: bool) -> void:
	voice_enabled = enabled

# ==================== SOUNDTRACK GENERATION ====================

func generate_procedural_soundtrack(biome: String, intensity: float = 0.0) -> void:
	"""Genera soundtrack procedurale basato su bioma e intensità"""
	# TODO: Implement procedural music generation
	# Use biome parameters to generate/select appropriate tracks
	pass