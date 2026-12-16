extends Node
## Persistent player settings: quality, accessibility, audio, theme.
## Canon C-02: field-journal identity; palette themes optional for everyone.

const PATH := "user://settings.cfg"
var quality: String = "medium"  # low | medium | high
var text_scale: float = 1.0
var high_contrast: bool = false
var camera_shake: float = 1.0
var reduce_motion: bool = false
var reduce_flashes: bool = false
var music_volume: float = 0.8
var sfx_volume: float = 0.9
var palette_theme: String = "field_journal"

func _ready() -> void:
	load_settings()

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	quality = String(cfg.get_value("video", "quality", quality))
	text_scale = clampf(float(cfg.get_value("access", "text_scale", text_scale)), 0.8, 1.6)
	high_contrast = bool(cfg.get_value("access", "high_contrast", high_contrast))
	camera_shake = clampf(float(cfg.get_value("access", "camera_shake", camera_shake)), 0.0, 1.0)
	reduce_motion = bool(cfg.get_value("access", "reduce_motion", reduce_motion))
	reduce_flashes = bool(cfg.get_value("access", "reduce_flashes", reduce_flashes))
	music_volume = clampf(float(cfg.get_value("audio", "music", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
	palette_theme = String(cfg.get_value("ui", "palette_theme", palette_theme))

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "quality", quality)
	cfg.set_value("access", "text_scale", text_scale)
	cfg.set_value("access", "high_contrast", high_contrast)
	cfg.set_value("access", "camera_shake", camera_shake)
	cfg.set_value("access", "reduce_motion", reduce_motion)
	cfg.set_value("access", "reduce_flashes", reduce_flashes)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("ui", "palette_theme", palette_theme)
	cfg.save(PATH)
