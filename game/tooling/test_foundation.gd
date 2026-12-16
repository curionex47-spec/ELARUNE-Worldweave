extends Node
## M1 foundation tests: canon data, save round-trip, settings, controller.
## Disposable slot 3 only.
var _failures := 0
func _check(label: String, condition: bool) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		_failures += 1
func _ready() -> void:
	_check("seven canon Resonances", GameData.resonances.size() == 7 and GameData.load_errors.is_empty())
	for id in GameData.CANON_RESONANCES:
		_check("resonance " + id, GameData.resonances.has(id))
	SaveService.delete_slot(3)
	var data := {"profile": {"name": "Test", "presentation": "neutral", "pronouns": ""},
		"progression": {"paths": {"wayfinder": 10}, "titles": []}}
	_check("save ok", bool(SaveService.save_game(3, data)["ok"]))
	var loaded := SaveService.load_game(3)
	_check("load ok", bool(loaded["ok"]))
	_check("profile round-trips", String(loaded["data"]["profile"]["name"]) == "Test")
	SaveService.save_game(3, data)
	var f := FileAccess.open(SaveService.slot_path(3), FileAccess.WRITE)
	f.store_string("{corrupt")
	f.close()
	_check("backup recovery", bool(SaveService.load_game(3)["used_backup"]))
	SaveService.delete_slot(3)
	_check("missing slot safe", not bool(SaveService.load_game(3, false)["ok"]))
	Settings.quality = "high"
	Settings.save_settings()
	Settings.quality = "low"
	Settings.load_settings()
	_check("settings persist", Settings.quality == "high")
	var player := WayfarerController.new()
	add_child(player)
	await get_tree().physics_frame
	_check("controller + camera rig", player.camera_rig != null)
	player.first_person = true
	player._update_camera(0.0)
	var cam := player.camera_rig.get_node("Camera") as Camera3D
	_check("FP toggle positions camera", cam.position == Vector3.ZERO)
	print("RESULT ", "ALL PASS" if _failures == 0 else "%d FAILURES" % _failures)
	get_tree().quit(0 if _failures == 0 else 1)
