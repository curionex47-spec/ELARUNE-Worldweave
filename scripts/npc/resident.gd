class_name Resident
extends Node3D

## A named villager who keeps their own day. The schedule is authored in
## data/npc_schedules.json and evaluated against the in-game clock, so the same
## person is at the mill at noon and at the bridge in the evening.

var world: Node = null
var definition: NpcScheduleDefinition = null
var anchors: Dictionary = {}

var body: WayfarerBody
var target: Vector3 = Vector3.ZERO
var current_place: String = ""
var line: String = ""
var pose: String = "idle"

# Public interaction contract, matching WorldProp.
var kind: String = "npc"

var _speed: float = 1.25
var _greeted: bool = false
var _settled: bool = false


func setup(anchor_table: Dictionary) -> void:
	anchors = anchor_table
	body = WayfarerBody.new()
	body.name = "Body"
	add_child(body)
	var palette_index := 1 + (definition.palette_index % 3) if definition != null else 1
	body.configure({
		"skin": palette_index,
		"hair": (definition.palette_index + 1) % 3 if definition != null else 0,
		"hair_color": (definition.palette_index + 2) % 4 if definition != null else 1,
		"cloth": (definition.palette_index + 1) % 4 if definition != null else 0,
		"frame": 0 if (definition != null and definition.palette_index % 2 == 0) else 1,
	})
	_tick_schedule(true)


func tick(delta: float) -> void:
	_tick_schedule(false)
	if target == Vector3.ZERO:
		return
	var flat_pos := Vector3(position.x, 0, position.z)
	var flat_target := Vector3(target.x, 0, target.z)
	var dist := flat_pos.distance_to(flat_target)
	if dist > 0.8:
		var dir := (flat_target - flat_pos).normalized()
		position.x += dir.x * _speed * delta
		position.z += dir.z * _speed * delta
		if world != null and world.get("terrain") != null:
			var t: Terrain = world.get("terrain")
			position.y = t.height_at(position.x, position.z)
		body.face_yaw(atan2(dir.x, dir.z), delta)
		if body != null:
			body.animate(delta, _speed, true, 0.0)
		_settled = false
	else:
		if body != null:
			body.animate(delta, 0.0, true, 0.0)
		_settled = true
		_face_player(delta)


func _face_player(delta: float) -> void:
	if world == null or not world.has_method("player_position"):
		return
	var p: Vector3 = world.call("player_position")
	if p.length() < 0.1:
		return
	var d := p - position
	if Vector2(d.x, d.z).length() > 6.0:
		return
	body.face_yaw(atan2(d.x, d.z), delta)


func _tick_schedule(force: bool) -> void:
	if definition == null:
		return
	var minutes := GameState.minute_of_day - 360.0
	if minutes < 0.0:
		minutes += 1440.0
	var chosen: Dictionary = {}
	for entry in definition.entries:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var e: Dictionary = entry
		if minutes >= float(e.get("from", 0)) and minutes < float(e.get("to", 0)):
			chosen = e
			break
	if chosen.is_empty():
		return
	var place := String(chosen.get("place", ""))
	line = String(chosen.get("line", ""))
	pose = String(chosen.get("pose", "idle"))
	if not force and place == current_place:
		return
	current_place = place
	var anchor: Variant = anchors.get(place, null)
	if typeof(anchor) == TYPE_VECTOR3:
		target = anchor as Vector3


# ------------------------------------------------------------------ interface ---

func verb() -> String:
	return "Talk to %s" % (definition.display_name if definition != null else "villager")


func is_available() -> bool:
	return true


func interact(player: Node) -> void:
	if world == null:
		return
	var hud: HudLayer = world.get("hud")
	if hud == null:
		return
	var name_text: String = definition.display_name if definition != null else "Villager"
	var text := _contextual_line()
	var options: Array = []
	if line.length() > 0:
		text = line + "\n\n" + text
	options.append({"text": "Farewell", "primary": true, "callback": Callable()})
	hud.show_dialogue(name_text, text, options)
	AudioService.play_ui("paper")
	_greeted = true


func _contextual_line() -> String:
	if definition != null and definition.id == "mira":
		if not GameState.get_flag(GameIds.FLAG_BRIDGE_REPAIRED):
			return "The footbridge over the Millrace is down to two planks. Three greenwood will make a bundle, and the lodge bench can fit them. Bring a bundle to the bridge."
		if not GameState.get_flag(GameIds.FLAG_SHRINE_SOLVED):
			return "So it is true. Walk to the shrine and read the tablet before you touch a lantern: the low moon's stone first, the high moon's second, and the stone between them last."
		if GameState.get_flag("ending_shown"):
			return "The water sings again. Hearthvale owes you a season of small, ordinary days."
		return "You did it. Go and tell the bell."
	if definition != null and definition.id == "halden":
		if GameState.get_flag(GameIds.FLAG_BRIDGE_REPAIRED):
			return "Wheel's catching a rhythm again. First time since the Silent Season."
		return "Water's coming down out of order. Not slower — out of order. You would not think water could do that."
	if definition != null and definition.id == "sefa":
		if GameState.get_flag(GameIds.FLAG_SHRINE_SOLVED):
			return "Birds on the west bank again. Three of them. I counted twice."
		return "Mind the reeds at the bend. They hide a hole in the bank the width of a cart."
	return "The valley keeps its own hours now."
