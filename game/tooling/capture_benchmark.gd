extends Node
func _ready() -> void:
	var out := OS.get_environment("ELARUNE_CAPTURE_DIR")
	if out.is_empty():
		out = "/tmp/elarune-captures"
	DirAccess.make_dir_recursive_absolute(out)
	var scene: Node = load("res://scenes/world/benchmark.tscn").instantiate()
	add_child(scene)
	for i in 120:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/benchmark.png")
	print("CAPTURED benchmark")
	get_tree().quit(0)
