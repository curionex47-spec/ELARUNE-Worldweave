class_name GameData
extends RefCounted

## Validated, authored definitions. JSON is loaded once at boot, checked against
## an explicit field schema, and converted into typed Resources. A malformed
## entry is reported and skipped — it never crashes the boot.

const DATA_DIR := "res://data/"

static var items: Dictionary = {}
static var crops: Dictionary = {}
static var recipes: Array = []
static var quests: Dictionary = {}
static var resonances: Dictionary = {}
static var pois: Dictionary = {}
static var npcs: Dictionary = {}
static var load_errors: PackedStringArray = PackedStringArray()

static var _loaded: bool = false


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	load_errors.clear()
	_load_items()
	_load_crops()
	_load_recipes()
	_load_quests()
	_load_resonances()
	_load_pois()
	_load_npcs()
	if not load_errors.is_empty():
		for e in load_errors:
			push_warning("[GameData] " + e)


static func is_loaded() -> bool:
	return _loaded


# ---------------------------------------------------------------- accessors ---

static func get_item(id: String) -> ItemDefinition:
	ensure_loaded()
	return items.get(id, null)


static func item_name(id: String) -> String:
	var d: ItemDefinition = get_item(id)
	return d.display_name if d != null else id.capitalize()


static func get_crop(id: String) -> CropDefinition:
	ensure_loaded()
	return crops.get(id, null)


static func get_quest(id: String) -> QuestDefinition:
	ensure_loaded()
	return quests.get(id, null)


static func get_resonance(id: String) -> ResonanceDefinition:
	ensure_loaded()
	return resonances.get(id, null)


static func get_poi(id: String) -> PoiDefinition:
	ensure_loaded()
	return pois.get(id, null)


static func get_npc(id: String) -> NpcScheduleDefinition:
	ensure_loaded()
	return npcs.get(id, null)


static func recipe(id: String) -> Dictionary:
	ensure_loaded()
	for r in recipes:
		if typeof(r) == TYPE_DICTIONARY and String(r.get("id", "")) == id:
			return r
	return {}


# ------------------------------------------------------------------ loading ---

static func _read_json(file_name: String) -> Variant:
	var path := DATA_DIR + file_name
	if not FileAccess.file_exists(path):
		load_errors.append("missing data file: %s" % path)
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		load_errors.append("cannot open %s (error %d)" % [path, FileAccess.get_open_error()])
		return null
	var text := f.get_as_text()
	f.close()
	var parser := JSON.new()
	var err := parser.parse(text)
	if err != OK:
		load_errors.append("%s: JSON error line %d: %s" % [file_name, parser.get_error_line(), parser.get_error_message()])
		return null
	return parser.data


static func _as_hex_color(value: Variant, fallback: Color) -> Color:
	var s := String(value) if value != null else ""
	if s.is_empty() or not Color.html_is_valid(s):
		return fallback
	return Color(s)


static func _str(d: Dictionary, key: String, fallback: String = "") -> String:
	if not d.has(key):
		return fallback
	return String(d[key])


static func _num(d: Dictionary, key: String, fallback: float) -> float:
	if not d.has(key):
		return fallback
	var v: Variant = d[key]
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return float(v)
	return fallback


static func _load_items() -> void:
	var raw: Variant = _read_json("items.json")
	if typeof(raw) != TYPE_ARRAY:
		return
	var index := 0
	for entry in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			load_errors.append("items.json[%d]: not an object" % index)
			index += 1
			continue
		var d: Dictionary = entry
		var id := _str(d, "id")
		if id.is_empty():
			load_errors.append("items.json[%d]: missing id" % index)
			index += 1
			continue
		var def := ItemDefinition.new()
		def.id = id
		def.display_name = _str(d, "name", id.capitalize())
		def.description = _str(d, "description")
		def.category = _str(d, "category", "material")
		def.max_stack = int(_num(d, "max_stack", 99.0))
		def.icon_shape = _str(d, "icon_shape", "disc")
		def.icon_color = _as_hex_color(d.get("icon_color", null), Color(0.86, 0.72, 0.46))
		def.value = int(_num(d, "value", 1.0))
		items[id] = def
		index += 1


static func _load_crops() -> void:
	var raw: Variant = _read_json("crops.json")
	if typeof(raw) != TYPE_ARRAY:
		return
	for entry in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = entry
		var id := _str(d, "id")
		if id.is_empty():
			continue
		var def := CropDefinition.new()
		def.id = id
		def.display_name = _str(d, "name", id.capitalize())
		def.seed_item_id = _str(d, "seed_item_id")
		def.harvest_item_id = _str(d, "harvest_item_id")
		def.grow_minutes = maxf(1.0, _num(d, "grow_minutes", 30.0))
		def.stages = maxi(1, int(_num(d, "stages", 3.0)))
		def.harvest_yield = maxi(1, int(_num(d, "harvest_yield", 2.0)))
		def.moisture_decay_per_minute = maxf(0.0, _num(d, "moisture_decay_per_minute", 0.7))
		var names: Variant = d.get("stage_names", null)
		if typeof(names) == TYPE_ARRAY:
			var packed := PackedStringArray()
			for n in names:
				packed.append(String(n))
			if packed.size() >= def.stages + 1:
				def.stage_names = packed
		crops[id] = def


static func _load_recipes() -> void:
	var raw: Variant = _read_json("recipes.json")
	if typeof(raw) != TYPE_ARRAY:
		return
	for entry in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = entry
		if _str(d, "id").is_empty() or _str(d, "output").is_empty():
			continue
		var inputs: Variant = d.get("inputs", {})
		if typeof(inputs) != TYPE_DICTIONARY or (inputs as Dictionary).is_empty():
			load_errors.append("recipes.json: recipe '%s' has no inputs" % _str(d, "id"))
			continue
		recipes.append(d)


static func _load_quests() -> void:
	var raw: Variant = _read_json("quests.json")
	if typeof(raw) != TYPE_ARRAY:
		return
	for entry in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = entry
		var id := _str(d, "id")
		if id.is_empty():
			continue
		var def := QuestDefinition.new()
		def.id = id
		def.title = _str(d, "title", id)
		def.summary = _str(d, "summary")
		def.steps = PackedStringArray()
		var steps: Variant = d.get("steps", [])
		if typeof(steps) == TYPE_ARRAY:
			for s in steps:
				def.steps.append(String(s))
		def.reward_xp = int(_num(d, "reward_xp", 0.0))
		var rewards: Variant = d.get("reward_items", {})
		if typeof(rewards) == TYPE_DICTIONARY:
			for k in (rewards as Dictionary).keys():
				def.reward_items[String(k)] = int((rewards as Dictionary)[k])
		quests[id] = def


static func _load_resonances() -> void:
	var raw: Variant = _read_json("resonances.json")
	if typeof(raw) != TYPE_ARRAY:
		return
	for entry in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = entry
		var id := _str(d, "id")
		if id.is_empty():
			continue
		var def := ResonanceDefinition.new()
		def.id = id
		def.display_name = _str(d, "name", id.capitalize())
		def.color = _as_hex_color(d.get("color", null), Color.WHITE)
		def.blurb = _str(d, "blurb")
		def.unlocked_in_step1 = bool(d.get("unlocked", false))
		resonances[id] = def


static func _load_pois() -> void:
	var raw: Variant = _read_json("locations.json")
	if typeof(raw) != TYPE_ARRAY:
		return
	for entry in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = entry
		var id := _str(d, "id")
		if id.is_empty():
			continue
		var def := PoiDefinition.new()
		def.id = id
		def.display_name = _str(d, "name", id)
		def.kind = _str(d, "kind", "landmark")
		def.note = _str(d, "note")
		def.xp = int(_num(d, "xp", 0.0))
		pois[id] = def


static func _load_npcs() -> void:
	var raw: Variant = _read_json("npc_schedules.json")
	if typeof(raw) != TYPE_ARRAY:
		return
	for entry in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = entry
		var id := _str(d, "id")
		if id.is_empty():
			continue
		var def := NpcScheduleDefinition.new()
		def.id = id
		def.display_name = _str(d, "name", id.capitalize())
		def.role = _str(d, "role")
		def.palette_index = int(_num(d, "palette", 0.0))
		var entries: Variant = d.get("entries", [])
		if typeof(entries) == TYPE_ARRAY:
			def.entries = entries
		npcs[id] = def
