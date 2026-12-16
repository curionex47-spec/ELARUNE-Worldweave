class_name Terrain
extends Node3D

## Procedural Hearthvale heightfield.
##
## One merged, flat-shaded, vertex-coloured mesh carries the whole ground read:
## grass rising to rock, a carved millrace with a sand bed, and the worn paths.
## A coarser duplicate supplies collision so physics stays cheap.

const EXTENT := 82.0
const VISUAL_STEP := 2.0
const COLLISION_STEP := 2.6
const WATER_Y := -1.55

var height_noise: FastNoiseLite
var detail_noise: FastNoiseLite

var _visual_mesh: MeshInstance3D
var _water_mesh: MeshInstance3D
var _water_material: ShaderMaterial
var _visual_triangles: int = 0


func _init() -> void:
	height_noise = FastNoiseLite.new()
	height_noise.seed = 20261211
	height_noise.frequency = 0.028
	height_noise.fractal_octaves = 3
	height_noise.fractal_lacunarity = 2.1
	height_noise.fractal_gain = 0.5

	detail_noise = FastNoiseLite.new()
	detail_noise.seed = 7319
	detail_noise.frequency = 0.11
	detail_noise.fractal_octaves = 2


func build() -> void:
	_build_ground()
	_build_water()
	_build_collision()
	_build_distant_hills()


# ------------------------------------------------------------------ heighting ---

func stream_center_z(x: float) -> float:
	return 16.0 + 3.0 * sin(x * 0.062)


func height_at(x: float, z: float) -> float:
	var base := 0.0
	var radius := Vector2(x, z).length()
	var edge := clampf((radius - 40.0) / 46.0, 0.0, 1.0)
	base += pow(edge, 1.65) * 17.0
	base += height_noise.get_noise_2d(x, z) * 1.55
	base += detail_noise.get_noise_2d(x * 2.1, z * 2.1) * 0.30

	# The settlement terrace: flatten the middle so buildings and paths sit true.
	var terrace := 1.0 - clampf((Vector2(x, z + 2.0).length() - 17.0) / 27.0, 0.0, 1.0)
	base = lerpf(base, 0.0, terrace * 0.93)

	# Millrace channel.
	var d := absf(z - stream_center_z(x))
	if d < 10.0:
		var carve := smoothstep(10.0, 2.2, d)
		base = lerpf(base, -2.75, carve)

	# The shrine hill, across the water.
	var shrine_d := Vector2(x + 42.0, z - 34.0).length()
	if shrine_d < 16.0:
		var lift := 1.0 - smoothstep(4.0, 16.0, shrine_d)
		base += lift * 2.2

	# Overlook rise.
	var over_d := Vector2(x - 34.0, z + 42.0).length()
	if over_d < 20.0:
		base += (1.0 - smoothstep(6.0, 20.0, over_d)) * 3.4

	return base


func ground_color(x: float, z: float, height: float) -> Color:
	var p := WorldMaterials.palette()
	var d_stream := absf(z - stream_center_z(x))
	var scatter := detail_noise.get_noise_2d(x * 3.4, z * 3.4)

	if d_stream < 6.2 and height < -1.2:
		return p["sand"].lerp(p["gravel"], 0.45 + 0.25 * scatter)
	if d_stream < 9.0 and height < -0.6:
		return p["sand"].lerp(p["moss"], 0.35 + 0.2 * scatter)

	var path_w := path_weight(x, z)
	if path_w > 0.35:
		return p["path"].lerp(p["gravel"], 0.3 + 0.2 * scatter)

	# Slope read: steep ground shows rock.
	var hx := height_at(x + 1.2, z) - height_at(x - 1.2, z)
	var hz := height_at(x, z + 1.2) - height_at(x, z - 1.2)
	var slope := sqrt(hx * hx + hz * hz) / 2.4
	if slope > 0.55:
		return p["rock"].lerp(p["rock_dark"], clampf(slope - 0.4, 0.0, 1.0))

	var grass: Color = p["grass_mid"].lerp(p["grass_light"], 0.5 + 0.5 * scatter)
	grass = grass.lerp(p["grass_dark"], clampf((height + 1.0) / 9.0, 0.0, 0.7))
	if d_stream < 12.0:
		grass = grass.lerp(p["moss"], 0.35)
	if height > 7.0:
		grass = grass.lerp(p["rock"], clampf((height - 7.0) / 8.0, 0.0, 0.7))
	return grass


## How strongly a point belongs to a worn path (0 = grass, 1 = centre of path).
func path_weight(x: float, z: float) -> float:
	var best := 0.0
	# Hearthvale street, east-west.
	best = maxf(best, _segment_weight(x, z, -34.0, 0.0, 34.0, 0.0, 3.4))
	# Lane from the street down to the lodge door.
	best = maxf(best, _segment_weight(x, z, -8.0, 0.0, -8.0, -6.5, 2.4))
	# Track from the street out to the bridge.
	best = maxf(best, _segment_weight(x, z, 10.0, 0.0, 10.0, 12.0, 2.2))
	# Path across the bridge and up to the shrine.
	best = maxf(best, _segment_weight(x, z, 10.5, 20.5, -8.0, 24.0, 2.0))
	best = maxf(best, _segment_weight(x, z, -8.0, 24.0, -38.0, 30.0, 1.8))
	# Mill lane.
	best = maxf(best, _segment_weight(x, z, 16.0, 0.0, 26.0, 14.0, 2.0))
	return best


func _segment_weight(px: float, pz: float, ax: float, az: float, bx: float, bz: float, half_width: float) -> float:
	var ab := Vector2(bx - ax, bz - az)
	var ap := Vector2(px - ax, pz - az)
	var len2 := ab.length_squared()
	if len2 < 0.0001:
		return 0.0
	var t := clampf(ap.dot(ab) / len2, 0.0, 1.0)
	var closest := Vector2(ax, az) + ab * t
	var dist := Vector2(px, pz).distance_to(closest)
	return 1.0 - smoothstep(half_width * 0.45, half_width, dist)


# --------------------------------------------------------------------- meshes ---

func _build_ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := int(EXTENT * 2.0 / VISUAL_STEP)
	for ix in steps:
		for iz in steps:
			var x0 := -EXTENT + float(ix) * VISUAL_STEP
			var z0 := -EXTENT + float(iz) * VISUAL_STEP
			var x1 := x0 + VISUAL_STEP
			var z1 := z0 + VISUAL_STEP
			var h00 := height_at(x0, z0)
			var h10 := height_at(x1, z0)
			var h11 := height_at(x1, z1)
			var h01 := height_at(x0, z1)
			var c00 := ground_color(x0, z0, h00)
			var c10 := ground_color(x1, z0, h10)
			var c11 := ground_color(x1, z1, h11)
			var c01 := ground_color(x0, z1, h01)

			var v00 := Vector3(x0, h00, z0)
			var v10 := Vector3(x1, h10, z0)
			var v11 := Vector3(x1, h11, z1)
			var v01 := Vector3(x0, h01, z1)

			var n_a := (v10 - v00).cross(v11 - v00).normalized()
			if n_a.y < 0.0:
				n_a = -n_a
			var n_b := (v11 - v00).cross(v01 - v00).normalized()
			if n_b.y < 0.0:
				n_b = -n_b

			_add_terrain_tri(st, v00, v10, v11, n_a, (c00 + c10 + c11) / 3.0)
			_add_terrain_tri(st, v00, v11, v01, n_b, (c00 + c11 + c01) / 3.0)

	var mesh := st.commit()
	_visual_mesh = MeshInstance3D.new()
	_visual_mesh.name = "GroundMesh"
	_visual_mesh.mesh = mesh
	_visual_mesh.material_override = WorldMaterials.get_material("matte")
	_visual_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_visual_mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(_visual_mesh)


func _add_terrain_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, color: Color) -> void:
	# Godot wants clockwise front faces; orient against the up normal.
	if (b - a).cross(c - a).dot(n) > 0.0:
		var tmp := b
		b = c
		c = tmp
	for v in [a, b, c]:
		st.set_color(color)
		st.set_normal(n)
		st.add_vertex(v)
	_visual_triangles += 1


func _build_water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := int(EXTENT * 2.0 / VISUAL_STEP)
	var count := 0
	for ix in steps:
		for iz in steps:
			var x0 := -EXTENT + float(ix) * VISUAL_STEP
			var z0 := -EXTENT + float(iz) * VISUAL_STEP
			var cx := x0 + VISUAL_STEP * 0.5
			var cz := z0 + VISUAL_STEP * 0.5
			var d := absf(cz - stream_center_z(cx))
			if d > 5.6:
				continue
			if cz > 30.0 or cz < 6.0:
				continue
			var x1 := x0 + VISUAL_STEP
			var z1 := z0 + VISUAL_STEP
			var u0 := clampf((absf(z0 - stream_center_z(x0)) / 5.6), 0.0, 1.0)
			var u1 := clampf((absf(z1 - stream_center_z(x0)) / 5.6), 0.0, 1.0)
			var y := WATER_Y
			var a := Vector3(x0, y, z0)
			var b := Vector3(x1, y, z0)
			var c := Vector3(x1, y, z1)
			var e := Vector3(x0, y, z1)
			st.set_color(Color.WHITE)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(u0, x0 * 0.08))
			st.add_vertex(a)
			st.set_uv(Vector2(u0, x1 * 0.08))
			st.add_vertex(b)
			st.set_uv(Vector2(u1, x1 * 0.08))
			st.add_vertex(c)
			st.set_uv(Vector2(u1, x1 * 0.08))
			st.add_vertex(c)
			st.set_uv(Vector2(u1, x0 * 0.08))
			st.add_vertex(e)
			st.set_uv(Vector2(u0, x0 * 0.08))
			st.add_vertex(a)
			count += 2
	if count == 0:
		return
	var mesh := st.commit()
	var mat := WorldMaterials.get_material("water")
	_water_material = mat as ShaderMaterial
	_water_mesh = MeshInstance3D.new()
	_water_mesh.name = "Millrace"
	_water_mesh.mesh = mesh
	_water_mesh.material_override = mat
	_water_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water_mesh)


func set_moon_strength(value: float) -> void:
	if _water_material != null:
		_water_material.set_shader_parameter("moon_strength", value)


func _build_collision() -> void:
	var faces := PackedVector3Array()
	var steps := int(EXTENT * 2.0 / COLLISION_STEP)
	for ix in steps:
		for iz in steps:
			var x0 := -EXTENT + float(ix) * COLLISION_STEP
			var z0 := -EXTENT + float(iz) * COLLISION_STEP
			var x1 := x0 + COLLISION_STEP
			var z1 := z0 + COLLISION_STEP
			var v00 := Vector3(x0, height_at(x0, z0), z0)
			var v10 := Vector3(x1, height_at(x1, z0), z0)
			var v11 := Vector3(x1, height_at(x1, z1), z1)
			var v01 := Vector3(x0, height_at(x0, z1), z1)
			# Godot's ConcavePolygonShape3D treats a face as solid when its
			# vertices are COUNTER-CLOCKWISE seen from the front, so the ground
			# must wind CCW viewed from above or the player falls straight
			# through it. v00 -> v01 -> v11 is CCW from above (+Y normal).
			faces.append(v00)
			faces.append(v01)
			faces.append(v11)
			faces.append(v00)
			faces.append(v11)
			faces.append(v10)

	var body := StaticBody3D.new()
	body.name = "GroundBody"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true  # Jolt ray queries miss single-sided concave faces from above (verified headless)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.name = "GroundShape"
	body.add_child(cs)


## Cheap unlit silhouette ring so the world has a horizon instead of an edge.
func _build_distant_hills() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 64
	var inner := 92.0
	var outer := 300.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 4411
	for i in segments:
		var a0 := TAU * float(i) / float(segments)
		var a1 := TAU * float(i + 1) / float(segments)
		var h0 := 12.0 + rng.randf_range(-2.0, 26.0)
		var h1 := 12.0 + rng.randf_range(-2.0, 26.0)
		var p0 := Vector3(cos(a0) * inner, 4.0, sin(a0) * inner)
		var p1 := Vector3(cos(a1) * inner, 4.0, sin(a1) * inner)
		var q0 := Vector3(cos(a0) * outer, h0, sin(a0) * outer)
		var q1 := Vector3(cos(a1) * outer, h1, sin(a1) * outer)
		var n := Vector3(-cos(a0), 0.3, -sin(a0)).normalized()
		for v in [[p0, q1, p1], [p0, q0, q1]]:
			var tri_pts: Array = v
			var a: Vector3 = tri_pts[0]
			var b: Vector3 = tri_pts[1]
			var c: Vector3 = tri_pts[2]
			if (b - a).cross(c - a).dot(n) > 0.0:
				var tmp := b
				b = c
				c = tmp
			for pt in [a, b, c]:
				st.set_color(Color(0.42, 0.47, 0.55))
				st.set_normal(n)
				st.add_vertex(pt)

	var mi := MeshInstance3D.new()
	mi.name = "DistantHills"
	mi.mesh = st.commit()
	mi.material_override = WorldMaterials.flat(Color(0.42, 0.47, 0.55), 1.0, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func success_hint() -> String:
	return "terrain: %d triangles, water ribbon %s" % [
		_visual_triangles,
		"present" if _water_mesh != null else "MISSING",
	]
