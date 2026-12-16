class_name CameraRig
extends Node3D

## Third-person spring arm with a seamless first-person switch.
##
## The rig never rotates with the character mesh, so looking around does not spin
## the body. Pitch is clamped, the spring arm handles wall clipping, and shake is
## trauma-based and disabled by the reduced-motion setting.

signal mode_changed(first_person: bool)

var yaw: float = 0.0
var pitch: float = 0.20

var first_person: bool = false
var _target_pitch: float = 0.20
var _sensitivity: float = 1.0
var _invert: bool = false

var _spring: SpringArm3D
var _tp_camera: Camera3D
var _fp_camera: Camera3D
var _trauma: float = 0.0
var _noise: FastNoiseLite
var _mode_tween: Tween


func _ready() -> void:
	_build()
	_apply_settings()


func _build() -> void:
	position = Vector3(0, 1.52, 0)

	_spring = SpringArm3D.new()
	_spring.name = "SpringArm"
	_spring.spring_length = 4.4
	_spring.margin = 0.25
	_spring.collision_mask = 1
	_spring.position = Vector3(0, 0.25, 0)
	add_child(_spring)

	_tp_camera = Camera3D.new()
	_tp_camera.name = "ThirdPerson"
	_tp_camera.fov = 68.0
	_tp_camera.near = 0.08
	_tp_camera.far = 420.0
	_spring.add_child(_tp_camera)

	_fp_camera = Camera3D.new()
	_fp_camera.name = "FirstPerson"
	_fp_camera.fov = 76.0
	_fp_camera.near = 0.05
	_fp_camera.far = 420.0
	_fp_camera.position = Vector3(0, 0.10, 0)
	add_child(_fp_camera)

	_noise = FastNoiseLite.new()
	_noise.seed = 811
	_noise.frequency = 0.9

	_tp_camera.current = true


func _apply_settings() -> void:
	_sensitivity = clampf(float(ThemeService.get_setting("camera_sensitivity")), 0.3, 2.5)
	_invert = bool(ThemeService.get_setting("invert_look"))


func refresh_settings() -> void:
	_apply_settings()


func active_camera() -> Camera3D:
	return _fp_camera if first_person else _tp_camera


# ---------------------------------------------------------------------- look ---

func apply_look(relative: Vector2) -> void:
	var sens := _sensitivity * 0.0026
	yaw -= relative.x * sens
	var dy := relative.y * sens * 0.9
	if _invert:
		dy = -dy
	_target_pitch = clampf(_target_pitch + dy, -0.95, 0.72)


func _process(delta: float) -> void:
	# Smooth the pitch a little so touch drags do not read as steps.
	pitch = lerpf(pitch, _target_pitch, clampf(delta * 16.0, 0.0, 1.0))
	rotation.y = yaw
	rotation.x = pitch
	_apply_shake(delta)


func _apply_shake(delta: float) -> void:
	if _trauma <= 0.0:
		if _tp_camera.h_offset != 0.0 or _tp_camera.v_offset != 0.0:
			_tp_camera.h_offset = 0.0
			_tp_camera.v_offset = 0.0
			_fp_camera.h_offset = 0.0
			_fp_camera.v_offset = 0.0
		return
	_trauma = maxf(0.0, _trauma - delta * 1.6)
	var amount := _trauma * _trauma
	var cap := 0.10
	var ox := _noise.get_noise_2d(Time.get_ticks_msec() * 0.05, 0.0) * amount * cap
	var oy := _noise.get_noise_2d(0.0, Time.get_ticks_msec() * 0.05) * amount * cap
	_tp_camera.h_offset = ox
	_tp_camera.v_offset = oy
	_fp_camera.h_offset = ox * 0.6
	_fp_camera.v_offset = oy * 0.6


func add_trauma(amount: float) -> void:
	if ThemeService.is_reduced_motion():
		return
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


# ---------------------------------------------------------------------- modes ---

func set_first_person(enabled: bool, instant: bool = false) -> void:
	if _mode_tween != null and _mode_tween.is_valid():
		_mode_tween.kill()
	if enabled == first_person and not instant:
		return
	first_person = enabled
	if instant or ThemeService.is_reduced_motion():
		_spring.spring_length = 0.35 if enabled else 4.4
		_fp_camera.current = enabled
		_tp_camera.current = not enabled
		mode_changed.emit(enabled)
		return
	_mode_tween = create_tween()
	if enabled:
		_mode_tween.tween_property(_spring, "spring_length", 0.6, 0.22).set_trans(Tween.TRANS_SINE)
		_mode_tween.tween_callback(func() -> void:
			_fp_camera.current = true
			_tp_camera.current = false
			mode_changed.emit(true)
		)
	else:
		_fp_camera.current = false
		_tp_camera.current = true
		mode_changed.emit(false)
		_mode_tween.tween_property(_spring, "spring_length", 4.4, 0.3).set_trans(Tween.TRANS_SINE)


func toggle_mode() -> void:
	set_first_person(not first_person)
