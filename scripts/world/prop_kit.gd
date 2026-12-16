class_name PropKit
extends RefCounted

## The architecture kit. Everything is boxes and prisms pushed into one GeoBatch,
## so a whole village becomes a handful of draw calls. Builders take a ground
## height and return useful anchors (door position, sign position, colliders).

static func p() -> Dictionary:
	return WorldMaterials.palette()


## The Wayfinder's Lodge: an ENTERABLE building.
##
## Unlike the village houses, the walls are individual slabs with a real doorway
## gap, so the player can walk in to the hearth, the bed and the workbench. That
## interior is what makes the lodge a home rather than a facade.
static func lodge_enterable(batch: GeoBatch, origin: Vector3, yaw: float) -> Dictionary:
	var c := p()
	var rot := Basis(Vector3.UP, yaw)
	var at := func(local: Vector3) -> Vector3:
		return origin + rot * local
	var w := 12.5
	var d := 8.0
	var wall_h := 3.2
	var t := 0.42

	# Floor and plinth.
	batch.box_at(at.call(Vector3(0, 0.08, 0)), Vector3(w + 0.6, 0.32, d + 0.6), yaw, c["timber_light"], "wood")
	batch.box_at(at.call(Vector3(0, 0.26, 0)), Vector3(w, 0.08, d), yaw, c["timber_warm"], "wood")

	# Back wall (local -Z).
	batch.box_at(at.call(Vector3(0, 0.3 + wall_h * 0.5, -d * 0.5)), Vector3(w + t, wall_h, t), yaw, c["plaster"], "matte")
	batch.collider_box(at.call(Vector3(0, 0.3 + wall_h * 0.5, -d * 0.5)), Vector3(w + t, wall_h, t), yaw)

	# Side walls.
	for sx: float in [-1.0, 1.0]:
		batch.box_at(at.call(Vector3(sx * w * 0.5, 0.3 + wall_h * 0.5, 0)), Vector3(t, wall_h, d + t), yaw, c["plaster"], "matte")
		batch.collider_box(at.call(Vector3(sx * w * 0.5, 0.3 + wall_h * 0.5, 0)), Vector3(t, wall_h, d + t), yaw)
		# A window opening on each side wall, read as a bright panel.
		batch.box_at(at.call(Vector3(sx * (w * 0.5 + 0.02), 0.3 + 1.75, 0)), Vector3(0.08, 0.95, 1.1), yaw, c["window"], "glow_warm")

	# Front wall in two segments, leaving a 1.7 m doorway at local x = 0.
	var side_w := (w - 1.7) * 0.5
	for sx2: float in [-1.0, 1.0]:
		var cx: float = sx2 * (1.7 * 0.5 + side_w * 0.5)
		batch.box_at(at.call(Vector3(cx, 0.3 + wall_h * 0.5, d * 0.5)), Vector3(side_w, wall_h, t), yaw, c["plaster"], "matte")
		batch.collider_box(at.call(Vector3(cx, 0.3 + wall_h * 0.5, d * 0.5)), Vector3(side_w, wall_h, t), yaw)
	# Lintel over the door.
	batch.box_at(at.call(Vector3(0, 0.3 + 2.35 + 0.42, d * 0.5)), Vector3(1.8, 0.85, t), yaw, c["plaster"], "matte")
	batch.collider_box(at.call(Vector3(0, 0.3 + 2.35 + 0.42, d * 0.5)), Vector3(1.8, 0.85, t), yaw)

	# Timber frame read: corner posts, sill beam, top plate.
	for sx3: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			batch.box_at(at.call(Vector3(sx3 * w * 0.5, 0.3 + wall_h * 0.5, sz * d * 0.5)),
				Vector3(0.4, wall_h + 0.2, 0.4), yaw, c["timber_dark"], "wood")
	batch.box_at(at.call(Vector3(0, 0.42, 0)), Vector3(w + 0.4, 0.24, d + 0.4), yaw, c["timber_dark"], "wood")
	batch.box_at(at.call(Vector3(0, 0.3 + wall_h - 0.1, 0)), Vector3(w + 0.5, 0.26, d + 0.5), yaw, c["timber_dark"], "wood")

	# Roof.
	batch.prism(Transform3D(rot * Basis(Vector3.UP, PI * 0.5), at.call(Vector3(0, 0.3 + wall_h, 0))),
		d + 2.0, 2.3, w + 1.6, c["thatch"], "matte")
	batch.box_at(at.call(Vector3(0, 0.3 + wall_h + 2.2, 0)), Vector3(w + 1.8, 0.18, 0.6), yaw, c["thatch_dark"], "matte")

	# Chimney and hearth stack.
	batch.box_at(at.call(Vector3(-3.6, 0.3 + wall_h + 1.1, -2.6)), Vector3(1.0, 4.4, 1.0), yaw, c["stone_wall"], "stone")

	# Veranda deck outside the front wall.
	batch.box_at(at.call(Vector3(0, 0.12, d * 0.5 + 1.6)), Vector3(9.6, 0.32, 3.2), yaw, c["timber_light"], "wood")
	batch.collider_box(at.call(Vector3(0, 0.14, d * 0.5 + 1.6)), Vector3(9.6, 0.36, 3.2), yaw)
	for sx4: float in [-1.0, 1.0]:
		batch.box_at(at.call(Vector3(sx4 * 4.4, 1.55, d * 0.5 + 3.05)), Vector3(0.26, 3.1, 0.26), yaw, c["timber_dark"], "wood")
		batch.collider_box(at.call(Vector3(sx4 * 4.4, 1.55, d * 0.5 + 3.05)), Vector3(0.3, 3.1, 0.3), yaw)
	batch.box_at(at.call(Vector3(0, 3.2, d * 0.5 + 3.0)), Vector3(9.4, 0.26, 3.4), yaw, c["thatch_dark"], "matte")
	for sx5: float in [-2.2, 2.2]:
		batch.box_at(at.call(Vector3(sx5, 2.55, d * 0.5 + 2.4)), Vector3(0.42, 0.5, 0.42), yaw, c["brass"], "stone")
		batch.box_at(at.call(Vector3(sx5, 2.53, d * 0.5 + 2.4)), Vector3(0.3, 0.34, 0.3), yaw, c["window"], "glow_warm")

	# Sign board: "WAYFINDER'S LODGE".
	batch.box_at(at.call(Vector3(3.9, 1.35, d * 0.5 + 2.9)), Vector3(0.22, 2.7, 0.22), yaw, c["timber_dark"], "wood")
	batch.box_at(at.call(Vector3(3.9, 2.4, d * 0.5 + 2.9)), Vector3(2.1, 1.0, 0.18), yaw, c["timber_warm"], "wood")
	batch.box_at(at.call(Vector3(3.9, 2.4, d * 0.5 + 2.98)), Vector3(1.8, 0.74, 0.05), yaw, c["cloth_cream"], "matte")

	return {
		"door_outside": at.call(Vector3(0, 0.0, d * 0.5 + 2.4)),
		"door_inside": at.call(Vector3(0, 0.0, d * 0.5 - 1.4)),
		"hearth": at.call(Vector3(-3.6, 0.0, -2.6)),
		"center": origin,
		"interior": at.call(Vector3(0, 0.0, 0.0)),
		"yaw": yaw,
	}


static func timber_house(batch: GeoBatch, origin: Vector3, yaw: float, variant: int = 0,
		size: Vector2 = Vector2(8.0, 6.5)) -> Dictionary:
	var c := p()
	var rot := Basis(Vector3.UP, yaw)
	var at := func(local: Vector3) -> Vector3:
		return origin + rot * local
	var w := size.x
	var d := size.y
	var wall_h := 3.1
	var plaster: Color = c["plaster"] if variant % 2 == 0 else c["plaster_shade"]
	var roof_color: Color = c["thatch"] if variant == 1 else c["tile"]
	var roof_dark: Color = c["thatch_dark"] if variant == 1 else c["tile_dark"]

	# Stone plinth.
	batch.box_at(at.call(Vector3(0, 0.28, 0)), Vector3(w + 0.7, 0.56, d + 0.7), yaw, c["stone_shade"], "stone")
	# Main walls, slightly inset.
	batch.box_at(at.call(Vector3(0, 0.56 + wall_h * 0.5, 0)), Vector3(w, wall_h, d), yaw, plaster, "matte")
	# Corner posts and mid beams: the timber frame read.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			batch.box_at(at.call(Vector3(sx * (w * 0.5 + 0.04), 0.56 + wall_h * 0.5, sz * (d * 0.5 + 0.04))),
				Vector3(0.34, wall_h + 0.1, 0.34), yaw, c["timber_dark"], "wood")
		batch.box_at(at.call(Vector3(sx * (w * 0.5 + 0.03), 0.56 + wall_h * 0.5, 0)),
			Vector3(0.22, wall_h, 0.22), yaw, c["timber_warm"], "wood")
	# Mid beams on the local +/-Z faces belong to their own axis loop: `sz` only
	# exists inside the corner-post loop above, which is what broke the parse.
	for sz: float in [-1.0, 1.0]:
		batch.box_at(at.call(Vector3(0, 0.56 + wall_h * 0.5, sz * (d * 0.5 + 0.03))),
			Vector3(0.22, wall_h, 0.22), yaw, c["timber_warm"], "wood")
	batch.box_at(at.call(Vector3(0, 0.66, 0)), Vector3(w + 0.5, 0.22, d + 0.5), yaw, c["timber_dark"], "wood")
	batch.box_at(at.call(Vector3(0, 0.56 + wall_h - 0.14, 0)), Vector3(w + 0.55, 0.28, d + 0.55), yaw, c["timber_dark"], "wood")

	# Roof: gable ridge running along local X.
	var roof_base := 0.56 + wall_h
	var roof_h := 2.1 if variant == 1 else 1.8
	var roof_transform := Transform3D(rot * Basis(Vector3.UP, PI * 0.5), at.call(Vector3(0, roof_base, 0)))
	batch.prism(roof_transform, d + 1.5, roof_h, w + 1.4, roof_color, "matte")
	# Ridge cap and eaves shadow.
	batch.box_at(at.call(Vector3(0, roof_base + roof_h - 0.06, 0)), Vector3(w + 1.6, 0.16, 0.5), yaw, roof_dark, "matte")
	batch.box_at(at.call(Vector3(0, roof_base + 0.03, 0)), Vector3(w + 1.5, 0.16, d + 1.5), yaw, roof_dark, "matte")

	# Door on the local +Z face.
	var door_local := Vector3(0, 0.56 + 1.05, d * 0.5 + 0.06)
	batch.box_at(at.call(door_local), Vector3(1.15, 2.1, 0.14), yaw, c["timber_dark"], "wood")
	batch.box_at(at.call(door_local + Vector3(0, 0.0, 0.06)), Vector3(0.9, 1.85, 0.06), yaw, c["timber_warm"], "wood")
	batch.box_at(at.call(door_local + Vector3(0.34, 0.05, 0.10)), Vector3(0.1, 0.1, 0.06), yaw, c["brass"], "stone")

	# Two windows on the front, one on each side.
	for sx: float in [-1.0, 1.0]:
		var wl := Vector3(sx * w * 0.27, 0.56 + 1.65, d * 0.5 + 0.08)
		batch.box_at(at.call(wl), Vector3(1.15, 1.05, 0.1), yaw, c["timber_dark"], "wood")
		batch.box_at(at.call(wl + Vector3(0, 0.0, 0.05)), Vector3(0.95, 0.85, 0.05), yaw, c["window"], "glow_warm")
		batch.box_at(at.call(wl + Vector3(0, 0.0, 0.09)), Vector3(0.07, 0.85, 0.04), yaw, c["timber_dark"], "wood")
	for sz: float in [-1.0, 1.0]:
		var wl2 := Vector3(w * 0.5 + 0.06, 0.56 + 1.7, sz * d * 0.25)
		batch.box_at(at.call(wl2), Vector3(0.1, 0.95, 1.0), yaw, c["timber_dark"], "wood")
		batch.box_at(at.call(wl2 + Vector3(0.05, 0.0, 0.0)), Vector3(0.05, 0.78, 0.82), yaw, c["window"], "glow_warm")

	# Chimney.
	var ch: Vector3 = at.call(Vector3(w * 0.28, roof_base + roof_h * 0.55, -d * 0.2))
	batch.box_at(ch, Vector3(0.8, 3.0, 0.8), yaw, c["stone_wall"], "stone")

	# Porch deck and small awning.
	batch.box_at(at.call(Vector3(0, 0.16, d * 0.5 + 1.1)), Vector3(3.2, 0.3, 2.2), yaw, c["timber_light"], "wood")
	for sx2: float in [-1.0, 1.0]:
		batch.box_at(at.call(Vector3(sx2 * 1.35, 1.25, d * 0.5 + 2.0)), Vector3(0.2, 2.2, 0.2), yaw, c["timber_dark"], "wood")
	batch.box_at(at.call(Vector3(0, 2.45, d * 0.5 + 1.6)), Vector3(3.4, 0.18, 2.4), yaw, roof_dark, "matte")

	batch.collider_box(at.call(Vector3(0, 0.56 + wall_h * 0.5, 0)), Vector3(w, wall_h + 0.6, d), yaw)
	batch.collider_box(at.call(Vector3(0, 0.16, d * 0.5 + 1.1)), Vector3(3.2, 0.4, 2.2), yaw)

	return {
		"door": at.call(Vector3(0, 0.0, d * 0.5 + 2.6)),
		"center": origin,
		"yaw": yaw,
		"size": Vector2(w, d),
	}


## The Wayfinder's Lodge: longer, with a veranda and a sign board.
static func lodge(batch: GeoBatch, origin: Vector3, yaw: float) -> Dictionary:
	var c := p()
	var info := timber_house(batch, origin, yaw, 2, Vector2(12.5, 8.0))
	var rot := Basis(Vector3.UP, yaw)
	var at := func(local: Vector3) -> Vector3:
		return origin + rot * local

	# Deep veranda with a heavy beam and hanging lanterns.
	batch.box_at(at.call(Vector3(0, 0.2, 5.6)), Vector3(9.5, 0.34, 3.0), yaw, c["timber_light"], "wood")
	batch.box_at(at.call(Vector3(0, 3.1, 6.9)), Vector3(9.8, 0.34, 0.4), yaw, c["timber_dark"], "wood")
	for i in 4:
		var x := -4.2 + 2.8 * float(i)
		batch.box_at(at.call(Vector3(x, 1.7, 6.9)), Vector3(0.26, 3.2, 0.26), yaw, c["timber_dark"], "wood")
		batch.collider_box(at.call(Vector3(x, 1.7, 6.9)), Vector3(0.3, 3.2, 0.3), yaw)
	batch.box_at(at.call(Vector3(0, 3.5, 5.9)), Vector3(10.2, 0.22, 3.6), yaw, c["thatch_dark"], "matte")

	# Lanterns under the veranda beam.
	for sx: float in [-3.4, 3.4]:
		batch.box_at(at.call(Vector3(sx, 2.7, 6.6)), Vector3(0.5, 0.6, 0.5), yaw, c["brass"], "stone")
		batch.box_at(at.call(Vector3(sx, 2.68, 6.6)), Vector3(0.36, 0.42, 0.36), yaw, c["window"], "glow_warm")

	# Sign board beside the door.
	batch.box_at(at.call(Vector3(3.6, 1.4, 5.4)), Vector3(0.2, 2.4, 0.2), yaw, c["timber_dark"], "wood")
	batch.box_at(at.call(Vector3(3.6, 2.4, 5.4)), Vector3(1.9, 0.9, 0.16), yaw, c["timber_warm"], "wood")
	batch.box_at(at.call(Vector3(3.6, 2.4, 5.32)), Vector3(1.6, 0.66, 0.05), yaw, c["cloth_cream"], "matte")
	batch.collider_box(at.call(Vector3(3.6, 1.4, 5.4)), Vector3(0.4, 2.6, 0.4), yaw)

	batch.collider_box(at.call(Vector3(0, 0.2, 5.6)), Vector3(9.5, 0.4, 3.0), yaw)
	info["door"] = at.call(Vector3(0, 0.0, 7.4))
	info["veranda"] = at.call(Vector3(0, 0.0, 5.4))
	return info


static func farm_beds(batch: GeoBatch, origin: Vector3, yaw: float, rows: int = 2, cols: int = 2) -> Array:
	var c := p()
	var rot := Basis(Vector3.UP, yaw)
	var out: Array = []
	var spacing := Vector2(2.6, 2.2)
	for r in rows:
		for col in cols:
			var local := Vector3((float(col) - float(cols - 1) * 0.5) * spacing.x, 0.0,
				(float(r) - float(rows - 1) * 0.5) * spacing.y)
			var pos := origin + rot * local
			batch.box_at(pos + Vector3(0, 0.14, 0), Vector3(2.0, 0.28, 1.6), yaw, c["timber_dark"], "wood")
			batch.box_at(pos + Vector3(0, 0.26, 0), Vector3(1.74, 0.16, 1.34), yaw, c["soil"], "matte")
			out.append(pos)
	return out


static func well(batch: GeoBatch, origin: Vector3) -> void:
	var c := p()
	batch.cylinder(Transform3D(Basis(), origin + Vector3(0, 0.45, 0)), 1.35, 0.9, 10, c["stone_wall"], "stone")
	batch.cylinder(Transform3D(Basis(), origin + Vector3(0, 0.92, 0)), 1.12, 0.1, 10, Color(0.20, 0.26, 0.30), "gloss")
	for sx: float in [-1.0, 1.0]:
		batch.box_at(origin + Vector3(sx * 1.0, 1.8, 0), Vector3(0.22, 1.9, 0.22), 0.0, c["timber_dark"], "wood")
	batch.prism(Transform3D(Basis(Vector3.UP, PI * 0.5), origin + Vector3(0, 2.7, 0)), 2.4, 0.9, 2.6, c["thatch"], "matte")
	batch.collider_box(origin + Vector3(0, 0.6, 0), Vector3(2.7, 1.2, 2.7))


static func fence_line(batch: GeoBatch, from: Vector3, to: Vector3, post_spacing: float = 2.2) -> void:
	var c := p()
	var delta := to - from
	var length := delta.length()
	if length < 0.5:
		return
	var dir := delta / length
	var yaw := atan2(dir.x, dir.z)
	var count := maxi(2, int(length / post_spacing))
	for i in count + 1:
		var pos := from + dir * (length * float(i) / float(count))
		batch.box_at(pos + Vector3(0, 0.55, 0), Vector3(0.16, 1.1, 0.16), yaw, c["timber_dark"], "wood")
	for i in count:
		var a := from + dir * (length * (float(i) + 0.5) / float(count))
		batch.box_at(a + Vector3(0, 0.86, 0), Vector3(0.09, 0.11, post_spacing + 0.2), yaw, c["timber_warm"], "wood")
		batch.box_at(a + Vector3(0, 0.48, 0), Vector3(0.09, 0.11, post_spacing + 0.2), yaw, c["timber_warm"], "wood")


static func tree(batch: GeoBatch, origin: Vector3, variant: int, scale: float = 1.0) -> void:
	var c := p()
	var leaf: Color = [c["leaf_a"], c["leaf_b"], c["leaf_c"], c["leaf_gold"]][variant % 4]
	var trunk_h := (2.4 + 1.4 * float(variant % 3)) * scale
	batch.cylinder(Transform3D(Basis(), origin + Vector3(0, trunk_h * 0.5, 0)), 0.24 * scale, trunk_h, 6, c["bark"], "wood")
	var crown_y := trunk_h * 0.78
	# Chunky low-poly crown: three stacked boxes, narrowing.
	batch.box_at(origin + Vector3(0, crown_y + 0.9 * scale, 0), Vector3(2.6, 1.7, 2.4) * scale,
		float(variant) * 0.4, leaf, "foliage")
	batch.box_at(origin + Vector3(0.2, crown_y + 2.1 * scale, -0.2), Vector3(1.9, 1.5, 1.8) * scale,
		float(variant) * 0.9, leaf.darkened(0.06), "foliage")
	batch.box_at(origin + Vector3(-0.3, crown_y + 3.0 * scale, 0.3), Vector3(1.2, 1.2, 1.1) * scale,
		float(variant) * 1.3, leaf.lightened(0.05), "foliage")
	batch.collider_box(origin + Vector3(0, trunk_h * 0.5, 0), Vector3(0.6, trunk_h, 0.6))


static func bush(batch: GeoBatch, origin: Vector3, variant: int) -> void:
	var c := p()
	var leaf: Color = [c["leaf_a"], c["leaf_b"], c["leaf_c"]][variant % 3]
	batch.box_at(origin + Vector3(0, 0.55, 0), Vector3(1.5, 1.1, 1.3), float(variant) * 0.7, leaf, "foliage")
	batch.box_at(origin + Vector3(0.4, 0.95, 0.2), Vector3(0.95, 0.8, 0.9), float(variant) * 1.1, leaf.lightened(0.06), "foliage")


static func rock(batch: GeoBatch, origin: Vector3, size: float, yaw: float) -> void:
	var c := p()
	batch.box_at(origin + Vector3(0, size * 0.45, 0), Vector3(size, size * 0.9, size * 0.85), yaw, c["rock"], "stone")
	batch.box_at(origin + Vector3(size * 0.3, size * 0.2, -size * 0.2), Vector3(size * 0.7, size * 0.5, size * 0.6),
		yaw + 0.4, c["rock_dark"], "stone")
	batch.collider_box(origin + Vector3(0, size * 0.4, 0), Vector3(size, size * 0.9, size * 0.85), yaw)


static func flowers(batch: GeoBatch, origin: Vector3, count: int, seed_value: int) -> void:
	var c := p()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var colors := [c["flower_white"], c["flower_gold"], c["flower_pink"]]
	for i in count:
		var offset := Vector3(rng.randf_range(-1.6, 1.6), 0.0, rng.randf_range(-1.6, 1.6))
		var pos := origin + offset
		var h := rng.randf_range(0.22, 0.44)
		batch.box_at(pos + Vector3(0, h * 0.5, 0), Vector3(0.05, h, 0.05), 0.0, c["grass_dark"], "matte")
		batch.box_at(pos + Vector3(0, h + 0.04, 0), Vector3(0.2, 0.12, 0.2), rng.randf() * PI,
			colors[rng.randi() % colors.size()], "matte")


static func lantern_post(batch: GeoBatch, origin: Vector3, yaw: float = 0.0) -> void:
	var c := p()
	batch.box_at(origin + Vector3(0, 1.3, 0), Vector3(0.18, 2.6, 0.18), yaw, c["iron"], "stone")
	batch.box_at(origin + Vector3(0, 2.55, 0), Vector3(0.5, 0.24, 0.5), yaw, c["iron"], "stone")
	batch.box_at(origin + Vector3(0, 2.3, 0), Vector3(0.34, 0.42, 0.34), yaw, c["window"], "glow_warm")
	batch.collider_box(origin + Vector3(0, 1.3, 0), Vector3(0.3, 2.6, 0.3))


static func signpost(batch: GeoBatch, origin: Vector3, yaw: float, boards: int = 1) -> void:
	var c := p()
	batch.box_at(origin + Vector3(0, 1.2, 0), Vector3(0.18, 2.4, 0.18), yaw, c["timber_dark"], "wood")
	for i in boards:
		batch.box_at(origin + Vector3(0, 1.7 - 0.4 * float(i), 0), Vector3(1.5, 0.34, 0.12), yaw,
			c["timber_warm"], "wood")
		batch.box_at(origin + Vector3(0, 1.7 - 0.4 * float(i), 0), Vector3(1.3, 0.2, 0.15), yaw,
			c["cloth_cream"], "matte")
	batch.collider_box(origin + Vector3(0, 1.2, 0), Vector3(0.25, 2.4, 0.25), yaw)


## A stone shrine arch with three lantern niches. Returns approach + lantern anchors.
static func shrine(batch: GeoBatch, origin: Vector3, yaw: float) -> Dictionary:
	var c := p()
	var rot := Basis(Vector3.UP, yaw)
	var at := func(local: Vector3) -> Vector3:
		return origin + rot * local
	# Stepped platform.
	batch.box_at(at.call(Vector3(0, 0.2, 0)), Vector3(9.0, 0.4, 7.0), yaw, c["shrine_stone"], "stone")
	batch.box_at(at.call(Vector3(0, 0.52, 0)), Vector3(7.4, 0.24, 5.6), yaw, c["stone_shade"], "stone")
	# Two pillars and a lintel.
	for sx: float in [-1.0, 1.0]:
		batch.box_at(at.call(Vector3(sx * 2.6, 2.2, -1.6)), Vector3(1.0, 3.6, 1.0), yaw, c["shrine_stone"], "stone")
		batch.collider_box(at.call(Vector3(sx * 2.6, 2.2, -1.6)), Vector3(1.0, 3.6, 1.0), yaw)
	batch.box_at(at.call(Vector3(0, 4.15, -1.6)), Vector3(6.4, 0.7, 1.2), yaw, c["shrine_stone"], "stone")
	batch.box_at(at.call(Vector3(0, 4.6, -1.6)), Vector3(7.0, 0.24, 1.6), yaw, c["ruin_moss"], "stone")
	# Back wall with a listening bowl.
	batch.box_at(at.call(Vector3(0, 1.9, -3.1)), Vector3(6.0, 3.6, 0.6), yaw, c["shrine_stone"], "stone")
	batch.box_at(at.call(Vector3(0, 1.1, -2.7)), Vector3(1.4, 0.5, 1.4), yaw, c["stone_shade"], "stone")
	batch.cylinder(Transform3D(rot, at.call(Vector3(0, 1.45, -2.7))), 0.5, 0.24, 8, c["brass"], "stone")

	var lanterns: Array = []
	for i in 3:
		var lx := -2.4 + 2.4 * float(i)
		var lpos: Vector3 = at.call(Vector3(lx, 0.0, 0.6))
		batch.box_at(lpos + Vector3(0, 0.45, 0), Vector3(0.7, 0.9, 0.7), yaw, c["shrine_stone"], "stone")
		lanterns.append(lpos + Vector3(0, 1.1, 0))
		batch.collider_box(lpos + Vector3(0, 0.45, 0), Vector3(0.7, 0.9, 0.7), yaw)

	return {
		"lanterns": lanterns,
		"center": at.call(Vector3(0, 0.0, 0.0)),
		"approach": at.call(Vector3(0, 0.0, 4.0)),
	}


## Bridge deck that appears only when repaired. Returns anchor points.
static func bridge(batch: GeoBatch, from: Vector3, to: Vector3, width: float = 2.8) -> Dictionary:
	var c := p()
	var delta := to - from
	var length := delta.length()
	var dir := delta / length
	dir.y = 0.0
	dir = dir.normalized()
	var yaw := atan2(dir.x, dir.z)
	var y := maxf(from.y, to.y) + 0.35
	var span := length / 0.9
	for i in int(span):
		var pos := from.lerp(to, float(i) / span)
		pos.y = y
		batch.box_at(pos, Vector3(width, 0.18, length / span + 0.06), yaw, c["timber_light"], "wood")
	# Stringers and rails.
	for sx: float in [-1.0, 1.0]:
		var side := Vector3(cos(yaw), 0.0, -sin(yaw)) * (width * 0.5 - 0.1) * float(sx)
		var mid := (from + to) * 0.5
		mid.y = y - 0.24
		batch.box_at(mid + side, Vector3(0.18, 0.3, length), yaw, c["timber_dark"], "wood")
		for i in 4:
			var t := float(i) / 3.0
			var p2 := from.lerp(to, t)
			p2.y = y
			batch.box_at(p2 + side + Vector3(0, 0.55, 0), Vector3(0.14, 1.1, 0.14), yaw, c["timber_dark"], "wood")
			# post caps are added by the caller so the bridge can be swapped out
		batch.box_at(mid + side + Vector3(0, 0.98, 0), Vector3(0.1, 0.12, length), yaw, c["timber_warm"], "wood")
	batch.collider_box(Vector3((from.x + to.x) * 0.5, y - 0.1, (from.z + to.z) * 0.5), Vector3(width, 0.36, length), yaw)
	return {"center": Vector3((from.x + to.x) * 0.5, y, (from.z + to.z) * 0.5), "yaw": yaw, "length": length}


static func mill_wheel(batch: GeoBatch, origin: Vector3, yaw: float) -> void:
	var c := p()
	batch.cylinder(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5), origin),
		2.4, 0.5, 12, c["timber_dark"], "wood")
	for i in 8:
		var a := TAU * float(i) / 8.0
		var dir := Vector3(cos(a), sin(a), 0.0)
		batch.box_at(origin + Vector3(dir.x, dir.y, 0.0) * 1.2, Vector3(0.22, 2.3, 0.24), 0.0,
			c["timber_warm"], "wood")
	batch.box_at(origin + Vector3(0, 0, 0), Vector3(0.5, 0.5, 0.9), 0.0, c["iron"], "stone")


static func distant_landmark(batch: GeoBatch, origin: Vector3, height: float) -> void:
	# A single stone tower legible from the overlook.
	var c := p()
	batch.box_at(origin + Vector3(0, height * 0.5, 0), Vector3(5.0, height, 5.0), 0.0, c["rock_dark"], "stone")
	batch.prism(Transform3D(Basis(), origin + Vector3(0, height, 0)), 6.0, 3.2, 6.0, c["rock"], "stone")


static func smoke_plume(origin: Vector3) -> GPUParticles3D:
	## A very small, very cheap chimney wisp. 12 particles, no collision, no
	## turbulence — enough to make the lodge read as lived in.
	var p := GPUParticles3D.new()
	p.amount = 12
	p.lifetime = 4.5
	p.position = origin
	p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 9, 6))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3(0.18, 0.05, 0)
	pm.scale_min = 0.4
	pm.scale_max = 0.9
	pm.color = Color(0.85, 0.85, 0.88, 0.28)
	p.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.55, 0.55)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.86, 0.90, 0.32)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.material = mat
	p.draw_pass_1 = qm
	p.emitting = true
	return p
