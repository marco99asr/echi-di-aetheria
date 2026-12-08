extends Node
class_name AdvancedGraphics

# ============================================================================
# ADVANCED GRAPHICS PRIORITY 8 - Post-process, weather, day/night, lighting
# ============================================================================

signal weather_changed(weather_type: String, intensity: float)
signal time_changed(hour: int, minute: int, is_day: bool)
signal post_process_changed(effect: String, enabled: bool)

# Weather
const WEATHER_TYPES = ["clear", "cloudy", "rain", "storm", "snow", "blizzard", "fog", "sandstorm"]
const WEATHER_BIOME = {
	"plains": {"clear": 0.4, "cloudy": 0.3, "rain": 0.2, "fog": 0.1},
	"forest": {"cloudy": 0.3, "rain": 0.3, "fog": 0.2, "clear": 0.2},
	"desert": {"clear": 0.6, "sandstorm": 0.2, "cloudy": 0.2},
	"mountains": {"snow": 0.3, "cloudy": 0.3, "storm": 0.2, "clear": 0.2},
	"snow": {"snow": 0.5, "blizzard": 0.3, "clear": 0.2},
	"swamp": {"rain": 0.4, "fog": 0.3, "storm": 0.2, "clear": 0.1},
	"lava": {"clear": 0.7, "fog": 0.2, "cloudy": 0.1},
}

# Day/Night cycle
const DAY_LENGTH: float = 1200.0  # 20 minuti per ciclo completo

var current_weather: String = "clear"
var weather_intensity: float = 1.0
var weather_transition_time: float = 0.0
var current_biome: String = "plains"
var time_of_day: float = 0.0
var day_number: int = 1
var weather_timer: float = 0.0
var next_weather_change: float = 120.0

func _ready() -> void:
	_setup_post_processing()

func _setup_post_processing() -> void:
	# Set initial environment
	var env = get_tree().root.get_node_or_null("Environment")
	if not env:
		env = WorldEnvironment.new()
		env.name = "Environment"
		get_tree().root.add_child(env)

func _process(delta: float) -> void:
	# Update day/night
	time_of_day += delta / DAY_LENGTH
	if time_of_day >= 1.0:
		time_of_day -= 1.0
		day_number += 1
		_setup_daily_weather()
	
	var hour = int(time_of_day * 24.0)
	var minute = int((time_of_day * 24.0 - hour) * 60.0)
	var is_day = hour >= 6 and hour < 20
	time_changed.emit(hour, minute, is_day)
	
	# Update weather
	weather_timer += delta
	if weather_timer >= next_weather_change:
		weather_timer = 0.0
		_change_weather()

func _change_weather() -> void {
	var biome_weather = WEATHER_BIOME.get(current_biome, WEATHER_BIOME["plains"])
	var roll = randf()
	var cumulative = 0.0
	for weather_type in biome_weather.keys():
		cumulative += biome_weather[weather_type]
		if roll <= cumulative:
			_set_weather(weather_type)
			break
	next_weather_change = 60.0 + randf_range(0, 120.0)
}

func _set_weather(weather_type: String) -> void {
	current_weather = weather_type
	weather_intensity = 0.5 + randf() * 0.5
	weather_changed.emit(weather_type, weather_intensity)
	_apply_weather_to_environment()
}

func _apply_weather_to_environment() -> void {
	var env = get_tree().root.get_node_or_null("Environment")
	if not env: return
	
	match current_weather:
		"rain":
			# Rain particles
			env.set_particle_density(int(100 * weather_intensity))
			env.set_ambient_color(Color(0.5, 0.5, 0.6))
			env.set_audio("res://audio/ambient/rain.ogg")
		"snow":
			env.set_particle_type("snow")
			env.set_particle_density(int(80 * weather_intensity))
			env.set_ambient_color(Color(0.8, 0.8, 0.9))
		"fog":
			env.set_fog_density(0.3 * weather_intensity)
			env.set_fog_color(Color(0.6, 0.6, 0.6))
		"clear":
			env.set_particle_density(0)
			env.set_fog_density(0.0)
			env.set_ambient_color(Color(1.0, 1.0, 1.0))
		"storm":
			env.set_particle_type("rain")
			env.set_particle_density(int(300 * weather_intensity))
			env.set_ambient_color(Color(0.3, 0.3, 0.4))
			env.set_fog_density(0.1)
}

func _setup_daily_weather() -> void {
	current_biome = "plains" # TODO: get actual biome
	_set_weather("clear")
}

func set_biome(new_biome: String) -> void {
	current_biome = new_biome
	_change_weather()
}

func is_daytime() -> bool:
	var hour = int(time_of_day * 24.0)
	return hour >= 6 and hour < 20

func get_current_hour() -> int:
	return int(time_of_day * 24.0)

func get_day_number() -> int:
	return day_number

func get_weather() -> Dictionary:
	return {"type": current_weather, "intensity": weather_intensity}

func get_time_info() -> Dictionary {
	return {
		"hour": int(time_of_day * 24.0),
		"minute": int((time_of_day * 24.0 - int(time_of_day * 24.0)) * 60.0),
		"is_day": int(time_of_day * 24.0) >= 6 and int(time_of_day * 24.0) < 20,
		"day": day_number,
	}
}
