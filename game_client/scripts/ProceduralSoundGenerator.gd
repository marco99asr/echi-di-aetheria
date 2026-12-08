extends Node
class_name ProceduralSoundGenerator

# ============================================================================
# PROCEDURAL SOUND GENERATOR - Genera suoni e musiche proceduralmente
# ============================================================================
#
# Features:
# - Generate procedural SFX when audio files are missing
# - Generate simple melodies for zones
# - Ambient sound layers using oscillators
# - No external audio files required
#
# Note: This is a FALLBACK for when no audio files exist.
# For production, use real audio files instead.
#
# ============================================================================

var audio_generators: Dictionary = {}  # sfx_id -> AudioStreamGenerator
var is_initialized: bool = false
var use_procedural: bool = true

func _ready() -> void:
	_setup_generators()

func _setup_generators() -> void:
	"""Setup generator streams"""
	is_initialized = true
	print("✅ Procedural sound generator ready (fallback mode)")

# ==================== PRODECURAL SFX ====================

func generate_click_sound() -> AudioStreamWAV:
	"""Genera suono click procedurale"""
	var samples = _generate_sine_wave(1000, 0.05, 0.5)
	return _create_wav(samples, 22050)

func generate_hover_sound() -> AudioStreamWAV:
	"""Genera suono hover"""
	var samples = _generate_sine_wave(800, 0.03, 0.3)
	return _create_wav(samples, 22050)

func generate_hit_sound(heavy: bool = false) -> AudioStreamWAV:
	"""Genera suono colpo"""
	var freq = 150 if heavy else 200
	var duration = 0.15 if heavy else 0.08
	var samples = _generate_noise(duration, 0.8)
	# Mix in some low frequency thud
	var thud = _generate_sine_wave(freq, duration, 0.5)
	for i in range(samples.size()):
		samples[i] = clamp((samples[i] + thud[i]) * 0.7, -1.0, 1.0)
	return _create_wav(samples, 22050)

func generate_critical_sound() -> AudioStreamWAV:
	"""Genera suono critico"""
	var samples = []
	# Rising pitch
	var duration = 0.3
	var sample_rate = 22050
	var total_samples = int(duration * sample_rate)
	
	for i in range(total_samples):
		var t = float(i) / sample_rate
		var freq = 300 + (t / duration) * 800
		var val = sin(2.0 * PI * freq * t) * 0.7
		# Add harmonics
		val += sin(2.0 * PI * freq * 2.0 * t) * 0.3
		val *= max(0, 1.0 - t / duration)  # Fade out
		samples.append(clamp(val, -1.0, 1.0))
	
	return _create_wav(samples, sample_rate)

func generate_level_up_sound() -> AudioStreamWAV:
	"""Genera suono level up (arpeggio)"""
	var samples = []
	var duration = 1.0
	var sample_rate = 22050
	var total_samples = int(duration * sample_rate)
	var notes = [523, 659, 784, 1047]  # C5, E5, G5, C6
	
	for i in range(total_samples):
		var t = float(i) / sample_rate
		var note_index = min(int(t / duration * notes.size()), notes.size() - 1)
		var freq = notes[note_index]
		var val = sin(2.0 * PI * freq * t) * 0.6
		val += sin(2.0 * PI * freq * 2.0 * t) * 0.2
		val *= max(0, 1.0 - t / duration)
		samples.append(clamp(val, -1.0, 1.0))
	
	return _create_wav(samples, sample_rate)

func generate_footstep(surface: String = "grass") -> AudioStreamWAV:
	"""Genera suono passo"""
	var duration = 0.1
	var samples = _generate_noise(duration, 0.4)
	
	match surface:
		"grass":
			# Softer, higher frequency noise
			for i in range(samples.size()):
				samples[i] *= 0.8
		"stone":
			# Harder, lower frequency
			for i in range(samples.size()):
				samples[i] = clamp(samples[i] * 1.2, -1.0, 1.0)
		"snow":
			# Soft crunch
			for i in range(samples.size()):
				samples[i] *= 0.5
		"water":
			# Splash
			pass
	
	return _create_wav(samples, 22050)

func generate_fireball_sound() -> AudioStreamWAV:
	"""Genera suono palla di fuoco"""
	var samples = []
	var duration = 0.5
	var sample_rate = 22050
	var total_samples = int(duration * sample_rate)
	
	for i in range(total_samples):
		var t = float(i) / sample_rate
		# Whoosh + fire crackle
		var freq = 100 + (t / duration) * 200
		var val = sin(2.0 * PI * freq * t) * 0.5
		# Add noise for fire effect
		val += randf_range(-0.3, 0.3) * (1.0 - t / duration)
		val *= max(0, 1.0 - t / duration)
		samples.append(clamp(val, -1.0, 1.0))
	
	return _create_wav(samples, sample_rate)

func generate_loot_drop(rarity: String = "common") -> AudioStreamWAV:
	"""Genera suono loot drop"""
	var duration = 0.2
	var freq = 800
	
	match rarity:
		"rare": freq = 1200
		"epic": freq = 1600
		"legendary": freq = 2000
	
	var samples = _generate_sine_wave(freq, duration, 0.5)
	# Add ding
	var ding = _generate_sine_wave(freq * 1.5, duration * 0.5, 0.3)
	
	for i in range(min(samples.size(), ding.size())):
		samples[i] = clamp(samples[i] + ding[i], -1.0, 1.0)
	
	return _create_wav(samples, 22050)

# ==================== PRODECURAL MUSIC ====================

func generate_zone_music(biome: String) -> AudioStreamWAV:
	"""Genera musica per zona procedurale"""
	var samples = []
	var duration = 8.0  # 8 second loop
	var sample_rate = 22050
	var total_samples = int(duration * sample_rate)
	
	var scale = _get_scale_for_biome(biome)
	var bpm = _get_bpm_for_biome(biome)
	var beats_per_second = bpm / 60.0
	
	for i in range(total_samples):
		var t = float(i) / sample_rate
		var beat = int(t * beats_per_second) % 4
		
		var val = 0.0
		# Bass line
		var bass_freq = scale[beat % scale.size()] * 0.5
		val += sin(2.0 * PI * bass_freq * t) * 0.3
		
		# Melody (sparse)
		if beat == 0 and randi() % 3 == 0:
			var melody_freq = scale[randi() % scale.size()] * 1.0
			val += sin(2.0 * PI * melody_freq * t) * 0.2
		
		# Pad
		var pad_freq = scale[0] * 0.25
		val += sin(2.0 * PI * pad_freq * t) * 0.1
		
		# Rythm
		if beat == 0 or beat == 2:
			val += _generate_noise_sample(0.05) * 0.15
		
		samples.append(clamp(val, -1.0, 1.0))
	
	return _create_wav(samples, sample_rate)

func _get_scale_for_biome(biome: String) -> Array:
	"""Ritorna scala musicale per bioma"""
	match biome:
		"plains": return [262, 294, 330, 349, 392, 440, 494, 523]  # C major
		"forest": return [262, 277, 330, 349, 415, 440, 466, 523]  # C harmonic minor
		"desert": return [277, 311, 349, 415, 466, 523, 554, 622]  # Arabic
		"mountains": return [262, 330, 392, 523, 659, 784, 1047]    # Power chords
		"snow": return [262, 311, 370, 415, 466, 554, 622]         # Diminished
		"swamp": return [246, 277, 311, 370, 415, 466, 523]        # Blues
		"lava": return [185, 220, 262, 311, 370, 440, 523]         # Dark
		_: return [262, 294, 330, 349, 392, 440, 494, 523]

func _get_bpm_for_biome(biome: String) -> int:
	match biome:
		"plains": return 80
		"forest": return 90
		"desert": return 75
		"mountains": return 100
		"snow": return 65
		"swamp": return 85
		"lava": return 120
		_: return 80

# ==================== AUDIO GENERATION HELPERS ====================

func _generate_sine_wave(frequency: float, duration: float, amplitude: float = 0.5) -> Array:
	"""Genera onda sinusoidale"""
	var sample_rate = 22050
	var total_samples = int(duration * sample_rate)
	var samples = []
	
	for i in range(total_samples):
		var t = float(i) / sample_rate
		var val = sin(2.0 * PI * frequency * t) * amplitude
		val *= max(0, 1.0 - t / duration)  # Fade out
		samples.append(val)
	
	return samples

func _generate_noise(duration: float, amplitude: float = 0.5) -> Array:
	"""Genera rumore bianco"""
	var sample_rate = 22050
	var total_samples = int(duration * sample_rate)
	var samples = []
	
	for i in range(total_samples):
		var t = float(i) / sample_rate
		var val = randf_range(-amplitude, amplitude)
		val *= max(0, 1.0 - t / duration)
		samples.append(val)
	
	return samples

func _generate_noise_sample(duration: float, amplitude: float = 0.5) -> float:
	"""Genera singolo campione di rumore"""
	return randf_range(-amplitude, amplitude)

func _create_wav(samples: Array, sample_rate: int) -> AudioStreamWAV:
	"""Crea AudioStreamWAV dai campioni"""
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = true
	wav.mix_rate = sample_rate
	
	# Convert to 16-bit PCM
	var data = PackedByteArray()
	for i in range(samples.size()):
		var sample = int(clamp(samples[i] * 32767, -32768, 32767))
		data.append(sample & 0xFF)
		data.append((sample >> 8) & 0xFF)
		
		# Stereo (duplicate for both channels)
		data.append(sample & 0xFF)
		data.append((sample >> 8) & 0xFF)
	
	wav.data = data
	return wav

func generate_sfx(sfx_id: String) -> AudioStreamWAV:
	"""Genera SFX procedurale basato sull'ID"""
	match sfx_id:
		"ui_click": return generate_click_sound()
		"ui_hover": return generate_hover_sound()
		"hit_light": return generate_hit_sound(false)
		"hit_heavy": return generate_hit_sound(true)
		"hit_critical": return generate_critical_sound()
		"level_up": return generate_level_up_sound()
		"footstep_grass": return generate_footstep("grass")
		"footstep_stone": return generate_footstep("stone")
		"footstep_snow": return generate_footstep("snow")
		"footstep_water": return generate_footstep("water")
		"skill_fire": return generate_fireball_sound()
		"loot_drop": return generate_loot_drop("common")
		"loot_rare": return generate_loot_drop("rare")
		"loot_epic": return generate_loot_drop("epic")
		"loot_legendary": return generate_loot_drop("legendary")
		_: return generate_click_sound()

func get_or_generate_sfx(sfx_id: String) -> AudioStreamWAV:
	"""Ottieni SFX generato (o genera se non presente)"""
	return generate_sfx(sfx_id)