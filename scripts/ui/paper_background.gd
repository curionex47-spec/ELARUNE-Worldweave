class_name PaperBackground
extends Control

## Procedural paper and scrim backgrounds.
##
## "paper"  — pressed grain, faint ruled lines, botanical arcs and a soft vignette.
## "scrim"  — vertical darkening used behind text that sits over the live 3D menu.
## "card"   — a single warm wash for small panels.

@export var mode: String = "paper":
	set(value):
		mode = value
		queue_redraw()

var _grain: PackedVector2Array = PackedVector2Array()
var _grain_alpha: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	_build_grain()


func _build_grain() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 918273
	for i in 900:
		_grain.append(Vector2(rng.randf(), rng.randf()))
		_grain_alpha.append(rng.randf_range(0.02, 0.07))


func _draw() -> void:
	var p := ThemeService.palette
	match mode:
		"scrim":
			var bands := 22
			for i in bands:
				var t := float(i) / float(bands)
				var a := pow(t, 1.7) * 0.86
				draw_rect(Rect2(0, size.y * t, size.x, size.y / float(bands) + 1.0),
					Color(p.background.darkened(0.55), a * 0.55))
			# A left-hand wash so menu text always sits on something calm.
			for i in 14:
				var t2 := float(i) / 14.0
				draw_rect(Rect2(0, 0, size.x * 0.46 * (1.0 - t2 * 0.25), size.y),
					Color(p.background.darkened(0.62), 0.05))
		"card":
			draw_rect(Rect2(Vector2.ZERO, size), p.surface)
		_:
			draw_rect(Rect2(Vector2.ZERO, size), p.background)
			# Ruled journal lines.
			var step := 46.0
			var y := step
			while y < size.y:
				draw_line(Vector2(0, y), Vector2(size.x, y), Color(p.border, 0.10), 1.0)
				y += step
			# Margin rule.
			draw_line(Vector2(74, 0), Vector2(74, size.y), Color(p.highlight, 0.28), 2.0)
			# Grain.
			for i in _grain.size():
				var g: Vector2 = _grain[i]
				draw_rect(Rect2(g.x * size.x, g.y * size.y, 1.6, 1.6),
					Color(p.ink, _grain_alpha[i]))
			# Botanical arcs, bottom-right.
			var c := Vector2(size.x * 0.92, size.y * 1.04)
			for i in 3:
				var r := size.y * (0.55 + 0.14 * float(i))
				draw_arc(c, r, PI * 1.02, PI * 1.62, 40, Color(p.accent, 0.10), 1.6)
			# Vignette.
			for i in 10:
				var a2 := 0.012 * float(i)
				draw_rect(Rect2(-i * 6, -i * 6, size.x + i * 12, size.y + i * 12), Color(0, 0, 0, a2), false, 6)
			draw_rect(Rect2(0, 0, size.x, size.y), Color(p.border, 0.08), false, 2.0)


func _on_resized() -> void:
	queue_redraw()
