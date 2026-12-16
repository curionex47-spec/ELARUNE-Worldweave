class_name PaletteLibrary
extends RefCounted

## The four authored UI palettes. Original compositions, no borrowed brand work.

static func _make(id: String, name: String, blurb: String, dark: bool,
		bg: String, surface: String, surface_alt: String, ink: String, ink_soft: String,
		accent: String, accent_ink: String, accent_soft: String, border: String,
		highlight: String, sky_top: String, sky_horizon: String) -> ThemePalette:
	var p := ThemePalette.new()
	p.id = id
	p.display_name = name
	p.blurb = blurb
	p.is_dark = dark
	p.background = Color(bg)
	p.surface = Color(surface)
	p.surface_alt = Color(surface_alt)
	p.ink = Color(ink)
	p.ink_soft = Color(ink_soft)
	p.accent = Color(accent)
	p.accent_ink = Color(accent_ink)
	p.accent_soft = Color(accent_soft)
	p.border = Color(border)
	p.shadow = Color(0.05, 0.06, 0.07, 0.35 if dark else 0.22)
	p.highlight = Color(highlight)
	p.sky_top = Color(sky_top)
	p.sky_horizon = Color(sky_horizon)
	return p


static func all() -> Array:
	return [
		_make(
			"paper", "Wren's Field Journal",
			"Warm pressed paper, forest ink, a terracotta margin. Drawn from the lodge's own logbook.",
			false,
			"#f0e9da", "#faf5e9", "#e6ddc9", "#23261f", "#525748",
			"#2f5a3d", "#f7f3e6", "#c2d5b4", "#8b7f66", "#c9764a",
			"#7ba0b8", "#efe0c4"
		),
		_make(
			"dusk", "Elderwood Dusk",
			"Deep spruce and river-slate, lit by an amber lantern. For playing at night.",
			true,
			"#111820", "#18222c", "#1f2c37", "#e8eef2", "#a9bac6",
			"#d9a05b", "#1a1408", "#3c4f5c", "#4c6070", "#f2c079",
			"#20313f", "#3b4f5e"
		),
		_make(
			"moss", "Moss & Chalk",
			"Soft sage ground, chalk highlights, quiet fern-green rules. Calm and papery.",
			false,
			"#dfe6da", "#eef3e7", "#cdd8c6", "#1f2a22", "#4e5c50",
			"#4a6b45", "#f4f8ef", "#b9ccae", "#8d9c86", "#a8683f",
			"#8fb2c4", "#e4ead6"
		),
		_make(
			"lantern", "Lanternlight",
			"Warm umber dark with brass trim and a rose window. Reads like an inn at closing time.",
			true,
			"#1a1411", "#241c17", "#2e241d", "#f4ece2", "#c0af9d",
			"#e2a34a", "#241a08", "#4a3a2c", "#5a4736", "#f6c98a",
			"#2a2320", "#51402f"
		),
	]


static func by_id(id: String) -> ThemePalette:
	for p in all():
		if p.id == id:
			return p
	return all()[0]
