extends Node3D

## Skippable 28-second in-engine prologue.
##
## A night lake, two moons, a First Weaver arch and the Stillwright's monolith,
## ending at dawn over Hearthvale. The camera never cuts: it is one continuous
## float, so a phone can render it without a single transition cost.

const BEAT_SECONDS := 7.0
const TOTAL_SECONDS := 28.0

const LINES := [
	"Before the stillness, the world turned.",
	"The Weavers built anchors so the seasons could find their way home.",
	"The Stillwright tried to hold it all. The holding became the loss.",
	"Hearthvale kept its fire. Someone must tend it.",
]

var _elapsed: float = 0.0
var _camera: Camera3D
var _line_label: Label
var _beat: int = -1
var _finishing: bool = false
var _replay: bool = false
var _ui: CanvasLayer

var _moon_a: MeshInstance3D
var _moon_b: MeshInstance3D
var _sun: DirectionalLight3D
var _environment: Environment
var _sky_material: ProceduralSkyMaterial
var _water: MeshInstance3D


func _ready() -> void:
	var payload := SceneRouter.take_payload()
	_replay = bool(payload.get("replay", false))
	_build_set()
	_build_camera()
	_build_ui()
	AudioService.play_music("hearthvale", 3.0)
	SceneRouter.register_back_handler(_finish)


# ------------------------------------------------------------------------ set ---

func _build_set() -> void:
	var batch := GeoBatch.new()
	var c := WorldMaterials.palette()

	# Ground and lake rim.
	batch.box_at(Vector3(0, -0.6, 0), Vector3(120, 1.2, 120), 0.0, c["grass_dark"], "matte")
	batch.box_at(Vector3(0, -0.2, 0), Vector3(46, 0.2, 46), 0.0, c["sand"], "matte")

	# A low ridge of stones around the water.
	var rng := RandomNumberGenerator.new()
	rng.seed = 3312
	for i in 22:
		var a := TAU * float(i) / 22.0
		var r := 15.0 + rng.randf_range(-1.5, 2.5)
		var pos := Vector3(cos(a) * r, 0.0, sin(a) * r * 0.7)
		batch.box_at(pos, Vector3(rng.randf_range(1.2, 3.0), rng.randf_range(0.6, 1.8), rng.randf_range(1.2, 2.6)),
			a, c["rock_dark"] if i % 3 == 0 else c["rock"], "stone")

	# The First Weaver arch, to the east.
	for sx in [-1.0, 1.0]:
		batch.box_at(Vector3(11.0, 3.2, -3.0 + sx * 3.2), Vector3(1.0, 7.5, 1.0), 0.0, c["shrine_stone"], "stone")
	batch.box_at(Vector3(11.0, 7.2, -3.0), Vector3(1.2, 1.0, 7.6), 0.0, c["shrine_stone"], "stone")
	batch.box_at(Vector3(11.0, 8.0, -3.0), Vector3(1.6, 0.5, 8.2), 0.0, c["ruin_moss"], "stone")

	# The Stillwright monolith, to the west, with a listening bowl.
	batch.box_at(Vector3(-13.0, 4.0, -6.0), Vector3(2.4, 8.0, 2.4), 0.18, c["stone_shade"], "stone")
	batch.box_at(Vector3(-13.0, 8.2, -6.0), Vector3(3.0, 0.6, 3.0), 0.18, c["ruin_moss"], "stone")
	batch.cylinder(Transform3D(Basis(), Vector3(-10.4, 1.0, -3.2)), 1.1, 0.6, 10, c["brass"], "stone")

	# The lodge silhouette on the far bank — the promise of the slice.
	batch.box_at(Vector3(2.0, 2.2, -22.0), Vector3(11.0, 4.4, 6.0), 0.0, c["timber_dark"], "wood")
	batch.prism(Transform3D(Basis(), Vector3(2.0, 4.4, -22.0)), 7.4, 3.0, 12.0, c["thatch_dark"], "matte")
	batch.box_at(Vector3(2.8, 4.6, -18.8), Vector3(0.9, 4.0, 0.9), 0.0, c["stone_wall"], "stone")
	# One warm window.
	batch.box_at(Vector3(-1.6, 2.6, -18.9), Vector3(1.3, 1.1, 0.1), 0.0, c["window"], "glow_warm")

	# Trees as dark masses.
	for i in 16:
		var a2 := rng.randf_range(0.0, TAU)
		var r2 := rng.randf_range(19.0, 42.0)
		PropKit.tree(batch, Vector3(cos(a2) * r2, 0.0, sin(a2) * r2), i, rng.randf_range(1.1, 1.9))

	batch.commit_visual(self)
	batch.commit_body(self)

	# Water plane, using the same shader as the Millrace.
	var plane := PlaneMesh.new()
	plane.size = Vector2(46, 34)
	_water = MeshInstance3D.new()
	_water.mesh = plane
	_water.position = Vector3(0, 0.05, 0)
	var mat := WorldMaterials.get_material("water") as ShaderMaterial
	if mat != null:
		var dup := mat.duplicate() as ShaderMaterial
		dup.set_shader_parameter("moon_strength", 0.75)
		dup.set_shader_parameter("opacity", 0.94)
		_water.material_override = dup
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)

	# Environment and light.
	var we := WorldEnvironment.new()
	_environment = Environment.new()
	_sky_material = ProceduralSkyMaterial.new()
	_sky_material.sky_top_color = Color(0.04, 0.06, 0.12)
	_sky_material.sky_horizon_color = Color(0.10, 0.13, 0.20)
	_sky_material.ground_bottom_color = Color(0.02, 0.03, 0.05)
	_sky_material.ground_horizon_color = Color(0.08, 0.10, 0.15)
	var sky := Sky.new()
	sky.sky_material = _sky_material
	_environment.sky = sky
	_environment.background_mode = Environment.BG_SKY
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_environment.ambient_light_energy = 0.75
	_environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_environment.glow_enabled = true
	_environment.glow_intensity = 0.7
	_environment.fog_enabled = true
	_environment.fog_light_color = Color(0.10, 0.14, 0.20)
	_environment.fog_density = 0.012
	we.environment = _environment
	add_child(we)

	_sun = DirectionalLight3D.new()
	_sun.rotation = Vector3(deg_to_rad(-28.0), deg_to_rad(212.0), 0.0)
	_sun.light_color = Color(0.60, 0.70, 0.95)
	_sun.light_energy = 0.42
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 60.0
	add_child(_sun)

	_moon_a = _moon("MoonAsh", Vector3(-34, 26, -70), 4.4, Color(0.96, 0.95, 0.90))
	_moon_b = _moon("MoonEmber", Vector3(-22, 31, -74), 2.6, Color(0.99, 0.86, 0.70))


func _moon(node_name: String, pos: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.2
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.disable_fog = true
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "IntroCamera"
	_camera.fov = 62.0
	_camera.near = 0.1
	_camera.far = 600.0
	add_child(_camera)
	_camera.current = true
	_position_camera(0.0)


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 20
	add_child(_ui)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)

	var scrim := ColorRect.new()
	scrim.color = Color(0.02, 0.03, 0.05, 0.30)
	scrim.set_anchors_preset(Control.PRESET_TOP_WIDE)
	scrim.anchor_bottom = 0.0
	scrim.offset_top = 480
	scrim.offset_bottom = 720
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(scrim)

	_line_label = UiKit.label("", 22, Color(0.94, 0.92, 0.86))
	_line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_line_label.anchor_left = 0.12
	_line_label.anchor_right = 0.88
	_line_label.anchor_top = 1.0
	_line_label.anchor_bottom = 1.0
	_line_label.offset_top = -170
	_line_label.offset_bottom = -60
	_line_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	root.add_child(_line_label)

	var skip := UiKit.button("Skip prologue", false)
	skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip.anchor_left = 1.0
	skip.anchor_right = 1.0
	skip.offset_left = -216
	skip.offset_top = 20
	skip.offset_right = -20
	skip.offset_bottom = 70
	skip.pressed.connect(_finish)
	root.add_child(skip)

	_beat = -1


# --------------------------------------------------------------------- timing ---

func _process(delta: float) -> void:
	if _finishing:
		return
	_elapsed += delta
	_position_camera(_elapsed)
	var beat := int(_elapsed / BEAT_SECONDS)
	if beat != _beat:
		_show_beat(beat)
	if _elapsed >= TOTAL_SECONDS:
		_finish()


func _show_beat(index: int) -> void:
	_beat = index
	if index < 0 or index >= LINES.size():
		return
	_line_label.text = LINES[index]
	_line_label.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(_line_label, "modulate:a", 1.0, ThemeService.dur(0.9))
	t.tween_interval(4.4)
	t.tween_property(_line_label, "modulate:a", 0.0, ThemeService.dur(1.2))


func _position_camera(time: float) -> void:
	if _camera == null:
		return
	var t := clampf(time / TOTAL_SECONDS, 0.0, 1.0)
	# A single slow arc: low over the water, rising, then easing toward the dawn.
	var angle := lerpf(-0.85, 0.55, t)
	var radius := lerpf(9.0, 17.5, t)
	var pos := Vector3(sin(angle) * radius, lerpf(1.35, 6.2, t), cos(angle) * radius * 0.9 + 2.0)
	_camera.position = pos
	var look := Vector3(lerpf(11.0, 2.0, t), lerpf(3.2, 3.4, t), -6.0)
	_camera.look_at(look, Vector3.UP)

	# The world warms as the last beat arrives.
	if t > 0.72:
		var k := clampf((t - 0.72) / 0.28, 0.0, 1.0)
		_sky_material.sky_top_color = Color(0.04, 0.06, 0.12).lerp(Color(0.34, 0.36, 0.52), k)
		_sky_material.sky_horizon_color = Color(0.10, 0.13, 0.20).lerp(Color(0.96, 0.72, 0.48), k)
		_sun.light_color = Color(0.60, 0.70, 0.95).lerp(Color(1.0, 0.80, 0.55), k)
		_sun.light_energy = lerpf(0.42, 1.0, k)
		_sun.rotation = Vector3(lerpf(deg_to_rad(-28.0), deg_to_rad(-8.0), k), deg_to_rad(212.0), 0.0)
		if _water != null:
			var wm := _water.material_override as ShaderMaterial
			if wm != null:
				wm.set_shader_parameter("moon_strength", lerpf(0.75, 0.15, k))


func _finish() -> void:
	if _finishing:
		return
	_finishing = true
	ThemeService.set_setting("intro_seen", true)
	GameState.intro_seen = true
	AudioService.play_ui("paper")
	SceneRouter.goto_menu()
