class_name HudLayer
extends CanvasLayer

## In-world HUD: objective, clock, prompts, toasts, dialogue, crafting and pause.
## Deliberately sparse — no permanent meters, because Step 1 has no health system.

signal pause_opened
signal pause_closed
signal dialogue_finished

var world: Node = null
var player: Wayfarer = null
var touch: TouchControls = null
var pause_menu: PauseMenu = null

var _root: Control
var _objective_label: Label
var _objective_step: Label
var _clock_label: Label
var _weather_label: Label
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _toast_box: VBoxContainer
var _pulse: PulseRing
var _modal_layer: Control
var _dialogue_panel: PanelContainer
var _dialogue_speaker: Label
var _dialogue_text: Label
var _dialogue_buttons: HBoxContainer
var _craft_panel: PanelContainer
var _craft_list: VBoxContainer

var _clock_timer: float = 0.0
var _modal_open: String = ""
var _dialogue_was_enabled: bool = true


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	GameState.toast_requested.connect(_on_toast)
	GameState.quest_changed.connect(_refresh_objective)
	GameState.inventory_changed.connect(_refresh_objective)
	ThemeService.theme_changed.connect(_on_theme_changed)
	_refresh_objective()


func bind_world(new_world: Node) -> void:
	world = new_world


func bind_player(new_player: Wayfarer) -> void:
	player = new_player
	if player == null:
		return
	player.interactable_changed.connect(_on_interactable_changed)
	player.camera_mode_changed.connect(_on_camera_mode_changed)
	_ensure_touch()


func _ensure_touch() -> void:
	if touch != null:
		return
	touch = TouchControls.new()
	touch.name = "TouchControls"
	_root.add_child(touch)
	touch.move_changed.connect(_on_move)
	touch.look_changed.connect(_on_look)
	touch.action.connect(_on_action)
	touch.set_compass_visible(GameState.get_flag(GameIds.FLAG_COMPASS_FOUND))
	if not GameState.get_flag(GameIds.FLAG_COMPASS_FOUND):
		touch.show_hint("Left thumb moves, right thumb looks. Walk to the lodge.", 7.0)


# --------------------------------------------------------------------- build ---

func _build() -> void:
	_root = Control.new()
	_root.name = "HudRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_pulse = PulseRing.new()
	_root.add_child(_pulse)

	var top := HBoxContainer.new()
	top.name = "TopBar"
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 22
	top.offset_top = 18
	top.offset_right = -22
	top.offset_bottom = 118
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 14)
	_root.add_child(top)

	var objective_card := UiKit.panel(14)
	objective_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	objective_card.custom_minimum_size = Vector2(0, 92)
	top.add_child(objective_card)

	var ov := UiKit.vbox(4)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_card.add_child(ov)
	_objective_label = UiKit.label("A Wayfarer's Lodge", 14, ThemeService.palette.accent)
	ov.add_child(_objective_label)
	_objective_step = UiKit.body("The lodge has been empty a season.", 17)
	_objective_step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ov.add_child(_objective_step)

	var clock_card := UiKit.panel(12)
	clock_card.custom_minimum_size = Vector2(168, 92)
	top.add_child(clock_card)
	var cv := UiKit.vbox(2)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_card.add_child(cv)
	_clock_label = UiKit.label("8:00 am", 22, ThemeService.palette.ink)
	cv.add_child(_clock_label)
	_weather_label = UiKit.label("Day 1 · Clear", 13, ThemeService.palette.ink_soft)
	cv.add_child(_weather_label)

	_toast_box = VBoxContainer.new()
	_toast_box.name = "Toasts"
	_toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_box.anchor_left = 0.5
	_toast_box.anchor_right = 0.5
	_toast_box.offset_left = -240
	_toast_box.offset_right = 240
	_toast_box.offset_top = 128
	_toast_box.offset_bottom = 300
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.add_theme_constant_override("separation", 8)
	_root.add_child(_toast_box)

	_prompt_panel = UiKit.panel(10)
	_prompt_panel.name = "Prompt"
	_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_panel.anchor_left = 0.5
	_prompt_panel.anchor_right = 0.5
	_prompt_panel.offset_left = -130
	_prompt_panel.offset_right = 130
	_prompt_panel.offset_top = -186
	_prompt_panel.offset_bottom = -130
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.visible = false
	_root.add_child(_prompt_panel)
	_prompt_label = UiKit.label("Use", 16, ThemeService.palette.ink)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_panel.add_child(_prompt_label)

	_modal_layer = Control.new()
	_modal_layer.name = "Modals"
	_modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_modal_layer)

	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	pause_menu.visible = false
	_root.add_child(pause_menu)
	pause_menu.closed.connect(_on_pause_closed)
	pause_menu.save_requested.connect(_on_save_requested)
	pause_menu.menu_requested.connect(_on_menu_requested)


# --------------------------------------------------------------------- clock ---

func _process(delta: float) -> void:
	_clock_timer -= delta
	if _clock_timer <= 0.0:
		_clock_timer = 0.4
		_refresh_clock()


func _refresh_clock() -> void:
	if _clock_label == null:
		return
	_clock_label.text = GameState.clock_text()
	var weather := "Clear"
	if world != null and world.has_method("weather_name"):
		weather = String(world.call("weather_name"))
	var fps := ""
	if bool(ThemeService.get_setting("show_fps")):
		fps = " · %d fps" % Engine.get_frames_per_second()
	_weather_label.text = "%s · %s%s" % [GameState.day_text(), weather, fps]


func _refresh_objective() -> void:
	if _objective_step == null:
		return
	var quest_id := GameState.active_quest()
	if quest_id.is_empty():
		_objective_label.text = "HEARTHVALE"
		_objective_step.text = "No request in hand. Walk the valley."
		return
	var q := GameData.get_quest(quest_id)
	if q == null:
		return
	var step := clampi(GameState.quest_step(quest_id), 0, maxi(q.steps.size() - 1, 0))
	_objective_label.text = q.title.to_upper()
	if q.steps.size() > 0:
		_objective_step.text = "%d/%d · %s" % [step + 1, q.steps.size(), q.steps[step]]


# -------------------------------------------------------------------- toasts ---

func _on_toast(text: String, tone: String) -> void:
	toast(text, tone)


func toast(text: String, tone: String = "info") -> void:
	if _toast_box == null:
		return
	while _toast_box.get_child_count() >= 3:
		var oldest := _toast_box.get_child(0)
		_toast_box.remove_child(oldest)
		oldest.queue_free()
	var p := ThemeService.palette
	var tint: Color = p.surface
	match tone:
		"success":
			tint = p.accent_soft
		"warning":
			tint = Color(p.highlight, 0.92)
		_:
			tint = p.surface
	var card := UiKit.solid_panel(tint, 10, 10)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiKit.body(text, 15)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(l)
	_toast_box.add_child(card)
	card.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(card, "modulate:a", 1.0, ThemeService.dur(0.18))
	t.tween_interval(3.4)
	t.tween_property(card, "modulate:a", 0.0, ThemeService.dur(0.5))
	t.tween_callback(func() -> void:
		if is_instance_valid(card):
			card.queue_free()
	)


# -------------------------------------------------------------------- prompts ---

func _on_interactable_changed(available: bool, verb: String) -> void:
	if _prompt_panel == null:
		return
	_prompt_panel.visible = available
	if available:
		_prompt_label.text = verb if verb.length() > 0 else "Use"
	if touch != null:
		touch.set_interact_available(available, verb)


func _on_camera_mode_changed(first_person: bool) -> void:
	if touch != null:
		touch.set_camera_label(first_person)


func _on_move(value: Vector2) -> void:
	if player != null:
		player.set_touch_move(value)


func _on_look(relative: Vector2) -> void:
	if player != null and _modal_open.is_empty():
		player.look(relative)


func _on_action(action_name: String) -> void:
	if player == null:
		return
	match action_name:
		"jump":
			player.queue_jump()
		"sprint_toggle":
			player.set_sprint(touch.is_sprinting() if touch != null else false)
		"interact":
			player.interact()
		"camera_toggle":
			player.toggle_camera()
		"compass":
			_pulse_compass()
		"pause":
			open_pause()
		"journal":
			open_pause("journal")


func _pulse_compass() -> void:
	if not GameState.get_flag(GameIds.FLAG_COMPASS_FOUND):
		toast("You have no compass yet.", "warning")
		return
	if world == null or not world.has_method("compass_target"):
		return
	var target: Vector3 = world.call("compass_target")
	if player == null:
		return
	var dir := target - player.global_position
	AudioService.play_ui("chime")
	var cam := player.camera.active_camera() if player.camera != null else null
	_pulse.pulse(dir, cam)
	var dist := int(dir.length())
	var cam_yaw := player.camera.yaw if player.camera != null else 0.0
	toast("The compass leans %s — %d paces." % [_bearing_word(dir, cam_yaw), dist], "info")


func _bearing_word(dir: Vector3, camera_yaw: float) -> String:
	var local := Basis(Vector3.UP, -camera_yaw) * dir
	var angle := atan2(local.x, -local.z)
	if absf(angle) < PI * 0.25:
		return "ahead"
	if absf(angle) > PI * 0.75:
		return "behind"
	return "to your right" if angle > 0.0 else "to your left"


# ------------------------------------------------------------------- dialogue ---

func show_dialogue(speaker: String, text: String, options: Array = []) -> void:
	if _dialogue_panel != null:
		_dialogue_panel.queue_free()
	_modal_open = "dialogue"
	if player != null:
		_dialogue_was_enabled = player.input_enabled
		player.input_enabled = false
	if touch != null:
		touch.set_controls_hidden(true)
	var scrim := ColorRect.new()
	scrim.color = Color(0, 0, 0, 0.28)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(scrim)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP

	_dialogue_panel = UiKit.panel(20)
	_dialogue_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dialogue_panel.anchor_left = 0.5
	_dialogue_panel.anchor_right = 0.5
	_dialogue_panel.offset_left = -320
	_dialogue_panel.offset_right = 320
	_dialogue_panel.offset_top = -300
	_dialogue_panel.offset_bottom = -40
	_modal_layer.add_child(_dialogue_panel)

	var v := UiKit.vbox(10)
	_dialogue_panel.add_child(v)
	_dialogue_speaker = UiKit.label(speaker, 15, ThemeService.palette.accent)
	v.add_child(_dialogue_speaker)
	_dialogue_text = UiKit.body(text, 18)
	_dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_text.custom_minimum_size = Vector2(0, 90)
	v.add_child(_dialogue_text)
	_dialogue_buttons = UiKit.hbox(8)
	v.add_child(_dialogue_buttons)

	if options.is_empty():
		var close := UiKit.button("Goodbye", true)
		close.pressed.connect(_close_dialogue)
		_dialogue_buttons.add_child(close)
	else:
		for option in options:
			var opt: Dictionary = option
			var b := UiKit.button(String(opt.get("text", "...")), bool(opt.get("primary", false)))
			var cb: Callable = opt.get("callback", Callable())
			b.pressed.connect(func() -> void:
				if cb.is_valid():
					cb.call()
				else:
					_close_dialogue()
			)
			_dialogue_buttons.add_child(b)
	AudioService.play_ui("paper")


func _close_dialogue() -> void:
	_modal_open = ""
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in _modal_layer.get_children():
		child.queue_free()
	_dialogue_panel = null
	if player != null:
		player.input_enabled = _dialogue_was_enabled
	if touch != null and _modal_open.is_empty():
		touch.set_controls_hidden(false)
	dialogue_finished.emit()


# ------------------------------------------------------------------ crafting ---

func open_crafting() -> void:
	if _modal_open == "crafting":
		return
	_close_dialogue()
	_modal_open = "crafting"
	if touch != null:
		touch.set_controls_hidden(true)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var scrim := ColorRect.new()
	scrim.color = Color(0, 0, 0, 0.35)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(scrim)

	_craft_panel = UiKit.panel(22)
	_craft_panel.set_anchors_preset(Control.PRESET_CENTER)
	_craft_panel.anchor_left = 0.5
	_craft_panel.anchor_right = 0.5
	_craft_panel.anchor_top = 0.5
	_craft_panel.anchor_bottom = 0.5
	_craft_panel.offset_left = -320
	_craft_panel.offset_right = 320
	_craft_panel.offset_top = -250
	_craft_panel.offset_bottom = 250
	_modal_layer.add_child(_craft_panel)

	var v := UiKit.vbox(10)
	_craft_panel.add_child(v)
	v.add_child(UiKit.label("The Lodge Workbench", 20, ThemeService.palette.ink))
	v.add_child(UiKit.body("Three greenwood branches become a plank bundle. Reed, resin and a haft become light.", 14, true))
	v.add_child(UiKit.divider())
	var scroll := UiKit.scroll()
	scroll.custom_minimum_size = Vector2(0, 280)
	v.add_child(scroll)
	_craft_list = UiKit.vbox(10)
	scroll.add_child(_craft_list)
	var close := UiKit.button("Step away", false)
	close.pressed.connect(_close_crafting)
	v.add_child(close)
	_refresh_crafting()


func _refresh_crafting() -> void:
	if _craft_list == null:
		return
	UiKit.clear(_craft_list)
	for recipe in GameData.recipes:
		var r: Dictionary = recipe
		var row := UiKit.solid_panel(ThemeService.palette.surface_alt, 12, 10)
		var rv := UiKit.vbox(6)
		row.add_child(rv)
		var head := UiKit.hbox(8)
		rv.add_child(head)
		head.add_child(UiKit.label(String(r.get("name", "Recipe")), 17, ThemeService.palette.ink))
		var cost_text := ""
		var inputs: Dictionary = r.get("inputs", {})
		for id in inputs.keys():
			cost_text += "%s x%d  " % [GameData.item_name(String(id)), int(inputs[id])]
		rv.add_child(UiKit.label(cost_text.strip_edges(), 13, ThemeService.palette.ink_soft))
		var b := UiKit.button("Craft", true)
		b.custom_minimum_size = Vector2(0, 46)
		b.disabled = not GameState.has_items(inputs)
		b.pressed.connect(func() -> void: _craft(r))
		rv.add_child(b)
		_craft_list.add_child(row)


func _craft(r: Dictionary) -> void:
	var inputs: Dictionary = r.get("inputs", {})
	if not GameState.consume_items(inputs):
		AudioService.play_ui("deny")
		return
	GameState.add_item(String(r.get("output", "")), int(r.get("count", 1)))
	GameState.add_xp(int(r.get("xp", 0)))
	AudioService.play_sfx("craft")
	toast("Crafted %s" % String(r.get("name", "item")), "success")
	if String(r.get("output", "")) == GameIds.ITEM_PLANKS:
		if GameState.quest_step(GameIds.QUEST_BELL) == 2:
			GameState.advance_quest(GameIds.QUEST_BELL, 3)
	_refresh_crafting()
	_refresh_objective()


func _close_crafting() -> void:
	_modal_open = ""
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in _modal_layer.get_children():
		child.queue_free()
	_craft_panel = null
	if touch != null:
		touch.set_controls_hidden(false)


# ---------------------------------------------------------------- pause menu ---

func open_pause(initial_tab: String = "journal") -> void:
	if _modal_open == "crafting":
		_close_crafting()
	_close_dialogue()
	if pause_menu == null:
		return
	pause_menu.open(initial_tab)
	_modal_open = "pause"
	if touch != null:
		touch.set_controls_hidden(true)
	pause_opened.emit()


func _on_pause_closed() -> void:
	_modal_open = ""
	if touch != null:
		touch.set_controls_hidden(false)
	pause_closed.emit()


func _on_save_requested(slot: int) -> void:
	SaveService.save_game(slot)


func _on_menu_requested() -> void:
	if touch != null:
		touch.set_controls_hidden(true)
	SceneRouter.goto_menu()


func _on_theme_changed() -> void:
	ThemeService.apply_theme(_root)
	if pause_menu != null and pause_menu.visible:
		pause_menu.refresh_palette()


func is_modal_open() -> bool:
	return not _modal_open.is_empty()
