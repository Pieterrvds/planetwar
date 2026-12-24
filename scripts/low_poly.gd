class_name LowPoly
extends RefCounted
## Tiny builder for flat-shaded, vertex-coloured cartoon meshes.

static var _material: StandardMaterial3D

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 1.0
		_material.metallic_specular = 0.1
	return _material


static func glow_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


## Adds a triangle whose front faces away from `inside`.
func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, inside: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-12:
		return
	if n.dot((a + b + c) / 3.0 - inside) < 0.0:
		var t := b
		b = c
		c = t
		n = -n
	n = n.normalized()
	for v: Vector3 in [a, b, c]:
		_verts.append(v)
		_normals.append(n)
		_colors.append(color)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, inside: Vector3) -> void:
	tri(a, b, c, color, inside)
	tri(a, c, d, color, inside)


func box(center: Vector3, size: Vector3, color: Color, xf := Transform3D.IDENTITY) -> LowPoly:
	var h := size * 0.5
	var p: Array[Vector3] = []
	for i in 8:
		p.append(xf * (center + Vector3(
			h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z)))
	var mid := xf * center
	for f: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		quad(p[f[0]], p[f[1]], p[f[2]], p[f[3]], color, mid)
	return self


## Cylinder, cone or anything in between, standing on `base`.
func prism(base: Vector3, r0: float, r1: float, height: float, sides: int, color: Color,
		xf := Transform3D.IDENTITY) -> LowPoly:
	var top := base + Vector3.UP * height
	var mid := xf * (base + Vector3.UP * height * 0.5)
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var da := Vector3(cos(a), 0, sin(a))
		var db := Vector3(cos(b), 0, sin(b))
		quad(xf * (base + da * r0), xf * (base + db * r0), xf * (top + db * r1), xf * (top + da * r1), color, mid)
		tri(xf * base, xf * (base + da * r0), xf * (base + db * r0), color, mid)
		tri(xf * top, xf * (top + da * r1), xf * (top + db * r1), color, mid)
	return self


func ball(center: Vector3, radius: float, color: Color, squash := 1.0) -> LowPoly:
	const RINGS := 5
	const SIDES := 8
	for i in RINGS:
		for j in SIDES:
			quad(_ball_point(center, radius, squash, i, j, RINGS, SIDES),
				_ball_point(center, radius, squash, i, j + 1, RINGS, SIDES),
				_ball_point(center, radius, squash, i + 1, j + 1, RINGS, SIDES),
				_ball_point(center, radius, squash, i + 1, j, RINGS, SIDES), color, center)
	return self


func _ball_point(c: Vector3, r: float, squash: float, i: int, j: int, rings: int, sides: int) -> Vector3:
	var lat := PI * i / rings
	var lon := TAU * j / sides
	return c + Vector3(sin(lat) * cos(lon), cos(lat) * squash, sin(lat) * sin(lon)) * r


func rock(radius: float, color: Color, rng: RandomNumberGenerator) -> LowPoly:
	var first := _verts.size()
	ball(Vector3.ZERO, radius, color)
	# Shared corners must move together, so the offset depends on the corner itself.
	var offsets := {}
	for i in range(first, _verts.size()):
		var key := _verts[i].snapped(Vector3.ONE * 0.001)
		if not offsets.has(key):
			offsets[key] = rng.randf_range(0.7, 1.25)
		_verts[i] *= offsets[key]
	return self


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.surface_set_material(0, material())
	return m
