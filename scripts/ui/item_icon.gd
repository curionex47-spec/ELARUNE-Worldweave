class_name ItemIcon
extends Control

## Hand-drawn-style item glyphs, drawn with vector calls so there are no image
## files, no atlas and no licence to track.

@export var shape: String = "disc":
	set(value):
		shape = value
		queue_redraw()
@export var tint: Color = Color(0.86, 0.72, 0.46):
	set(value):
		tint = value
		queue_redraw()


func setup(item_shape: String, color: Color) -> ItemIcon:
	shape = item_shape
	tint = color
	custom_minimum_size = Vector2(46, 46)
	return self


func _draw() -> void:
	var s := minf(size.x, size.y)
	if s <= 4.0:
		s = 46.0
	var o := (size - Vector2(s, s)) * 0.5
	var ink := ThemeService.palette.ink
	var soft := tint.darkened(0.32)
	var lw := maxf(1.5, s * 0.055)

	match shape:
		"branch":
			draw_line(o + Vector2(s * 0.30, s * 0.82), o + Vector2(s * 0.66, s * 0.18), soft, lw)
			for i in 3:
				var t := 0.34 + float(i) * 0.20
				var root := o + Vector2(s * (0.34 + t * 0.30), s * (0.78 - t * 0.56))
				var tip := root + Vector2(s * 0.26, -s * 0.10)
				draw_colored_polygon(PackedVector2Array([root, tip, root + Vector2(s * 0.04, -s * 0.22)]), tint)
				draw_line(root, tip, ink, lw * 0.7)
		"cobble":
			var r := Rect2(o + Vector2(s * 0.16, s * 0.24), Vector2(s * 0.68, s * 0.54))
			draw_rect(r, tint, true)
			draw_rect(r, soft, false, lw)
			draw_line(o + Vector2(s * 0.34, s * 0.30), o + Vector2(s * 0.42, s * 0.52), soft, lw * 0.7)
			draw_line(o + Vector2(s * 0.42, s * 0.52), o + Vector2(s * 0.36, s * 0.74), soft, lw * 0.7)
		"leaf":
			var pts := PackedVector2Array()
			for i in 24:
				var a := TAU * float(i) / 24.0
				var r2 := Vector2(s * 0.30 * cos(a), s * 0.44 * sin(a))
				pts.append(o + Vector2(s * 0.54, s * 0.5) + r2 + Vector2(-r2.y * 0.35, 0.0))
			draw_colored_polygon(pts, tint)
			draw_line(o + Vector2(s * 0.24, s * 0.5), o + Vector2(s * 0.84, s * 0.5), soft, lw)
		"fibre":
			for i in 4:
				var x := s * (0.24 + 0.17 * float(i))
				draw_polyline(PackedVector2Array([
					o + Vector2(x, s * 0.84),
					o + Vector2(x + s * 0.06, s * 0.58),
					o + Vector2(x - s * 0.04, s * 0.34),
					o + Vector2(x + s * 0.03, s * 0.14),
				]), tint.darkened(0.1 + 0.1 * float(i)), lw)
		"drop":
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(s * 0.5, s * 0.14),
				o + Vector2(s * 0.76, s * 0.60),
				o + Vector2(s * 0.5, s * 0.86),
				o + Vector2(s * 0.24, s * 0.60),
			]), tint)
			draw_circle(o + Vector2(s * 0.42, s * 0.56), s * 0.07, tint.lightened(0.35))
		"seed":
			var sp := PackedVector2Array()
			for i in 20:
				var a := TAU * float(i) / 20.0
				sp.append(o + Vector2(s * 0.5 + s * 0.30 * cos(a), s * 0.52 + s * 0.36 * sin(a) * 0.75))
			draw_colored_polygon(sp, tint)
			draw_line(o + Vector2(s * 0.36, s * 0.58), o + Vector2(s * 0.60, s * 0.44), soft, lw * 0.8)
		"root":
			draw_circle(o + Vector2(s * 0.5, s * 0.36), s * 0.24, tint)
			draw_line(o + Vector2(s * 0.50, s * 0.50), o + Vector2(s * 0.44, s * 0.86), soft, lw * 1.4)
			draw_line(o + Vector2(s * 0.46, s * 0.68), o + Vector2(s * 0.28, s * 0.82), soft, lw)
			draw_line(o + Vector2(s * 0.47, s * 0.74), o + Vector2(s * 0.68, s * 0.88), soft, lw)
		"torch":
			draw_line(o + Vector2(s * 0.44, s * 0.92), o + Vector2(s * 0.54, s * 0.42), tint.darkened(0.35), lw * 2.4)
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(s * 0.52, s * 0.06),
				o + Vector2(s * 0.72, s * 0.34),
				o + Vector2(s * 0.54, s * 0.46),
				o + Vector2(s * 0.34, s * 0.32),
			]), Color(1.0, 0.72, 0.32))
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(s * 0.52, s * 0.16),
				o + Vector2(s * 0.62, s * 0.33),
				o + Vector2(s * 0.52, s * 0.40),
				o + Vector2(s * 0.43, s * 0.31),
			]), Color(1.0, 0.94, 0.72))
		"planks":
			for i in 3:
				var r3 := Rect2(o + Vector2(s * 0.14, s * (0.22 + 0.22 * float(i))), Vector2(s * 0.72, s * 0.16))
				draw_rect(r3, tint.darkened(0.05 * float(i)), true)
				draw_rect(r3, soft, false, lw * 0.7)
		_:
			draw_circle(o + Vector2(s * 0.5, s * 0.5), s * 0.32, tint)
			draw_arc(o + Vector2(s * 0.5, s * 0.5), s * 0.32, 0.0, TAU, 24, soft, lw)
