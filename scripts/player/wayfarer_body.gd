class_name WayfarerBody
extends Node3D

## The Wayfarer, built from boxes and animated procedurally.
##
## Male and female presentation differ in silhouette only — shoulder width, hip
## width, hair and hem length. Controls, collision capsule, speed, inventory and
## story access are identical.

var appearance: Dictionary = {}

var _torso: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _hem: Node3D
var _cape: Node3D

var _phase: float = 0.0
var _breathe: float = 0.0


func configure(new_appearance: Dictionary) -> void:
	appearance = new_appearance.duplicate(true)
	for child in get_children():
		child.queue_free()
	_build()


func is_female() -> bool:
	return int(appearance.get("frame", 1)) == 1


func _skin() -> Color:
	var c := WorldMaterials.palette()
	var idx := clampi(int(appearance.get("skin", 1)), 1, 4)
	return c["skin_%d" % idx]


func _hair_color() -> Color:
	var c := WorldMaterials.palette()
	var names := ["hair_black", "hair_brown", "hair_ash", "hair_rust"]
	var idx := clampi(int(appearance.get("hair_color", 1)), 0, 3)
	return c[names[idx]]


func _cloth_colors() -> Array:
	var c := WorldMaterials.palette()
	var sets := [
		[c["cloth_green"], c["cloth_cream"]],
		[c["cloth_blue"], c["cloth_gold"]],
		[c["cloth_red"], c["cloth_cream"]],
		[c["cloth_gold"], c["timber_dark"]],
	]
	return sets[clampi(int(appearance.get("cloth", 0)), 0, 3)]


func _build() -> void:
	var skin := _skin()
	var hair := _hair_color()
	var cloth: Array = _cloth_colors()
	var main: Color = cloth[0]
	var trim: Color = cloth[1]
	var female := is_female()
	var shoulder := 0.40 if female else 0.46
	var hip := 0.40 if female else 0.36
	var p := WorldMaterials.palette()

	# --- torso ---------------------------------------------------------------
	_torso = Node3D.new()
	_torso.name = "Torso"
	_torso.position = Vector3(0, 0.92, 0)
	add_child(_torso)

	var bt := GeoBatch.new()
	bt.box_at(Vector3(0, 0.28, 0), Vector3(hip, 0.22, 0.26), 0.0, main.darkened(0.12), "soft")
	bt.box_at(Vector3(0, 0.46, 0), Vector3(shoulder, 0.34, 0.25), 0.0, main, "soft")
	bt.box_at(Vector3(0, 0.58, 0), Vector3(shoulder * 0.86, 0.1, 0.24), 0.0, trim, "soft")
	# Satchel strap and bag.
	bt.box_at(Vector3(0.16, 0.46, 0.05), Vector3(0.08, 0.42, 0.06), -0.35, p["timber_warm"], "wood")
	bt.box_at(Vector3(0.20, 0.26, 0.10), Vector3(0.22, 0.20, 0.16), 0.2, p["timber_light"], "wood")
	bt.box_at(Vector3(-0.21, 0.30, 0.02), Vector3(0.05, 0.16, 0.05), 0.0, trim, "soft")
	# Collar / neckerchief.
	bt.box_at(Vector3(0, 0.62, 0.02), Vector3(0.22, 0.08, 0.22), 0.0, trim, "soft")
	bt.commit_visual(_torso)

	# Skirt or hem — longer for the female frame.
	_hem = Node3D.new()
	_hem.name = "Hem"
	_hem.position = Vector3(0, 0.18, 0)
	_torso.add_child(_hem)
	var hem_batch := GeoBatch.new()
	var hem_len := 0.42 if female else 0.26
	hem_batch.box_at(Vector3(0, -hem_len * 0.5, 0), Vector3(hip + 0.05, hem_len, 0.30), 0.0,
		main.darkened(0.06), "soft")
	hem_batch.box_at(Vector3(0, -hem_len + 0.02, 0), Vector3(hip + 0.06, 0.05, 0.31), 0.0,
		trim.darkened(0.1), "soft")
	hem_batch.commit_visual(_hem)

	# --- head ----------------------------------------------------------------
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0, 0.66, 0)
	_torso.add_child(_head)
	var hb := GeoBatch.new()
	# Neck.
	hb.box_at(Vector3(0, 0.02, 0), Vector3(0.09, 0.10, 0.09), 0.0, skin.darkened(0.08), "soft")
	# Face.
	hb.box_at(Vector3(0, 0.235, 0), Vector3(0.28, 0.28, 0.26), 0.0, skin, "soft")
	# Jaw line reads slightly narrower so the head is not a cube.
	hb.box_at(Vector3(0, 0.13, 0.01), Vector3(0.23, 0.11, 0.24), 0.0, skin.darkened(0.05), "soft")
	# Nose.
	hb.box_at(Vector3(0, 0.21, 0.145), Vector3(0.05, 0.055, 0.03), 0.0, skin.darkened(0.10), "soft")
	# Eyes with a readable iris; the frame picks the iris colour.
	var iris := Color(0.16, 0.22, 0.30) if not female else Color(0.34, 0.20, 0.24)
	for sx2: float in [-1.0, 1.0]:
		hb.box_at(Vector3(sx2 * 0.075, 0.26, 0.135), Vector3(0.055, 0.05, 0.015), 0.0, Color(0.96, 0.94, 0.90), "gloss")
		hb.box_at(Vector3(sx2 * 0.075, 0.25, 0.143), Vector3(0.024, 0.026, 0.012), 0.0, iris, "gloss")
		# Brow.
		hb.box_at(Vector3(sx2 * 0.075, 0.295, 0.133), Vector3(0.06, 0.016, 0.02), 0.0, hair.darkened(0.2), "soft")
	# Mouth line.
	hb.box_at(Vector3(0, 0.145, 0.142), Vector3(0.07, 0.014, 0.012), 0.0, skin.darkened(0.22), "soft")
	# Ears.
	for sx3: float in [-1.0, 1.0]:
		hb.box_at(Vector3(sx3 * 0.146, 0.22, 0.0), Vector3(0.026, 0.06, 0.03), 0.0, skin.darkened(0.05), "soft")
	# Hair.
	hb.box_at(Vector3(0, 0.34, -0.01), Vector3(0.31, 0.13, 0.29), 0.0, hair, "soft")
	hb.box_at(Vector3(0, 0.28, -0.13), Vector3(0.28, 0.20, 0.10), 0.0, hair, "soft")
	hb.box_at(Vector3(0, 0.395, -0.02), Vector3(0.30, 0.05, 0.28), 0.0, hair.lightened(0.05), "soft")
	var hair_style := int(appearance.get("hair", 0))
	match hair_style:
		0:
			hb.box_at(Vector3(0, 0.16, -0.15), Vector3(0.24, 0.18, 0.08), 0.0, hair.darkened(0.05), "soft")
		1:
			hb.box_at(Vector3(0, 0.05, -0.18), Vector3(0.14, 0.5, 0.12), 0.0, hair, "soft")
			hb.box_at(Vector3(0, -0.14, -0.18), Vector3(0.18, 0.14, 0.14), 0.0, hair.darkened(0.08), "soft")
		_:
			hb.box_at(Vector3(0, 0.42, -0.10), Vector3(0.20, 0.16, 0.20), 0.0, hair, "soft")
			hb.box_at(Vector3(0, 0.24, -0.16), Vector3(0.26, 0.16, 0.10), 0.0, hair.darkened(0.05), "soft")
	hb.commit_visual(_head)

	# --- arms ----------------------------------------------------------------
	_arm_l = _limb("ArmL", Vector3(-shoulder * 0.52, 0.58, 0), skin, main, trim, 0.30)
	_arm_r = _limb("ArmR", Vector3(shoulder * 0.52, 0.58, 0), skin, main, trim, 0.30)
	_torso.add_child(_arm_l)
	_torso.add_child(_arm_r)

	# Belt at the waist.
	var belt := GeoBatch.new()
	belt.box_at(Vector3(0, 0.24, 0.0), Vector3(hip + 0.03, 0.05, 0.28), 0.0, p["timber_dark"].lightened(0.05), "wood")
	belt.box_at(Vector3(0, 0.24, 0.15), Vector3(0.07, 0.05, 0.02), 0.0, Color(0.85, 0.75, 0.45), "gloss")
	belt.commit_visual(_torso)

	# --- legs ----------------------------------------------------------------
	var leg_x := hip * 0.28
	_leg_l = _leg("LegL", Vector3(-leg_x, 0.92, 0), skin, main.darkened(0.18), p)
	_leg_r = _leg("LegR", Vector3(leg_x, 0.92, 0), skin, main.darkened(0.18), p)
	add_child(_leg_l)
	add_child(_leg_r)

	# --- short cloak (cosmetic, reads well from behind) ----------------------
	_cape = Node3D.new()
	_cape.name = "Cape"
	_cape.position = Vector3(0, 1.46, -0.12)
	add_child(_cape)
	var cb := GeoBatch.new()
	cb.box_at(Vector3(0, -0.30, -0.02), Vector3(0.46, 0.62, 0.06), 0.0, main.darkened(0.10), "soft")
	cb.box_at(Vector3(0, -0.60, -0.02), Vector3(0.38, 0.10, 0.05), 0.0, trim, "soft")
	cb.commit_visual(_cape)


func _limb(node_name: String, pos: Vector3, skin: Color, sleeve: Color, trim: Color, length: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = pos
	var b := GeoBatch.new()
	b.box_at(Vector3(0, -length * 0.5, 0), Vector3(0.15, length, 0.15), 0.0, sleeve, "soft")
	b.box_at(Vector3(0, -length - 0.02, 0), Vector3(0.13, 0.06, 0.13), 0.0, trim, "soft")
	b.box_at(Vector3(0, -length - 0.22, 0), Vector3(0.12, 0.30, 0.12), 0.0, skin, "soft")
	# Hand.
	b.box_at(Vector3(0, -length - 0.46, 0.0), Vector3(0.10, 0.10, 0.11), 0.0, skin.lightened(0.03), "soft")
	b.commit_visual(pivot)
	return pivot


func _leg(node_name: String, pos: Vector3, skin: Color, trouser: Color, p: Dictionary) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = pos
	var b := GeoBatch.new()
	b.box_at(Vector3(0, -0.20, 0), Vector3(0.17, 0.42, 0.17), 0.0, trouser, "soft")
	b.box_at(Vector3(0, -0.60, 0), Vector3(0.14, 0.40, 0.14), 0.0, trouser.darkened(0.05), "soft")
	b.box_at(Vector3(0, -0.80, 0.0), Vector3(0.15, 0.32, 0.15), 0.0, skin.darkened(0.08), "soft")
	b.box_at(Vector3(0, -0.92, 0.05), Vector3(0.17, 0.12, 0.28), 0.0, p["timber_dark"], "wood")
	b.commit_visual(pivot)
	return pivot


# ---------------------------------------------------------------- animation ---

func animate(delta: float, horizontal_speed: float, grounded: bool, vertical_speed: float) -> void:
	var moving := horizontal_speed > 0.25 and grounded
	var stride := clampf(horizontal_speed / 4.2, 0.0, 1.4)
	if moving:
		_phase += delta * (5.2 + 3.4 * stride)
	else:
		_phase = lerpf(_phase, 0.0, clampf(delta * 6.0, 0.0, 1.0))
	_breathe += delta * 1.6

	var swing := sin(_phase) * (0.55 if moving else 0.0) * (0.5 + stride)
	var counter := sin(_phase + PI) * (0.55 if moving else 0.0) * (0.5 + stride)

	_leg_l.rotation.x = swing
	_leg_r.rotation.x = counter
	_arm_l.rotation.x = counter * 0.8
	_arm_r.rotation.x = swing * 0.8
	_arm_l.rotation.z = 0.06
	_arm_r.rotation.z = -0.06

	var breath := sin(_breathe) * 0.012
	_torso.position.y = 0.92 + absf(sin(_phase)) * 0.03 * stride + breath
	_torso.rotation.x = lerpf(_torso.rotation.x, 0.06 * stride if moving else 0.0, clampf(delta * 8.0, 0.0, 1.0))
	_head.rotation.x = sin(_breathe * 0.7) * 0.02 - 0.04 * stride
	_head.rotation.y = sin(_breathe * 0.4) * 0.05

	if not grounded:
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, -0.35, clampf(delta * 6.0, 0.0, 1.0))
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.25, clampf(delta * 6.0, 0.0, 1.0))
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -0.8, clampf(delta * 4.0, 0.0, 1.0))
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -0.8, clampf(delta * 4.0, 0.0, 1.0))
	elif vertical_speed < -6.0:
		_torso.rotation.x = 0.12

	if _cape != null:
		_cape.rotation.x = lerpf(_cape.rotation.x, -0.16 * stride, clampf(delta * 5.0, 0.0, 1.0))
		_cape.rotation.z = sin(_phase * 0.5) * 0.05 * stride
	if _hem != null:
		_hem.rotation.x = sin(_phase * 2.0) * 0.05 * stride


func face_yaw(target_yaw: float, delta: float, snap: bool = false) -> void:
	if snap:
		rotation.y = target_yaw
		return
	var diff := wrapf(target_yaw - rotation.y, -PI, PI)
	rotation.y += diff * clampf(delta * 12.0, 0.0, 1.0)


func set_visible_bits(visible_body: bool) -> void:
	visible = visible_body


func body_height() -> float:
	return 1.8
