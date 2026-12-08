extends Node
class_name AudioIntegration

# ============================================================================
# AUDIO INTEGRATION - Collega AudioManager a tutti i sistemi di gioco
# ============================================================================
#
# Collega automaticamente gli eventi di gioco all'AudioManager
# per creare un'esperienza audio immersiva.
#
# ============================================================================

var audio_manager: AudioManager
var audio_enabled: bool = true

func _ready() -> void:
	audio_manager = AudioManager.new()
	add_child(audio_manager)
	
	_call_audio_systems()

func _call_audio_systems() -> void:
	"""Connetti segnali di gioco all'audio"""
	# UICon Ehnancements signals
	if UIEnhancements:
		UIEnhancements.panel_opened.connect(func(name): 
			audio_manager.play_ui_sfx("ui_open")
		)
		UIEnhancements.panel_closed.connect(func(name):
			audio_manager.play_ui_sfx("ui_close")
		)
		UIEnhancements.notification_shown.connect(func(msg, type):
			audio_manager.play_ui_sfx("ui_notification")
		)
	
	print("✅ Audio integration connected to all game systems")

# ==================== AUTOMATIC CONNECTIONS ====================

func connect_combat_audio(combat_system: CombatSystem) -> void:
	"""Connetti audio a sistema di combattimento"""
	if not combat_system or not audio_enabled:
		return
	
	combat_system.damage_dealt.connect(func(attacker, target, dmg, crit, dmg_type):
		audio_manager.play_hit_sfx(dmg_type, crit)
	)
	
	combat_system.target_killed.connect(func(killer, target, exp, gold):
		audio_manager.play_sfx("death")
	)
	
	combat_system.level_up.connect(func(char_id, new_level):
		audio_manager.play_ui_sfx("ui_level_up")
	)
	
	combat_system.skill_used.connect(func(char_id, skill_id, cooldown):
		audio_manager.play_skill_sfx("fire")  # Default
	)

func connect_loot_audio(loot_system: LootSystem) -> void:
	"""Connetti audio al loot system"""
	if not loot_system or not audio_enabled:
		return
	
	loot_system.loot_dropped.connect(func(item, qty, pos, rarity):
		audio_manager.play_loot_sfx(rarity)
	)
	
	loot_system.loot_picked_up.connect(func(player, item, qty):
		audio_manager.play_sfx("coin_drop")
	)

func connect_metin_audio(metin_system: MetinStoneSystem) -> void:
	"""Connetti audio a Metin stones"""
	if not metin_system or not audio_enabled:
		return
	
	metin_system.metin_spawned.connect(func(metin_id, pos, mtype, level):
		audio_manager.play_sfx_3d("metin_active", pos)
	)
	
	metin_system.metin_attacked.connect(func(metin_id, dmg, attacker):
		audio_manager.play_sfx("metin_hit")
	)
	
	metin_system.metin_destroyed.connect(func(metin_id, destroyer, rewards):
		audio_manager.play_sfx("metin_destroy")
		audio_manager.play_loot_sfx("legendary")
	)

func connect_npc_audio(npc_system: NPCSystem) -> void:
	"""Connetti audio a NPC system"""
	if not npc_system or not audio_enabled:
		return
	
	npc_system.npc_interacted.connect(func(npc_id, npc_name):
		audio_manager.play_sfx("npc_greet")
	)
	
	npc_system.dialog_ended.connect(func(npc_id):
		audio_manager.play_sfx("npc_farewell")
	)

func connect_dungeon_audio(dungeon_system: DungeonInstance) -> void:
	"""Connetti audio a dungeon instances"""
	if not dungeon_system or not audio_enabled:
		return
	
	dungeon_system.room_entered.connect(func(inst_id, room_id, room_type):
		audio_manager.play_sfx("door_open")
	)
	
	dungeon_system.boss_engaged.connect(func(inst_id, boss_id):
		audio_manager.play_boss_music("major")
	)
	
	dungeon_system.boss_defeated_in_instance.connect(func(inst_id, boss_id, loot):
		audio_manager.play_sfx("loot_epic")
	)

func connect_world_audio(world_gen: WorldGenerator) -> void:
	"""Connetti audio al world generator (biomes)"""
	if not world_gen or not audio_enabled:
		return
	
	world_gen.player_entered_biome.connect(func(biome):
		audio_manager.play_zone_music(biome)
		audio_manager.set_ambient_zone(biome)
	)

func connect_ui_audio() -> void:
	"""Connetti audio a tutti UI systems via UIManager"""
	var ui_mgr = get_tree().root.get_node_or_null("UIManager")
	if not ui_mgr:
		return
	
	# Connect signals to audio
	for system_name in ["quest_log", "character_panel", "achievements", "inventory", "market", "guild"]:
		var ui = ui_mgr.get_ui_system(system_name)
		if ui:
			# Find and connect common signals
			for signal_name in ui.get_signal_list():
				if signal_name.name.begins_with("item") or signal_name.name.begins_with("action"):
					ui.connect(signal_name.name, func():
						audio_manager.play_ui_sfx("ui_click")
					)

# ==================== MANUAL PLAY FUNCTIONS ====================

func play_music(track_id: String) -> void:
	if audio_enabled and audio_manager:
		audio_manager.play_music(track_id)

func play_zone_music(biome: String) -> void:
	if audio_enabled and audio_manager:
		audio_manager.play_zone_music(biome)

func play_sfx(sfx_id: String) -> void:
	if audio_enabled and audio_manager:
		audio_manager.play_sfx(sfx_id)

func play_ui_click() -> void:
	if audio_enabled and audio_manager:
		audio_manager.play_ui_sfx("ui_click")

func play_ui_hover() -> void:
	if audio_enabled and audio_manager:
		audio_manager.play_ui_sfx("ui_hover")

func play_hit() -> void:
	if audio_enabled and audio_manager:
		audio_manager.play_sfx("hit_medium")

func play_level_up() -> void:
	if audio_enabled and audio_manager:
		audio_manager.play_ui_sfx("ui_level_up")

func play_loot(rarity: String = "common") -> void:
	if audio_enabled and audio_manager:
		audio_manager.play_loot_sfx(rarity)

func play_ambient(zone: String) -> void:
	if audio_enabled and audio_manager:
		audio_manager.set_ambient_zone(zone)

func set_master_volume(volume: float) -> void:
	if audio_manager:
		audio_manager.set_master_volume(volume)

func set_music_volume(volume: float) -> void:
	if audio_manager:
		audio_manager.set_music_volume(volume)

func set_sfx_volume(volume: float) -> void:
	if audio_manager:
		audio_manager.set_sfx_volume(volume)

func toggle_mute() -> bool:
	if audio_manager:
		return audio_manager.toggle_mute(AudioManager.BUS_MASTER)
	return false

func get_audio_manager() -> AudioManager:
	return audio_manager

func is_audio_enabled() -> bool:
	return audio_enabled

func set_audio_enabled(enabled: bool) -> void:
	audio_enabled = enabled
	if not enabled and audio_manager:
		audio_manager.stop_music(0.5)