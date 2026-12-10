class_name UiKit
extends RefCounted

## Shared construction helpers for the field-journal interface.
##
## Every screen builds its nodes with these, so spacing, cursors, sound and touch
## target sizes stay consistent without duplicating layout code.

const TOUCH_MIN := 52
const GAP := 12

## Mirrors of the live theme, pushed in by ThemeService on every rebuild. Keeping
## these as plain statics means the kit never depends on autoload lookup order.
static var palette: ThemePalette = null
static var font_scale: float = 1.0
static var theme_cache: Theme = null


static func scaled_font(base_size: int) -> int:
	return maxi(11, int(round(float(base_size) * clampf(font_scale, 0.85, 1.6))))


static func _play(kind: String) -> void:
	var loop := Engine.get_main_loop()
	if loop == null:
		return
	var node := (loop as SceneTree).root.get_node_or_null("AudioService")
	if node != null and node.has_method("play_ui"):
		node.call("play_ui", kind)


static func _p() -> ThemePalette:
	if palette == null:
		palette = PaletteLibrary.all()[0]
	return palette


static func vbox(separation: int = GAP) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", separation)
	return v


static func hbox(separation: int = GAP) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separation)
	return h


static func label(text: String, size: int = 18, color: Color = Color.TRANSPARENT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", scaled_font(size))
	if color.a > 0.0:
		l.add_theme_color_override("font_color", color)
	return l


static func title(text: String, size: int = 34) -> Label:
	var l := label(text, size)
	l.add_theme_color_override("font_color", _p().ink)
	return l


static func body(text: String, size: int = 17, soft: bool = false) -> Label:
	var l := label(text, size, _p().ink_soft if soft else _p().ink)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(0, 0)
	return l


static func eyebrow(text: String) -> Label:
	var l := label(text.to_upper(), 12, _p().ink_soft)
	l.add_theme_constant_override("outline_size", 0)
	return l


static func button(text: String, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, TOUCH_MIN)
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", scaled_font(18))
	b.mouse_entered.connect(func() -> void: _play("hover"))
	b.pressed.connect(func() -> void: _play("confirm"))
	if primary:
		_apply_accent_styles(b)
	return b


static func quiet_button(text: String, size: int = 16) -> Button:
	var b := button(text, false)
	b.add_theme_font_size_override("font_size", scaled_font(size))
	b.custom_minimum_size = Vector2(0, 44)
	b.flat = true
	return b


static func icon_button(glyph: String, tooltip: String = "") -> Button:
	var b := Button.new()
	b.text = glyph
	b.tooltip_text = tooltip
	b.custom_minimum_size = Vector2(TOUCH_MIN, TOUCH_MIN)
	b.add_theme_font_size_override("font_size", scaled_font(22))
	b.pressed.connect(func() -> void: _play("click"))
	return b


static func _flat(bg: Color, border: Color, width: int = 1, radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.anti_aliasing = true
	return sb


static func _apply_accent_styles(b: Button) -> void:
	var p := _p()
	b.add_theme_stylebox_override("normal", _flat(p.accent, p.accent.darkened(0.2), 1, 12))
	b.add_theme_stylebox_override("hover", _flat(p.accent.lightened(0.08), p.highlight, 2, 12))
	b.add_theme_stylebox_override("pressed", _flat(p.accent.darkened(0.14), p.accent, 2, 12))
	b.add_theme_stylebox_override("focus", _flat(p.accent, p.highlight, 2, 12))
	b.add_theme_color_override("font_color", p.accent_ink)
	b.add_theme_color_override("font_hover_color", p.accent_ink)
	b.add_theme_color_override("font_pressed_color", p.accent_ink)
	b.add_theme_color_override("font_focus_color", p.accent_ink)


static func panel(padding: int = 20) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb: StyleBoxFlat = null
	if theme_cache != null and theme_cache.has_stylebox("panel", "PanelContainer"):
		sb = theme_cache.get_stylebox("panel", "PanelContainer").duplicate()
	if sb == null:
		sb = _flat(_p().surface, _p().border, 1, 14)
	sb.content_margin_left = padding
	sb.content_margin_right = padding
	sb.content_margin_top = padding
	sb.content_margin_bottom = padding
	pc.add_theme_stylebox_override("panel", sb)
	return pc


static func solid_panel(color: Color, padding: int = 20, radius: int = 14) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = padding
	sb.content_margin_right = padding
	sb.content_margin_top = padding
	sb.content_margin_bottom = padding
	sb.border_color = _p().border
	sb.set_border_width_all(1)
	pc.add_theme_stylebox_override("panel", sb)
	return pc


static func spacer(height: int = 12, expand: bool = false) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	if expand:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


static func hspacer(width: int = 12) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(width, 0)
	return c


static func divider() -> HSeparator:
	var line := HSeparator.new()
	line.add_theme_constant_override("separation", 12)
	return line


static func scroll() -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return s


static func field(placeholder: String, max_length: int = 20) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.max_length = max_length
	e.custom_minimum_size = Vector2(0, TOUCH_MIN)
	e.add_theme_font_size_override("font_size", scaled_font(20))
	return e


static func slider(min_value: float, max_value: float, step: float, value: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_value
	s.max_value = max_value
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(180, 44)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return s


static func toggle(label_text: String, pressed: bool, on_changed: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = pressed
	b.text = ("%s  ·  on" % label_text) if pressed else ("%s  ·  off" % label_text)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, TOUCH_MIN)
	b.add_theme_font_size_override("font_size", scaled_font(17))
	b.toggled.connect(func(on: bool) -> void:
		b.text = ("%s  ·  on" % label_text) if on else ("%s  ·  off" % label_text)
		_play("click")
		on_changed.call(on)
	)
	return b


static func progress_ratio(value: float) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = 1.0
	pb.step = 0.001
	pb.value = clampf(value, 0.0, 1.0)
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 12)
	return pb


static func chip(text: String, color: Color) -> PanelContainer:
	var pc := solid_panel(color, 8, 999)
	pc.add_child(label(text, 13, _p().ink))
	return pc


static func clear(container: Node) -> void:
	for child in container.get_children():
		child.queue_free()
