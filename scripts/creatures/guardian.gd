class_name Guardian
extends Node3D

## The Rootbound Guardian: a slow wooden keeper that blocks the shrine.
## It is never killed. The shrine puzzle calms it, which is the whole point of
## ELARUNE's creature design rule — danger is a relationship, not a health bar.

signal calmed

var is_calmed: bool = false

var _eyes: Array = []
var _sway: float = 0.0
var _looked: bool = false
var _root: Node3D


func _ready() -> void:
	_build()


func _build() -> void:
	var c := WorldMaterials.palette()
	_root = Node3D.new()
	_root.name = "GuardianRoot"
	add_child(_root)
	var b := GeoBatch.new()
	# Legs and hips.
	for sx: float in [-1.0, 1.0]:
		b.box_at(Vector3(sx * 0.42, 0.55, 0), Vector3(0.36, 1.1, 0.42), 0.0, c["guardian_wood"], "wood")
		b.box_at(Vector3(sx * 0.42, 0.12, 0.06), Vector3(0.42, 0.24, 0.6), 0.0, c["bark"], "wood")
	b.box_at(Vector3(0, 1.25, 0), Vector3(1.05, 0.5, 0.7), 0.0, c["guardian_wood"], "wood")
	# Torso: a trunk, split and knotted.
	b.box_at(Vector3(0, 1.95, 0), Vector3(1.15, 1.2, 0.78), 0.0, c["guardian_wood"], "wood")
	b.box_at(Vector3(0, 2.1, 0.14), Vector3(0.7, 1.0, 0.6), 0.3, c["bark"], "wood")
	b.box_at(Vector3(0, 1.62, 0.3), Vector3(0.9, 0.2, 0.3), 0.0, c["vines"], "foliage")
	# Shoulders, arms, antlers.
	for sx2: float in [-1.0, 1.0]:
		b.box_at(Vector3(sx2 * 0.82, 2.3, 0), Vector3(0.5, 0.5, 0.5), 0.0, c["bark"], "wood")
		b.box_at(Vector3(sx2 * 1.05, 1.85, 0.1), Vector3(0.32, 1.1, 0.32), sx2 * 0.12, c["guardian_wood"], "wood")
		b.box_at(Vector3(sx2 * 1.15, 1.2, 0.2), Vector3(0.3, 0.42, 0.3), 0.0, c["bark"], "wood")
		b.box_at(Vector3(sx2 * 0.62, 2.9, 0), Vector3(0.16, 0.9, 0.16), sx2 * 0.3, c["bark"], "wood")
		b.box_at(Vector3(sx2 * 0.95, 3.25, 0), Vector3(0.12, 0.5, 0.12), sx2 * 0.6, c["bark"], "wood")
	# Head: a hollow stump with two lit sockets.
	b.box_at(Vector3(0, 2.85, 0.05), Vector3(0.72, 0.62, 0.62), 0.0, c["bark"], "wood")
	b.box_at(Vector3(0, 3.2, 0), Vector3(0.5, 0.16, 0.4), 0.0, c["vines"], "foliage")
	b.commit_visual(_root)

	for sx3: float in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var qm := BoxMesh.new()
		qm.size = Vector3(0.16, 0.1, 0.06)
		eye.mesh = qm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.7, 0.4)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.55, 0.22)
		mat.emission_energy_multiplier = 1.8
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		eye.material_override = mat
		eye.position = Vector3(sx3 * 0.18, 2.86, 0.38)
		_root.add_child(eye)
		_eyes.append(mat)


func _process(delta: float) -> void:
	_sway += delta * (0.5 if is_calmed else 0.9)
	_root.rotation.z = sin(_sway) * (0.012 if is_calmed else 0.035)
	_root.position.y = sin(_sway * 1.3) * 0.03
	if is_calmed:
		_root.rotation.x = lerpf(_root.rotation.x, 0.20, clampf(delta * 1.2, 0.0, 1.0))
	else:
		_check_player(delta)


func _check_player(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var d := player.global_position.distance_to(global_position)
	if d < 4.5 and not _looked:
		_looked = true
		GameState.request_toast("The guardian lifts its head. It is not attacking — it is listening.", "info")
		AudioService.play_ui("chime")
	elif d > 9.0:
		_looked = false


func calm() -> void:
	if is_calmed:
		return
	is_calmed = true
	for mat in _eyes:
		var m := mat as StandardMaterial3D
		if m != null:
			m.emission = Color(0.62, 0.80, 0.66)
			m.emission_energy_multiplier = 1.0
	AudioService.play_ui("chime")
	calmed.emit()
