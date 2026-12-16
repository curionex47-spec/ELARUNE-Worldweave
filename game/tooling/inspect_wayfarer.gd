extends Node3D
## Neutral asset-inspection studio (tooling only, not the benchmark).
func _ready() -> void:
	var out := OS.get_environment("ELARUNE_CAPTURE_DIR")
	if out.is_empty():
		out = "/tmp/elarune-captures"
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.17, 0.2)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	for spec in [[Vector3(-38, -30, 0), 1.2], [Vector3(-20, 140, 0), 0.45]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = spec[0]
		sun.light_energy = spec[1]
		sun.shadow_enabled = true
		add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8, 8)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.32, 0.33, 0.36)
	gm.roughness = 0.95
	ground.material_override = gm
	add_child(ground)
	var model: Node = load("res://assets/characters/wayfarer/wayfarer.glb").instantiate()
	add_child(model)
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	var views := {
		"front": [Vector3(0, 1.15, 3.4), Vector3(0, 1.0, 0)],
		"back": [Vector3(0, 1.15, -3.4), Vector3(0, 1.0, 0)],
		"side": [Vector3(3.4, 1.15, 0), Vector3(0, 1.0, 0)],
		"three_quarter": [Vector3(2.2, 1.5, 2.6), Vector3(0, 1.0, 0)],
		"close_face": [Vector3(0.45, 1.85, 1.05), Vector3(0, 1.78, 0)],
		"top": [Vector3(0.01, 4.2, 0.9), Vector3(0, 0.9, 0)],
	}
	for name in views:
		cam.position = views[name][0]
		cam.look_at(views[name][1], Vector3.UP)
		cam.current = true
		for i in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "/wayfarer_" + name + ".png")
		print("CAPTURED ", name)
	get_tree().quit(0)
