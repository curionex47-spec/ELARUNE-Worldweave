class_name TouchControls
extends Control

## Landscape-first touch interface: left stick, right look area, contextual action.
##
## Pointer ownership is explicit per touch index, so a thumb on the stick and a
## thumb on the camera never fight. Mouse input is supported too, which makes the
## same build testable in the Godot editor without a device.

signal move_changed(value: Vector2)
signal look_changed(relative: Vector2)
signal action(action_name: String)

const STICK_RADIUS := 96.0
const STICK_DEADZONE := 0.16

var _move_touch: int = -1
var _look_touch: int = -1
var _knob: Vector2 = Vector2.ZERO
var _origin: Vector2 = Vector2.ZERO
var _stick_active: bool = false

var _stick_area: Control
var _buttons_root: Control
var _action_button: Button
var _jump_button: Button
var _sprint_button: Button
var _camera_button: Button
var _compass_button: Button
var _menu_button: Button
var _journal_button: Button
var _hint: Label
var _force_hidden: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_stick_area()
	_build_buttons()
	set_process_input(true)
	call_deferred("_redraw")


func _build_stick_area() -> void:
	_stick_area = Control.new()
	_stick_area.name = "StickArea"
	_stick_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_area.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stick_area.draw.connect(_draw_stick)
	add_child(_stick_area)


func _build_buttons() -> void:
	_buttons_root = Control.new()
	_buttons_root.name = "Buttons"
	_buttons_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buttons_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_buttons_root)

	# Bottom-right action cluster.
	var cluster := VBoxContainer.new()
	cluster.add_theme_constant_override("separation", 10)
	cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cluster.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cluster.anchor_left = 1.0
	cluster.anchor_top = 1.0
	cluster.anchor_right = 1.0
	cluster.anchor_bottom = 1.0
	cluster.offset_left = -250
	cluster.offset_top = -230
	cluster.offset_right = -28
	cluster.offset_bottom = -28
	cluster.alignment = BoxContainer.ALIGNMENT_END
	_buttons_root.add_child(cluster)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_END
	cluster.add_child(row)

	_sprint_button = _make_button("Run", "Sprint (toggle)")
	_sprint_button.toggle_mode = true
	_sprint_button.toggled.connect(func(on: bool) -> void:
		_sprint_button.text = "Run" if on else "Walk"
		action.emit("sprint_toggle")
	)
	row.add_child(_sprint_button)

	_jump_button = _make_button("Jump", "Jump")
	_jump_button.pressed.connect(func() -> void: action.emit("jump"))
	row.add_child(_jump_button)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	row2.alignment = BoxContainer.ALIGNMENT_END
	cluster.add_child(row2)

	_compass_button = _make_button("Pulse", "Resonance compass")
	_compass_button.pressed.connect(func() -> void: action.emit("compass"))
	row2.add_child(_compass_button)

	_camera_button = _make_button("View", "Toggle first/third person")
	_camera_button.pressed.connect(func() -> void: action.emit("camera_toggle"))
	row2.add_child(_camera_button)

	_action_button = _make_button("Use", "Interact")
	_action_button.custom_minimum_size = Vector2(132, 66)
	_action_button.add_theme_font_size_override("font_size", ThemeService.scaled_font(19))
	_action_button.visible = false
	_action_button.pressed.connect(func() -> void: action.emit("interact"))
	cluster.add_child(_action_button)

	# Top-right system cluster.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top.anchor_left = 1.0
	top.anchor_right = 1.0
	top.offset_left = -250
	top.offset_top = 20
	top.offset_right = -20
	top.offset_bottom = 84
	top.alignment = BoxContainer.ALIGNMENT_END
	_buttons_root.add_child(top)

	_journal_button = _make_button("Journal", "Journal and inventory")
	_journal_button.custom_minimum_size = Vector2(96, 52)
	_journal_button.pressed.connect(func() -> void: action.emit("journal"))
	top.add_child(_journal_button)

	_menu_button = _make_button("Menu", "Pause")
	_menu_button.pressed.connect(func() -> void: action.emit("pause"))
	top.add_child(_menu_button)

	_hint = Label.new()
	_hint.text = "Drag the open ground to look around"
	_hint.add_theme_font_size_override("font_size", ThemeService.scaled_font(13))
	_hint.add_theme_color_override("font_color", ThemeService.palette.ink_soft)
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.5
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = -180
	_hint.offset_right = 180
	_hint.offset_top = -34
	_hint.offset_bottom = -10
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.modulate.a = 0.0
	_buttons_root.add_child(_hint)


func _make_button(text: String, tooltip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tooltip
	b.custom_minimum_size = Vector2(96, 60)
	b.add_theme_font_size_override("font_size", ThemeService.scaled_font(16))
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.pressed.connect(func() -> void: AudioService.play_ui("click"))
	return b


func _stick_origin() -> Vector2:
	var margin := 132.0
	return Vector2(margin, size.y - margin)


# --------------------------------------------------------------------- drawing ---

func _draw_stick() -> void:
	if _force_hidden:
		return
	var origin := _stick_origin()
	var p := ThemeService.palette
	_stick_area.draw_circle(origin, STICK_RADIUS, Color(p.surface, 0.22))
	_stick_area.draw_arc(origin, STICK_RADIUS, 0.0, TAU, 48, Color(p.ink, 0.22), 2.0)
	for i in 4:
		var a := TAU * float(i) / 4.0
		var dir := Vector2(cos(a), sin(a))
		_stick_area.draw_line(origin + dir * (STICK_RADIUS - 16.0), origin + dir * (STICK_RADIUS - 4.0),
			Color(p.ink, 0.18), 2.0)
	var knob_color := Color(p.accent, 0.62 if _stick_active else 0.40)
	_stick_area.draw_circle(origin + _knob, 44.0, knob_color)
	_stick_area.draw_arc(origin + _knob, 44.0, 0.0, TAU, 32, Color(p.accent_ink, 0.55), 2.0)


func _redraw() -> void:
	if _stick_area != null:
		_stick_area.queue_redraw()


# ------------------------------------------------------------------------ input ---

func _over_button(pos: Vector2) -> bool:
	return _hit_any(_buttons_root, pos)


func _hit_any(node: Node, pos: Vector2) -> bool:
	for child in node.get_children():
		if child is Button and (child as Button).visible and (child as Button).get_global_rect().has_point(pos):
			return true
		if _hit_any(child, pos):
			return true
	return false


func _input(event: InputEvent) -> void:
	if not visible or _force_hidden:
		return

	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if _over_button(t.position):
				return
			if _stick_origin().distance_to(t.position) < STICK_RADIUS * 1.35 and _move_touch == -1:
				_move_touch = t.index
				_origin = _stick_origin()
				_stick_active = true
				_update_stick(t.position)
				accept_event()
				return
			if _look_touch == -1:
				_look_touch = t.index
				accept_event()
		else:
			if t.index == _move_touch:
				_move_touch = -1
				_knob = Vector2.ZERO
				_stick_active = false
				move_changed.emit(Vector2.ZERO)
				_redraw()
				accept_event()
			elif t.index == _look_touch:
				_look_touch = -1
				accept_event()
		return

	if event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _move_touch:
			_update_stick(d.position)
			accept_event()
		elif d.index == _look_touch:
			look_changed.emit(d.relative)
			accept_event()
		return

	# Mouse fallback so the same build works in the editor without a touchscreen.
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			if _over_button(mb.position):
				return
			if _stick_origin().distance_to(mb.position) < STICK_RADIUS * 1.35:
				_move_touch = 0
				_origin = _stick_origin()
				_stick_active = true
				_update_stick(mb.position)
				accept_event()
			else:
				_look_touch = 0
				accept_event()
		else:
			if _move_touch == 0:
				_move_touch = -1
				_knob = Vector2.ZERO
				_stick_active = false
				move_changed.emit(Vector2.ZERO)
				_redraw()
			if _look_touch == 0:
				_look_touch = -1
		return

	if event is InputEventMouseMotion and _look_touch == 0:
		var mm := event as InputEventMouseMotion
		if mm.relative.length() > 0.0:
			look_changed.emit(mm.relative * 0.8)


func _update_stick(pos: Vector2) -> void:
	var delta := pos - _origin
	if delta.length() > STICK_RADIUS:
		delta = delta.normalized() * STICK_RADIUS
	_knob = delta
	var v := delta / STICK_RADIUS
	if v.length() < STICK_DEADZONE:
		v = Vector2.ZERO
	move_changed.emit(v)
	_redraw()


# ------------------------------------------------------------------------ state ---

func set_interact_available(available: bool, verb: String = "Use") -> void:
	if _action_button == null:
		return
	_action_button.visible = available
	if available:
		_action_button.text = verb
		if _hint.modulate.a > 0.0:
			_hint.modulate.a = 0.0


func set_camera_label(first_person: bool) -> void:
	if _camera_button != null:
		_camera_button.text = "Eyes" if first_person else "View"


func set_sprint_state(on: bool) -> void:
	if _sprint_button != null:
		_sprint_button.button_pressed = on
		_sprint_button.text = "Run" if on else "Walk"


func is_sprinting() -> bool:
	return _sprint_button != null and _sprint_button.button_pressed


func set_compass_visible(visible_compass: bool) -> void:
	if _compass_button != null:
		_compass_button.visible = visible_compass


func show_hint(text: String, seconds: float = 5.0) -> void:
	if _hint == null:
		return
	_hint.text = text
	_hint.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(maxf(0.5, seconds))
	t.tween_property(_hint, "modulate:a", 0.0, 0.8)


func hide_hint() -> void:
	if _hint != null:
		_hint.modulate.a = 0.0


func set_controls_hidden(hidden: bool) -> void:
	_force_hidden = hidden
	visible = not hidden
	_redraw()
