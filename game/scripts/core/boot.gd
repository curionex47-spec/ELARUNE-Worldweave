extends Node
## Boot: validate canon data, report, hand off. Menu/world arrive in M2.
func _ready() -> void:
	if GameData.load_errors.is_empty():
		print("[ELARUNE] boot ok: ", GameData.resonances.size(), " canon Resonances loaded")
	else:
		push_error("[ELARUNE] data errors: " + ", ".join(GameData.load_errors))
