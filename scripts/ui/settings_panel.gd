class_name SettingsPanel
extends VBoxContainer

## Shared Settings / Accessibility surface. Used by the pause menu and the main
## menu, so a player can always change their theme, text size and motion comfort.

var on_close: Callable = Callable()


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build()


func _clear_all() -> void:
	for child in get_children():
		child.queue_free()


func _rebuild() -> void:
	_clear_all()
	await get_tree().process_frame
	_build()


func _build() -> void:
	add_child(UiKit.eyebrow("Reading & comfort"))
	add_child(_toggle_row("Large text", "text_scale", 1.0, 1.28))
	add_child(_flag_row("High contrast", "high_contrast"))
	add_child(_flag_row("Reduce motion", "reduce_motion"))
	add_child(_flag_row("Subtitles", "subtitles"))

	add_child(UiKit.divider())
	add_child(UiKit.eyebrow("Interface theme"))
	var pal_row := UiKit.hbox(8)
	for pal in PaletteLibrary.all():
		var b := UiKit.button(pal.display_name, pal.id == String(ThemeService.get_setting("palette_id")))
		b.custom_minimum_size = Vector2(0, 50)
		b.add_theme_font_size_override("font_size", ThemeService.scaled_font(13))
		var pid: String = pal.id
		b.pressed.connect(func() -> void:
			ThemeService.set_setting("palette_id", pid)
			_rebuild()
		)
		pal_row.add_child(b)
	add_child(pal_row)

	add_child(UiKit.divider())
	add_child(UiKit.eyebrow("Audio"))
	add_child(_flag_row("Mute everything", "muted"))
	add_child(_slider_row("Music", "music"))
	add_child(_slider_row("Ambience", "ambience"))
	add_child(_slider_row("Effects", "sfx"))
	add_child(_slider_row("Interface", "ui"))

	add_child(UiKit.divider())
	add_child(UiKit.eyebrow("Camera"))
	add_child(_slider_row("Sensitivity", "camera_sensitivity", 0.4, 2.4, 0.05))
	add_child(_flag_row("Invert vertical look", "invert_look"))
	add_child(_flag_row("Start in first person", "first_person"))

	add_child(UiKit.divider())
	add_child(UiKit.eyebrow("Performance"))
	add_child(_quality_row())
	add_child(_flag_row("Show frame rate", "show_fps"))
	add_child(UiKit.body("Low quality shortens draw distance effects and caps the frame rate at 30 for cooler phones.", 12, true))

	if on_close.is_valid():
		var close := UiKit.button("Done", true)
		close.pressed.connect(func() -> void: on_close.call())
		add_child(close)


func _toggle_row(label_text: String, key: String, off_value: float, on_value: float) -> Control:
	var row := UiKit.hbox(10)
	var l := UiKit.label(label_text, 16)
	l.custom_minimum_size = Vector2(150, 44)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = float(ThemeService.get_setting(key)) > off_value
	b.text = "Large" if b.button_pressed else "Standard"
	b.custom_minimum_size = Vector2(130, 44)
	b.add_theme_font_size_override("font_size", ThemeService.scaled_font(15))
	b.toggled.connect(func(on: bool) -> void:
		b.text = "Large" if on else "Standard"
		ThemeService.set_setting(key, on_value if on else off_value)
		AudioService.play_ui("click")
	)
	row.add_child(b)
	return row


func _flag_row(label_text: String, key: String) -> Control:
	var row := UiKit.hbox(10)
	var l := UiKit.label(label_text, 16)
	l.custom_minimum_size = Vector2(150, 44)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = bool(ThemeService.get_setting(key))
	b.text = "On" if b.button_pressed else "Off"
	b.custom_minimum_size = Vector2(130, 44)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_size_override("font_size", ThemeService.scaled_font(15))
	b.toggled.connect(func(on: bool) -> void:
		b.text = "On" if on else "Off"
		ThemeService.set_setting(key, on)
		AudioService.play_ui("click")
		AudioService.refresh_volumes()
	)
	row.add_child(b)
	return row


func _slider_row(label_text: String, key: String, min_value: float = 0.0, max_value: float = 1.0, step: float = 0.05) -> Control:
	var row := UiKit.vbox(2)
	var head := UiKit.hbox(8)
	head.add_child(UiKit.label(label_text, 16))
	var value_label := UiKit.label("", 13, ThemeService.palette.ink_soft)
	head.add_child(value_label)
	row.add_child(head)
	var s := UiKit.slider(min_value, max_value, step, float(ThemeService.get_setting(key)))
	value_label.text = _fmt(float(ThemeService.get_setting(key)), max_value)
	s.value_changed.connect(func(v: float) -> void:
		value_label.text = _fmt(v, max_value)
		ThemeService.set_setting(key, v)
		AudioService.refresh_volumes()
		if key == "camera_sensitivity":
			for node in get_tree().get_nodes_in_group("player"):
				if node.has_method("look"):
					pass
	)
	row.add_child(s)
	return row


func _fmt(v: float, max_value: float) -> String:
	if max_value <= 1.5:
		return "%d%%" % int(round(v * 100.0))
	return "%.2f" % v


func _quality_row() -> Control:
	var row := UiKit.hbox(10)
	row.add_child(UiKit.label("Quality", 16))
	var current := String(ThemeService.get_setting("quality"))
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = current == "low"
	b.text = "Low (cooler)" if b.button_pressed else "Standard"
	b.custom_minimum_size = Vector2(170, 44)
	b.add_theme_font_size_override("font_size", ThemeService.scaled_font(15))
	b.toggled.connect(func(on: bool) -> void:
		b.text = "Low (cooler)" if on else "Standard"
		ThemeService.set_setting("quality", "low" if on else "high")
		SceneRouter.refresh_quality()
		AudioService.play_ui("click")
	)
	row.add_child(b)
	return row
