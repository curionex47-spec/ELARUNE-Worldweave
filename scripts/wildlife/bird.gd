class_name Bird
extends Node3D

## A two-wing silhouette that circles and flaps without touching the physics
## server. Habitat behaviour runs whether or not the player is watching.

var center: Vector3 = Vector3.ZERO
var radius: float = 12.0
var height: float = 12.0
var active: bool = true

var _angle: float = 0.0
var _speed: float = 0.42
var _wing_l: Node3D
var _wing_r: Node3D
var _flap: float = 0.0


func _ready() -> void:
	_build()
	_angle = randf() * TAU


func _build() -> void:
	var c := WorldMaterials.palette()
	var body_mesh := GeoBatch.new()
	body_mesh.box_at(Vector3.ZERO, Vector3(0.16, 0.14, 0.46), 0.0, c["cloth_cream"], "soft")
	body_mesh.box_at(Vector3(0, 0.06, 0.24), Vector3(0.1, 0.1, 0.12), 0.0, c["timber_warm"], "soft")
	body_mesh.commit_visual(self)

	_wing_l = Node3D.new()
	_wing_l.position = Vector3(-0.07, 0.02, 0)
	var bl := GeoBatch.new()
	bl.box_at(Vector3(-0.28, 0, 0), Vector3(0.52, 0.03, 0.24), 0.0, c["cloth_cream"], "soft")
	bl.commit_visual(_wing_l)
	add_child(_wing_l)

	_wing_r = Node3D.new()
	_wing_r.position = Vector3(0.07, 0.02, 0)
	var br := GeoBatch.new()
	br.box_at(Vector3(0.28, 0, 0), Vector3(0.52, 0.03, 0.24), 0.0, c["cloth_cream"], "soft")
	br.commit_visual(_wing_r)
	add_child(_wing_r)


func _process(delta: float) -> void:
	visible = active
	if not active:
		return
	_angle += _speed * delta
	# A slow figure-of-eight so the flight reads as circling, not orbiting.
	var bob := sin(_angle * 2.0) * 1.4
	position = center + Vector3(cos(_angle) * radius, height + bob, sin(_angle) * radius * 0.8)
	rotation.y = -_angle + PI * 0.5
	_flap += delta * 9.0
	var flap = sin(_flap) * 0.78
	if _wing_l != null:
		_wing_l.rotation.z = flap
		_wing_r.rotation.z = -flap
