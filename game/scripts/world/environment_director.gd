class_name EnvironmentDirector
extends Node
## Single authority for time-of-day, weather state machine and wind field.
## Publishes shader globals consumed by foliage/water/particle shaders and
## signals consumed by audio, NPC schedules and gameplay. Mobile-safe:
## analytic wind, no volumetrics, no SSR/SSAO assumptions.

signal weather_changed(state: String)
signal time_changed(hour: float)

enum Weather { CLEAR, BREEZE, OVERCAST, RAIN, STORM }
const WEATHER_NAMES := ["clear", "breeze", "overcast", "rain", "storm"]
# province plausibility is data-driven later; Hearthvale allows all five.
var weather: int = Weather.BREEZE
var hour: float = 9.5  # 0..24
var day_length_seconds: float = 1200.0
var wind_direction: Vector2 = Vector2(0.8, 0.35).normalized()
var wind_strength: float = 0.35  # 0..1 normalised
var gust: float = 0.0
var _time: float = 0.0
var _weather_timer: float = 90.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 20261217
	_publish_globals()

func set_weather(state: int) -> void:
	if state == weather:
		return
	weather = state
	weather_changed.emit(WEATHER_NAMES[weather])

func _process(delta: float) -> void:
	_time += delta
	hour = fmod(hour + delta * 24.0 / day_length_seconds, 24.0)
	_weather_timer -= delta
	if _weather_timer <= 0.0:
		_weather_timer = rng.randf_range(90.0, 240.0)
		# gentle Markov drift, telegraphed by gradual wind change
		set_weather(clampi(weather + rng.randi_range(-1, 1), 0, Weather.STORM))
	var target: float = [0.12, 0.35, 0.45, 0.6, 0.95][weather]
	wind_strength = lerpf(wind_strength, target, delta * 0.05)
	gust = maxf(0.0, sin(_time * 0.7) * sin(_time * 0.23 + 1.7)) * wind_strength
	_publish_globals()
	time_changed.emit(hour)

func _publish_globals() -> void:
	RenderingServer.global_shader_parameter_set("wind_direction", wind_direction)
	RenderingServer.global_shader_parameter_set("wind_strength", wind_strength)
	RenderingServer.global_shader_parameter_set("wind_gust", gust)
	RenderingServer.global_shader_parameter_set("wind_time", _time)
	RenderingServer.global_shader_parameter_set("wetness",
		[0.0, 0.0, 0.15, 0.8, 1.0][weather])

func sun_direction() -> Vector3:
	var t := (hour - 6.0) / 12.0  # 0 sunrise, 1 sunset
	var angle := t * PI
	return Vector3(cos(angle) * 0.6, sin(angle), -0.45).normalized()

func is_night() -> bool:
	return hour < 5.5 or hour > 19.5
