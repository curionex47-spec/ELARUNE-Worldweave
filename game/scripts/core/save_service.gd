extends Node
## Versioned, atomic, offline saves with backup + corruption recovery.
## Tests must use disposable slots only; never owner saves.

const SCHEMA_VERSION := 1
const SLOT_COUNT := 3
const SAVE_DIR := "user://saves/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)

func slot_path(slot: int) -> String:
	return "%sslot_%d.json" % [SAVE_DIR, clampi(slot, 1, SLOT_COUNT)]

func save_game(slot: int, data: Dictionary) -> Dictionary:
	slot = clampi(slot, 1, SLOT_COUNT)
	var payload := data.duplicate(true)
	payload["schema_version"] = SCHEMA_VERSION
	payload["slot"] = slot
	payload["saved_at_unix"] = int(Time.get_unix_time_from_system())
	var check := validate(payload)
	if not bool(check["ok"]):
		return {"ok": false, "error": ", ".join(check["errors"])}
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var tmp := slot_path(slot) + ".part"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "cannot open save file"}
	f.store_string(JSON.stringify(payload, "\t"))
	f.flush()
	f.close()
	if FileAccess.file_exists(slot_path(slot)):
		if FileAccess.file_exists(slot_path(slot) + ".bak"):
			DirAccess.remove_absolute(slot_path(slot) + ".bak")
		DirAccess.copy_absolute(slot_path(slot), slot_path(slot) + ".bak")
		DirAccess.remove_absolute(slot_path(slot))
	if DirAccess.rename_absolute(tmp, slot_path(slot)) != OK:
		return {"ok": false, "error": "cannot finalise save"}
	return {"ok": true, "error": ""}

func load_game(slot: int, allow_backup: bool = true) -> Dictionary:
	slot = clampi(slot, 1, SLOT_COUNT)
	var primary := _read(slot_path(slot), slot)
	if bool(primary["ok"]):
		return {"ok": true, "data": primary["data"], "used_backup": false, "error": ""}
	if allow_backup and FileAccess.file_exists(slot_path(slot) + ".bak"):
		var backup := _read(slot_path(slot) + ".bak", slot)
		if bool(backup["ok"]):
			return {"ok": true, "data": backup["data"], "used_backup": true, "error": ""}
	return {"ok": false, "data": {}, "used_backup": false, "error": String(primary["error"])}

func _read(path: String, slot: int) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "data": {}, "error": "slot %d empty" % slot}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false, "data": {}, "error": "slot %d unreadable" % slot}
	var text := f.get_as_text()
	f.close()
	var parser := JSON.new()
	if parser.parse(text) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return {"ok": false, "data": {}, "error": "slot %d malformed" % slot}
	var data: Dictionary = parser.data
	var check := validate(data)
	if not bool(check["ok"]):
		return {"ok": false, "data": {}, "error": ", ".join(check["errors"])}
	if int(data.get("slot", slot)) != slot:
		return {"ok": false, "data": {}, "error": "slot mismatch"}
	return {"ok": true, "data": data, "error": ""}

func validate(data: Dictionary) -> Dictionary:
	var errors: Array = []
	if int(data.get("schema_version", -1)) != SCHEMA_VERSION:
		errors.append("unsupported schema_version")
	var slot := int(data.get("slot", -1))
	if slot < 1 or slot > SLOT_COUNT:
		errors.append("slot out of range")
	if typeof(data.get("profile", null)) != TYPE_DICTIONARY:
		errors.append("missing profile")
	return {"ok": errors.is_empty(), "errors": errors}

func delete_slot(slot: int) -> void:
	for suffix in ["", ".bak", ".part"]:
		var path: String = slot_path(slot) + String(suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
