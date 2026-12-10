class_name PulseRing
extends Control

## The Resonance Compass read-out: an expanding ring plus an edge arrow that
## points at whatever the place is trying to remember.

var active: bool = false
var ring_t: float = 0.0
var target_dir: Vector2 = Vector2.UP
var accent: Color = Color(0.78, 0.62, 1.0)

var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func pulse(direction_world: Vector3, camera: Camera3D) -> void:
	active = true
	if camera != null:
		var p := camera.global_position
		var forward := -camera.global_transform.basis.z
		var right := camera.global_transform.basis.x
		var flat_f := Vector2(forward.x, forward.z).normalized()
		var flat_r := Vector2(right.x, right.z).normalized()
		var flat_d := Vector2(direction_world.x, direction_world.z).normalized()
		if flat_d.length() > 0.01:
			target_dir = Vector2(flat_d.dot(flat_r), -flat_d.dot(flat_f)).normalized()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	ring_t = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "ring_t", 1.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void:
		active = false
		queue_redraw()
	)
	queue_redraw()


func _draw() -> void:
	if not active:
		return
	var center := size * 0.5
	var radius := size.y * 0.10 + size.y * 0.42 * ring_t
	var alpha := clampf(1.0 - ring_t, 0.0, 1.0)
	draw_arc(center, radius, 0.0, TAU, 72, Color(accent, alpha * 0.55), 3.0)
	draw_arc(center, radius * 0.72, 0.0, TAU, 64, Color(accent, alpha * 0.22), 2.0)

	# Edge arrow.
	var edge := size * 0.5 - Vector2(46, 46)
	var dir := target_dir.normalized()
	var pos := center + dir * minf(edge.x, edge.y)
	pos = center + Vector2(dir.x * edge.x, dir.y * edge.y).limit_length(minf(edge.x, edge.y))
	var perp := Vector2(-dir.y, dir.x)
	var tip := pos + dir * 16.0
	var left := pos - dir * 6.0 + perp * 12.0
	var right := pos - dir * 6.0 - perp * 12.0
	draw_colored_polygon(PackedVector2Array([tip, left, right]), Color(accent, alpha * 0.85))
	draw_circle(pos - dir * 22.0, 4.0, Color(accent, alpha * 0.6))
