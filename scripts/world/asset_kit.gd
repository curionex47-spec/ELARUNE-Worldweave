class_name AssetKit
extends RefCounted

## Runtime loader and placement helper for imported CC0 GLB assets.
##
## The slice can be opened and run before the Godot editor has produced .scn
## imports for the new .glb files, so this kit reads the GLB directly with
## GLTFDocument at runtime instead of relying on `load()` on an imported scene.
## Every function is defensive: a missing, corrupt or unexported model returns
## null and the caller keeps its procedural geometry. Nothing here can crash a
## scene build.
##
## Provenance lives in assets/external/3dassets-dev/manifest.json, written by
## the acquisition pass. All models are CC0 1.0 Universal (3DAssets.dev).

const PREFIX := "res://assets/external/3dassets-dev/"
const MANIFEST_PATH := "res://assets/external/3dassets-dev/manifest.json"

static var _paths: Dictionary = {}
static var _sizes: Dictionary = {}
static var _templates: Dictionary = {}
static var _failed: Dictionary = {}
static var _index_built: bool = false
static var _report: Dictionary = {"placed": 0, "skipped": 0, "models": 0, "failed": []}


static func _build_index() -> void:
	if _index_built:
		return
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
		var stats: Variant = entry.get("stats", {})
		if stats is Dictionary and (stats as Dictionary).has("sizeMeters"):
			var dims: Variant = (stats as Dictionary)["sizeMeters"]
			if dims is Array and (dims as Array).size() == 3:
				_sizes[slug] = Vector3(float(dims[0]), float(dims[1]), float(dims[2]))


## True when the manifest lists this model and its file is on disk.
static func available(slug: String) -> bool:
	if not _index_built:
		_build_index()
	if not _paths.has(slug):
		return false
	return FileAccess.file_exists(str(_paths[slug]))


## Authored footprint in metres from the provider metadata, or zero if unknown.
static func model_size(slug: String) -> Vector3:
	if not _index_built:
		_build_index()
	return _sizes.get(slug, Vector3.ZERO) as Vector3


## Loads a GLB once and caches the generated template node.
static func _template(slug: String) -> Node3D:
	if _templates.has(slug):
		return _templates[slug] as Node3D
	if _failed.has(slug):
		return null
	if not available(slug):
		_failed[slug] = true
		return null
	var path := str(_paths[slug])
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(path, state)
	if err != OK:
		push_warning("AssetKit: GLTFDocument failed for %s (error %d)" % [slug, err])
		_failed[slug] = true
		_report["failed"] = (_report["failed"] as Array) + [slug]
		return null
	var generated: Node = doc.generate_scene(state)
	if generated == null:
		push_warning("AssetKit: generate_scene returned null for " + slug)
		_failed[slug] = true
		_report["failed"] = (_report["failed"] as Array) + [slug]
		return null
	var holder := Node3D.new()
	holder.name = "tpl_" + slug
	holder.add_child(generated)
	_templates[slug] = holder
	_report["models"] = int(_report["models"]) + 1
	return holder


## Instances one model under `parent`. Returns the holder node, or null.
static func spawn(slug: String, parent: Node3D, pos: Vector3, yaw_deg: float = 0.0,
		scale_mult: float = 1.0) -> Node3D:
	if parent == null:
		return null
	var tpl := _template(slug)
	if tpl == null:
		_report["skipped"] = int(_report["skipped"]) + 1
		return null
	var dup: Node = tpl.duplicate()
	if dup == null:
		_report["skipped"] = int(_report["skipped"]) + 1
		return null
	var holder := Node3D.new()
	holder.name = "glb_" + slug.left(32)
	holder.add_child(dup)
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	holder.scale = Vector3.ONE * scale_mult
	parent.add_child(holder)
	_report["placed"] = int(_report["placed"]) + 1
	return holder


## Adds a simple box collision under `holder`, sized from provider metadata.
static func add_collision(holder: Node3D, slug: String, scale_mult: float = 1.0) -> void:
	if holder == null:
		return
	var size := model_size(slug)
	if size == Vector3.ZERO or size.y <= 0.0:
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


## Small counters so the world can report what actually loaded.
static func report() -> Dictionary:
	return _report.duplicate(true)


static func reset_report() -> void:
	_report = {"placed": 0, "skipped": 0, "models": 0, "failed": []}
