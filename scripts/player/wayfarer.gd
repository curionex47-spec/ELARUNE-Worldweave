class_name Wayfarer
extends CharacterBody3D

## The one player character. Same body, inventory and rules in both camera modes.

signal interactable_changed(available: bool, verb: String)
signal camera_mode_changed(first_person: bool)
signal moved(distance: float)

const WALK_SPEED := 3.2
const RUN_SPEED := 5.8
const ACCEL := 15.0
const DECEL := 20.0
const GRAVITY := 20.0
const JUMP_VELOCITY := 5.4
const TURN_RATE := 13.0

var camera: CameraRig
var body: WayfarerBody

var input_enabled: bool = true
var touch_move: Vector2 = Vector2.ZERO
var want_sprint: bool = false
var interaction_source: Node = null

var current_target: Node = null
var current_verb: String = ""

var _jump_queued: bool = false
var _step_accum: float = 0.0
var _scan_timer: float = 0.0
var _was_on_floor: bool = true

## Last known good standing position. Set by Hearthvale after the spawn
## raycast resolves; also updated whenever the Wayfarer is firmly on the floor.
var spawn_point: Vector3 = Vector3.ZERO
var _spawn_known: bool = false
var _fall_recoveries: int = 0
const FALL_LIMIT := -25.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.4
	floor_stop_on_slope = true

	body = WayfarerBody.new()
	body.name = "Body"
	add_child(body)

	camera = CameraRig.new()
	camera.name = "CameraRig"
	add_child(camera)
	camera.mode_changed.connect(_on_camera_mode_changed)

	body.rotation.y = PI
	_apply_appearance()


func setup(appearance: Dictionary, first_person: bool) -> void:
	if body == null:
		body = WayfarerBody.new()
		body.name = "Body"
		add_child(body)
	if camera == null:
		camera = CameraRig.new()
		camera.name = "CameraRig"
		add_child(camera)
		camera.mode_changed.connect(_on_camera_mode_changed)
	body.rotation.y = PI
	body.configure(appearance)
	camera.set_first_person(first_person, true)
	body.set_visible_bits(not first_person)


func _apply_appearance() -> void:
	var app := GameState.appearance.duplicate(true)
	app["frame"] = 1 if _is_female() else 0
	body.configure(app)


func _is_female() -> bool:
	return GameState.presentation == GameIds.PRESENTATION_FEMALE


# ------------------------------------------------------------------- movement ---

func _physics_process(delta: float) -> void:
	if not input_enabled:
		velocity.x = move_toward(velocity.x, 0.0, DECEL * delta)
		velocity.z = move_toward(velocity.z, 0.0, DECEL * delta)
		_apply_gravity(delta)
		move_and_slide()
		_animate(delta, 0.0)
		return

	var move_vec := _read_move()
	var sprinting := _is_sprinting()
	var speed := RUN_SPEED if sprinting else WALK_SPEED
	var yaw := camera.yaw if camera != null else 0.0
	var dir := Vector3.ZERO
	if move_vec.length() > 0.05:
		var basis := Basis(Vector3.UP, yaw)
		dir = (basis * Vector3(move_vec.x, 0.0, -move_vec.y))
		dir.y = 0.0
		dir = dir.normalized()

	var target := dir * speed
	var rate := ACCEL if dir.length() > 0.01 else DECEL
	velocity.x = move_toward(velocity.x, target.x, rate * delta)
	velocity.z = move_toward(velocity.z, target.z, rate * delta)

	_apply_gravity(delta)

	if _jump_queued and is_on_floor():
		velocity.y = JUMP_VELOCITY
		AudioService.play_sfx("jump")
	_jump_queued = false

	move_and_slide()

	if dir.length() > 0.05 and body != null:
		var target_yaw := atan2(dir.x, dir.z)
		body.face_yaw(target_yaw, delta)

	var horizontal := Vector2(velocity.x, velocity.z).length()
	_animate(delta, horizontal)
	_handle_footsteps(delta, horizontal)

	_was_on_floor = is_on_floor()
	_guard_against_falling()


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = -0.4
	else:
		velocity.y -= GRAVITY * delta
		if velocity.y < -32.0:
			velocity.y = -32.0


## Records the last known good standing position, used by the fall guard.
func set_spawn_point(pos: Vector3) -> void:
	spawn_point = pos
	_spawn_known = true


## Safety net: if the Wayfarer ever ends up below the world (a missed collider,
## a stale checkpoint or a physics push), lift them back to the last good spot
## instead of falling forever.
func _guard_against_falling() -> void:
	if not _spawn_known:
		return
	if global_position.y > FALL_LIMIT:
		return
	_fall_recoveries += 1
	var yaw := body.rotation.y if body != null else 0.0
	teleport(spawn_point + Vector3(0.0, 0.6, 0.0), yaw)
	if _fall_recoveries <= 3:
		GameState.request_toast("Lifted back to solid ground.", "info")


func _read_move() -> Vector2:
	var v := touch_move
	if v.length() > 0.05:
		return v.limit_length(1.0)
	var kb := Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	return kb.limit_length(1.0)


func _is_sprinting() -> bool:
	if want_sprint:
		return true
	return Input.is_action_pressed("sprint")


func _animate(delta: float, horizontal_speed: float) -> void:
	if body == null:
		return
	body.animate(delta, horizontal_speed, is_on_floor(), velocity.y)
	if not _was_on_floor and is_on_floor() and velocity.y <= 0.0:
		AudioService.play_sfx("land")
		if camera != null:
			camera.add_trauma(0.12)


func _handle_footsteps(delta: float, horizontal_speed: float) -> void:
	if not is_on_floor() or horizontal_speed < 0.5:
		return
	_step_accum += horizontal_speed * delta
	if _step_accum > 2.0:
		_step_accum = 0.0
		var on_wood := _surface_is_wood()
		AudioService.play_sfx("step_wood" if on_wood else "step_grass", 0.9 if on_wood else 1.0)
		moved.emit(2.0)


func _surface_is_wood() -> bool:
	var pos := global_position
	# The bridge deck and the lodge veranda are the only wooden standables.
	if absf(pos.x - 10.5) < 2.2 and pos.z > 12.0 and pos.z < 21.0:
		return true
	if pos.z > -6.0 and pos.z < -1.0 and absf(pos.x) < 6.0:
		return true
	return false


# ------------------------------------------------------------------ interface ---

func set_touch_move(value: Vector2) -> void:
	touch_move = value


func set_sprint(value: bool) -> void:
	want_sprint = value


func queue_jump() -> void:
	_jump_queued = true


func look(relative: Vector2) -> void:
	if camera != null:
		camera.apply_look(relative)


func toggle_camera() -> void:
	if camera != null:
		camera.toggle_mode()


func _on_camera_mode_changed(first_person: bool) -> void:
	if body != null:
		body.set_visible_bits(not first_person)
	camera_mode_changed.emit(first_person)


func teleport(pos: Vector3, yaw: float) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	if body != null:
		body.rotation.y = yaw
	if camera != null:
		camera.yaw = yaw
	reset_physics_interpolation()


# ---------------------------------------------------------------- interaction ---

func _process(delta: float) -> void:
	_scan_timer -= delta
	if _scan_timer <= 0.0:
		_scan_timer = 0.15
		_scan_for_target()
	if Input.is_action_just_pressed("interact") and input_enabled:
		interact()
	if Input.is_action_just_pressed("toggle_camera") and input_enabled:
		toggle_camera()


func _scan_for_target() -> void:
	if interaction_source == null or not input_enabled:
		if current_target != null:
			current_target = null
			current_verb = ""
			interactable_changed.emit(false, "")
		return
	if not interaction_source.has_method("nearest_interactable"):
		return
	var raw: Variant = interaction_source.call("nearest_interactable", global_position, 3.4)
	if typeof(raw) != TYPE_DICTIONARY:
		return
	var hit: Dictionary = raw
	var node: Node = hit.get("node", null)
	var verb := String(hit.get("verb", "Use"))
	if node == current_target:
		if verb != current_verb:
			current_verb = verb
			interactable_changed.emit(true, verb)
		return
	current_target = node
	current_verb = verb
	interactable_changed.emit(node != null, verb)


func interact() -> void:
	if current_target == null:
		return
	if current_target.has_method("interact"):
		current_target.call("interact", self)
	else:
		AudioService.play_ui("deny")


func player_name() -> String:
	return GameState.display_name
