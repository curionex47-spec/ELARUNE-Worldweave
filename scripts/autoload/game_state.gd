extends Node

## Session truth for the current journey.
##
## Everything that must survive a reload lives here as plain data (Dictionaries,
## Arrays, primitives). Nodes never write themselves into the save: they read and
## write these values through stable IDs, which keeps saves small and readable.

signal inventory_changed
signal xp_changed
signal quest_changed
signal flag_changed(flag: String, value: bool)
signal time_changed
signal toast_requested(text: String, tone: String)
signal journal_changed
signal level_up(level: int)

const DAY_MINUTES := 1440.0
const START_HOUR := 8.0

# --- profile -----------------------------------------------------------------
var has_profile: bool = false
var display_name: String = "Wayfarer"
var presentation: String = "female"
var appearance: Dictionary = {
	"skin": 1,
	"hair": 0,
	"hair_color": 2,
	"cloth": 0,
	"mark": 0,
}

# --- progression -------------------------------------------------------------
var xp: int = 0
var level: int = 1
var inventory: Dictionary = {}
var quests: Dictionary = {}
var flags: Dictionary = {}
var discovered: Dictionary = {}
var journal: Array = []
var starter_resonance: String = "echo"

# --- world -------------------------------------------------------------------
var region: String = "hearthvale"
var day: int = 1
var minute_of_day: float = START_HOUR * 60.0
var weather: String = "clear"
var plots: Dictionary = {}
var checkpoint: Dictionary = {"position": [0.0, 0.0, 0.0], "yaw": 0.0}

# --- lifecycle ---------------------------------------------------------------
var intro_seen: bool = false
var play_seconds: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_install_input_actions()
	GameData.ensure_loaded()


func _process(delta: float) -> void:
	play_seconds += delta


# -------------------------------------------------------------------- input ---

func _install_input_actions() -> void:
	_add_action("move_forward", [KEY_W, KEY_UP])
	_add_action("move_back", [KEY_S, KEY_DOWN])
	_add_action("move_left", [KEY_A, KEY_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT])
	_add_action("sprint", [KEY_SHIFT])
	_add_action("jump", [KEY_SPACE])
	_add_action("interact", [KEY_E, KEY_F])
	_add_action("pause", [KEY_ESCAPE])
	_add_action("journal", [KEY_TAB])
	_add_action("inventory", [KEY_I])
	_add_action("toggle_camera", [KEY_V])
	_add_action("compass_pulse", [KEY_Q])
	_add_action("advance_time", [KEY_T])


func _add_action(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.2)
	for k in keys:
		var ev := InputEventKey.new()
		# `k` is a KEY_* constant (a Key enum value). Passing the Variant straight
		# through keeps the enum type intact; wrapping it in int() triggered
		# INT_AS_ENUM_WITHOUT_CAST and stripped the very type the property wants.
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


# ------------------------------------------------------------------- profile ---

func start_new_journey(player_name: String, presentation_choice: String) -> void:
	display_name = sanitise_name(player_name)
	presentation = presentation_choice if presentation_choice in ["male", "female"] else "female"
	has_profile = true
	xp = 0
	level = 1
	inventory = {}
	quests = {}
	flags = {}
	discovered = {}
	journal = []
	plots = {}
	day = 1
	minute_of_day = START_HOUR * 60.0
	weather = "clear"
	region = "hearthvale"
	checkpoint = {"position": [0.0, 0.0, 0.0], "yaw": 0.0}
	starter_resonance = "echo"

	add_item("wood", 2)
	add_item("sunroot_seed", 2)
	add_item("herb", 1)
	start_quest("q_first_light")
	start_quest("q_bell_beneath_the_river")
	add_journal("You wake on the lodge porch with the valley holding its breath.")
	inventory_changed.emit()


static func sanitise_name(raw: String) -> String:
	var cleaned := raw.strip_edges()
	# Reject control characters and anything that could look like a path.
	var out := ""
	for i in cleaned.length():
		var c := cleaned.unicode_at(i)
		if c < 32 or c == 127:
			continue
		if cleaned[i] in ["/", "\\", ":", "*", "?", "\"", "<", ">", "|"]:
			continue
		out += cleaned[i]
	out = out.strip_edges()
	if out.length() > 20:
		out = out.substr(0, 20).strip_edges()
	return out


func name_error(raw: String) -> String:
	var cleaned := sanitise_name(raw)
	if raw.strip_edges().is_empty():
		return "Every wayfarer needs a name."
	if cleaned.length() < 2:
		return "Use at least two letters."
	if raw.strip_edges().length() > 20:
		return "Keep it to 20 characters or fewer."
	return ""


# ----------------------------------------------------------------- inventory ---

func add_item(id: String, count: int = 1) -> void:
	if count <= 0:
		return
	var def := GameData.get_item(id)
	var cap := def.max_stack if def != null else 99
	inventory[id] = mini(int(inventory.get(id, 0)) + count, cap * 10)
	inventory_changed.emit()


func remove_item(id: String, count: int = 1) -> bool:
	var have := int(inventory.get(id, 0))
	if have < count:
		return false
	have -= count
	if have <= 0:
		inventory.erase(id)
	else:
		inventory[id] = have
	inventory_changed.emit()
	return true


func count_item(id: String) -> int:
	return int(inventory.get(id, 0))


func has_items(costs: Dictionary) -> bool:
	for id in costs.keys():
		if count_item(String(id)) < int(costs[id]):
			return false
	return true


func consume_items(costs: Dictionary) -> bool:
	if not has_items(costs):
		return false
	for id in costs.keys():
		remove_item(String(id), int(costs[id]))
	return true


func total_items() -> int:
	var n := 0
	for k in inventory.keys():
		n += int(inventory[k])
	return n


# ------------------------------------------------------------------- quests ---

func start_quest(id: String) -> void:
	if quests.has(id):
		return
	if GameData.get_quest(id) == null:
		push_warning("[GameState] unknown quest '%s'" % id)
		return
	quests[id] = {"step": 0, "done": false}
	quest_changed.emit()


func quest_step(id: String) -> int:
	if not quests.has(id):
		return -1
	return int((quests[id] as Dictionary).get("step", 0))


func advance_quest(id: String, to_step: int = -1) -> void:
	if not quests.has(id):
		return
	var q: Dictionary = quests[id]
	var def := GameData.get_quest(id)
	var max_step: int = (def.steps.size() - 1) if def != null else 0
	var next_step := int(q.get("step", 0)) + 1 if to_step < 0 else to_step
	q["step"] = clampi(next_step, 0, maxi(max_step, 0))
	quests[id] = q
	quest_changed.emit()
	if def != null and int(q["step"]) >= max_step:
		complete_quest(id)


func complete_quest(id: String) -> void:
	if not quests.has(id):
		return
	var q: Dictionary = quests[id]
	if bool(q.get("done", false)):
		return
	q["done"] = true
	quests[id] = q
	var def := GameData.get_quest(id)
	if def != null:
		add_xp(def.reward_xp)
		for item_id in def.reward_items.keys():
			add_item(String(item_id), int(def.reward_items[item_id]))
		request_toast("%s — complete" % def.title, "success")
	quest_changed.emit()


func active_quest() -> String:
	for id in quests.keys():
		var q: Dictionary = quests[id]
		if not bool(q.get("done", false)):
			return String(id)
	return ""


# --------------------------------------------------------------------- flags ---

func set_flag(flag: String, value: bool = true) -> void:
	if bool(flags.get(flag, false)) == value:
		return
	flags[flag] = value
	flag_changed.emit(flag, value)


func get_flag(flag: String) -> bool:
	return bool(flags.get(flag, false))


# ----------------------------------------------------------------------- xp ---

static func xp_for_level(target_level: int) -> int:
	var total := 0
	for l in range(1, maxi(target_level, 1)):
		total += 100 + (l - 1) * 90
	return total


func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	var new_level := 1
	while xp >= xp_for_level(new_level + 1):
		new_level += 1
	if new_level != level:
		level = new_level
		level_up.emit(level)
		request_toast("Level %d — the valley takes note" % level, "success")
	xp_changed.emit()


func xp_progress() -> Dictionary:
	var base := xp_for_level(level)
	var next := xp_for_level(level + 1)
	var span := maxi(next - base, 1)
	return {
		"level": level,
		"into": xp - base,
		"span": span,
		"ratio": clampf(float(xp - base) / float(span), 0.0, 1.0),
		"next_level": level + 1,
	}


# ---------------------------------------------------------------- journal/POI ---

func add_journal(text: String) -> void:
	if text.is_empty():
		return
	for existing in journal:
		if String(existing) == text:
			return
	journal.append(text)
	journal_changed.emit()


func discover(poi_id: String) -> void:
	if discovered.has(poi_id):
		return
	var poi := GameData.get_poi(poi_id)
	if poi == null:
		return
	discovered[poi_id] = true
	add_journal("%s — %s" % [poi.display_name, poi.note])
	add_xp(poi.xp)
	request_toast("Discovered %s" % poi.display_name, "info")


# --------------------------------------------------------------------- clock ---

func abs_minutes() -> float:
	return float(day - 1) * DAY_MINUTES + minute_of_day


func clock_text() -> String:
	var total := int(minute_of_day)
	# Whole hours are intended here, but floori(float/60) states it explicitly and
	# avoids INTEGER_DIVISION truncating silently if the base ever changes.
	var h := floori(float(total) / 60.0) % 24
	var m := total % 60
	var suffix := "am" if h < 12 else "pm"
	var h12 := h % 12
	if h12 == 0:
		h12 = 12
	return "%d:%02d %s" % [h12, m, suffix]


func day_text() -> String:
	return "Day %d" % day


func time_phase() -> String:
	var h := minute_of_day / 60.0
	if h < 5.5:
		return "night"
	if h < 8.5:
		return "dawn"
	if h < 17.0:
		return "day"
	if h < 19.5:
		return "golden"
	return "night"


func advance_time(delta_minutes: float) -> void:
	if delta_minutes <= 0.0:
		return
	minute_of_day += delta_minutes
	while minute_of_day >= DAY_MINUTES:
		minute_of_day -= DAY_MINUTES
		day += 1
	_tick_farm(delta_minutes)
	time_changed.emit()


func rest_until_morning() -> void:
	var target := START_HOUR * 60.0
	var delta := target - minute_of_day
	if delta <= 0.0:
		delta += DAY_MINUTES
	advance_time(delta)
	request_toast("You sleep in the lodge until first light.", "info")


# ---------------------------------------------------------------------- farm ---

func plot_data(index: int) -> Dictionary:
	var key := str(index)
	if not plots.has(key):
		plots[key] = {"crop": "", "growth": 0.0, "moisture": 0.0, "ready": false, "harvested": 0}
	return plots[key]


func plant(index: int, crop_id: String) -> bool:
	var def := GameData.get_crop(crop_id)
	if def == null:
		return false
	var p := plot_data(index)
	if not String(p.get("crop", "")).is_empty():
		return false
	if not remove_item(def.seed_item_id, 1):
		return false
	plots[str(index)] = {
		"crop": crop_id,
		"growth": 0.0,
		"moisture": 0.35,
		"ready": false,
		"harvested": int(p.get("harvested", 0)),
	}
	flag_changed.emit("plot_planted", true)
	return true


func water(index: int) -> bool:
	var p := plot_data(index)
	if String(p.get("crop", "")).is_empty():
		return false
	p["moisture"] = 1.0
	plots[str(index)] = p
	return true


func plot_stage(index: int) -> String:
	var p := plot_data(index)
	var crop := String(p.get("crop", ""))
	if crop.is_empty():
		return "empty"
	var def := GameData.get_crop(crop)
	if def == null:
		return "empty"
	if bool(p.get("ready", false)):
		return "ready"
	var ratio := clampf(float(p.get("growth", 0.0)) / def.grow_minutes, 0.0, 1.0)
	var stage := clampi(int(ratio * float(def.stages)), 0, def.stages)
	return String(def.stage_names[mini(stage, def.stage_names.size() - 1)])


func harvest(index: int) -> bool:
	var p := plot_data(index)
	if not bool(p.get("ready", false)):
		return false
	var crop := String(p.get("crop", ""))
	var def := GameData.get_crop(crop)
	if def == null:
		return false
	add_item(def.harvest_item_id, def.harvest_yield)
	plots[str(index)] = {
		"crop": "",
		"growth": 0.0,
		"moisture": 0.0,
		"ready": false,
		"harvested": int(p.get("harvested", 0)) + 1,
	}
	if not get_flag("first_harvest"):
		set_flag("first_harvest")
		advance_quest("q_first_light")
	return true


func _tick_farm(delta_minutes: float) -> void:
	for key in plots.keys():
		var p: Dictionary = plots[key]
		var crop := String(p.get("crop", ""))
		if crop.is_empty():
			continue
		var def := GameData.get_crop(crop)
		if def == null:
			continue
		var moisture := float(p.get("moisture", 0.0))
		moisture = maxf(0.0, moisture - def.moisture_decay_per_minute * delta_minutes / 60.0)
		p["moisture"] = moisture
		if moisture > 0.12 and not bool(p.get("ready", false)):
			var growth := float(p.get("growth", 0.0)) + delta_minutes
			p["growth"] = growth
			if growth >= def.grow_minutes:
				p["ready"] = true
		plots[key] = p


# ------------------------------------------------------------------ checkpoints ---

func set_checkpoint(pos: Vector3, yaw: float) -> void:
	checkpoint = {"position": [pos.x, pos.y, pos.z], "yaw": yaw}


func checkpoint_transform() -> Dictionary:
	var pos: Array = checkpoint.get("position", [0.0, 0.0, 0.0])
	return {
		"position": Vector3(float(pos[0]), float(pos[1]), float(pos[2])),
		"yaw": float(checkpoint.get("yaw", 0.0)),
	}


# -------------------------------------------------------------------- signals ---

func request_toast(text: String, tone: String = "info") -> void:
	toast_requested.emit(text, tone)


# ---------------------------------------------------------------- save bridge ---

func to_snapshot(slot: int) -> Dictionary:
	return {
		"schema_version": GameIds.SAVE_SCHEMA_VERSION,
		"slot": slot,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"saved_at_text": Time.get_datetime_string_from_system(false, true),
		"profile": {
			"display_name": display_name,
			"presentation": presentation,
			"appearance": appearance.duplicate(true),
			"has_profile": has_profile,
		},
		"progression": {
			"xp": xp,
			"level": level,
			"inventory": inventory.duplicate(true),
			"quests": quests.duplicate(true),
			"flags": flags.duplicate(true),
			"discovered": discovered.duplicate(true),
			"journal": journal.duplicate(true),
			"starter_resonance": starter_resonance,
		},
		"world": {
			"region": region,
			"day": day,
			"minute_of_day": minute_of_day,
			"weather": weather,
			"plots": plots.duplicate(true),
			"checkpoint": checkpoint.duplicate(true),
		},
		"meta": {
			"intro_seen": intro_seen,
			"play_seconds": play_seconds,
			"palette_id": String(ThemeService.get_setting("palette_id")),
		},
	}


func apply_snapshot(data: Dictionary) -> void:
	has_profile = true
	var profile: Dictionary = data.get("profile", {})
	display_name = String(profile.get("display_name", "Wayfarer"))
	presentation = String(profile.get("presentation", "female"))
	var app: Variant = profile.get("appearance", {})
	if typeof(app) == TYPE_DICTIONARY:
		for k in (app as Dictionary).keys():
			if appearance.has(String(k)):
				appearance[String(k)] = int((app as Dictionary)[k])

	var prog: Dictionary = data.get("progression", {})
	xp = int(prog.get("xp", 0))
	level = maxi(1, int(prog.get("level", 1)))
	inventory = _int_dict(prog.get("inventory", {}))
	quests = prog.get("quests", {}) if typeof(prog.get("quests", {})) == TYPE_DICTIONARY else {}
	flags = prog.get("flags", {}) if typeof(prog.get("flags", {})) == TYPE_DICTIONARY else {}
	discovered = prog.get("discovered", {}) if typeof(prog.get("discovered", {})) == TYPE_DICTIONARY else {}
	journal = prog.get("journal", []) if typeof(prog.get("journal", [])) == TYPE_ARRAY else []
	# Canon migration (M1): pre-canon saves used root/lumen/hollow ids.
	# Creative Bible canon is bloom/tide/ember/gale/stone/veil/echo.
	var legacy_resonance := {"root": "bloom", "lumen": "veil", "hollow": "stone"}
	starter_resonance = String(prog.get("starter_resonance", "echo"))
	starter_resonance = String(legacy_resonance.get(starter_resonance, starter_resonance))

	var w: Dictionary = data.get("world", {})
	region = String(w.get("region", "hearthvale"))
	day = maxi(1, int(w.get("day", 1)))
	minute_of_day = clampf(float(w.get("minute_of_day", START_HOUR * 60.0)), 0.0, DAY_MINUTES - 1.0)
	weather = String(w.get("weather", "clear"))
	plots = w.get("plots", {}) if typeof(w.get("plots", {})) == TYPE_DICTIONARY else {}
	var cp: Variant = w.get("checkpoint", {})
	checkpoint = cp if typeof(cp) == TYPE_DICTIONARY else {"position": [0.0, 0.0, 0.0], "yaw": 0.0}

	var meta: Dictionary = data.get("meta", {})
	intro_seen = bool(meta.get("intro_seen", false))
	play_seconds = float(meta.get("play_seconds", 0.0))

	inventory_changed.emit()
	xp_changed.emit()
	quest_changed.emit()
	time_changed.emit()
	journal_changed.emit()


func _int_dict(raw: Variant) -> Dictionary:
	var out := {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for k in (raw as Dictionary).keys():
		var v: Variant = (raw as Dictionary)[k]
		if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
			out[String(k)] = int(v)
	return out


func reset() -> void:
	has_profile = false
	display_name = "Wayfarer"
	presentation = "female"
	inventory = {}
	quests = {}
	flags = {}
	discovered = {}
	journal = []
	plots = {}
	xp = 0
	level = 1
	day = 1
	minute_of_day = START_HOUR * 60.0
