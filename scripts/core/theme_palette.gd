class_name ThemePalette
extends Resource

## One complete, original UI palette. Every visible colour in the game comes
## from one of these, so a palette change restyles the entire interface.

@export var id: String = "paper"
@export var display_name: String = "Wren's Field Journal"
@export var blurb: String = ""
@export var is_dark: bool = false

@export var background: Color = Color(0.94, 0.91, 0.85)
@export var surface: Color = Color(0.98, 0.96, 0.91)
@export var surface_alt: Color = Color(0.91, 0.88, 0.80)
@export var ink: Color = Color(0.16, 0.18, 0.16)
@export var ink_soft: Color = Color(0.36, 0.38, 0.34)
@export var accent: Color = Color(0.20, 0.42, 0.30)
@export var accent_ink: Color = Color(0.97, 0.96, 0.92)
@export var accent_soft: Color = Color(0.76, 0.85, 0.72)
@export var border: Color = Color(0.55, 0.50, 0.40)
@export var shadow: Color = Color(0.10, 0.10, 0.08, 0.28)
@export var highlight: Color = Color(0.86, 0.52, 0.28)
@export var sky_top: Color = Color(0.45, 0.63, 0.78)
@export var sky_horizon: Color = Color(0.93, 0.86, 0.74)
