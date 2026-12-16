extends Node
## Canon data loading + validation. Seven Resonances are fixed canon.

const CANON_RESONANCES := ["bloom", "tide", "ember", "gale", "stone", "veil", "echo"]
var resonances: Dictionary = {}
var load_errors: Array = []

func _ready() -> void:
	_load_resonances()

func _load_resonances() -> void:
	var f := FileAccess.open("res://data/resonances.json", FileAccess.READ)
	if f == null:
		load_errors.append("resonances.json missing")
		return
	var parser := JSON.new()
	if parser.parse(f.get_as_text()) != OK or typeof(parser.data) != TYPE_ARRAY:
		load_errors.append("resonances.json malformed")
		return
	for entry in parser.data:
		if typeof(entry) == TYPE_DICTIONARY and entry.has("id"):
			resonances[String(entry["id"])] = entry
	for id in CANON_RESONANCES:
		if not resonances.has(id):
			load_errors.append("missing canon resonance: " + id)
	for id in resonances.keys():
		if id not in CANON_RESONANCES:
			load_errors.append("non-canon resonance id: " + String(id))
