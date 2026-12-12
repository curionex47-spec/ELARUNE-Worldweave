extends Node3D

@export_file("*.json") var blueprint_path: String = ""

func _ready() -> void:
	if blueprint_path.is_empty():
		push_warning("ProceduralAssetScene: blueprint_path is empty.")
		return
	if not FileAccess.file_exists(blueprint_path):
		push_warning("ProceduralAssetScene: blueprint not found: " + blueprint_path)
		return
	var file := FileAccess.open(blueprint_path, FileAccess.READ)
	if file == null:
		push_warning("ProceduralAssetScene: could not open blueprint.")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		push_warning("ProceduralAssetScene: blueprint JSON is not an object.")
		return
	var parts: Variant = parsed.get("parts", [])
	if not (parts is Array):
		push_warning("ProceduralAssetScene: parts must be an Array.")
		return
	for part in parts:
		if part is Dictionary:
			_add_part(part)

func _add_part(part: Dictionary) -> void:
	var primitive := str(part.get("primitive", "box"))
	var mesh: Mesh
	match primitive:
		"box":
			var box := BoxMesh.new()
			box.size = _vec3(part.get("size", [1.0, 1.0, 1.0]), Vector3.ONE)
			mesh = box
		"sphere":
			var sphere := SphereMesh.new()
			sphere.radius = maxf(0.01, float(part.get("radius", 0.5)))
			sphere.height = sphere.radius * 2.0
			mesh = sphere
		"cylinder":
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = maxf(0.0, float(part.get("top_radius", 0.5)))
			cylinder.bottom_radius = maxf(0.01, float(part.get("bottom_radius", 0.5)))
			cylinder.height = maxf(0.01, float(part.get("height", 1.0)))
			mesh = cylinder
		"capsule":
			var capsule := CapsuleMesh.new()
			capsule.radius = maxf(0.01, float(part.get("radius", 0.25)))
			capsule.height = maxf(capsule.radius * 2.0, float(part.get("height", 1.0)))
			mesh = capsule
		"cone":
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = maxf(0.01, float(part.get("radius", 0.5)))
			cone.height = maxf(0.01, float(part.get("height", 1.0)))
			mesh = cone
		_:
			push_warning("ProceduralAssetScene: unsupported primitive: " + primitive)
			return
	var instance := MeshInstance3D.new()
	instance.name = str(part.get("id", "Part"))
	instance.mesh = mesh
	instance.position = _vec3(part.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO)
	instance.rotation_degrees = _vec3(part.get("rotation_deg", [0.0, 0.0, 0.0]), Vector3.ZERO)
	instance.scale = _vec3(part.get("scale", [1.0, 1.0, 1.0]), Vector3.ONE)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.from_string(str(part.get("color", "#8B8175")), Color.WHITE)
	material.roughness = clampf(float(part.get("roughness", 0.8)), 0.0, 1.0)
	material.metallic = clampf(float(part.get("metallic", 0.0)), 0.0, 1.0)
	if part.has("emission"):
		material.emission_enabled = true
		material.emission = Color.from_string(str(part.get("emission", "#000000")), Color.BLACK)
		material.emission_energy_multiplier = clampf(float(part.get("emission_energy", 1.0)), 0.0, 8.0)
	instance.material_override = material
	add_child(instance)

func _vec3(value: Variant, fallback: Vector3) -> Vector3:
	if value is Array and value.size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return fallback
