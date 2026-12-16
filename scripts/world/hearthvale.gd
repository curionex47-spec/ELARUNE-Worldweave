extends Node3D

## HEARTHVALE — the playable vertical slice.
##
## Everything you can see and touch in this scene is authored in code: terrain,
## village, stream, ruin, residents, wildlife and the guardian. Nothing is
## downloaded, so the slice is fully offline and licence-clean.

const PLAYER_SCENE := preload("res://scenes/player/Wayfarer.tscn")
const MINUTES_PER_SECOND := 3.0
const LANTERN_ORDER := [0, 2, 1]

var terrain: Terrain
var day_night: DayNight
var player: Wayfarer
var hud: HudLayer

var props: Array = []
var anchors: Dictionary = {}
var residents: Array = []
var birds: Array = []
var moth_field: MothField
var guardian: Guardian
var bridge_node: Node3D
var restored_garden: Node3D
var lodge_info: Dictionary = {}

var _prop_seq: int = 0
var _lantern_sequence: Array = []
var _slot: int = 1
var _saved_once: bool = false


func _ready() -> void:
	var payload := SceneRouter.take_payload()
	_slot = int(payload.get("slot", 1))
	if not GameState.has_profile:
		GameState.start_new_journey("Wayfarer", GameIds.PRESENTATION_FEMALE)
	_ensure_appearance()

	_build_terrain()
	_build_settlement()
	_build_props()
	_build_imported_assets()
	_spawn_residents()
	_spawn_wildlife()
	_spawn_player()
	_build_hud()
	_apply_saved_world()
	AudioService.play_music("hearthvale", 2.0)
	AudioService.play_ambience("valley")
	GameState.request_toast("Hearthvale. The lodge is behind you, the street ahead.", "info")
	SceneRouter.register_back_handler(func() -> void:
		if hud != null:
			hud.open_pause()
	)


func _ensure_appearance() -> void:
	if not GameState.appearance.has("frame"):
		GameState.appearance["frame"] = 1 if GameState.presentation == GameIds.PRESENTATION_FEMALE else 0
	GameState.appearance["frame"] = 1 if GameState.presentation == GameIds.PRESENTATION_FEMALE else 0


# ------------------------------------------------------------------- terrain ---

func _build_terrain() -> void:
	terrain = Terrain.new()
	terrain.name = "HearthvaleTerrain"
	add_child(terrain)
	terrain.build()

	day_night = DayNight.new()
	day_night.name = "DayNight"
	add_child(day_night)
	day_night.build(terrain)

	# A reserved spawn clearing, so nothing grows where the player appears.
	anchors["hearthvale.lodge"] = Vector3(-8.0, terrain.height_at(-8.0, -2.0), -2.0)
	anchors["hearthvale.street"] = Vector3(0.0, terrain.height_at(0.0, 0.0), 0.0)
	anchors["hearthvale.farm"] = Vector3(-11.0, terrain.height_at(-11.0, -17.0), -17.0)
	anchors["hearthvale.bridge"] = Vector3(10.5, terrain.height_at(10.5, 11.0), 11.0)
	anchors["hearthvale.shrine"] = Vector3(-40.0, terrain.height_at(-40.0, 31.0), 31.0)
	anchors["hearthvale.overlook"] = Vector3(33.0, terrain.height_at(33.0, -41.0), -41.0)
	anchors["hearthvale.mill"] = Vector3(24.0, terrain.height_at(24.0, 13.0), 13.0)


# ---------------------------------------------------------------- settlement ---

func _build_settlement() -> void:
	var batch := GeoBatch.new()
	var static_root := Node3D.new()
	static_root.name = "VillageStatic"
	add_child(static_root)

	# --- the Wayfinder's Lodge (enterable) ---
	var lodge_pos := Vector3(-8.0, terrain.height_at(-8.0, -12.0), -12.0)
	lodge_info = PropKit.lodge_enterable(batch, lodge_pos, 0.0)
	static_root.add_child(PropKit.smoke_plume(lodge_pos + Vector3(-3.6, 5.4, -2.6)))

	# --- three village houses along the street ---
	PropKit.timber_house(batch, Vector3(-26.0, terrain.height_at(-26.0, 7.0), 7.0), PI, 0, Vector2(7.5, 6.0))
	PropKit.timber_house(batch, Vector3(9.0, terrain.height_at(9.0, 8.5), 8.5), PI, 1, Vector2(8.0, 6.5))
	PropKit.timber_house(batch, Vector3(25.0, terrain.height_at(25.0, 7.5), 7.5), PI * 0.94, 0, Vector2(7.0, 6.0))

	# --- farm beds behind the lodge ---
	var beds := PropKit.farm_beds(batch, Vector3(-11.0, terrain.height_at(-11.0, -17.0), -17.0), 0.0, 2, 2)
	anchors["farm_beds"] = beds
	PropKit.fence_line(batch, Vector3(-15.0, terrain.height_at(-15.0, -20.5), -20.5),
		Vector3(-4.0, terrain.height_at(-4.0, -20.5), -20.5), 2.4)

	# --- street furniture ---
	PropKit.well(batch, Vector3(1.5, terrain.height_at(1.5, -2.0), -2.0))
	for lx: float in [-22.0, -11.0, 3.0, 15.0, 28.0]:
		PropKit.lantern_post(batch, Vector3(lx, terrain.height_at(lx, 1.8), 1.8), 0.0)
	PropKit.signpost(batch, Vector3(-2.0, terrain.height_at(-2.0, 1.6), 1.6), 0.0, 2)
	PropKit.signpost(batch, Vector3(12.5, terrain.height_at(12.5, 9.0), 9.0), 0.0, 1)

	# --- mill by the water ---
	var mill_pos := Vector3(25.0, terrain.height_at(25.0, 15.5), 15.5)
	PropKit.timber_house(batch, mill_pos + Vector3(0, 0, 2.0), PI * 0.5, 1, Vector2(7.0, 5.5))
	PropKit.mill_wheel(batch, Vector3(21.6, terrain.height_at(21.6, 16.0) + 1.4, 16.0), 0.0)

	# --- the Weeping Shrine across the water ---
	var shrine_pos := Vector3(-41.0, terrain.height_at(-41.0, 33.0), 33.0)
	var shrine_info := PropKit.shrine(batch, shrine_pos, -PI * 0.25)
	anchors["shrine_lanterns"] = shrine_info["lanterns"]
	anchors["shrine_center"] = shrine_info["center"]

	# --- a distant tower for the overlook to look at ---
	PropKit.distant_landmark(batch, Vector3(-62.0, terrain.height_at(-62.0, -54.0), -54.0), 22.0)

	# --- trees, bushes, rocks, flowers ---
	var rng := RandomNumberGenerator.new()
	rng.seed = 20412
	var placed: Array = []
	var attempts := 0
	while placed.size() < 42 and attempts < 900:
		attempts += 1
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(14.0, 72.0)
		var x := cos(angle) * radius
		var z := sin(angle) * radius * 0.92
		if absf(z - terrain.stream_center_z(x)) < 10.0:
			continue
		if terrain.path_weight(x, z) > 0.18:
			continue
		var too_close := false
		for p in placed:
			var pv: Vector3 = p
			if Vector2(pv.x - x, pv.z - z).length() < 6.5:
				too_close = true
				break
		if too_close:
			continue
		placed.append(Vector3(x, 0, z))
		var y := terrain.height_at(x, z)
		if placed.size() % 5 == 0:
			PropKit.rock(batch, Vector3(x, y, z), rng.randf_range(0.9, 2.2), rng.randf() * PI)
		else:
			PropKit.tree(batch, Vector3(x, y, z), placed.size(), rng.randf_range(0.85, 1.35))

	for i in 26:
		var angle2 := rng.randf_range(0.0, TAU)
		var radius2 := rng.randf_range(8.0, 68.0)
		var bx := cos(angle2) * radius2
		var bz := sin(angle2) * radius2 * 0.9
		if terrain.path_weight(bx, bz) > 0.25:
			continue
		PropKit.bush(batch, Vector3(bx, terrain.height_at(bx, bz), bz), i)

	for i in 12:
		var angle3 := rng.randf_range(0.0, TAU)
		var radius3 := rng.randf_range(10.0, 46.0)
		var fx := cos(angle3) * radius3
		var fz := sin(angle3) * radius3 * 0.9
		PropKit.flowers(batch, Vector3(fx, terrain.height_at(fx, fz), fz), 6, 900 + i)

	batch.commit_visual(static_root)
	batch.commit_body(static_root)

	# Water restoration hook: remember the material for later colour shifts.
	if terrain.has_method("set_moon_strength"):
		terrain.set_moon_strength(0.0)


# --------------------------------------------------------------------- props ---

func _make_prop(kind: String, pos: Vector3, yaw: float, extra: Dictionary = {}) -> WorldProp:
	var p := WorldProp.new()
	_prop_seq += 1
	p.name = "Prop_%s_%d" % [kind, _prop_seq]
	p.position = pos
	p.rotation.y = yaw
	p.world = self
	p.configure(kind, "hearthvale.%s.%d" % [kind, _prop_seq], extra)
	add_child(p)
	p.ui_requested.connect(_on_ui_requested)
	props.append(p)
	return p


func _build_props() -> void:
	# Gathering: greenwood along the Millrace bank.
	for i in 6:
		var x := -30.0 + 11.0 * float(i)
		var z := terrain.stream_center_z(x) - 7.1 - 0.8 * float(i % 2)
		_make_prop("wood", Vector3(x, terrain.height_at(x, z), z), float(i) * 0.7,
			{"charges": 3, "respawn_minutes": 240.0})

	# River cobble on the bank.
	for i in 3:
		var x2 := -12.0 + 14.0 * float(i)
		var z2 := terrain.stream_center_z(x2) + 6.4
		_make_prop("stone", Vector3(x2, terrain.height_at(x2, z2), z2), float(i) * 1.1,
			{"charges": 3, "respawn_minutes": 300.0})

	# Meadow fern.
	for i in 4:
		var x3 := -22.0 + 13.0 * float(i)
		var z3 := -24.0 + 5.0 * float(i % 2)
		_make_prop("herb", Vector3(x3, terrain.height_at(x3, z3), z3), 0.0,
			{"charges": 2, "respawn_minutes": 180.0})

	# Resin trees.
	for i in 2:
		var x4 := -19.0 + 38.0 * float(i)
		var z4 := -30.0 + 12.0 * float(i)
		_make_prop("resin", Vector3(x4, terrain.height_at(x4, z4), z4), 0.0,
			{"charges": 2, "respawn_minutes": 360.0})

	# Four farm plots on the authored beds.
	var beds: Array = anchors.get("farm_beds", [])
	for i in mini(beds.size(), 4):
		var pos: Vector3 = beds[i]
		_make_prop("plot", pos, 0.0, {"plot_index": i})

	# Lodge interior: hearth, table, relic, bed; workbench on the veranda.
	var hearth_pos: Vector3 = lodge_info.get("hearth", Vector3(-11.6, 0, -14.6))
	var hearth := _make_prop("hearth", hearth_pos + Vector3(0.0, 0.32, 0.0), 0.0)
	if GameState.get_flag(GameIds.FLAG_LODGE_SWEPT):
		hearth.call("_light_hearth")
	_make_prop("table", Vector3(-6.0, terrain.height_at(-6.0, -12.0) + 0.34, -13.0), PI * 0.1)
	var interior: Vector3 = lodge_info.get("interior", Vector3(-8.0, 0.0, -12.0))
	var relic := _make_prop("relic", interior + Vector3(-2.0, 0.34, -1.2), 0.0)
	if GameState.get_flag(GameIds.FLAG_COMPASS_FOUND):
		relic.visible = false
	_make_prop("bed", Vector3(-11.0, terrain.height_at(-11.0, -9.0) + 0.32, -10.0), PI * 0.5)
	_make_prop("bench", Vector3(-4.2, terrain.height_at(-4.2, -4.6) + 0.2, -4.6), 0.0)

	# Door inside, so the player can leave again.
	var inner_door: Variant = lodge_info.get("door_inside", Vector3(-8.0, 0.0, -4.0))
	var inner_door_pos: Vector3 = inner_door if typeof(inner_door) == TYPE_VECTOR3 else Vector3(-8.0, 0.0, -4.0)
	_make_prop("home_door", inner_door_pos + Vector3(0, 0.1, -0.4), PI,
		{"prop_id": "inside"})

	# Street bell, well, signposts.
	_make_prop("bell", Vector3(4.5, terrain.height_at(4.5, 2.4), 2.4), 0.0)
	_make_prop("well", Vector3(1.5, terrain.height_at(1.5, -2.0), -2.0), 0.0)
	_make_prop("sign", Vector3(-2.0, terrain.height_at(-2.0, 1.6), 1.6), 0.0,
		{"poi_id": "hearthvale.street"})
	_make_prop("sign", Vector3(12.5, terrain.height_at(12.5, 9.0), 9.0), PI * 0.5,
		{"poi_id": "hearthvale.bridge"})
	_make_prop("sign", Vector3(30.0, terrain.height_at(30.0, -38.0), -38.0), PI * 0.25,
		{"poi_id": "hearthvale.overlook"})
	_make_prop("sign", Vector3(-36.5, terrain.height_at(-36.5, 28.0), 28.0), -PI * 0.25,
		{"poi_id": "hearthvale.shrine"})
	_make_prop("sign", Vector3(-29.0, terrain.height_at(-29.0, 22.0), 22.0), 0.0,
		{"poi_id": "hearthvale.mill"})

	# The broken footbridge.
	var bridge_prop := _make_prop("bridge", Vector3(10.5, terrain.height_at(10.5, 13.0), 13.0), 0.0)
	bridge_prop.visible = not GameState.get_flag(GameIds.FLAG_BRIDGE_REPAIRED)
	if GameState.get_flag(GameIds.FLAG_BRIDGE_REPAIRED):
		_build_repaired_bridge(false)

	# Shrine lanterns and listening bowl.
	var lanterns: Array = anchors.get("shrine_lanterns", [])
	for i in lanterns.size():
		var lp: Vector3 = lanterns[i]
		_make_prop("lantern", lp - Vector3(0, 1.1, 0), 0.0, {"shrine_index": i})
	var shrine_center: Vector3 = anchors.get("shrine_center", Vector3(-41, 0, 33))
	_make_prop("shrine_bowl", shrine_center + Vector3(0, 0.3, -2.7), 0.0)
	_make_prop("sign", shrine_center + Vector3(2.6, 0.1, 3.6), -PI * 0.25,
		{"poi_id": "hearthvale.shrine"})

	# Light the shrine approach with a standing lantern.
	var approach_batch := GeoBatch.new()
	PropKit.lantern_post(approach_batch, anchors.get("shrine_center", Vector3(-41, 0, 33)) + Vector3(4.5, 0.1, 4.5), 0.0)
	var approach_root := Node3D.new()
	approach_root.name = "ShrineLanterns"
	add_child(approach_root)
	approach_batch.commit_visual(approach_root)
	approach_batch.commit_body(approach_root)


# --------------------------------------------------------- imported assets ---

const ASSET_PLACEMENT_PATH := "res://data/hearthvale_asset_placement.json"

var imported_root: Node3D
var imported_report: Dictionary = {}


## Places the licence-cleared CC0 GLB models authored in
## data/hearthvale_asset_placement.json. Every placement is optional: a model
## that is missing, unexported or fails to parse is skipped and the procedural
## geometry from PropKit keeps standing in its place, so the slice still runs.
func _build_imported_assets() -> void:
	imported_root = Node3D.new()
	imported_root.name = "ImportedAssets"
	add_child(imported_root)

	if not FileAccess.file_exists(ASSET_PLACEMENT_PATH):
		push_warning("Hearthvale: %s is missing; imported assets skipped." % ASSET_PLACEMENT_PATH)
		return
	var file := FileAccess.open(ASSET_PLACEMENT_PATH, FileAccess.READ)
	if file == null:
		push_warning("Hearthvale: placement table could not be opened.")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		push_warning("Hearthvale: placement table is not a JSON object.")
		return
	var placements: Variant = (parsed as Dictionary).get("placements", [])
	if not (placements is Array):
		return
	var rows := placements as Array

	AssetKit.begin(rows.size(), OS.is_debug_build())
	var placed := 0
	var skipped := 0
	var seen_ids: Dictionary = {}
	for index in rows.size():
		var raw: Variant = rows[index]
		if not (raw is Dictionary):
			AssetKit.note_skip("invalid_transform", "row_%d" % index)
			skipped += 1
			continue
		var entry := raw as Dictionary
		var model := str(entry.get("model", ""))
		var placement_id := str(entry.get("poi", "placement_%d" % index))
		if model.is_empty() or seen_ids.has(placement_id):
			AssetKit.note_skip("duplicate_or_invalid_id", placement_id, model)
			skipped += 1
			continue
		seen_ids[placement_id] = true
		var scale_mult := float(entry.get("scale", 1.0))
		var yaw := float(entry.get("yaw", 0.0))
		var interior := bool(entry.get("interior", false))
		var ignore_guards := bool(entry.get("ignore_guards", false))
		var pos := Vector3.ZERO

		if str(entry.get("at", "world")) == "anchor":
			var anchor_name := str(entry.get("anchor", ""))
			if not anchors.has(anchor_name):
				AssetKit.note_skip("bounds_or_terrain", placement_id, model)
				skipped += 1
				continue
			var anchor_value: Variant = anchors[anchor_name]
			if anchor_value is Array:
				var list := anchor_value as Array
				var idx := int(entry.get("index", 0))
				if idx < 0 or idx >= list.size():
					AssetKit.note_skip("bounds_or_terrain", placement_id, model)
					skipped += 1
					continue
				var item: Variant = list[idx]
				if not (item is Vector3):
					AssetKit.note_skip("bounds_or_terrain", placement_id, model)
					skipped += 1
					continue
				pos = item
			elif anchor_value is Vector3:
				pos = anchor_value
			else:
				AssetKit.note_skip("bounds_or_terrain", placement_id, model)
				skipped += 1
				continue
			var offset: Variant = entry.get("offset", [0.0, 0.0, 0.0])
			if offset is Array and (offset as Array).size() == 3:
				var off := offset as Array
				pos += Vector3(float(off[0]), float(off[1]), float(off[2]))
		else:
			var x := float(entry.get("x", 0.0))
			var z := float(entry.get("z", 0.0))
			var lift := float(entry.get("y", 0.0))
			if not interior and not ignore_guards:
				# Ground-level props must stay out of the Millrace.
				if lift < 1.0 and absf(z - terrain.stream_center_z(x)) < 4.5:
					AssetKit.note_skip("stream_guard", placement_id, model, Vector3(x, lift, z))
					skipped += 1
					continue
				# Only solid props must stay clear of the walking path: paving,
				# lanterns and ground cover belong on it.
				if bool(entry.get("collision", false)) and terrain.path_weight(x, z) > 0.6:
					AssetKit.note_skip("path_guard", placement_id, model, Vector3(x, lift, z))
					skipped += 1
					continue
			pos = Vector3(x, terrain.height_at(x, z) + lift, z)

		var node: Node3D = AssetKit.spawn(model, imported_root, pos, yaw, scale_mult, placement_id)
		if node == null:
			skipped += 1
			continue
		placed += 1
		if bool(entry.get("collision", false)):
			AssetKit.add_collision(node, model, scale_mult)
		var light_energy := float(entry.get("light", 0.0))
		if light_energy > 0.0:
			AssetKit.add_light(node, light_energy)

	imported_report = AssetKit.report()
	imported_report["authored"] = rows.size()
	imported_report["placed"] = placed
	imported_report["skipped"] = skipped
	print(AssetKit.summary())


func _build_repaired_bridge(animate: bool) -> void:
	if bridge_node != null:
		return
	var from := Vector3(10.5, terrain.height_at(10.5, 12.4), 12.4)
	var to := Vector3(10.5, terrain.height_at(10.5, 20.4), 20.4)
	bridge_node = Node3D.new()
	bridge_node.name = "RepairedBridge"
	add_child(bridge_node)
	var batch := GeoBatch.new()
	PropKit.bridge(batch, from, to, 2.8)
	batch.commit_visual(bridge_node)
	batch.commit_body(bridge_node)
	for p in props:
		if (p as WorldProp).kind == "bridge":
			(p as WorldProp).visible = false
	if restored_garden == null:
		_restore_garden()
	if animate:
		bridge_node.scale = Vector3(1, 0.02, 1)
		var t := create_tween()
		t.tween_property(bridge_node, "scale", Vector3.ONE, ThemeService.dur(0.8)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _restore_garden() -> void:
	# The visible restoration: the far bank answers the repaired crossing.
	restored_garden = Node3D.new()
	restored_garden.name = "RestoredBank"
	add_child(restored_garden)
	var batch := GeoBatch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	for i in 22:
		var t := float(i) / 21.0
		var x := 2.0 + 18.0 * t
		var z := 22.0 + sin(t * 3.4) * 2.6
		PropKit.flowers(batch, Vector3(x, terrain.height_at(x, z), z), 3, 3000 + i)
	for i in 5:
		var x2 := 4.0 + 3.4 * float(i)
		var z2 := 24.5 + rng.randf_range(-1.0, 1.0)
		PropKit.bush(batch, Vector3(x2, terrain.height_at(x2, z2), z2), i)
	batch.commit_visual(restored_garden)
	batch.commit_body(restored_garden)
	restored_garden.visible = true


# ------------------------------------------------------------------ residents ---

func _spawn_residents() -> void:
	for id in GameData.npcs.keys():
		var def := GameData.get_npc(String(id))
		if def == null:
			continue
		var r := Resident.new()
		r.name = "Resident_%s" % String(id)
		r.world = self
		r.definition = def
		add_child(r)
		r.setup(anchors)
		residents.append(r)


func _spawn_wildlife() -> void:
	for i in 4:
		var b := Bird.new()
		b.name = "Bird_%d" % i
		b.center = Vector3(-6.0 + 20.0 * float(i), 12.0 + 2.0 * float(i), -4.0 + 8.0 * float(i))
		b.radius = 12.0 + 4.0 * float(i)
		add_child(b)
		birds.append(b)

	var hare := Hare.new()
	hare.name = "Hare"
	hare.home = Vector3(-16.0, terrain.height_at(-16.0, -8.0), -8.0)
	hare.terrain = terrain
	add_child(hare)

	var moths := MothField.new()
	moths.name = "MothField"
	moths.center = Vector3(-12.0, terrain.height_at(-12.0, 6.0) + 1.2, 6.0)
	add_child(moths)
	moth_field = moths

	guardian = Guardian.new()
	guardian.name = "RootboundGuardian"
	var gp: Vector3 = anchors.get("shrine_center", Vector3(-41.0, 0.0, 33.0))
	guardian.position = gp + Vector3(-2.4, 0.0, -1.4)
	add_child(guardian)
	guardian.connect("calmed", Callable(self, "_on_guardian_calmed"))


# --------------------------------------------------------------------- player ---

func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate() as Wayfarer
	player.name = "Wayfarer"
	add_child(player)
	player.add_to_group("player")
	var spawn := Vector3(-8.0, terrain.height_at(-8.0, -1.0) + 0.4, -1.0)
	var yaw := 0.0
	var cp := GameState.checkpoint_transform()
	var cp_pos: Vector3 = cp["position"]
	if cp_pos.length() > 1.0 and _checkpoint_is_sane(cp_pos):
		spawn = cp_pos
		yaw = float(cp["yaw"])
	elif cp_pos.length() > 1.0:
		push_warning("[Hearthvale] ignored an out-of-bounds checkpoint at %s" % str(cp_pos))
	player.teleport(spawn, yaw)
	player.set_spawn_point(spawn)
	player.setup(GameState.appearance, bool(ThemeService.get_setting("first_person")))
	player.interaction_source = self
	player.moved.connect(_on_player_moved)
	_snap_player_to_ground.call_deferred()


## A checkpoint is only trusted if it is inside the valley and at a height the
## terrain can actually support. A position saved mid-fall would otherwise be
## restored forever, which is how the Wayfarer could start below the world.
func _checkpoint_is_sane(pos: Vector3) -> bool:
	if not pos.is_finite():
		return false
	if absf(pos.x) > 80.0 or absf(pos.z) > 80.0:
		return false
	var ground: float = terrain.height_at(pos.x, pos.z)
	return pos.y >= ground - 0.6 and pos.y <= ground + 12.0


## Drops the Wayfarer onto the first solid surface below the spawn point, so a
## spawn can never start inside a hill or under the terrain mesh.
func _snap_player_to_ground() -> void:
	# The concave ground shape may not be queryable on the very first physics
	# frame after scene build (observed headless: empty ray at spawn), so retry
	# for a few frames and finally fall back to the analytic terrain height.
	var hit: Dictionary = {}
	for attempt in 6:
		await get_tree().physics_frame
		if player == null or not is_instance_valid(player):
			return
		var space := get_world_3d().direct_space_state
		var from := player.global_position + Vector3(0.0, 6.0, 0.0)
		var to := player.global_position + Vector3(0.0, -40.0, 0.0)
		var query := PhysicsRayQueryParameters3D.create(from, to, 1)
		var exclude: Array[RID] = [player.get_rid()]
		query.exclude = exclude
		query.collide_with_bodies = true
		hit = space.intersect_ray(query)
		if not hit.is_empty():
			break
	var point: Vector3
	if hit.is_empty():
		push_warning("[Hearthvale] spawn raycast found no ground below %s; using terrain height" % str(player.global_position))
		point = Vector3(player.global_position.x,
			terrain.height_at(player.global_position.x, player.global_position.z),
			player.global_position.z)
	else:
		point = hit["position"]
	var landing := point + Vector3(0.0, 0.25, 0.0)
	var yaw: float = player.body.rotation.y if player.body != null else 0.0
	player.teleport(landing, yaw)
	player.set_spawn_point(landing)


func _on_player_moved(distance: float) -> void:
	GameState.set_checkpoint(player.global_position, player.body.rotation.y)


# ------------------------------------------------------------------------ hud ---

func _build_hud() -> void:
	hud = HudLayer.new()
	hud.name = "HUD"
	add_child(hud)
	hud.bind_world(self)
	hud.bind_player(player)
	hud.pause_menu.save_requested.connect(func(slot: int) -> void:
		SaveService.save_game(slot)
		_saved_once = true
	)


# ----------------------------------------------------------------- restoration ---

func _apply_saved_world() -> void:
	for p in props:
		var prop: WorldProp = p
		if prop.kind == "lantern":
			pass
	if GameState.get_flag(GameIds.FLAG_BRIDGE_REPAIRED):
		_build_repaired_bridge(false)
		for b in birds:
			(b as Bird).active = true


func on_bridge_repaired() -> void:
	_build_repaired_bridge(true)
	_restore_garden()
	if day_night != null:
		day_night.set_weather("clear")
	AudioService.play_sfx("chime")
	GameState.set_checkpoint(player.global_position, player.body.rotation.y)
	SaveService.save_game(_slot)
	if moth_field != null:
		moth_field.brighten()
	game_end_check()


func on_lantern_lit(index: int) -> void:
	_lantern_sequence.append(index)
	if _lantern_sequence.size() > LANTERN_ORDER.size():
		_lantern_sequence = _lantern_sequence.slice(_lantern_sequence.size() - LANTERN_ORDER.size())
	for i in _lantern_sequence.size():
		if int(_lantern_sequence[i]) != int(LANTERN_ORDER[i]):
			_lantern_sequence.clear()
			_reset_lanterns()
			GameState.request_toast("The three notes scatter. Begin with the low moon.", "warning")
			return
	if _lantern_sequence.size() == LANTERN_ORDER.size():
		_solve_shrine()


func _reset_lanterns() -> void:
	for p in props:
		var prop: WorldProp = p
		if prop.kind == "lantern":
			prop.set("_lit", false)


func _solve_shrine() -> void:
	if GameState.get_flag(GameIds.FLAG_SHRINE_SOLVED):
		return
	GameState.set_flag(GameIds.FLAG_SHRINE_SOLVED)
	GameState.add_journal("The shrine lanterns answered in order: low moon, high moon, the stone between.")
	GameState.request_toast("The shrine wakes. The water under it remembers how to run.", "success")
	GameState.add_xp(180)
	if GameState.quest_step(GameIds.QUEST_BELL) < 6:
		GameState.advance_quest(GameIds.QUEST_BELL, 6)
	if day_night != null:
		day_night.set_weather("mist")
	if guardian != null and guardian.has_method("calm"):
		guardian.call("calm")
	game_end_check()


func _on_guardian_calmed() -> void:
	GameState.set_flag(GameIds.FLAG_GUARDIAN_CALMED)
	GameState.discover("hearthvale.shrine")
	GameState.request_toast("The guardian lowers its head and lets you pass.", "success")


func on_hearth_lit() -> void:
	if day_night != null:
		pass


func on_rested() -> void:
	if player != null:
		GameState.set_checkpoint(player.global_position, player.body.rotation.y)
	SaveService.save_game(_slot)
	game_end_check()


func game_end_check() -> void:
	if not GameState.get_flag(GameIds.FLAG_SHRINE_SOLVED):
		return
	if GameState.quest_step(GameIds.QUEST_BELL) < 6:
		return
	if GameState.get_flag("ending_shown"):
		return
	GameState.set_flag("ending_shown")
	if hud != null:
		hud.show_dialogue("The Bell Beneath the River",
			"The Millrace runs clear, the shrine burns, and the valley is a little less quiet than it was.\n\nStep 1 of ELARUNE ends here — the road beyond Hearthvale is still unwritten.",
			[{"text": "Stay a while", "primary": true, "callback": Callable()}])
	GameState.add_xp(150)


func _on_ui_requested(panel: String, payload: Dictionary) -> void:
	if hud == null:
		return
	match panel:
		"crafting":
			hud.open_crafting()
		"rest":
			pass
		"door":
			var target_inside := String(payload.get("id", "")) != "inside"
			if target_inside:
				var inside: Vector3 = lodge_info.get("interior", Vector3(-8, 0, -12)) as Vector3
				player.teleport(Vector3(inside.x, inside.y + 0.4, inside.z + 1.2), 0.0)
				GameState.request_toast("Inside the lodge. The hearth is to your left.", "info")
			else:
				var outside: Vector3 = lodge_info.get("door_outside", Vector3(-8, 0, -4)) as Vector3
				player.teleport(outside + Vector3(0, 0.4, 0.6), PI)
				GameState.request_toast("Out on the veranda.", "info")


# ------------------------------------------------------------------- interface ---

func _process(delta: float) -> void:
	GameState.advance_time(MINUTES_PER_SECOND * delta)
	if hud != null and hud.is_modal_open():
		return
	for r in residents:
		if r.has_method("tick"):
			r.call("tick", delta)


func nearest_interactable(from: Vector3, max_distance: float) -> Dictionary:
	var best: Node3D = null
	var best_verb := ""
	var best_dist := max_distance
	for p in props:
		var prop: WorldProp = p
		if not is_instance_valid(prop) or not prop.visible:
			continue
		if not prop.is_available():
			continue
		var d := from.distance_to(prop.global_position)
		if prop.kind in ["bed", "hearth", "table", "relic", "bench"]:
			d += 0.6
		if d < best_dist:
			best_dist = d
			best = prop
			best_verb = prop.verb()
	# Named residents are interactable too, and take priority when very close.
	for r in residents:
		var res: Resident = r
		if not is_instance_valid(res):
			continue
		var rd := from.distance_to(res.global_position)
		if rd < 2.6 and rd < best_dist:
			best_dist = rd
			best = res
			best_verb = res.verb()
	if best == null:
		return {"node": null, "verb": ""}
	return {"node": best, "verb": best_verb}


func compass_target() -> Vector3:
	if not GameState.get_flag(GameIds.FLAG_BRIDGE_REPAIRED):
		return anchors.get("hearthvale.bridge", Vector3.ZERO)
	if not GameState.get_flag(GameIds.FLAG_SHRINE_SOLVED):
		return anchors.get("hearthvale.shrine", Vector3.ZERO)
	return anchors.get("hearthvale.overlook", Vector3.ZERO)


func refresh_props() -> void:
	pass


func region_name() -> String:
	return "Hearthvale"


func weather_name() -> String:
	return day_night.weather_name() if day_night != null else "Clear"


func player_position() -> Vector3:
	return player.global_position if player != null else Vector3.ZERO
