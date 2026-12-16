class_name GeoBatch
extends RefCounted

## Geometry accumulator.
##
## The whole valley is authored as boxes, prisms and cylinders that are merged
## into ONE mesh per material group. Colliders are accumulated separately as
## boxes into one StaticBody3D. A village of ~2,000 primitives therefore costs a
## handful of draw calls instead of ~2,000, which is the difference between a
## playable Android build and a slideshow.

var _tools: Dictionary = {}
var _colliders: Array = []
var vertex_count: int = 0


func _tool(group: String) -> SurfaceTool:
	if not _tools.has(group):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[group] = st
	return _tools[group]


## Godot treats clockwise winding as front-facing. Rather than trusting corner
## order in every caller, orient each triangle against the intended normal.
func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, group: String, want_normal: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 0.0000001:
		return
	var nn := n.normalized()
	if nn.dot(want_normal) > 0.0:
		var tmp := b
		b = c
		c = tmp
		nn = -nn
	# Use the desired normal so lighting is exactly what the kit intended.
	var use_n := want_normal.normalized()
	var st := _tool(group)
	for v in [a, b, c]:
		st.set_color(color)
		st.set_normal(use_n)
		st.add_vertex(v)
	vertex_count += 3


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, group: String, want_normal: Vector3) -> void:
	tri(a, b, c, color, group, want_normal)
	tri(a, c, d, color, group, want_normal)


# ------------------------------------------------------------------- volumes ---

func box(xform: Transform3D, size: Vector3, color: Color, group: String = "matte") -> void:
	var h := size * 0.5
	var p000 := xform * Vector3(-h.x, -h.y, -h.z)
	var p100 := xform * Vector3(h.x, -h.y, -h.z)
	var p010 := xform * Vector3(-h.x, h.y, -h.z)
	var p110 := xform * Vector3(h.x, h.y, -h.z)
	var p001 := xform * Vector3(-h.x, -h.y, h.z)
	var p101 := xform * Vector3(h.x, -h.y, h.z)
	var p011 := xform * Vector3(-h.x, h.y, h.z)
	var p111 := xform * Vector3(h.x, h.y, h.z)

	var bx := (xform.basis * Vector3.RIGHT).normalized()
	var by := (xform.basis * Vector3.UP).normalized()
	var bz := (xform.basis * Vector3.BACK).normalized()

	quad(p001, p101, p111, p011, color, group, bz)          # +Z
	quad(p100, p000, p010, p110, color, group, -bz)         # -Z
	quad(p101, p100, p110, p111, color, group, bx)          # +X
	quad(p000, p001, p011, p010, color, group, -bx)         # -X
	quad(p010, p011, p111, p110, color, group, by)          # +Y
	quad(p000, p100, p101, p001, color, group, -by)         # -Y


## Triangular prism, cross-section in local XY, extruded along local Z.
func prism(xform: Transform3D, width: float, height: float, depth: float, color: Color,
		group: String = "matte") -> void:
	var hw := width * 0.5
	var hd := depth * 0.5
	var a0 := xform * Vector3(-hw, 0.0, hd)
	var b0 := xform * Vector3(hw, 0.0, hd)
	var c0 := xform * Vector3(0.0, height, hd)
	var a1 := xform * Vector3(-hw, 0.0, -hd)
	var b1 := xform * Vector3(hw, 0.0, -hd)
	var c1 := xform * Vector3(0.0, height, -hd)
	var bz := (xform.basis * Vector3.BACK).normalized()
	var by := (xform.basis * Vector3.UP).normalized()
	var bx := (xform.basis * Vector3.RIGHT).normalized()
	tri(a0, b0, c0, color, group, bz)
	tri(a1, b1, c1, color.darkened(0.08), group, -bz)
	quad(a0, c0, c1, a1, color, group, Vector3(-by.x * 0.5 - bx.x * 0.9, 1.0, 0.0).normalized())
	quad(c0, b0, b1, c1, color, group, Vector3(by.x * 0.5 + bx.x * 0.9, 1.0, 0.0).normalized())
	quad(a1, b1, b0, a0, color.darkened(0.12), group, -by)


func cylinder(xform: Transform3D, radius: float, height: float, segments: int,
		color: Color, group: String = "matte", cap: bool = true) -> void:
	var seg := maxi(3, segments)
	var hh := height * 0.5
	for i in seg:
		var a0 := TAU * float(i) / float(seg)
		var a1 := TAU * float(i + 1) / float(seg)
		var d0 := Vector3(cos(a0), 0.0, sin(a0)) * radius
		var d1 := Vector3(cos(a1), 0.0, sin(a1)) * radius
		var n0 := (xform.basis * d0).normalized()
		var n1 := (xform.basis * d1).normalized()
		var b0 := xform * (d0 + Vector3(0, -hh, 0))
		var b1 := xform * (d1 + Vector3(0, -hh, 0))
		var t0 := xform * (d0 + Vector3(0, hh, 0))
		var t1 := xform * (d1 + Vector3(0, hh, 0))
		quad(b0, b1, t1, t0, color, group, ((n0 + n1) * 0.5).normalized())
		if cap:
			var up := (xform.basis * Vector3.UP).normalized()
			tri(xform * Vector3(0, hh, 0), t0, t1, color, group, up)
			tri(xform * Vector3(0, -hh, 0), b1, b0, color.darkened(0.1), group, -up)


## A box rotated about Y only — the common case for authored props.
func box_at(center: Vector3, size: Vector3, yaw: float, color: Color, group: String = "matte") -> void:
	var b := Basis(Vector3.UP, yaw)
	box(Transform3D(b, center), size, color, group)


func quad_ground(center: Vector3, size: Vector2, yaw: float, color: Color, group: String = "matte") -> void:
	var b := Basis(Vector3.UP, yaw)
	var x := (b * Vector3.RIGHT) * size.x * 0.5
	var z := (b * Vector3.BACK) * size.y * 0.5
	quad(center - x - z, center + x - z, center + x + z, center - x + z, color, group, Vector3.UP)


# ----------------------------------------------------------------- colliders ---

func collider(xform: Transform3D, size: Vector3) -> void:
	_colliders.append([xform, size])


func collider_box(center: Vector3, size: Vector3, yaw: float = 0.0) -> void:
	collider(Transform3D(Basis(Vector3.UP, yaw), center), size)


# -------------------------------------------------------------------- commit ---

func commit_visual(parent: Node3D) -> void:
	for group in _tools.keys():
		var st: SurfaceTool = _tools[group]
		var mesh := st.commit()
		if mesh == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Batch_%s" % String(group)
		mi.mesh = mesh
		mi.material_override = WorldMaterials.get_material(String(group))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parent.add_child(mi)
	_tools.clear()


func commit_body(parent: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	_drain_colliders(body)
	return body


## Add accumulated box shapes straight onto an existing collision object. Used by
## WorldProp, which is already a StaticBody3D and must not nest another one.
func commit_shapes(body: CollisionObject3D) -> void:
	_drain_colliders(body)


func _drain_colliders(body: CollisionObject3D) -> void:
	for entry in _colliders:
		var xform: Transform3D = entry[0]
		var size: Vector3 = entry[1]
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		cs.transform = xform
		body.add_child(cs)
	_colliders.clear()


func is_empty() -> bool:
	return _tools.is_empty() and _colliders.is_empty()
