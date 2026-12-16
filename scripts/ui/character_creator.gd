extends Node3D

## New Journey — profile and appearance.
##
## The preview is a live SubViewport with the real WayfarerBody, so what you pick
## is what walks into Hearthvale. Male and female are cosmetic presentation only:
## no stat, quest or reward difference exists anywhere in the code.

var _preview_body: WayfarerBody
var _viewport: SubViewport
var _preview_pivot: Node3D
var _ui: CanvasLayer
var _name_field: LineEdit
var _error_label: Label
var _presentation: String = GameIds.PRESENTATION_FEMALE
var _appearance: Dictionary = {"skin": 2, "hair": 1, "hair_color": 2, "cloth": 0, "mark": 0, "frame": 1}
var _preview_time: float = 0.0


func _ready() -> void:
	_appearance = GameState.appearance.duplicate(true)
	_appearance["frame"] = 1
	_presentation = GameState.presentation if GameState.presentation in ["male", "female"] else "female"
	_appearance["frame"] = 1 if _presentation == GameIds.PRESENTATION_FEMALE else 0
	_build_preview()
	_build_ui()
	SceneRouter.register_back_handler(func() -> void: SceneRouter.goto_menu())


# ------------------------------------------------------------------ preview ---

func _build_preview() -> void:
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(deg_to_rad(-38.0), deg_to_rad(38.0), 0.0)
	light.light_color = Color(1.0, 0.94, 0.86)
	light.light_energy = 1.15
	light.shadow_enabled = false
	add_child(light)

	var fill := OmniLight3D.new()
	fill.position = Vector3(-2.0, 1.8, 2.2)
	fill.light_color = Color(0.72, 0.82, 1.0)
	fill.light_energy = 1.1
	fill.omni_range = 6.0
	add_child(fill)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.09, 0.11, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.60, 0.70)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)


func _build_viewport(parent: Control) -> void:
	var container := SubViewportContainer.new()
	container.name = "PreviewContainer"
	container.stretch = true
	container.custom_minimum_size = Vector2(360, 460)
	container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(container)

	_viewport = SubViewport.new()
	_viewport.name = "PreviewViewport"
	_viewport.size = Vector2i(360, 460)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.own_world_3d = false
	container.add_child(_viewport)

	_preview_pivot = Node3D.new()
	_preview_pivot.name = "Pivot"
	_preview_pivot.position = Vector3(0, 0, 0)
	_viewport.add_child(_preview_pivot)

	var floor_mesh := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.9
	disc.bottom_radius = 0.9
	disc.height = 0.06
	floor_mesh.mesh = disc
	floor_mesh.material_override = WorldMaterials.flat(Color(0.30, 0.32, 0.34), 0.9)
	floor_mesh.position = Vector3(0, -0.02, 0)
	_preview_pivot.add_child(floor_mesh)

	var rim := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.88
	ring.outer_radius = 0.95
	rim.mesh = ring
	rim.material_override = WorldMaterials.flat(Color(0.62, 0.52, 0.34), 0.6)
	_preview_pivot.add_child(rim)

	_preview_body = WayfarerBody.new()
	_preview_body.name = "PreviewBody"
	_preview_pivot.add_child(_preview_body)
	_preview_body.configure(_appearance)

	var cam := Camera3D.new()
	cam.position = Vector3(0.9, 1.35, 2.5)
	cam.fov = 40.0
	cam.look_at(Vector3(0, 1.0, 0), Vector3.UP)
	_viewport.add_child(cam)
	cam.current = true


func _process(delta: float) -> void:
	_preview_time += delta
	if _preview_pivot != null:
		_preview_pivot.rotation.y = sin(_preview_time * 0.35) * 0.6 + 0.35
	if _preview_body != null:
		_preview_body.animate(delta, 0.0, true, 0.0)


# ----------------------------------------------------------------------- ui ---

func _build_ui() -> void:
	if _ui != null:
		_ui.queue_free()
		_ui = null
	_preview_body = null
	_preview_pivot = null
	_viewport = null
	_ui = CanvasLayer.new()
	_ui.layer = 5
	add_child(_ui)

	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.08, 0.10)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 24)
	_ui.add_child(margin)

	var cols := UiKit.hbox(26)
	margin.add_child(cols)

	# ---- left: the form ----
	var scroll := UiKit.scroll()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cols.add_child(scroll)

	var form := UiKit.vbox(10)
	form.custom_minimum_size = Vector2(420, 0)
	scroll.add_child(form)

	form.add_child(UiKit.label("A New Journey", 30, ThemeService.palette.ink))
	form.add_child(UiKit.body("One Wayfarer, one valley. Neither presentation changes the rules, the story or the rewards — only the silhouette.", 14, true))
	form.add_child(UiKit.spacer(6))

	form.add_child(UiKit.eyebrow("Name"))
	_name_field = UiKit.field("What should the valley call you?", 20)
	_name_field.text = GameState.display_name if GameState.has_profile else ""
	form.add_child(_name_field)
	_error_label = UiKit.label("", 13, ThemeService.palette.highlight)
	form.add_child(_error_label)

	form.add_child(UiKit.spacer(6))
	form.add_child(UiKit.eyebrow("Presentation"))
	var pres_row := UiKit.hbox(8)
	form.add_child(pres_row)
	for option in [["Female", GameIds.PRESENTATION_FEMALE], ["Male", GameIds.PRESENTATION_MALE]]:
		var b := UiKit.button(String(option[0]), _presentation == String(option[1]))
		b.custom_minimum_size = Vector2(150, 52)
		var value := String(option[1])
		b.pressed.connect(func() -> void:
			_presentation = value
			_appearance["frame"] = 1 if value == GameIds.PRESENTATION_FEMALE else 0
			_preview_body.configure(_appearance)
			_build_ui()
		)
		pres_row.add_child(b)

	form.add_child(UiKit.spacer(4))
	form.add_child(UiKit.eyebrow("Appearance"))
	form.add_child(_cycle_row("Skin tone", "skin", 1, 4))
	form.add_child(_cycle_row("Hair", "hair", 0, 3))
	form.add_child(_cycle_row("Hair colour", "hair_color", 0, 4))
	form.add_child(_cycle_row("Cloth", "cloth", 0, 4))

	form.add_child(UiKit.spacer(4))
	form.add_child(UiKit.eyebrow("Interface theme"))
	var pal_row := UiKit.hbox(6)
	form.add_child(pal_row)
	for pal in PaletteLibrary.all():
		var pb := UiKit.button(pal.display_name, pal.id == String(ThemeService.get_setting("palette_id")))
		pb.custom_minimum_size = Vector2(0, 46)
		pb.add_theme_font_size_override("font_size", 12)
		var pid: String = pal.id
		pb.pressed.connect(func() -> void:
			ThemeService.set_setting("palette_id", pid)
			_build_ui()
		)
		pal_row.add_child(pb)

	form.add_child(UiKit.spacer(10))
	var actions := UiKit.hbox(10)
	form.add_child(actions)
	var begin := UiKit.button("Begin the journey", true)
	begin.custom_minimum_size = Vector2(240, 58)
	begin.pressed.connect(_begin)
	actions.add_child(begin)
	var back := UiKit.button("Back", false)
	back.custom_minimum_size = Vector2(120, 58)
	back.pressed.connect(func() -> void: SceneRouter.goto_menu())
	actions.add_child(back)

	# ---- right: the preview ----
	var right := UiKit.vbox(8)
	right.custom_minimum_size = Vector2(380, 0)
	cols.add_child(right)
	right.add_child(UiKit.eyebrow("Preview"))
	_build_viewport(right)
	right.add_child(UiKit.body("The body is built from boxes and lit like a stage prop — the same model you will control in Hearthvale.", 12, true))


func _cycle_row(label_text: String, key: String, min_value: int, max_value: int) -> Control:
	var row := UiKit.hbox(10)
	var l := UiKit.label(label_text, 15)
	l.custom_minimum_size = Vector2(130, 44)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var value := clampi(int(_appearance.get(key, min_value)), min_value, max_value - 1)
	var value_label := UiKit.label("Option %d" % (value + 1), 14, ThemeService.palette.ink)
	row.add_child(value_label)
	var prev := UiKit.icon_button("<", "Previous")
	prev.custom_minimum_size = Vector2(48, 44)
	prev.pressed.connect(func() -> void:
		_appearance[key] = posmod(int(_appearance.get(key, min_value)) - 1, max_value - min_value) + min_value
		_preview_body.configure(_appearance)
		_build_ui()
	)
	row.add_child(prev)
	var nxt := UiKit.icon_button(">", "Next")
	nxt.custom_minimum_size = Vector2(48, 44)
	nxt.pressed.connect(func() -> void:
		_appearance[key] = posmod(int(_appearance.get(key, min_value)) + 1, max_value - min_value) + min_value
		_preview_body.configure(_appearance)
		_build_ui()
	)
	row.add_child(nxt)
	return row


func _begin() -> void:
	var raw := _name_field.text if _name_field != null else ""
	var problem := GameState.name_error(raw)
	if not problem.is_empty():
		_error_label.text = problem
		AudioService.play_ui("deny")
		return
	_error_label.text = ""
	var clean := GameState.sanitise_name(raw)
	GameState.appearance = _appearance.duplicate(true)
	GameState.start_new_journey(clean, _presentation)
	GameState.appearance = _appearance.duplicate(true)
	GameState.intro_seen = true
	GameState.set_checkpoint(Vector3(-8.0, 0.4, -1.0), 0.0)

	# Never overwrite an existing slot with a new journey.
	var target_slot := 1
	for i in range(1, GameIds.SAVE_SLOT_COUNT + 1):
		if not bool(SaveService.slot_summary(i)["exists"]):
			target_slot = i
			break
	var save := SaveService.save_game(target_slot)
	if not bool(save["ok"]):
		_error_label.text = String(save["error"])
		return
	AudioService.play_ui("confirm")
	SceneRouter.goto_world(target_slot)
