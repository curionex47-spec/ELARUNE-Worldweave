class_name MothField
extends Node3D

## Six small drifting lights. Cheap boxes with emissive materials, only visible
## from dusk onward, brighter once the valley is restored.

var center: Vector3 = Vector3.ZERO
var count: int = 6

var _moths: Array = []
var _rng := RandomNumberGenerator.new()
var _glow: float = 0.9


func _ready() -> void:
	_rng.seed = 8123
	for i in count:
		var mi := MeshInstance3D.new()
		var qm := BoxMesh.new()
		qm.size = Vector3(0.09, 0.09, 0.09)
		mi.mesh = qm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.92, 0.96, 0.72)
		mat.emission_enabled = true
		mat.emission = Color(0.86, 0.94, 0.62)
		mat.emission_energy_multiplier = 1.4
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = mat
		mi.position = center + Vector3(_rng.randf_range(-2, 2), _rng.randf_range(0, 1.6), _rng.randf_range(-2, 2))
		add_child(mi)
		_moths.append({"node": mi, "phase": _rng.randf() * TAU, "speed": _rng.randf_range(0.4, 1.1),
			"radius": _rng.randf_range(0.6, 2.6)})


func _process(delta: float) -> void:
	var phase := GameState.time_phase()
	var visible_now := phase == "night" or phase == "golden" or phase == "dawn"
	visible = visible_now
	if not visible_now:
		return
	for m in _moths:
		var d: Dictionary = m
		var node: MeshInstance3D = d["node"]
		var ph: float = float(d["phase"]) + Time.get_ticks_msec() * 0.0004 * float(d["speed"])
		var r: float = float(d["radius"])
		node.position = center + Vector3(cos(ph) * r, sin(ph * 1.7) * 0.7 + 0.7, sin(ph) * r)
		var mat := node.material_override as StandardMaterial3D
		if mat != null:
			mat.emission_energy_multiplier = _glow + sin(ph * 2.0) * 0.25


func brighten() -> void:
	_glow = 2.2
