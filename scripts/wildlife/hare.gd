class_name Hare
extends Node3D

## A hare that grazes, freezes, and bolts on a wander cycle. Habitat behaviour
## with no player involvement: it lives its own small day on the meadow.

var home: Vector3 = Vector3.ZERO
var terrain: Terrain

var _target: Vector3 = Vector3.ZERO
var _timer: float = 0.0
var _hop: float = 0.0
var _moving: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 4711
	_build()
	_target = home
	_timer = _rng.randf_range(1.0, 3.0)


func _build() -> void:
	var c := WorldMaterials.palette()
	var body := GeoBatch.new()
	body.box_at(Vector3(0, 0.18, 0), Vector3(0.34, 0.26, 0.5), 0.0, c["timber_light"], "soft")
	body.box_at(Vector3(0, 0.32, 0.26), Vector3(0.2, 0.2, 0.2), 0.0, c["timber_light"], "soft")
	body.box_at(Vector3(0, 0.44, 0.30), Vector3(0.08, 0.16, 0.05), 0.0, c["timber_warm"], "soft")
	body.box_at(Vector3(0, 0.44, 0.26), Vector3(0.08, 0.16, 0.05), 0.0, c["timber_warm"], "soft")
	body.box_at(Vector3(0, 0.3, -0.26), Vector3(0.16, 0.16, 0.12), 0.0, c["cloth_cream"], "soft")
	body.commit_visual(self)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_moving = not _moving
		if _moving:
			var a := _rng.randf_range(0.0, TAU)
			var r := _rng.randf_range(2.0, 7.0)
			_target = home + Vector3(cos(a) * r, 0, sin(a) * r)
			_timer = _rng.randf_range(1.2, 2.6)
		else:
			_timer = _rng.randf_range(1.6, 4.0)

	if _moving:
		var flat := Vector3(position.x, 0, position.z)
		var tgt := Vector3(_target.x, 0, _target.z)
		var dir := (tgt - flat).normalized()
		position.x += dir.x * 2.6 * delta
		position.z += dir.z * 2.6 * delta
		_hop += delta * 11.0
		rotation.y = atan2(dir.x, dir.z)
		var ground := 0.0
		if terrain != null:
			ground = terrain.height_at(position.x, position.z)
		position.y = ground + absf(sin(_hop)) * 0.22
	else:
		_hop = 0.0
		if terrain != null:
			position.y = terrain.height_at(position.x, position.z)
