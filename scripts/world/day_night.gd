class_name DayNight
extends Node3D

## Sky, sun, two moons, fog and one weather event.
##
## One directional light casts shadows; everything else is colour and haze. That is
## the only lighting strategy that stays honest on a phone.

var world_environment: WorldEnvironment
var sun: DirectionalLight3D
var moon_light: DirectionalLight3D
var sky_material: ProceduralSkyMaterial
var environment: Environment

var terrain: Terrain
var _moon_a: MeshInstance3D
var _moon_b: MeshInstance3D
var _rain: GPUParticles3D
var _weather: String = "clear"

func build(target_terrain: Terrain) -> void:
	terrain = target_terrain
	_build_environment()
	_build_lights()
	_build_moons()
	_build_rain()
	apply_time()


func _build_environment() -> void:
	world_environment = WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	add_child(world_environment)

	environment = Environment.new()
	sky_material = ProceduralSkyMaterial.new()
	sky_material.sun_angle_max = 18.0
	sky_material.sun_curve = 0.14
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_sky_contribution = 1.0
	environment.ambient_light_energy = 0.9
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.0
	environment.tonemap_white = 6.0

	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_light_color = Color(0.72, 0.78, 0.82)
	environment.fog_light_energy = 0.8
	environment.fog_density = 0.0075
	environment.fog_aerial_perspective = 0.25
	environment.fog_sky_affect = 0.2

	var low := String(ThemeService.get_setting("quality")) == "low"
	environment.glow_enabled = not low
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.12
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	world_environment.environment = environment


func _build_lights() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 55.0
	sun.directional_shadow_split_1 = 0.25
	sun.light_angular_distance = 0.6
	add_child(sun)

	moon_light = DirectionalLight3D.new()
	moon_light.name = "MoonLight"
	moon_light.light_energy = 0.0
	moon_light.light_color = Color(0.62, 0.72, 0.95)
	moon_light.shadow_enabled = false
	add_child(moon_light)


func _build_moons() -> void:
	_moon_a = _make_moon("MoonAsh", Vector3(-140, 96, -190), 7.0, Color(0.96, 0.95, 0.90))
	_moon_b = _make_moon("MoonEmber", Vector3(-108, 108, -196), 4.2, Color(0.98, 0.86, 0.72))


func _make_moon(node_name: String, pos: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	mi.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.disable_fog = true
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _build_rain() -> void:
	_rain = GPUParticles3D.new()
	_rain.name = "Rain"
	_rain.amount = 420
	_rain.lifetime = 1.1
	_rain.emitting = false
	_rain.visibility_aabb = AABB(Vector3(-22, -10, -22), Vector3(44, 26, 44))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.12, -1.0, 0.06)
	pm.spread = 4.0
	pm.initial_velocity_min = 11.0
	pm.initial_velocity_max = 15.0
	pm.gravity = Vector3(0.6, -9.0, 0.0)
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	pm.color = Color(0.80, 0.86, 0.92, 0.55)
	_rain.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.03, 0.42)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.82, 0.88, 0.94, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.disable_fog = true
	qm.material = mat
	_rain.draw_pass_1 = qm
	add_child(_rain)


func _process(_delta: float) -> void:
	apply_time()


# -------------------------------------------------------------------- timing ---

func apply_time() -> void:
	var minutes := GameState.minute_of_day
	var t := minutes / 1440.0
	# Elevation: -1 at midnight, +1 at noon.
	var elev := sin((t - 0.25) * TAU)
	var day_amount := clampf(elev * 1.6 + 0.18, 0.0, 1.0)
	var sunset := clampf(1.0 - absf(elev) * 3.2, 0.0, 1.0)

	# Sun path.
	sun.rotation = Vector3(-deg_to_rad(78.0) * maxf(elev, 0.0) - deg_to_rad(6.0) * (1.0 - day_amount),
		deg_to_rad(105.0 + (t - 0.25) * 190.0), 0.0)
	sun.light_energy = 1.35 * day_amount * day_amount + 0.02
	sun.light_color = Color(1.0, 0.96, 0.86).lerp(Color(1.0, 0.74, 0.48), sunset * 0.9)
	sun.visible = day_amount > 0.02

	# Ambient is sky-sourced, so a dark night sky would otherwise crush the
	# valley to black. Hold a readable floor and let fog thin out by day.
	environment.ambient_light_energy = lerpf(0.55, 0.9, day_amount)
	environment.fog_density = lerpf(0.0092, 0.0062, day_amount)
	environment.tonemap_exposure = lerpf(1.06, 1.0, day_amount)

	moon_light.rotation = Vector3(-deg_to_rad(70.0), deg_to_rad(300.0), 0.0)
	moon_light.light_energy = (1.0 - day_amount) * 0.28
	moon_light.visible = day_amount < 0.6
	var moon_fade := clampf((0.28 - day_amount) * 3.0, 0.0, 1.0)
	if _moon_a != null:
		_moon_a.visible = moon_fade > 0.02
		_moon_b.visible = moon_fade > 0.02

	# Sky palette, blended by hand so the valley has authored hours.
	var night_top := Color(0.06, 0.09, 0.16)
	var night_hor := Color(0.12, 0.15, 0.23)
	var dawn_top := Color(0.42, 0.50, 0.66)
	var dawn_hor := Color(0.95, 0.72, 0.55)
	var day_top := Color(0.40, 0.60, 0.79)
	var day_hor := Color(0.86, 0.90, 0.88)
	var gold_top := Color(0.48, 0.46, 0.62)
	var gold_hor := Color(0.96, 0.72, 0.46)

	var top := night_top
	var hor := night_hor
	if elev > -0.05:
		var k := clampf((elev + 0.05) / 0.45, 0.0, 1.0)
		top = night_top.lerp(dawn_top, k)
		hor = night_hor.lerp(dawn_hor, k)
	if elev > 0.35:
		var k2 := clampf((elev - 0.35) / 0.4, 0.0, 1.0)
		top = dawn_top.lerp(day_top, k2)
		hor = dawn_hor.lerp(day_hor, k2)
	if t > 0.70 and t < 0.84:
		var k3 := clampf((t - 0.70) / 0.14, 0.0, 1.0)
		top = top.lerp(gold_top, k3)
		hor = hor.lerp(gold_hor, k3)

	sky_material.sky_top_color = top
	sky_material.sky_horizon_color = hor
	sky_material.ground_horizon_color = hor.darkened(0.15)
	sky_material.ground_bottom_color = top.darkened(0.55)
	sky_material.sky_energy_multiplier = 1.0

	environment.ambient_light_energy = 0.30 + 0.85 * day_amount
	environment.fog_light_color = hor.lerp(Color(0.55, 0.63, 0.72), 0.35)
	environment.fog_density = 0.006 + (0.02 if _weather == "mist" else 0.0) + (0.008 if _weather == "rain" else 0.0)

	if terrain != null:
		terrain.set_moon_strength(moon_fade * 0.55)


func set_weather(weather: String) -> void:
	_weather = weather
	if _rain != null:
		_rain.emitting = weather == "rain"
	apply_time()


func weather_name() -> String:
	match _weather:
		"mist":
			return "Mist"
		"rain":
			return "Rain"
		_:
			return "Clear"


func cycle_weather() -> void:
	match _weather:
		"clear":
			set_weather("mist")
		"mist":
			set_weather("rain")
		_:
			set_weather("clear")
