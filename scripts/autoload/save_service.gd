extends Node

## Versioned, validated, atomic offline saves.
##
## Layout:  user://saves/slot_1.json (.part while writing, .bak = previous valid)
## The player's display name is never used to build a path.

signal save_finished(slot: int, ok: bool, message: String)

const SAVE_DIR := "user://saves/"
const MAX_NAME_CHARS := 40


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func slot_path(slot: int) -> String:
	return "%sslot_%d.json" % [SAVE_DIR, clampi(slot, 1, GameIds.SAVE_SLOT_COUNT)]


func _slot_part(slot: int) -> String:
	return slot_path(slot) + ".part"


func _slot_backup(slot: int) -> String:
	return slot_path(slot) + ".bak"


# ---------------------------------------------------------------------- write ---

func save_game(slot: int) -> Dictionary:
	if not GameState.has_profile:
		return {"ok": false, "error": "No journey to save yet."}
	slot = clampi(slot, 1, GameIds.SAVE_SLOT_COUNT)
	var data := GameState.to_snapshot(slot)
	var check := validate(data)
	if not check["ok"]:
		var msg := "Refused to save invalid data: %s" % ", ".join(check["errors"])
		push_error("[SaveService] " + msg)
		save_finished.emit(slot, false, msg)
		return {"ok": false, "error": msg}

	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var tmp := _slot_part(slot)
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		var err := "Cannot open save file (error %d)" % FileAccess.get_open_error()
		save_finished.emit(slot, false, err)
		return {"ok": false, "error": err}
	f.store_string(JSON.stringify(data, "\t"))
	f.flush()
	f.close()

	# Keep exactly one backup of the previous valid save.
	if FileAccess.file_exists(slot_path(slot)):
		if FileAccess.file_exists(_slot_backup(slot)):
			DirAccess.remove_absolute(_slot_backup(slot))
		var copy_err := DirAccess.copy_absolute(slot_path(slot), _slot_backup(slot))
		if copy_err != OK:
			push_warning("[SaveService] could not refresh backup (error %d)" % copy_err)
		DirAccess.remove_absolute(slot_path(slot))

	var rename_err := DirAccess.rename_absolute(tmp, slot_path(slot))
	if rename_err != OK:
		var msg := "Could not finalise save (error %d)" % rename_err
		save_finished.emit(slot, false, msg)
		return {"ok": false, "error": msg}

	save_finished.emit(slot, true, "Journey saved")
	GameState.request_toast("Journey saved to slot %d." % slot, "success")
	return {"ok": true, "error": ""}


# ----------------------------------------------------------------------- read ---

func load_game(slot: int, allow_backup: bool = true) -> Dictionary:
	slot = clampi(slot, 1, GameIds.SAVE_SLOT_COUNT)
	var primary := _read_slot_file(slot_path(slot), slot)
	if primary["ok"]:
		GameState.apply_snapshot(primary["data"])
		return {"ok": true, "error": "", "used_backup": false}

	var first_error: String = primary["error"]
	if allow_backup and FileAccess.file_exists(_slot_backup(slot)):
		var backup := _read_slot_file(_slot_backup(slot), slot)
		if backup["ok"]:
			GameState.apply_snapshot(backup["data"])
			GameState.request_toast("Recovered slot %d from backup." % slot, "info")
			return {"ok": true, "error": "", "used_backup": true}
		first_error += " / backup: " + String(backup["error"])
	return {"ok": false, "error": first_error, "used_backup": false}


func _read_slot_file(path: String, slot: int) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "Slot %d is empty." % slot, "data": {}}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false, "error": "Cannot read slot %d (error %d)" % [slot, FileAccess.get_open_error()], "data": {}}
	var text := f.get_as_text()
	f.close()
	if text.strip_edges().is_empty():
		return {"ok": false, "error": "Slot %d is empty." % slot, "data": {}}
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return {"ok": false, "error": "Slot %d is not valid JSON (line %d: %s)" % [slot, parser.get_error_line(), parser.get_error_message()], "data": {}}
	if typeof(parser.data) != TYPE_DICTIONARY:
		return {"ok": false, "error": "Slot %d has an unexpected structure." % slot, "data": {}}
	var data: Dictionary = parser.data
	var check := validate(data)
	if not check["ok"]:
		return {"ok": false, "error": "Slot %d failed validation: %s" % [slot, ", ".join(check["errors"])], "data": {}}
	if int(data.get("slot", slot)) != slot:
		return {"ok": false, "error": "Slot %d contains data for slot %d." % [slot, int(data.get("slot", -1))], "data": {}}
	return {"ok": true, "error": "", "data": data}


# ------------------------------------------------------------------ validation ---

func validate(data: Dictionary) -> Dictionary:
	var errors: Array = []

	var version := int(data.get("schema_version", -1))
	if version != GameIds.SAVE_SCHEMA_VERSION:
		errors.append("schema_version %d is not supported (expected %d)" % [version, GameIds.SAVE_SCHEMA_VERSION])

	var slot := int(data.get("slot", -1))
	if slot < 1 or slot > GameIds.SAVE_SLOT_COUNT:
		errors.append("slot %d out of range" % slot)

	var profile: Variant = data.get("profile", null)
	if typeof(profile) != TYPE_DICTIONARY:
		errors.append("missing profile")
	else:
		var p: Dictionary = profile
		var name_text := String(p.get("display_name", ""))
		if name_text.strip_edges().is_empty():
			errors.append("empty display name")
		if name_text.length() > MAX_NAME_CHARS:
			errors.append("display name too long")
		if not String(p.get("presentation", "")) in ["male", "female"]:
			errors.append("presentation must be male or female")
		if typeof(p.get("appearance", null)) != TYPE_DICTIONARY:
			errors.append("missing appearance")

	var prog: Variant = data.get("progression", null)
	if typeof(prog) != TYPE_DICTIONARY:
		errors.append("missing progression")
	else:
		var pr: Dictionary = prog
		if int(pr.get("xp", -1)) < 0:
			errors.append("negative xp")
		if int(pr.get("level", 0)) < 1:
			errors.append("level below 1")
		var inv: Variant = pr.get("inventory", null)
		if typeof(inv) != TYPE_DICTIONARY:
			errors.append("missing inventory")
		else:
			for k in (inv as Dictionary).keys():
				var v: Variant = (inv as Dictionary)[k]
				if not (typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT):
					errors.append("inventory '%s' is not a number" % String(k))
				elif float(v) < 0.0:
					errors.append("inventory '%s' is negative" % String(k))
		if typeof(pr.get("quests", null)) != TYPE_DICTIONARY:
			errors.append("missing quests")
		if typeof(pr.get("flags", null)) != TYPE_DICTIONARY:
			errors.append("missing flags")

	var world: Variant = data.get("world", null)
	if typeof(world) != TYPE_DICTIONARY:
		errors.append("missing world")
	else:
		var w: Dictionary = world
		var minute := float(w.get("minute_of_day", -1.0))
		if minute < 0.0 or minute >= GameState.DAY_MINUTES:
			errors.append("minute_of_day out of range")
		if int(w.get("day", 0)) < 1:
			errors.append("day below 1")
		var cp: Variant = w.get("checkpoint", null)
		if typeof(cp) != TYPE_DICTIONARY:
			errors.append("missing checkpoint")
		else:
			var pos: Variant = (cp as Dictionary).get("position", null)
			if typeof(pos) != TYPE_ARRAY or (pos as Array).size() != 3:
				errors.append("checkpoint position must be three numbers")
			else:
				for v in (pos as Array):
					if typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT:
						errors.append("checkpoint position holds a non-number")
						break
					if is_nan(float(v)):
						errors.append("checkpoint position holds NaN")
						break

	if typeof(data.get("meta", null)) != TYPE_DICTIONARY:
		errors.append("missing meta")

	return {"ok": errors.is_empty(), "errors": errors}


# ---------------------------------------------------------------- slot listing ---

func slot_summary(slot: int) -> Dictionary:
	var path := slot_path(slot)
	var exists := FileAccess.file_exists(path)
	var summary := {
		"slot": slot,
		"exists": exists,
		"valid": false,
		"error": "",
		"name": "",
		"presentation": "",
		"level": 0,
		"day": 0,
		"saved_at": "",
		"has_backup": FileAccess.file_exists(_slot_backup(slot)),
	}
	if not exists:
		return summary
	var read := _read_slot_file(path, slot)
	if not read["ok"]:
		summary["error"] = String(read["error"])
		return summary
	var data: Dictionary = read["data"]
	var profile: Dictionary = data.get("profile", {})
	var prog: Dictionary = data.get("progression", {})
	var world: Dictionary = data.get("world", {})
	summary["valid"] = true
	summary["name"] = String(profile.get("display_name", "Wayfarer"))
	summary["presentation"] = String(profile.get("presentation", ""))
	summary["level"] = int(prog.get("level", 1))
	summary["day"] = int(world.get("day", 1))
	summary["saved_at"] = String(data.get("saved_at_text", ""))
	return summary


func all_slots() -> Array:
	var out: Array = []
	for i in range(1, GameIds.SAVE_SLOT_COUNT + 1):
		out.append(slot_summary(i))
	return out


func has_any_valid_save() -> bool:
	for s in all_slots():
		if bool(s["valid"]):
			return true
	return false


func most_recent_slot() -> int:
	var best := -1
	var best_time := -1
	for i in range(1, GameIds.SAVE_SLOT_COUNT + 1):
		var summary := slot_summary(i)
		if not bool(summary["valid"]):
			continue
		var stamp := _saved_unix(i)
		if stamp > best_time:
			best_time = stamp
			best = i
	return best


func _saved_unix(slot: int) -> int:
	var read := _read_slot_file(slot_path(slot), slot)
	if not read["ok"]:
		return 0
	return int((read["data"] as Dictionary).get("saved_at_unix", 0))


func delete_slot(slot: int) -> void:
	for path in [slot_path(slot), _slot_backup(slot), _slot_part(slot)]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## Explicitly load the rolling backup, for the "Recover backup" control.
func load_backup(slot: int) -> Dictionary:
	slot = clampi(slot, 1, GameIds.SAVE_SLOT_COUNT)
	if not FileAccess.file_exists(_slot_backup(slot)):
		return {"ok": false, "error": "No backup for slot %d." % slot}
	var read := _read_slot_file(_slot_backup(slot), slot)
	if not bool(read["ok"]):
		return {"ok": false, "error": String(read["error"])}
	GameState.apply_snapshot(read["data"])
	return {"ok": true, "error": ""}


func autosave_checkpoint() -> void:
	# Autosave is only ever called at a safe point: checkpoint, sleep, quest beat.
	if not GameState.has_profile:
		return
	var slot := most_recent_slot()
	if slot <= 0:
		slot = 1
	save_game(slot)
