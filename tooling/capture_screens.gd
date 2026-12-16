extends Node
## Visual QA capture (M1): screenshots menu + Hearthvale under Xvfb.
## godot --path . --resolution 1280x720 res://tooling/capture_screens.tscn
func _ready() -> void:
	var out := OS.get_environment("ELARUNE_CAPTURE_DIR")
	if out.is_empty():
		out = "/tmp/elarune-captures"
	DirAccess.make_dir_recursive_absolute(out)
	for entry in [["menu", "res://scenes/menu/MainMenu.tscn"],
			["hearthvale", "res://scenes/world/Hearthvale.tscn"]]:
		var scene: Node = load(entry[1]).instantiate()
		add_child(scene)
		for i in 90:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(out + "/" + entry[0] + ".png")
		print("CAPTURED ", entry[0], " ", img.get_size())
		remove_child(scene)
		scene.queue_free()
		for i in 10:
			await get_tree().process_frame
	get_tree().quit(0)
