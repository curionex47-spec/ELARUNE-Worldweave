class_name WayfarerController
extends CharacterBody3D
## Third-person controller, FP-ready (canon C-07: TP default, FP toggle M2).
## Movement is camera-relative; body model is supplied by the character
## system (shared rig, C-01). No placeholder mannequin ships as final.

const WALK_SPEED := 4.2
const RUN_SPEED := 7.0
const JUMP_VELOCITY := 6.5
const GRAVITY := 18.0

var camera_rig: Node3D
var first_person: bool = false
var _yaw: float = 0.0
var _pitch: float = -0.35

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	camera_rig = Node3D.new()
	camera_rig.name = "CameraRig"
	camera_rig.position.y = 1.6
	add_child(camera_rig)
	var cam := Camera3D.new()
	cam.name = "Camera"
	camera_rig.add_child(cam)
	_update_camera(0.0)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("camera_toggle"):
		first_person = not first_person
		_update_camera(0.0)
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		_yaw -= motion.relative.x * 0.003
		_pitch = clampf(_pitch - motion.relative.y * 0.003, -1.2, 0.9)
		_update_camera(0.0)

func _update_camera(_delta: float) -> void:
	if camera_rig == null:
		return
	camera_rig.rotation = Vector3(_pitch, _yaw, 0.0)
	var cam := camera_rig.get_node("Camera") as Camera3D
	# TP: pulled back along rig -Z... camera looks down rig -Z, so offset +Z.
	cam.position = Vector3.ZERO if first_person else Vector3(0.0, 0.4, 5.2)

func _physics_process(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis_yaw := Basis(Vector3.UP, _yaw)
	var direction := (basis_yaw * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var speed := RUN_SPEED if Input.is_key_pressed(KEY_SHIFT) else WALK_SPEED
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if is_on_floor():
		if Input.is_action_just_pressed("jump"):
			velocity.y = JUMP_VELOCITY
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
