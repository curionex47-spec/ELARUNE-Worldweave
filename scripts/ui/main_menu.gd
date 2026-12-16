extends Node3D

## The live 3D main menu.
##
## A compact diorama — water, two moons, the lodge silhouette, a lantern walk and
## two birds — with one slowly drifting camera. No settlement population, no
## gameplay simulation, nothing expensive: it should feel alive, not busy.

var _camera: Camera3D
var _time: float = 0.0
var _ui: CanvasLayer
var _settings_overlay: Control = null
var _slots_overlay: Control = null
var _toast: Label


func _ready() -> void:
	ThemeService.apply_theme(self)
	_build_diorama()
	_build_camera()
	_build_ui()
	AudioService.play_music("hearthvale", 2.5)
	AudioService.stop_ambience()
	SceneRouter.register_back_handler(_on_back)


# ------------------------------------------------------------------ diorama ---

func _build_diorama() -> void:
	var batch := GeoBatch.new()
	var c := WorldMaterials.palette()
	var rng := RandomNumberGenerator.new()
	rng.seed = 6112

	# Ground plate and the water shelf.
	batch.box_at(Vector3(0, -0.8, 0), Vector3(90, 1.6, 90), 0.0, c["grass_dark"], "matte")
	batch.box_at(Vector3(0, -0.15, 0), Vector3(26, 0.3, 18), 0.0, c["sand"], "matte")

	# Rock lip.
	for i in 18:
		var a := TAU * float(i) / 18.0
		var r := 13.5 + rng.randf_range(-0.8, 1.6)
		batch.box_at(Vector3(cos(a) * r, 0.0, sin(a) * r * 0.68),
			Vector3(rng.randf_range(0.9, 2.2), rng.randf_range(0.4, 1.1), rng.randf_range(0.9, 2.0)),
			a, c["rock"] if i % 2 == 0 else c["rock_dark"], "stone")

	# The lodge, seen from the water.
	var lodge := Vector3(1.0, 0.2, -17.0)
	batch.box_at(lodge + Vector3(0, 2.0, 0), Vector3(11.0, 4.0, 5.6), 0.0, c["timber_dark"], "wood")
	batch.box_at(lodge + Vector3(0, 2.1, 2.85), Vector3(9.6, 3.4, 0.2), 0.0, c["plaster"], "matte")
	batch.prism(Transform3D(Basis(), lodge + Vector3(0, 4.0, 0)), 7.0, 2.6, 11.6, c["thatch"], "matte")
	batch.box_at(lodge + Vector3(3.2, 4.4, -1.2), Vector3(0.9, 4.2, 0.9), 0.0, c["stone_wall"], "stone")
	batch.box_at(lodge + Vector3(-2.2, 2.3, 2.95), Vector3(1.4, 1.1, 0.12), 0.0, c["window"], "glow_warm")
	batch.box_at(lodge + Vector3(2.0, 2.3, 2.95), Vector3(1.4, 1.1, 0.12), 0.0, c["window"], "glow_warm")
	batch.box_at(lodge + Vector3(0, 2.0, 4.4), Vector3(0.2, 2.4, 0.2), 0.0, c["timber_dark"], "wood")
	for sx: float in [-1.0, 1.0]:
		batch.box_at(lodge + Vector3(sx * 2.2, 2.4, 3.9), Vector3(0.44, 0.5, 0.44), 0.0, c["brass"], "stone")
		batch.box_at(lodge + Vector3(sx * 2.2, 2.38, 3.9), Vector3(0.3, 0.34, 0.3), 0.0, c["window"], "glow_warm")

	# Lantern walk along the near bank.
	for i in 5:
		var x := -11.0 + 5.5 * float(i)
		var z := 4.6 + sin(float(i)) * 0.8  # keep clear of the camera at z=9
		batch.box_at(Vector3(x, 1.2, z), Vector3(0.16, 2.4, 0.16), 0.0, c["iron"], "stone")
		batch.box_at(Vector3(x, 2.3, z), Vector3(0.34, 0.42, 0.34), 0.0, c["window"], "glow_warm")

	# Reeds on the water edge.
	for i in 40:
		var a2 := rng.randf_range(0.0, TAU)
		var r2 := rng.randf_range(10.0, 14.0)
		var pos := Vector3(cos(a2) * r2, 0.0, sin(a2) * r2 * 0.66)
		batch.box_at(pos + Vector3(0, 0.6, 0), Vector3(0.06, 1.2, 0.06), 0.0, c["grass_dark"], "matte")
		batch.box_at(pos + Vector3(0, 1.22, 0), Vector3(0.1, 0.18, 0.1), 0.0, c["thatch_dark"], "matte")

	# Trees behind the lodge and along both shoulders.
	for i in 26:
		var a3 := rng.randf_range(0.0, TAU)
		var r3 := rng.randf_range(18.0, 36.0)
		var pos3 := Vector3(cos(a3) * r3, 0.0, sin(a3) * r3)
		if absf(pos3.x) < 8.0 and pos3.z < -10.0:
			continue
		PropKit.tree(batch, pos3, i, rng.randf_range(1.0, 1.7))

	batch.commit_visual(self)
	batch.commit_body(self)

	# Water.
	var plane := PlaneMesh.new()
	plane.size = Vector2(26, 18)
	var water := MeshInstance3D.new()
	water.mesh = plane
	water.position = Vector3(0, 0.06, 0)
	var wmat := WorldMaterials.get_material("water") as ShaderMaterial
	if wmat != null:
		var dup := wmat.duplicate() as ShaderMaterial
		dup.set_shader_parameter("moon_strength", 0.35)  # 0.85 blew the water out to white
		dup.set_shader_parameter("opacity", 0.93)
		dup.set_shader_parameter("flow_speed", 0.09)
		water.material_override = dup
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

	_build_environment()
	_build_moons()
	_build_wildlife()


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.13, 0.17, 0.32)
	sky_mat.sky_horizon_color = Color(0.58, 0.46, 0.52)
	sky_mat.ground_bottom_color = Color(0.06, 0.07, 0.11)
	sky_mat.ground_horizon_color = Color(0.26, 0.22, 0.28)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.28, 0.26, 0.34)
	env.fog_density = 0.010
	env.fog_aerial_perspective = 0.3
	env.glow_enabled = String(ThemeService.get_setting("quality")) != "low"
	env.glow_intensity = 0.6
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-24.0), deg_to_rad(226.0), 0.0)
	sun.light_color = Color(0.92, 0.84, 0.88)
	sun.light_energy = 0.55
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)


func _build_moons() -> void:
	for entry in [
		["MoonAsh", Vector3(-26, 20, -52), 3.4, Color(0.96, 0.95, 0.90)],
		["MoonEmber", Vector3(-17, 24, -56), 2.0, Color(0.99, 0.86, 0.70)],
	]:
		var mi := MeshInstance3D.new()
		mi.name = String(entry[0])
		var sm := SphereMesh.new()
		sm.radius = float(entry[2])
		sm.height = float(entry[2]) * 2.0
		sm.radial_segments = 16
		sm.rings = 8
		mi.mesh = sm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = entry[3]
		mat.emission_enabled = true
		mat.emission = entry[3]
		mat.emission_energy_multiplier = 2.0
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.disable_fog = true
		mi.material_override = mat
		mi.position = entry[1]
		add_child(mi)


func _build_wildlife() -> void:
	for i in 2:
		var bird := Bird.new()
		bird.center = Vector3(-4.0 + 8.0 * float(i), 8.0 + 1.4 * float(i), -6.0)
		bird.radius = 9.0 + 2.0 * float(i)
		bird.height = 8.0
		add_child(bird)


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "MenuCamera"
	_camera.fov = 58.0
	_camera.near = 0.1
	_camera.far = 400.0
	_camera.position = Vector3(6.0, 3.4, 9.0)
	add_child(_camera)
	_camera.current = true
	_camera.look_at(Vector3(0.0, 2.4, -6.0), Vector3.UP)


func _process(delta: float) -> void:
	_time += delta
	if _camera == null:
		return
	# One composed drift: a few metres of lateral float and a breath of height.
	var lateral := sin(_time * 0.055) * 2.6
	var rise := sin(_time * 0.037 + 1.0) * 0.45
	_camera.position = Vector3(6.0 + lateral, 3.4 + rise, 9.0)
	_camera.look_at(Vector3(0.0 + lateral * 0.25, 2.4 + rise * 0.4, -6.0), Vector3.UP)


# ------------------------------------------------------------------------ ui ---

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 5
	add_child(_ui)

	var root := Control.new()
	root.name = "MenuRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)

	var scrim := ColorRect.new()
	scrim.color = Color(0.03, 0.04, 0.06, 0.20)  # full-rect: a left-only scrim left a visible vertical seam
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(scrim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 30)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(margin)

	var cols := UiKit.hbox(24)
	margin.add_child(cols)

	var left := UiKit.vbox(8)
	left.custom_minimum_size = Vector2(400, 0)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols.add_child(left)

	var title := UiKit.label("ELARUNE", 52, Color(0.96, 0.92, 0.82))  # parchment on dusk; palette ink was unreadable here
	left.add_child(title)
	left.add_child(UiKit.label("THE WORLDWEAVE", 17, Color(0.72, 0.88, 0.66)))
	left.add_child(UiKit.spacer(6))
	var blurb := UiKit.body("An offline, single-player life-simulation adventure. One Wayfarer, one valley, and a river that has forgotten its own order.", 15, true)
	blurb.add_theme_color_override("font_color", Color(0.88, 0.86, 0.78))
	left.add_child(blurb)
	left.add_child(UiKit.spacer(14))

	var buttons := UiKit.vbox(8)
	buttons.custom_minimum_size = Vector2(330, 0)
	var bscroll := UiKit.scroll()
	bscroll.custom_minimum_size = Vector2(350, 0)
	bscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bscroll.add_child(buttons)
	left.add_child(bscroll)

	var has_save := SaveService.has_any_valid_save()
	var cont := UiKit.button("Continue", true)
	cont.disabled = not has_save
	cont.pressed.connect(_on_continue)
	buttons.add_child(cont)
	if not has_save:
		buttons.add_child(UiKit.label("No journey saved yet.", 12, Color(0.82, 0.80, 0.72)))

	var newb := UiKit.button("New Journey", false)
	newb.pressed.connect(func() -> void: SceneRouter.goto_creator())
	buttons.add_child(newb)

	var loadb := UiKit.button("Load Journey", false)
	loadb.disabled = not has_save
	loadb.pressed.connect(_open_slots)
	buttons.add_child(loadb)

	var setb := UiKit.button("Settings", false)
	setb.pressed.connect(func() -> void: _open_settings("general"))
	buttons.add_child(setb)

	var accessb := UiKit.button("Accessibility", false)
	accessb.pressed.connect(func() -> void: _open_settings("access"))
	buttons.add_child(accessb)

	var extras := UiKit.button("Extras", false)
	extras.pressed.connect(_open_extras)
	buttons.add_child(extras)

	var creditsb := UiKit.button("Credits", false)
	creditsb.pressed.connect(_open_credits)
	buttons.add_child(creditsb)

	var quitb := UiKit.button("Exit", false)
	quitb.pressed.connect(_confirm_quit)
	buttons.add_child(quitb)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols.add_child(spacer)

	_toast = UiKit.label("", 14, ThemeService.palette.ink_soft)
	_toast.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_toast.anchor_top = 1.0
	_toast.anchor_bottom = 1.0
	_toast.offset_left = 40
	_toast.offset_top = -40
	_toast.offset_right = 640
	_toast.offset_bottom = -14
	root.add_child(_toast)


func _note(text: String) -> void:
	if _toast == null:
		return
	_toast.text = text
	_toast.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(3.0)
	t.tween_property(_toast, "modulate:a", 0.0, 0.6)


# ------------------------------------------------------------------- actions ---

func _on_continue() -> void:
	var slot := SaveService.most_recent_slot()
	if slot <= 0:
		_note("No readable save.")
		return
	var res := SaveService.load_game(slot)
	if not bool(res["ok"]):
		_note("Could not load slot %d: %s" % [slot, String(res["error"])])
		return
	SceneRouter.goto_world(slot)


func _open_settings(_mode: String) -> void:
	if _settings_overlay != null:
		return
	_settings_overlay = _make_overlay("Settings & Accessibility")
	var scroll := UiKit.scroll()
	scroll.custom_minimum_size = Vector2(0, 420)
	_overlay_body().add_child(scroll)
	var panel := SettingsPanel.new()
	panel.on_close = Callable(self, "_close_overlay")
	scroll.add_child(panel)


func _open_credits() -> void:
	if _settings_overlay != null:
		return
	_settings_overlay = _make_overlay("Credits")
	var v := _overlay_body()
	v.add_child(UiKit.body("ELARUNE: THE WORLDWEAVE", 20))
	v.add_child(UiKit.body("An original, offline, single-player fantasy adventure.\n\nDesign and direction: the owner of this project.\nImplementation: authored in GDScript for Godot 4.7.\n\nEvery 3D model, material, interface surface and sound in this build is generated in engine code at runtime. No third-party art, audio or font assets are shipped, and the game makes no network calls.\n\nAll names, places and creatures are original to this project.", 15, true))
	var close := UiKit.button("Close", true)
	close.pressed.connect(_close_overlay)
	v.add_child(close)


func _open_extras() -> void:
	if _settings_overlay != null:
		return
	_settings_overlay = _make_overlay("Extras")
	var v := _overlay_body()
	v.add_child(UiKit.body("Replay the prologue, or read the field notes collected so far.", 15, true))
	var replay := UiKit.button("Replay prologue", true)
	replay.pressed.connect(func() -> void:
		_finish_overlay()
		SceneRouter.goto_intro(true)
	)
	v.add_child(replay)
	var codex := UiKit.button("Codex (coming later)", false)
	codex.disabled = true
	v.add_child(codex)
	var close := UiKit.button("Close", false)
	close.pressed.connect(_close_overlay)
	v.add_child(close)


func _open_slots() -> void:
	if _slots_overlay != null:
		return
	_slots_overlay = _make_overlay("Load Journey", true)
	var v := _overlay_body()
	for s in SaveService.all_slots():
		var summary: Dictionary = s
		var row := UiKit.solid_panel(ThemeService.palette.surface_alt, 12, 10)
		var rv := UiKit.vbox(4)
		row.add_child(rv)
		var head := UiKit.hbox(10)
		rv.add_child(head)
		head.add_child(UiKit.label("Slot %d" % int(summary["slot"]), 17, ThemeService.palette.ink))
		if not bool(summary["valid"]):
			head.add_child(UiKit.label(String(summary["error"]) if bool(summary["exists"]) else "Empty", 13, ThemeService.palette.ink_soft))
			v.add_child(row)
			continue
		head.add_child(UiKit.label("%s · Level %d · Day %d" % [String(summary["name"]), int(summary["level"]), int(summary["day"])], 13, ThemeService.palette.ink_soft))
		var btns := UiKit.hbox(8)
		rv.add_child(btns)
		var loadb := UiKit.button("Load", true)
		loadb.custom_minimum_size = Vector2(0, 46)
		var slot_id := int(summary["slot"])
		loadb.pressed.connect(func() -> void:
			var res := SaveService.load_game(slot_id)
			if bool(res["ok"]):
				_finish_overlay()
				SceneRouter.goto_world(slot_id)
			else:
				_note("Load failed: %s" % String(res["error"]))
		)
		btns.add_child(loadb)
		if bool(summary["has_backup"]):
			var restore := UiKit.button("Recover backup", false)
			restore.custom_minimum_size = Vector2(0, 46)
			restore.pressed.connect(func() -> void:
				var res: Dictionary = SaveService.load_backup(slot_id)
				if bool(res["ok"]):
					_finish_overlay()
					SceneRouter.goto_world(slot_id)
				else:
					_note("Backup unreadable: %s" % String(res["error"]))
			)
			btns.add_child(restore)
		v.add_child(row)
	var close := UiKit.button("Back", false)
	close.pressed.connect(_close_overlay)
	v.add_child(close)


func _make_overlay(title_text: String, keep: bool = false) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.06, 0.62)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var card := UiKit.panel(22)
	card.custom_minimum_size = Vector2(560, 0)
	center.add_child(card)
	var v := UiKit.vbox(10)
	v.name = "Content"
	card.add_child(v)
	v.add_child(UiKit.label(title_text, 22, ThemeService.palette.ink))
	v.add_child(UiKit.divider())
	return root


func _overlay_body() -> VBoxContainer:
	var root := _settings_overlay if _settings_overlay != null else _slots_overlay
	if root == null:
		return UiKit.vbox(8)
	return root.find_child("Content", true, false) as VBoxContainer


func _close_overlay() -> void:
	_finish_overlay()
	_settings_overlay = null
	_slots_overlay = null


func _finish_overlay() -> void:
	if _settings_overlay != null:
		_settings_overlay.queue_free()
		_settings_overlay = null
	if _slots_overlay != null:
		_slots_overlay.queue_free()
		_slots_overlay = null


func _confirm_quit() -> void:
	if _settings_overlay != null:
		return
	_settings_overlay = _make_overlay("Leave ELARUNE?")
	var v := _overlay_body()
	v.add_child(UiKit.body("The journey is saved at the last checkpoint. Nothing in flight will be lost.", 15, true))
	var row := UiKit.hbox(10)
	v.add_child(row)
	var yes := UiKit.button("Exit game", true)
	yes.pressed.connect(func() -> void: SceneRouter.quit_app())
	row.add_child(yes)
	var no := UiKit.button("Stay", false)
	no.pressed.connect(_close_overlay)
	row.add_child(no)


func _on_back() -> void:
	if _settings_overlay != null or _slots_overlay != null:
		_close_overlay()
		return
	_confirm_quit()
