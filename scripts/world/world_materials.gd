class_name WorldMaterials
extends RefCounted

## Two-thirds of the visual work in this slice is material discipline: a handful
## of shared materials, all driven by per-vertex colour, so a whole village can be
## a few draw calls. Keys below are the only thing kit builders reference.

const SWAY := preload("res://shaders/sway.gdshader")
const WATER := preload("res://shaders/water.gdshader")

static var _cache: Dictionary = {}


static func get_material(group: String) -> Material:
	if _cache.has(group):
		return _cache[group]
	var m := _build(group)
	_cache[group] = m
	return m


static func _std(roughness: float, specular: float, emission: Color = Color.BLACK,
		emission_energy: float = 0.0, cull: int = BaseMaterial3D.CULL_BACK,
		transparent: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = roughness
	m.metallic = 0.0
	m.metallic_specular = specular
	m.cull_mode = cull
	m.emission_enabled = emission_energy > 0.0
	if emission_energy > 0.0:
		m.emission = emission
		m.emission_energy_multiplier = emission_energy
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func _build(group: String) -> Material:
	match group:
		"matte":
			return _std(0.94, 0.10)
		"wood":
			return _std(0.80, 0.16)
		"stone":
			return _std(0.86, 0.22)
		"gloss":
			return _std(0.16, 0.7)
		"soft":
			return _std(0.99, 0.05)
		"glow_warm":
			return _std(0.5, 0.3, Color(1.0, 0.74, 0.36), 1.9)
		"glow_cool":
			return _std(0.45, 0.35, Color(0.72, 0.85, 1.0), 1.5)
		"glow_echo":
			return _std(0.4, 0.4, Color(0.78, 0.62, 1.0), 1.7)
		"foliage":
			var sm := ShaderMaterial.new()
			sm.shader = SWAY
			return sm
		"water":
			var wm := ShaderMaterial.new()
			wm.shader = WATER
			return wm
		_:
			return _std(0.9, 0.1)


## A one-off flat material for things that must not be vertex-coloured
## (UI billboards, single-tone silhouettes).
static func flat(color: Color, rough: float = 0.9, unshaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = 0.0
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func glow(color: Color, energy: float = 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.roughness = 0.4
	return m


# ------------------------------------------------------------------ palettes ---

## Warm, desaturated storybook hues. Everything is a little chalky — nothing is
## pure black or a screaming primary — so the valley reads as painted wood.
static func palette() -> Dictionary:
	return {
		"grass_light": Color(0.52, 0.65, 0.36),
		"grass_mid": Color(0.42, 0.56, 0.31),
		"grass_dark": Color(0.33, 0.46, 0.27),
		"soil": Color(0.40, 0.31, 0.23),
		"path": Color(0.63, 0.55, 0.41),
		"gravel": Color(0.56, 0.55, 0.51),
		"rock": Color(0.52, 0.53, 0.54),
		"rock_dark": Color(0.38, 0.40, 0.43),
		"moss": Color(0.40, 0.52, 0.33),
		"sand": Color(0.72, 0.66, 0.51),
		"timber_dark": Color(0.30, 0.21, 0.15),
		"timber_warm": Color(0.47, 0.33, 0.21),
		"timber_light": Color(0.62, 0.46, 0.30),
		"plaster": Color(0.86, 0.81, 0.69),
		"plaster_shade": Color(0.74, 0.69, 0.58),
		"thatch": Color(0.68, 0.55, 0.33),
		"thatch_dark": Color(0.52, 0.41, 0.25),
		"tile": Color(0.60, 0.33, 0.25),
		"tile_dark": Color(0.46, 0.25, 0.21),
		"stone_wall": Color(0.60, 0.58, 0.52),
		"stone_shade": Color(0.47, 0.46, 0.42),
		"window": Color(0.98, 0.86, 0.58),
		"glass": Color(0.72, 0.82, 0.86),
		"brass": Color(0.76, 0.60, 0.30),
		"iron": Color(0.30, 0.32, 0.34),
		"cloth_red": Color(0.66, 0.30, 0.26),
		"cloth_blue": Color(0.31, 0.45, 0.60),
		"cloth_cream": Color(0.90, 0.86, 0.75),
		"cloth_green": Color(0.36, 0.50, 0.34),
		"cloth_gold": Color(0.80, 0.65, 0.31),
		"leaf_a": Color(0.34, 0.50, 0.28),
		"leaf_b": Color(0.45, 0.58, 0.30),
		"leaf_c": Color(0.28, 0.42, 0.26),
		"leaf_gold": Color(0.68, 0.60, 0.28),
		"bark": Color(0.35, 0.26, 0.19),
		"flower_pink": Color(0.85, 0.60, 0.66),
		"flower_white": Color(0.95, 0.93, 0.86),
		"flower_gold": Color(0.92, 0.78, 0.36),
		"skin_1": Color(0.93, 0.79, 0.66),
		"skin_2": Color(0.85, 0.67, 0.52),
		"skin_3": Color(0.70, 0.51, 0.38),
		"skin_4": Color(0.53, 0.37, 0.28),
		"hair_black": Color(0.16, 0.14, 0.16),
		"hair_brown": Color(0.36, 0.24, 0.17),
		"hair_ash": Color(0.62, 0.57, 0.50),
		"hair_rust": Color(0.55, 0.30, 0.17),
		"guardian_wood": Color(0.40, 0.35, 0.26),
		"vines": Color(0.35, 0.48, 0.30),
		"shrine_stone": Color(0.56, 0.55, 0.58),
		"ruin_moss": Color(0.44, 0.52, 0.40),
	}
