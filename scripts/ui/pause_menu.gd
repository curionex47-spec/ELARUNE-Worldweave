class_name PauseMenu
extends Control

## The pause surface: journal, satchel, character, settings, and safe exits.
## Nothing here can lose progress with a single tap: returning to the menu asks first.

signal closed
signal save_requested(slot: int)
signal menu_requested

const TABS := ["journal", "satchel", "wayfarer", "settings"]

var _current_tab: String = "journal"
var _tab_buttons: Dictionary = {}
var _content: VBoxContainer
var _body: VBoxContainer
var _confirm_row: HBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_shell()


func _build_shell() -> void:
	for c in get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.05, 0.06, 0.62)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	var frame := UiKit.panel(18)
	margin.add_child(frame)

	var cols := UiKit.hbox(18)
	frame.add_child(cols)

	# Left rail.
	var rail := UiKit.vbox(8)
	rail.custom_minimum_size = Vector2(212, 0)
	cols.add_child(rail)
	rail.add_child(UiKit.eyebrow("Paused"))
	rail.add_child(UiKit.label("ELARUNE", 26, ThemeService.palette.ink))
	rail.add_child(UiKit.spacer(8))
	for tab in TABS:
		var b := UiKit.button(_tab_title(tab), false)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(200, 50)
		b.pressed.connect(func() -> void: show_tab(tab))
		rail.add_child(b)
		_tab_buttons[tab] = b
	rail.add_child(UiKit.spacer(12))
	var resume := UiKit.button("Resume", true)
	resume.pressed.connect(close)
	rail.add_child(resume)

	# Content.
	_content = UiKit.vbox(12)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(_content)

	var header := UiKit.hbox(10)
	_content.add_child(header)
	var title := UiKit.label("Journal", 22, ThemeService.palette.ink)
	title.name = "TabTitle"
	header.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var close_btn := UiKit.icon_button("X", "Close")
	close_btn.pressed.connect(close)
	header.add_child(close_btn)

	_content.add_child(UiKit.divider())
	var scroll := UiKit.scroll()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(scroll)
	_body = UiKit.vbox(10)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)


func _tab_title(tab: String) -> String:
	match tab:
		"journal":
			return "Journal"
		"satchel":
			return "Satchel"
		"wayfarer":
			return "Wayfarer"
		_:
			return "Settings"


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible:
		close()


# ---------------------------------------------------------------------- state ---

func open(initial_tab: String = "journal") -> void:
	visible = true
	ThemeService.apply_theme(self)
	get_tree().paused = true
	show_tab(initial_tab if initial_tab in TABS else "journal")
	AudioService.play_ui("paper")
	SceneRouter.register_back_handler(close)


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	SceneRouter.register_back_handler(Callable())
	AudioService.play_ui("click")
	closed.emit()


func refresh_palette() -> void:
	_build_shell()
	ThemeService.apply_theme(self)
	show_tab(_current_tab)


func show_tab(tab: String) -> void:
	_current_tab = tab
	var title: Label = find_child("TabTitle", true, false) as Label
	if title != null:
		title.text = _tab_title(tab)
	UiKit.clear(_body)
	match tab:
		"journal":
			_build_journal()
		"satchel":
			_build_satchel()
		"wayfarer":
			_build_wayfarer()
		"settings":
			_build_settings()


# -------------------------------------------------------------------- journal ---

func _build_journal() -> void:
	var quest_id := GameState.active_quest()
	if quest_id.is_empty():
		_body.add_child(UiKit.body("No request in hand. The valley is yours to walk.", 16, true))
	else:
		var q := GameData.get_quest(quest_id)
		if q != null:
			_body.add_child(UiKit.label(q.title, 19, ThemeService.palette.accent))
			_body.add_child(UiKit.body(q.summary, 15, true))
			_body.add_child(UiKit.spacer(4))
			var step := GameState.quest_step(quest_id)
			for i in q.steps.size():
				var done := i < step
				var current := i == step
				var mark := "✓ " if done else ("→ " if current else "· ")
				var color := ThemeService.palette.ink_soft
				if done:
					color = ThemeService.palette.accent
				elif current:
					color = ThemeService.palette.ink
				_body.add_child(UiKit.label(mark + q.steps[i], 15 if current else 14, color))
			_body.add_child(UiKit.spacer(8))
			var reward := UiKit.label("Reward: %d xp" % q.reward_xp, 13, ThemeService.palette.ink_soft)
			_body.add_child(reward)

	_body.add_child(UiKit.divider())
	_body.add_child(UiKit.eyebrow("Field notes"))
	if GameState.journal.is_empty():
		_body.add_child(UiKit.body("Nothing written yet.", 14, true))
	else:
		for note in GameState.journal:
			_body.add_child(UiKit.body("— " + String(note), 14, true))

	_body.add_child(UiKit.divider())
	_body.add_child(UiKit.eyebrow("Places found"))
	if GameState.discovered.is_empty():
		_body.add_child(UiKit.body("No landmarks recorded.", 14, true))
	else:
		for id in GameState.discovered.keys():
			var poi := GameData.get_poi(String(id))
			if poi != null:
				_body.add_child(UiKit.label("%s — %s" % [poi.display_name, poi.kind], 14, ThemeService.palette.ink))


# -------------------------------------------------------------------- satchel ---

func _build_satchel() -> void:
	if GameState.inventory.is_empty():
		_body.add_child(UiKit.body("The satchel is empty. Greenwood, fern and stone are all within a short walk.", 15, true))
		return
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_body.add_child(grid)
	for id in GameState.inventory.keys():
		var item := GameData.get_item(String(id))
		if item == null:
			continue
		var card := UiKit.solid_panel(ThemeService.palette.surface_alt, 10, 10)
		var row := UiKit.hbox(10)
		card.add_child(row)
		var icon := ItemIcon.new()
		icon.setup(item.icon_shape, item.icon_color)
		icon.custom_minimum_size = Vector2(44, 44)
		row.add_child(icon)
		var v := UiKit.vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		v.add_child(UiKit.label(item.display_name, 15, ThemeService.palette.ink))
		v.add_child(UiKit.label("x%d" % GameState.count_item(String(id)), 13, ThemeService.palette.ink_soft))
		grid.add_child(card)

	_body.add_child(UiKit.spacer(10))
	_body.add_child(UiKit.body("Hand-drawn reference: gather three greenwood at the Millrace and craft a plank bundle at the lodge bench.", 13, true))


# ------------------------------------------------------------------- wayfarer ---

func _build_wayfarer() -> void:
	_body.add_child(UiKit.label(GameState.display_name, 24, ThemeService.palette.ink))
	_body.add_child(UiKit.label("Presentation: %s · cosmetic only" % GameState.presentation.capitalize(), 13, ThemeService.palette.ink_soft))
	_body.add_child(UiKit.spacer(6))
	var prog := GameState.xp_progress()
	var row := UiKit.hbox(10)
	row.add_child(UiKit.label("Level %d" % int(prog["level"]), 17, ThemeService.palette.ink))
	row.add_child(UiKit.progress_ratio(float(prog["ratio"])))
	_body.add_child(row)
	_body.add_child(UiKit.label("%d / %d xp to level %d" % [int(prog["into"]), int(prog["span"]), int(prog["next_level"])], 12, ThemeService.palette.ink_soft))

	_body.add_child(UiKit.divider())
	_body.add_child(UiKit.eyebrow("Resonances"))
	for id in GameData.resonances.keys():
		var r := GameData.get_resonance(String(id))
		if r == null:
			continue
		var chip_row := UiKit.hbox(10)
		var swatch := ColorRect.new()
		swatch.color = r.color
		swatch.custom_minimum_size = Vector2(14, 14)
		chip_row.add_child(swatch)
		var status := "" if r.unlocked_in_step1 else "  ·  locked"
		chip_row.add_child(UiKit.label(r.display_name + status, 15,
			ThemeService.palette.ink if r.unlocked_in_step1 else ThemeService.palette.ink_soft))
		_body.add_child(chip_row)
		_body.add_child(UiKit.body(r.blurb, 13, true))

	_body.add_child(UiKit.divider())
	_body.add_child(UiKit.eyebrow("Interface theme"))
	var pal_row := UiKit.hbox(8)
	for pal in PaletteLibrary.all():
		var b := UiKit.button(pal.display_name, pal.id == String(ThemeService.get_setting("palette_id")))
		b.custom_minimum_size = Vector2(0, 48)
		b.add_theme_font_size_override("font_size", ThemeService.scaled_font(13))
		var pid: String = pal.id
		b.pressed.connect(func() -> void:
			ThemeService.set_setting("palette_id", pid)
			refresh_palette()
		)
		pal_row.add_child(b)
	_body.add_child(pal_row)

	_body.add_child(UiKit.divider())
	_body.add_child(UiKit.eyebrow("Save & leave"))
	var save_row := UiKit.hbox(8)
	for slot in range(1, GameIds.SAVE_SLOT_COUNT + 1):
		var summary := SaveService.slot_summary(slot)
		var label := "Save · %d" % slot
		if bool(summary["valid"]):
			label = "Overwrite %d" % slot
		var sb := UiKit.button(label, false)
		sb.custom_minimum_size = Vector2(0, 48)
		sb.add_theme_font_size_override("font_size", ThemeService.scaled_font(14))
		var slot_id := slot
		sb.pressed.connect(func() -> void: save_requested.emit(slot_id))
		save_row.add_child(sb)
	_body.add_child(save_row)

	_confirm_row = UiKit.hbox(8)
	_body.add_child(_confirm_row)
	var leave := UiKit.button("Return to Main Menu", false)
	leave.custom_minimum_size = Vector2(0, 48)
	leave.pressed.connect(_ask_leave)
	_confirm_row.add_child(leave)


func _ask_leave() -> void:
	UiKit.clear(_confirm_row)
	_confirm_row.add_child(UiKit.label("Save first? Unsaved progress since the last checkpoint will be lost.", 14, ThemeService.palette.ink))
	var save := UiKit.button("Save & leave", true)
	save.pressed.connect(func() -> void:
		SaveService.save_game(1)
		get_tree().paused = false
		menu_requested.emit()
	)
	_confirm_row.add_child(save)
	var go := UiKit.button("Leave", false)
	go.pressed.connect(func() -> void:
		get_tree().paused = false
		menu_requested.emit()
	)
	_confirm_row.add_child(go)
	var cancel := UiKit.button("Stay", false)
	cancel.pressed.connect(func() -> void: show_tab("wayfarer"))
	_confirm_row.add_child(cancel)


# ------------------------------------------------------------------- settings ---

func _build_settings() -> void:
	var panel := SettingsPanel.new()
	panel.on_close = Callable()
	_body.add_child(panel)
