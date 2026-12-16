extends Node

## UI identity + player settings owner.
##
## This autoload is deliberately SEPARATE from game saves: UI theme, accessibility
## and audio preferences live in user://settings.json and survive deleting a save.

signal theme_changed
signal settings_changed

const SETTINGS_PATH := "user://settings.json"
const SETTINGS_TMP := "user://settings.json.part"

const DEFAULT_SETTINGS := {
	"palette_id": "paper",
	"text_scale": 1.0,
	"high_contrast": false,
	"reduce_motion": false,
	"music": 0.55,
	"ambience": 0.5,
	"sfx": 0.75,
	"ui": 0.8,
	"muted": false,
	"camera_sensitivity": 1.0,
	"invert_look": false,
	"first_person": false,
	"quality": "high",
	"show_fps": false,
	"subtitles": true,
	"intro_seen": false,
	"hold_to_sprint": true,
}

var settings: Dictionary = {}
var palette: ThemePalette = null
var theme: Theme = null


func _ready() -> void:
	load_settings()
	_rebuild()


# ------------------------------------------------------------------ settings ---

func load_settings() -> void:
	settings = DEFAULT_SETTINGS.duplicate(true)
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		push_warning("[ThemeService] settings unreadable; using defaults")
		return
	var text := f.get_as_text()
	f.close()
	var parser := JSON.new()
	if parser.parse(text) != OK:
		push_warning("[ThemeService] settings corrupt (%s); using defaults" % parser.get_error_message())
		return
	if typeof(parser.data) != TYPE_DICTIONARY:
		return
	# Merge so a new build gains new keys without losing the player's choices.
	for key in (parser.data as Dictionary).keys():
		if DEFAULT_SETTINGS.has(String(key)):
			settings[String(key)] = (parser.data as Dictionary)[key]


func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_TMP, FileAccess.WRITE)
	if f == null:
		push_warning("[ThemeService] cannot write settings (error %d)" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(settings, "\t"))
	f.flush()
	f.close()
	if FileAccess.file_exists(SETTINGS_PATH):
		DirAccess.remove_absolute(SETTINGS_PATH)
	var err := DirAccess.rename_absolute(SETTINGS_TMP, SETTINGS_PATH)
	if err != OK:
		push_warning("[ThemeService] cannot finalise settings (error %d)" % err)


func get_setting(key: String) -> Variant:
	return settings.get(key, DEFAULT_SETTINGS.get(key, null))


func set_setting(key: String, value: Variant) -> void:
	if not DEFAULT_SETTINGS.has(key):
		push_warning("[ThemeService] unknown setting '%s'" % key)
		return
	if settings.get(key) == value:
		return
	settings[key] = value
	if key == "palette_id" or key == "text_scale" or key == "high_contrast":
		_rebuild()
		theme_changed.emit()
	save_settings()
	settings_changed.emit()


# -------------------------------------------------------------------- theme ---

func scaled_font(base_size: int) -> int:
	var s := clampf(float(get_setting("text_scale")), 0.85, 1.6)
	return maxi(11, int(round(base_size * s)))


func _palette_for_current_settings() -> ThemePalette:
	var p := PaletteLibrary.by_id(String(get_setting("palette_id")))
	if bool(get_setting("high_contrast")):
		var hc: ThemePalette = p.duplicate()
		hc.ink = Color(0.04, 0.04, 0.05) if not p.is_dark else Color(0.98, 0.98, 0.98)
		hc.ink_soft = Color(0.16, 0.16, 0.16) if not p.is_dark else Color(0.85, 0.85, 0.85)
		hc.border = hc.ink
		hc.surface = hc.surface.lightened(0.06) if not p.is_dark else hc.surface.darkened(0.04)
		hc.accent = hc.accent.darkened(0.12)
		hc.accent_soft = hc.accent_soft.lightened(0.14)
		return hc
	return p


func _rebuild() -> void:
	palette = _palette_for_current_settings()
	theme = _build_theme(palette)
	# Push the mirrors the static UiKit reads, so layout code never has to reach
	# into an autoload while the tree is still being built.
	UiKit.palette = palette
	UiKit.font_scale = clampf(float(get_setting("text_scale")), 0.85, 1.6)
	UiKit.theme_cache = theme


func _flat(bg: Color, radius: int, border_w: int, border_c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.border_color = border_c
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 9
	sb.content_margin_bottom = 9
	sb.anti_aliasing = true
	return sb


func _build_theme(p: ThemePalette) -> Theme:
	var t := Theme.new()
	t.default_font_size = scaled_font(18)
	t.set_color("font_color", "Label", p.ink)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0))
	t.set_color("font_color", "RichTextLabel", p.ink)
	t.set_color("default_color", "RichTextLabel", p.ink)

	var thick := 2 if bool(get_setting("high_contrast")) else 1

	# Button — paper card with an inked edge.
	t.set_stylebox("normal", "Button", _flat(p.surface, 10, thick, p.border))
	t.set_stylebox("hover", "Button", _flat(p.surface.lightened(0.05), 10, thick, p.accent))
	t.set_stylebox("pressed", "Button", _flat(p.accent_soft, 10, thick, p.accent))
	t.set_stylebox("disabled", "Button", _flat(p.surface_alt, 10, thick, p.border))
	t.set_stylebox("focus", "Button", _flat(p.surface, 10, thick + 1, p.highlight))
	t.set_color("font_color", "Button", p.ink)
	t.set_color("font_hover_color", "Button", p.ink)
	t.set_color("font_pressed_color", "Button", p.accent.darkened(0.2) if not p.is_dark else p.accent_ink)
	t.set_color("font_disabled_color", "Button", p.ink_soft.lerp(p.surface, 0.5))
	t.set_color("font_focus_color", "Button", p.ink)
	t.set_constant("outline_size", "Button", 0)

	# Panel / PanelContainer — the primary surface.
	var panel := _flat(p.surface, 14, thick, p.border)
	panel.content_margin_left = 18
	panel.content_margin_right = 18
	panel.content_margin_top = 16
	panel.content_margin_bottom = 16
	t.set_stylebox("panel", "Panel", panel)
	t.set_stylebox("panel", "PanelContainer", panel)

	# LineEdit — a ruled line in the journal.
	var le := _flat(p.surface_alt, 8, thick, p.border)
	le.content_margin_left = 12
	le.content_margin_top = 12
	le.content_margin_bottom = 12
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", _flat(p.surface, 8, thick + 1, p.accent))
	t.set_stylebox("read_only", "LineEdit", _flat(p.surface_alt, 8, thick, p.border))
	t.set_color("font_color", "LineEdit", p.ink)
	t.set_color("font_placeholder_color", "LineEdit", p.ink_soft.lerp(p.surface, 0.35))
	t.set_color("caret_color", "LineEdit", p.accent)
	t.set_color("selection_color", "LineEdit", p.accent_soft)

	# Sliders — a drawn rail and a brass bead.
	var rail := StyleBoxFlat.new()
	rail.bg_color = p.surface_alt
	rail.corner_radius_top_left = 3
	rail.corner_radius_top_right = 3
	rail.corner_radius_bottom_left = 3
	rail.corner_radius_bottom_right = 3
	rail.content_margin_top = 4
	rail.content_margin_bottom = 4
	var fill := rail.duplicate() as StyleBoxFlat
	fill.bg_color = p.accent
	t.set_stylebox("slider", "HSlider", rail)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)

	# ProgressBar — XP and growth bars.
	t.set_stylebox("background", "ProgressBar", rail)
	t.set_stylebox("fill", "ProgressBar", fill)
	t.set_color("font_color", "ProgressBar", p.ink)

	# ScrollContainer scrollbar, kept discreet.
	var grab := StyleBoxFlat.new()
	grab.bg_color = p.border.lerp(p.surface, 0.35)
	grab.corner_radius_top_left = 4
	grab.corner_radius_top_right = 4
	grab.corner_radius_bottom_left = 4
	grab.corner_radius_bottom_right = 4
	grab.content_margin_left = 3
	grab.content_margin_right = 3
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", grab)
	t.set_stylebox("grabber_pressed", "VScrollBar", grab)
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())

	t.set_stylebox("separator", "HSeparator", _flat(p.border.lerp(p.surface, 0.4), 0, 0, p.border))
	return t


## Apply the current theme to a subtree. Safe to call on a partially built tree.
func apply_theme(root: Node) -> void:
	if root == null:
		return
	if root is Control:
		(root as Control).theme = theme
	for child in root.get_children():
		apply_theme(child)


func is_reduced_motion() -> bool:
	return bool(get_setting("reduce_motion"))


func dur(seconds: float) -> float:
	return 0.0 if is_reduced_motion() else seconds
