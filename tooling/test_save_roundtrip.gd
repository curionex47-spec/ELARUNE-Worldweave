extends Node
## Headless save/load round-trip test (M1). Disposable slot 3 only; never
## touches owner slots 1-2. Run:
## godot --headless --path . res://tooling/test_save_roundtrip.tscn
## Prints PASS/FAIL per check; exit 0 only if all pass.

var _failures := 0

func _check(label: String, condition: bool) -> void:
	if condition:
		print("PASS ", label)
	else:
		_failures += 1
		print("FAIL ", label)

func _ready() -> void:
	var slot := 3
	SaveService.delete_slot(slot)

	# --- canonical Resonance ids -------------------------------------------
	var canon := ["bloom", "tide", "ember", "gale", "stone", "veil", "echo"]
	var loaded_ids: Array = GameData.resonances.keys()
	loaded_ids.sort()
	var canon_sorted := canon.duplicate()
	canon_sorted.sort()
	_check("seven canonical Resonance ids loaded", loaded_ids == canon_sorted)
	for id in canon:
		_check("resonance def exists: " + id, GameData.get_resonance(id) != null)

	# --- create, mutate, save ------------------------------------------------
	GameState.start_new_journey("Test Wayfarer", GameIds.PRESENTATION_FEMALE)
	var seeds_before := GameState.count_item("sunroot_seed")
	GameState.add_item("stone", 5)
	GameState.add_item("sunroot_seed", 2)
	GameState.set_flag("test_flag_m1", true)
	GameState.add_xp(150)  # level 2 threshold is 100
	GameState.advance_quest("q_first_light")
	var quest_step_before := GameState.quest_step("q_first_light")
	GameState.day = 4
	GameState.region = "hearthvale"
	GameState.set_checkpoint(Vector3(-8.0, 0.5, -1.0), 1.25)
	GameState.starter_resonance = "bloom"
	var xp_before := GameState.xp
	var level_before := GameState.level

	var saved := SaveService.save_game(slot)
	_check("save_game ok", bool(saved.get("ok", false)))
	_check("slot file exists", FileAccess.file_exists(SaveService.slot_path(slot)))

	# --- restart-equivalent: scramble, then restore --------------------------
	GameState.start_new_journey("Scrambled", GameIds.PRESENTATION_MALE)
	GameState.day = 1
	var loaded := SaveService.load_game(slot)
	_check("load_game ok", bool(loaded.get("ok", false)))
	_check("name round-trips", GameState.display_name == "Test Wayfarer")
	_check("inventory stone=5", GameState.count_item("stone") == 5)
	_check("inventory seeds round-trip", GameState.count_item("sunroot_seed") == seeds_before + 2)
	_check("flag round-trips", GameState.get_flag("test_flag_m1"))
	_check("xp round-trips", GameState.xp == xp_before)
	_check("level round-trips (>=2)", GameState.level == level_before and level_before >= 2)
	_check("quest step round-trips", GameState.quest_step("q_first_light") == quest_step_before)
	_check("day round-trips", GameState.day == 4)
	_check("region round-trips", GameState.region == "hearthvale")
	_check("starter resonance bloom", GameState.starter_resonance == "bloom")
	var cp_pos: Vector3 = GameState.checkpoint_transform()["position"]
	_check("checkpoint location round-trips", cp_pos.distance_to(Vector3(-8.0, 0.5, -1.0)) < 0.01)

	# --- legacy migration ------------------------------------------------------
	for pair in [["root", "bloom"], ["lumen", "veil"], ["hollow", "stone"]]:
		var legacy := GameState.to_snapshot(slot)
		legacy["progression"]["starter_resonance"] = pair[0]
		GameState.apply_snapshot(legacy)
		_check("legacy %s -> %s" % [pair[0], pair[1]], GameState.starter_resonance == pair[1])

	# --- migration idempotency ---------------------------------------------------
	GameState.starter_resonance = "veil"
	SaveService.save_game(slot)
	var first := SaveService.load_game(slot)
	var after_first := GameState.starter_resonance
	SaveService.save_game(slot)
	var second := SaveService.load_game(slot)
	_check("idempotent migrated save stable",
		bool(first.get("ok", false)) and bool(second.get("ok", false))
		and after_first == "veil" and GameState.starter_resonance == "veil")
	var snap_a := GameState.to_snapshot(slot)
	GameState.apply_snapshot(snap_a)
	var snap_b := GameState.to_snapshot(slot)
	_check("snapshot apply idempotent (progression)",
		JSON.stringify(snap_a["progression"]) == JSON.stringify(snap_b["progression"]))

	# --- malformed / missing / unsupported ---------------------------------------
	var empty := SaveService.load_game(slot, false)  # still exists; sanity
	_check("existing slot loads without backup", bool(empty.get("ok", false)))
	SaveService.delete_slot(slot)
	var missing := SaveService.load_game(slot, false)
	_check("missing slot fails safely", not bool(missing.get("ok", true)))
	var f := FileAccess.open(SaveService.slot_path(slot), FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	var malformed := SaveService.load_game(slot, false)
	_check("malformed JSON fails safely", not bool(malformed.get("ok", true)))
	var future := GameState.to_snapshot(slot)
	future["schema_version"] = 999
	var verdict := SaveService.validate(future)
	_check("unsupported schema rejected", not bool(verdict.get("ok", true)))
	SaveService.delete_slot(slot)

	# --- backup recovery ------------------------------------------------------------
	GameState.start_new_journey("Backup Test", GameIds.PRESENTATION_FEMALE)
	SaveService.save_game(slot)
	SaveService.save_game(slot)
	_check("backup exists", FileAccess.file_exists(SaveService.slot_path(slot) + ".bak"))
	var g := FileAccess.open(SaveService.slot_path(slot), FileAccess.WRITE)
	g.store_string("{corrupt")
	g.close()
	var recovered := SaveService.load_game(slot)
	_check("corrupt primary recovers from backup",
		bool(recovered.get("ok", false)) and bool(recovered.get("used_backup", false)))
	SaveService.delete_slot(slot)

	print("RESULT ", "ALL PASS" if _failures == 0 else "%d FAILURES" % _failures)
	get_tree().quit(0 if _failures == 0 else 1)
