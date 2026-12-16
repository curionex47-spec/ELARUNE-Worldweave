extends Control

## FIRST LAUNCH: a short identity card, then either the prologue or the menu.
## Skippable with any input, and never longer than 1.8 seconds.

const CARD_SECONDS := 1.8

var _elapsed: float = 0.0
var _done: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	ThemeService.apply_theme(self)
	UiKit.clear(self)
	var bg := ColorRect.new()
	bg.color = Color(0.055, 0.065, 0.085)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var v := UiKit.vbox(6)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(v)

	var title := UiKit.label("ELARUNE", 64, Color(0.94, 0.90, 0.80))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var sub := UiKit.label("THE WORLDWEAVE", 20, Color(0.72, 0.62, 0.48))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)

	v.add_child(UiKit.spacer(18))
	var note := UiKit.label("an original world · single player · offline", 12, Color(0.55, 0.58, 0.60))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)

	var skip := UiKit.quiet_button("Skip", 13)
	skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.anchor_left = 1.0
	skip.anchor_top = 1.0
	skip.anchor_right = 1.0
	skip.anchor_bottom = 1.0
	skip.offset_left = -140
	skip.offset_top = -70
	skip.offset_right = -20
	skip.offset_bottom = -18
	skip.pressed.connect(_advance)
	add_child(skip)

	v.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(v, "modulate:a", 1.0, ThemeService.dur(0.6))


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= CARD_SECONDS:
		_advance()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_advance()
	elif event is InputEventKey and (event as InputEventKey).pressed:
		_advance()


func _advance() -> void:
	if _done:
		return
	_done = true
	if not bool(ThemeService.get_setting("intro_seen")):
		SceneRouter.goto_intro(false)
	else:
		SceneRouter.goto_menu()
