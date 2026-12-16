class_name AssetKit
extends RefCounted

## Runtime loader and placement helper for the imported CC0 GLB assets.
##
## Load strategy, in order, per model:
##   1. the editor-imported resource, if the Godot importer has produced one
##      (this is the path an exported build uses);
##   2. the dequantized runtime GLB in assets/external/3dassets-dev/runtime/,
##      which carries no KHR_mesh_quantization requirement;
##   3. the original provider GLB recorded in the manifest.
##
## Every step is defensive. A missing, corrupt or unsupported model returns
## null and the caller keeps its procedural geometry, so a scene build can
## never crash because of an asset.
##
## Provenance: assets/external/3dassets-dev/manifest.json.
## All models are CC0 1.0 Universal (3DAssets.dev).

const ROOT := "res://assets/external/3dassets-dev/"
const MANIFEST_PATH := "res://assets/external/3dassets-dev/manifest.json"

static var _paths: Dictionary = {}
static var _runtime_paths: Dictionary = {}
static var _sizes: Dictionary = {}
static var _templates: Dictionary = {}
static var _failed: Dictionary = {}
static var _index_built: bool = false
static var _debug: bool = false
static var _stats: Dictionary = {}


static func _reset_stats() -> void:
	_stats = {
		"unique_models_referenced": 0,
		"unique_models_file_exists": 0,
		"unique_models_parsed": 0,
		"unique_models_scene_generated": 0,
		"unique_models_cached": 0,
		"models_via_imported_resource": 0,
		"models_via_runtime_glb": 0,
		"models_via_original_glb": 0,
		"placements_total": 0,
		"placements_attempted": 0,
		"placements_created": 0,
		"placements_visible": 0,
		"skipped_path_guard": 0,
		"skipped_stream_guard": 0,
		"skipped_duplicate_or_invalid_id": 0,
		"skipped_missing_model": 0,
		"skipped_parse_failure": 0,
		"skipped_generate_failure": 0,
		"skipped_invalid_transform": 0,
		"skipped_bounds_or_terrain": 0,
		"collision_created": 0,
		"collision_failed": 0,
		"lights_created": 0,
		"failures": {},
	}


static func begin(placements_total: int, debug: bool = false) -> void:
	_reset_stats()
	_debug = debug
	_stats["placements_total"] = placements_total
	if not _index_built:
		_build_index()


static func note_skip(reason: String, placement_id: String = "", model: String = "",
		world: Vector3 = Vector3.ZERO) -> void:
	var key := "skipped_" + reason
	if _stats.has(key):
		_stats[key] = int(_stats[key]) + 1
	if _debug:
		print("[AssetKit] skip %s | id=%s model=%s at=%s" % [reason, placement_id, model, str(world)])


static func _note_failure(slug: String, reason: String) -> void:
	var failures: Dictionary = _stats.get("failures", {})
	failures[slug] = reason
	_stats["failures"] = failures
	push_warning("AssetKit: %s could not load (%s)" % [slug, reason])


static func _build_index() -> void:
	_index_built = true
	if not FileAccess.file_exists(MANIFEST_PATH):
		push_warning("AssetKit: manifest missing at " + MANIFEST_PATH)
		return
	var file := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if file == null:
		push_warning("AssetKit: manifest could not be opened.")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		push_warning("AssetKit: manifest is not a JSON object.")
		return
	var entries: Variant = (parsed as Dictionary).get("entries", [])
	if not (entries is Array):
		return
	for raw in entries:
		if not (raw is Dictionary):
			continue
		var entry := raw as Dictionary
		var slug := str(entry.get("asset_id", ""))
		var local := str(entry.get("local_path", ""))
		if slug.is_empty() or local.is_empty():
			continue
		_paths[slug] = "res://" + local
		var runtime := str(entry.get("runtime_path", ""))
		if not runtime.is_empty():
			_runtime_paths[slug] = "res://" + runtime
		var stats: Variant = entry.get("stats", {})
		if stats is Dictionary and (stats as Dictionary).has("sizeMeters"):
			var dims: Variant = (stats as Dictionary)["sizeMeters"]
			if dims is Array and (dims as Array).size() == 3:
				_sizes[slug] = Vector3(float(dims[0]), float(dims[1]), float(dims[2]))


## True when the manifest lists this model and at least one of its files exists.
static func available(slug: String) -> bool:
	if not _index_built:
		_build_index()
	if not _paths.has(slug):
		return false
	if _runtime_paths.has(slug) and FileAccess.file_exists(str(_runtime_paths[slug])):
		return true
	return FileAccess.file_exists(str(_paths[slug]))


## Authored footprint in metres from the provider metadata, or zero if unknown.
static func model_size(slug: String) -> Vector3:
	if not _index_built:
		_build_index()
	return _sizes.get(slug, Vector3.ZERO) as Vector3


static func _count_referenced(slug: String) -> void:
	if not _failed.has(slug) and not _templates.has(slug):
		_stats["unique_models_referenced"] = int(_stats["unique_models_referenced"]) + 1


static func _template(slug: String) -> Node3D:
	_count_referenced(slug)
	if _templates.has(slug):
		return _templates[slug] as Node3D
	if _failed.has(slug):
		return null
	if not available(slug):
		_failed[slug] = "missing_file"
		_note_failure(slug, "no file on disk")
		return null
	_stats["unique_models_file_exists"] = int(_stats["unique_models_file_exists"]) + 1

	var generated: Node = null
	var origin := ""

	# 1. Editor-imported resource, when the importer has produced one. Check the
	# runtime copy first: the original provider GLBs may be valid=false while the
	# dequantized copies import cleanly, and an exported build only keeps the
	# imported resource, not the raw .glb.
	var imported_candidates: Array = []
	if _runtime_paths.has(slug):
		imported_candidates.append(str(_runtime_paths[slug]))
	imported_candidates.append(str(_paths[slug]))
	for cand in imported_candidates:
		var imported_path := str(cand)
		if not ResourceLoader.exists(imported_path):
			continue
		var res: Resource = ResourceLoader.load(imported_path, "", ResourceLoader.CACHE_MODE_REUSE)
		if res is PackedScene:
			generated = (res as PackedScene).instantiate()
			origin = "imported_resource"
			break

	# 2/3. Runtime parse of the dequantized GLB, then the original.
	if generated == null:
		var candidates: Array = []
		if _runtime_paths.has(slug):
			candidates.append([str(_runtime_paths[slug]), "runtime_glb"])
		candidates.append([str(_paths[slug]), "original_glb"])
		for cand in candidates:
			var path := str(cand[0])
			var label := str(cand[1])
			if not FileAccess.file_exists(path):
				continue
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			var err := doc.append_from_file(path, state)
			if err != OK:
				_note_failure(slug, "%s append_from_file error %d" % [label, err])
				continue
			_stats["unique_models_parsed"] = int(_stats["unique_models_parsed"]) + 1
			var scene: Node = doc.generate_scene(state)
			if scene == null:
				_note_failure(slug, "%s generate_scene returned null" % label)
				continue
			_stats["unique_models_scene_generated"] = int(_stats["unique_models_scene_generated"]) + 1
			generated = scene
			origin = label
			break

	if generated == null:
		_failed[slug] = "parse_failure"
		return null

	var holder := Node3D.new()
	holder.name = "tpl_" + slug
	holder.add_child(generated)
	_templates[slug] = holder
	_stats["unique_models_cached"] = int(_stats["unique_models_cached"]) + 1
	var counter := "models_via_" + origin
	if _stats.has(counter):
		_stats[counter] = int(_stats[counter]) + 1
	if _debug:
		print("[AssetKit] loaded %s via %s" % [slug, origin])
	return holder


## Instances one model under `parent`. Returns the holder node, or null.
static func spawn(slug: String, parent: Node3D, pos: Vector3, yaw_deg: float = 0.0,
		scale_mult: float = 1.0, placement_id: String = "") -> Node3D:
	if parent == null:
		note_skip("invalid_transform", placement_id, slug, pos)
		return null
	if not pos.is_finite() or not is_finite(scale_mult) or scale_mult <= 0.0:
		note_skip("invalid_transform", placement_id, slug, pos)
		return null
	_stats["placements_attempted"] = int(_stats["placements_attempted"]) + 1
	var tpl := _template(slug)
	if tpl == null:
		var why: String = str(_failed.get(slug, "missing_model"))
		if why.begins_with("no file"):
			note_skip("missing_model", placement_id, slug, pos)
		elif why.begins_with("parse") or why.contains("append_from_file") or why.contains("null"):
			note_skip("parse_failure", placement_id, slug, pos)
		else:
			note_skip("missing_model", placement_id, slug, pos)
		return null
	var dup: Node = tpl.duplicate()
	if dup == null:
		note_skip("generate_failure", placement_id, slug, pos)
		return null
	var holder := Node3D.new()
	holder.name = "glb_" + slug.left(32)
	holder.add_child(dup)
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	holder.scale = Vector3.ONE * scale_mult
	parent.add_child(holder)
	_stats["placements_created"] = int(_stats["placements_created"]) + 1
	if holder.is_visible_in_tree():
		_stats["placements_visible"] = int(_stats["placements_visible"]) + 1
	return holder


## Adds a simple box collision under `holder`, sized from provider metadata.
static func add_collision(holder: Node3D, slug: String, scale_mult: float = 1.0) -> void:
	if holder == null:
		_stats["collision_failed"] = int(_stats["collision_failed"]) + 1
		return
	var size := model_size(slug)
	if size == Vector3.ZERO or size.y <= 0.0:
		_stats["collision_failed"] = int(_stats["collision_failed"]) + 1
		return
	var body := StaticBody3D.new()
	body.name = "collision"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x * 0.82, size.y, size.z * 0.82) * scale_mult
	shape.shape = box
	shape.position = Vector3(0.0, size.y * 0.5 * scale_mult, 0.0)
	body.add_child(shape)
	holder.add_child(body)
	_stats["collision_created"] = int(_stats["collision_created"]) + 1


## Adds a warm point light, used for the shrine lanterns and hearth glow.
static func add_light(holder: Node3D, energy: float, light_range: float = 6.0,
		colour: Color = Color(1.0, 0.82, 0.58)) -> void:
	if holder == null:
		return
	var light := OmniLight3D.new()
	light.name = "warm_light"
	light.light_color = colour
	light.light_energy = energy
	light.omni_range = light_range
	light.shadow_enabled = false
	light.position = Vector3(0.0, 0.5, 0.0)
	holder.add_child(light)
	_stats["lights_created"] = int(_stats["lights_created"]) + 1


static func report() -> Dictionary:
	return _stats.duplicate(true)


## One concise line for the Output panel, plus the failure list when non-empty.
static func summary() -> String:
	var loaded := int(_stats.get("unique_models_cached", 0))
	var total := int(_stats.get("unique_models_referenced", 0))
	var placed := int(_stats.get("placements_created", 0))
	var authored := int(_stats.get("placements_total", 0))
	var skipped := authored - placed
	var line := "[Hearthvale] imported assets: %d/%d placed, %d skipped, %d/%d models loaded" % [
		placed, authored, skipped, loaded, total]
	var failures: Dictionary = _stats.get("failures", {})
	if not failures.is_empty():
		var parts: Array = []
		for key in failures.keys():
			parts.append("%s: %s" % [str(key).left(28), str(failures[key])])
		line += " | failures: " + "; ".join(parts)
	return line
