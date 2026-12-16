extends Node3D
## M2 premium visual benchmark — Hearthvale composition, built from scratch.
## Original procedural geometry/materials only; no HOLD assets, no old code.
## Placeholder-tracked items are named PLACEHOLDER_* in the register.

var director: EnvironmentDirector
var sun: DirectionalLight3D
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 17122026
	director = EnvironmentDirector.new()
	add_child(director)
	_build_environment()
	_build_terrain()
	_build_river()
	_build_cottage(Vector3(-4, 0, -10))
	_build_vegetation()
	_build_rocks_and_path()
	_spawn_player()
	_build_hud()

func height_at(x: float, z: float) -> float:
	var h := sin(x * 0.08) * cos(z * 0.07) * 1.6 + sin(x * 0.02 + z * 0.03) * 2.4
	var river_d := absf(z - (6.0 + sin(x * 0.12) * 2.0))
	h = lerpf(-1.5, h, clampf(river_d / 6.0, 0.0, 1.0))
	var flat := clampf(Vector2(x + 4, z + 10).length() / 12.0, 0.0, 1.0)
	return lerpf(0.4, h, flat) + clampf((Vector2(x, z).length() - 34.0) / 30.0, 0.0, 1.0) * 9.0

func _mat(color: Color, rough: float = 0.85, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.42, 0.72)
	sky_mat.sky_horizon_color = Color(0.86, 0.78, 0.62)
	sky_mat.ground_bottom_color = Color(0.16, 0.2, 0.14)
	sky_mat.ground_horizon_color = Color(0.62, 0.6, 0.5)
	sky_mat.sun_angle_max = 18.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.8, 0.78)
	env.fog_density = 0.0012
	env.glow_enabled = Settings.quality != "low"
	env.glow_intensity = 0.35
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-42), deg_to_rad(-38), 0)
	sun.light_color = Color(1.0, 0.92, 0.8)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)

func _build_terrain() -> void:
	var size := 110.0
	var steps := 88
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in steps:
		for iz in steps:
			var x0 := -size / 2 + size * ix / steps
			var z0 := -size / 2 + size * iz / steps
			var x1 := -size / 2 + size * (ix + 1) / steps
			var z1 := -size / 2 + size * (iz + 1) / steps
			var quad := [Vector3(x0, height_at(x0, z0), z0), Vector3(x0, height_at(x0, z1), z1),
				Vector3(x1, height_at(x1, z1), z1), Vector3(x1, height_at(x1, z0), z0)]
			for idx in [0, 2, 1, 0, 3, 2]:
				var v: Vector3 = quad[idx]
				st.set_color(_terrain_color(v))
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	mi.material_override = m
	add_child(mi)
	# collision
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(mi.mesh.get_faces())
	shape.backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)

func _terrain_color(v: Vector3) -> Color:
	var river_d := absf(v.z - (6.0 + sin(v.x * 0.12) * 2.0))
	var n := sin(v.x * 1.7) * sin(v.z * 1.9) * 0.5 + 0.5
	var grass := Color(0.24, 0.46, 0.18).lerp(Color(0.45, 0.62, 0.24), n)
	if v.y > 5.0:
		grass = grass.lerp(Color(0.45, 0.44, 0.42), clampf((v.y - 5.0) / 5.0, 0.0, 1.0))
	if river_d < 4.2:
		grass = grass.lerp(Color(0.72, 0.64, 0.46), clampf(1.0 - river_d / 4.2, 0.0, 1.0))
	var path_d := absf(v.x + 4.0 + sin(v.z * 0.4) * 0.8)
	if v.z > -9.0 and v.z < 4.0 and path_d < 1.5:
		grass = grass.lerp(Color(0.58, 0.52, 0.44), 0.8)
	return grass

func _build_river() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 60
	for i in segments:
		var x0 := -55.0 + 110.0 * i / segments
		var x1 := -55.0 + 110.0 * (i + 1) / segments
		var c0 := 6.0 + sin(x0 * 0.12) * 2.0
		var c1 := 6.0 + sin(x1 * 0.12) * 2.0
		var w := 3.4
		var quad := [Vector3(x0, -0.55, c0 - w), Vector3(x0, -0.55, c0 + w),
			Vector3(x1, -0.55, c1 + w), Vector3(x1, -0.55, c1 - w)]
		var uvs := [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]
		# shore factor peaks at both banks via uv.y remapped in shader use:
		for idx in [0, 2, 1, 0, 3, 2]:
			st.set_uv(Vector2(uvs[idx].x, absf(uvs[idx].y * 2.0 - 1.0)))
			st.add_vertex(quad[idx])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/water.gdshader")
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, rough: float = 0.85, emission: float = 0.0, rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.rotation.y = rot_y
	mi.material_override = _mat(color, rough, emission)
	parent.add_child(mi)
	return mi

func _build_cottage(origin: Vector3) -> void:
	var root := Node3D.new()
	root.position = origin + Vector3(0, height_at(origin.x, origin.z), 0)
	add_child(root)
	var plaster := Color(0.92, 0.85, 0.72)
	var timber := Color(0.36, 0.24, 0.15)
	var roof_red := Color(0.72, 0.24, 0.12)
	_box(root, Vector3(0, 0.3, 0), Vector3(7.4, 0.6, 5.8), Color(0.5, 0.48, 0.45))  # stone plinth
	_box(root, Vector3(0, 2.0, 0), Vector3(6.8, 2.9, 5.2), plaster)
	# timber frame
	for sx in [-3.3, -1.1, 1.1, 3.3]:
		_box(root, Vector3(sx, 2.0, 2.63), Vector3(0.22, 2.9, 0.08), timber)
		_box(root, Vector3(sx, 2.0, -2.63), Vector3(0.22, 2.9, 0.08), timber)
	_box(root, Vector3(0, 3.35, 2.63), Vector3(6.9, 0.24, 0.08), timber)
	_box(root, Vector3(0, 0.75, 2.63), Vector3(6.9, 0.24, 0.08), timber)
	# steep shingled roof: layered slabs
	for side in [-1.0, 1.0]:
		for layer in 5:
			var t := layer / 5.0
			var slab := _box(root, Vector3(0, 3.6 + t * 2.1, side * (2.9 - t * 2.55)),
				Vector3(7.8 - t * 0.5, 0.16, 1.15), roof_red.lerp(Color(0.55, 0.16, 0.08), t), 0.8)
			slab.rotation.x = side * deg_to_rad(38)
	_box(root, Vector3(0, 5.85, 0), Vector3(7.4, 0.3, 0.7), Color(0.5, 0.15, 0.07))
	# gable triangles via prism
	for sx in [-3.38, 3.38]:
		var prism := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.18, 2.3, 5.2)
		prism.mesh = pm
		prism.position = Vector3(sx, 4.55, 0)
		prism.material_override = _mat(plaster.darkened(0.08))
		root.add_child(prism)
	# chimney + door + windows + porch
	_box(root, Vector3(2.2, 5.6, -0.8), Vector3(0.8, 2.2, 0.8), Color(0.55, 0.42, 0.38))
	_box(root, Vector3(2.2, 6.8, -0.8), Vector3(1.0, 0.22, 1.0), Color(0.45, 0.34, 0.3))
	_box(root, Vector3(-1.6, 1.55, 2.66), Vector3(1.05, 2.1, 0.1), Color(0.3, 0.19, 0.11))
	_box(root, Vector3(-1.25, 1.55, 2.74), Vector3(0.09, 0.09, 0.09), Color(0.85, 0.65, 0.25), 0.4)
	for wx in [0.6, 2.4, -3.0]:
		_box(root, Vector3(wx, 2.2, 2.66), Vector3(0.85, 0.95, 0.08), timber)
		_box(root, Vector3(wx, 2.2, 2.7), Vector3(0.68, 0.78, 0.05), Color(1.0, 0.78, 0.42), 0.3, 1.6)
		_box(root, Vector3(wx, 2.2, 2.74), Vector3(0.07, 0.78, 0.03), timber)
		_box(root, Vector3(wx, 2.2, 2.74), Vector3(0.68, 0.07, 0.03), timber)
	for px in [-2.6, -0.6]:
		_box(root, Vector3(px, 1.4, 3.9), Vector3(0.16, 2.8, 0.16), timber)
	var porch_roof := _box(root, Vector3(-1.6, 2.95, 3.55), Vector3(2.8, 0.14, 1.9), roof_red.darkened(0.1))
	porch_roof.rotation.x = deg_to_rad(18)
	# lantern posts + fence
	for i in 4:
		var lx := -3.0 + i * 2.2
		_box(root, Vector3(lx, 0.8, 6.5), Vector3(0.1, 1.6, 0.1), Color(0.2, 0.16, 0.12))
		_box(root, Vector3(lx, 1.75, 6.5), Vector3(0.3, 0.36, 0.3), Color(1.0, 0.72, 0.35), 0.4, 2.2)
	for i in 9:
		_box(root, Vector3(-5.5 + i * 1.35, 0.45, 7.6), Vector3(0.12, 0.9, 0.12), timber.lightened(0.1))
	_box(root, Vector3(0, 0.68, 7.6), Vector3(11.2, 0.1, 0.07), timber.lightened(0.05))

func _tree(pos: Vector3, scale_f: float, pine: bool) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_f
	root.rotation.y = rng.randf() * TAU
	add_child(root)
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.14
	tm.bottom_radius = 0.3
	tm.height = 2.6
	trunk.mesh = tm
	trunk.position.y = 1.3
	trunk.material_override = _mat(Color(0.32, 0.22, 0.14), 0.95)
	root.add_child(trunk)
	var foliage_mat := ShaderMaterial.new()
	foliage_mat.shader = load("res://shaders/foliage.gdshader")
	if pine:
		foliage_mat.set_shader_parameter("albedo", Color(0.1, 0.32, 0.2))
		foliage_mat.set_shader_parameter("albedo_tip", Color(0.25, 0.5, 0.3))
		for i in 4:
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.05
			cm.bottom_radius = 1.5 - i * 0.32
			cm.height = 1.7
			cone.mesh = cm
			cone.position.y = 2.6 + i * 1.05
			cone.material_override = foliage_mat
			root.add_child(cone)
	else:
		var autumn := rng.randf() < 0.3
		foliage_mat.set_shader_parameter("albedo",
			Color(0.62, 0.34, 0.1) if autumn else Color(0.16, 0.42, 0.16))
		foliage_mat.set_shader_parameter("albedo_tip",
			Color(0.9, 0.55, 0.16) if autumn else Color(0.45, 0.68, 0.26))
		for i in 5:
			var blob := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = rng.randf_range(0.9, 1.5)
			sm.height = sm.radius * 1.5
			sm.radial_segments = 10
			sm.rings = 6
			blob.mesh = sm
			blob.position = Vector3(rng.randf_range(-0.9, 0.9), 3.2 + rng.randf_range(0, 1.2), rng.randf_range(-0.9, 0.9))
			blob.scale.y = 0.78
			blob.material_override = foliage_mat
			root.add_child(blob)

func _build_vegetation() -> void:
	for i in 70:
		var x := rng.randf_range(-48, 48)
		var z := rng.randf_range(-48, 40)
		if Vector2(x + 4, z + 10).length() < 10.0:
			continue
		if absf(z - (6.0 + sin(x * 0.12) * 2.0)) < 5.0:
			continue
		_tree(Vector3(x, height_at(x, z) - 0.1, z), rng.randf_range(0.9, 1.9), rng.randf() < 0.45)
	# grass tufts via MultiMesh
	var blade := CylinderMesh.new()
	blade.top_radius = 0.01
	blade.bottom_radius = 0.09
	blade.height = 0.55
	blade.radial_segments = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = blade
	var count := 2600
	mm.instance_count = count
	for i in count:
		var x := rng.randf_range(-42, 42)
		var z := rng.randf_range(-42, 34)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.6))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(x, height_at(x, z) + 0.24, z)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/foliage.gdshader")
	gm.set_shader_parameter("albedo", Color(0.2, 0.48, 0.16))
	gm.set_shader_parameter("albedo_tip", Color(0.62, 0.8, 0.32))
	gm.set_shader_parameter("sway_amount", 0.22)
	mmi.material_override = gm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	# flowers
	for i in 120:
		var x := rng.randf_range(-30, 30)
		var z := rng.randf_range(-30, 20)
		var c: Color = [Color(0.85, 0.4, 0.65), Color(0.95, 0.8, 0.3), Color(0.6, 0.5, 0.95), Color(0.95, 0.95, 0.9)][i % 4]
		_box(self, Vector3(x, height_at(x, z) + 0.32, z), Vector3(0.14, 0.14, 0.14), c, 0.6)

func _build_rocks_and_path() -> void:
	for i in 46:
		var x := rng.randf_range(-46, 46)
		var z := rng.randf_range(-44, 36)
		var rock := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = rng.randf_range(0.4, 1.7)
		sm.height = sm.radius * rng.randf_range(1.0, 1.5)
		sm.radial_segments = 8
		sm.rings = 5
		rock.mesh = sm
		rock.position = Vector3(x, height_at(x, z) + sm.radius * 0.25, z)
		rock.rotation = Vector3(rng.randf(), rng.randf() * TAU, rng.randf() * 0.4)
		rock.scale = Vector3(1, rng.randf_range(0.55, 0.85), rng.randf_range(0.7, 1.1))
		rock.material_override = _mat(Color(0.46, 0.46, 0.48).lerp(Color(0.36, 0.42, 0.34), rng.randf()), 0.95)
		add_child(rock)
	# stepping stones across river
	for i in 7:
		var x := -6.5 + i * 0.15
		var z := 2.2 + i * 1.25
		var stone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = rng.randf_range(0.55, 0.8)
		cm.bottom_radius = cm.top_radius * 1.15
		cm.height = 0.5
		stone.mesh = cm
		stone.position = Vector3(x, -0.35, z)
		stone.material_override = _mat(Color(0.52, 0.52, 0.5), 0.9)
		add_child(stone)

func _spawn_player() -> void:
	var player := WayfarerController.new()
	player.position = Vector3(-4, height_at(-4, 2) + 0.2, 2)
	add_child(player)
	# PLACEHOLDER_WayfarerModel: stylised layered figure until authored rig lands.
	var body := Node3D.new()
	body.name = "PLACEHOLDER_WayfarerModel"
	player.add_child(body)
	var coat := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.24
	cm.bottom_radius = 0.36
	cm.height = 1.05
	coat.mesh = cm
	coat.position.y = 0.95
	coat.material_override = _mat(Color(0.16, 0.34, 0.52), 0.8)
	body.add_child(coat)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.21
	hm.height = 0.46
	head.mesh = hm
	head.position.y = 1.72
	head.material_override = _mat(Color(0.88, 0.66, 0.52), 0.65)
	body.add_child(head)
	var hair := MeshInstance3D.new()
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.23
	hair_mesh.height = 0.4
	hair.mesh = hair_mesh
	hair.position = Vector3(0, 1.82, 0.04)
	hair.scale = Vector3(1, 0.85, 1)
	hair.material_override = _mat(Color(0.1, 0.08, 0.1), 0.9)
	body.add_child(hair)
	_box(body, Vector3(0, 1.42, 0), Vector3(0.52, 0.2, 0.4), Color(0.12, 0.4, 0.68))  # scarf
	_box(body, Vector3(0, 1.05, -0.3), Vector3(0.42, 0.55, 0.18), Color(0.42, 0.28, 0.16))  # satchel

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(24, 24)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.96, 0.92, 0.82, 0.92)
	style.border_color = Color(0.42, 0.3, 0.18)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)
	var label := Label.new()
	label.text = "Hearthvale\nThe Wayfinder's Lodge\nV — camera · E — interact"
	label.add_theme_color_override("font_color", Color(0.24, 0.18, 0.12))
	label.add_theme_font_size_override("font_size", 17)
	panel.add_child(label)
