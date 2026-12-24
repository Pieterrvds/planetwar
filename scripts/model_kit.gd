class_name ModelKit
extends RefCounted
## Builds the models in code. Colour goes in the vertices; glow and metal go in the UVs,
## so a whole building is a single draw call.

static var _material: ShaderMaterial
static var _ruin_material: ShaderMaterial
static var _person_material: ShaderMaterial

## Body part for the models of people, see person.gdshader.
enum Part { BODY, LEFT_LEG, RIGHT_LEG, LEFT_ARM, RIGHT_ARM, CLOTH, HEAD }

## Leaves out what you cannot see from a distance and uses fewer sides.
var coarse := false

var glow := 0.0
var metal := 0.0

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _part := Vector2.ZERO
var _parts := PackedVector2Array()
var _moves := false


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://shaders/model.gdshader")
		_material.set_shader_parameter("noise", preload("res://textures/noise.png"))
	return _material


static func ruin_material() -> ShaderMaterial:
	if _ruin_material == null:
		_ruin_material = material().duplicate()
		_ruin_material.set_shader_parameter("burnt", 1.0)
	return _ruin_material


static func person_material() -> ShaderMaterial:
	if _person_material == null:
		_person_material = ShaderMaterial.new()
		_person_material.shader = preload("res://shaders/person.gdshader")
		_person_material.set_shader_parameter("noise", preload("res://textures/noise.png"))
	return _person_material


static func light_material(color: Color, energy := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, color.a)
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


## Sets glow and metal for the parts that follow.
func look(new_metal := 0.0, new_glow := 0.0) -> ModelKit:
	metal = new_metal
	glow = new_glow
	return self


## What follows belongs to this part of a body. `held` = moves along with the hand.
func on(part: Part, held := false) -> ModelKit:
	_part = Vector2(part, 1.0 if held else 0.0)
	_moves = true
	return self


func _corner(v: Vector3, n: Vector3, c: Color) -> void:
	_verts.append(v)
	_normals.append(n)
	_colors.append(c)
	_uvs.append(Vector2(glow, metal))
	if _moves:
		_parts.append(_part)


## Adds a triangle that faces away from `inside`. Give normals for a rounded look.
func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, inside: Vector3,
		na := Vector3.ZERO, nb := Vector3.ZERO, nc := Vector3.ZERO) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-14:
		return
	if n.dot((a + b + c) / 3.0 - inside) < 0.0:
		var t := b
		b = c
		c = t
		t = nb
		nb = nc
		nc = t
		n = -n
	n = n.normalized()
	_corner(a, na if na != Vector3.ZERO else n, color)
	_corner(b, nb if nb != Vector3.ZERO else n, color)
	_corner(c, nc if nc != Vector3.ZERO else n, color)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, inside: Vector3) -> void:
	tri(a, b, c, color, inside)
	tri(a, c, d, color, inside)


func box(center: Vector3, size: Vector3, color: Color, xf := Transform3D.IDENTITY) -> ModelKit:
	var h := size * 0.5
	var p: Array[Vector3] = []
	for i in 8:
		p.append(xf * (center + Vector3(
			h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z)))
	var mid := xf * center
	for f: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		quad(p[f[0]], p[f[1]], p[f[2]], p[f[3]], color, mid)
	return self


## Cylinder, cone or anything in between, standing on `base`. Rounded from 8 sides up.
func prism(base: Vector3, r0: float, r1: float, height: float, sides: int, color: Color,
		xf := Transform3D.IDENTITY) -> ModelKit:
	var top := base + Vector3.UP * height
	var mid := xf * (base + Vector3.UP * height * 0.5)
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var da := Vector3(cos(a), 0, sin(a))
		var db := Vector3(cos(b), 0, sin(b))
		var na := Vector3.ZERO
		var nb := Vector3.ZERO
		if sides >= 8:
			var slope := Vector3.UP * (r0 - r1) / maxf(height, 0.001)
			na = (xf.basis * (da + slope)).normalized()
			nb = (xf.basis * (db + slope)).normalized()
		var a0 := xf * (base + da * r0)
		var b0 := xf * (base + db * r0)
		var a1 := xf * (top + da * r1)
		var b1 := xf * (top + db * r1)
		tri(a0, b0, b1, color, mid, na, nb, nb)
		tri(a0, b1, a1, color, mid, na, nb, na)
		tri(xf * base, a0, b0, color, mid)
		tri(xf * top, a1, b1, color, mid)
	return self


## A small round thing with few triangles: an eye, a hand, a button.
func bead(center: Vector3, radius: float, color: Color, squash := 1.0) -> ModelKit:
	return ball(center, radius, color, squash, 1.0, 3, 6)


## A smooth, bent tube through `points` with a radius at each of them. Rounded at both ends.
## `flat` makes it thinner from front to back. Give one colour, or one for every point.
func tube(points: Array, radii: Array, colors: Array, sides := 7, flat := 1.0, xf := Transform3D.IDENTITY) -> ModelKit:
	if coarse:
		if radii.max() < 0.0024:
			return self
		sides = maxi(4, roundi(sides * 0.55))
	var rings: Array[Array] = []
	var last := points.size() - 1
	var wide := func(i: int) -> float: return radii[mini(i, radii.size() - 1)]
	for i in last + 1:
		var along: Vector3 = (points[mini(i + 1, last)] - points[maxi(i - 1, 0)]).normalized()
		var x := along.cross(Vector3.BACK if absf(along.z) < 0.8 else Vector3.UP).normalized()
		var z := x.cross(along)
		var color: Color = colors[mini(i, colors.size() - 1)]
		var slope := 0.0
		if last > 0:
			var span: float = points[mini(i + 1, last)].distance_to(points[maxi(i - 1, 0)])
			slope = (wide.call(maxi(i - 1, 0)) - wide.call(mini(i + 1, last))) / maxf(span, 0.0001)
		# A half round cap closes both ends.
		var steps: Array = [[0.0, 1.0]]
		var radius: float = wide.call(i)
		# Short, wide tubes such as a brim or a belt stay flat at the ends.
		var cap := minf(radius * minf(1.0, flat), points[i].distance_to(points[1 if i == 0 else i - 1]) * 0.5)
		if i == 0:
			steps = [[-1.0, 0.0], [-0.7, 0.7], [0.0, 1.0]] if radius > 0.009 and not coarse else [[-0.7, 0.0], [0.0, 1.0]]
		elif i == last:
			steps = [[0.0, 1.0], [0.7, 0.7], [1.0, 0.0]] if radius > 0.009 and not coarse else [[0.0, 1.0], [0.7, 0.0]]
		for s: Array in steps:
			var ring: Array = []
			for j in sides:
				var a := TAU * j / sides
				var out := x * cos(a) + z * sin(a) * flat
				var normal := (x * cos(a) * flat + z * sin(a)).normalized() * float(s[1]) + along * (float(s[0]) + (slope if s[0] == 0.0 else 0.0))
				ring.append([xf * (points[i] + out * radius * float(s[1]) + along * cap * float(s[0])),
					(xf.basis * normal).normalized(), color])
			rings.append(ring)
	for i in rings.size() - 1:
		for j in sides:
			var a: Array = rings[i][j]
			var b: Array = rings[i][(j + 1) % sides]
			var c: Array = rings[i + 1][(j + 1) % sides]
			var d: Array = rings[i + 1][j]
			for t: Array in [[a, b, c], [a, c, d]]:
				var n: Vector3 = (t[2][0] - t[0][0]).cross(t[1][0] - t[0][0])
				if n.length_squared() < 1e-16:
					continue
				var order := [0, 1, 2] if n.dot(t[0][1] + t[1][1] + t[2][1]) > 0.0 else [0, 2, 1]
				for o: int in order:
					_corner(t[o][0], t[o][1], t[o][2])
	return self


## Ball, or a dome when `part` is below 1.
func ball(center: Vector3, radius: float, color: Color, squash := 1.0, part := 1.0, rings := 0, sides := 10) -> ModelKit:
	if rings == 0:
		rings = 4 if part < 1.0 else 6
	if coarse:
		if radius < 0.0024:
			return self
		rings = maxi(2, roundi(rings * 0.6))
		sides = maxi(4, roundi(sides * 0.6))
	for i in rings:
		for j in sides:
			var d: Array[Vector3] = []
			for k: Array in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
				var lat: float = PI * part * k[0] / rings
				var lon: float = TAU * k[1] / sides
				d.append(Vector3(sin(lat) * cos(lon), cos(lat) * squash, sin(lat) * sin(lon)))
			var p := d.map(func(v: Vector3) -> Vector3: return center + v * radius)
			tri(p[0], p[1], p[2], color, center, d[0].normalized(), d[1].normalized(), d[2].normalized())
			tri(p[0], p[2], p[3], color, center, d[0].normalized(), d[2].normalized(), d[3].normalized())
	return self


## A flat ring, like a tyre or a halo.
func ring(center: Vector3, radius: float, wide: float, tall: float, color: Color, xf := Transform3D.IDENTITY, sides := 18) -> ModelKit:
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var da := Vector3(cos(a), 0, sin(a))
		var db := Vector3(cos(b), 0, sin(b))
		var up := Vector3.UP * tall * 0.5
		var mid := xf * (center + (da + db) * 0.5 * radius)
		var o := radius + wide * 0.5
		var n := radius - wide * 0.5
		quad(xf * (center + da * o - up), xf * (center + db * o - up), xf * (center + db * o + up), xf * (center + da * o + up), color, mid)
		quad(xf * (center + da * n - up), xf * (center + db * n - up), xf * (center + db * n + up), xf * (center + da * n + up), color, mid)
		quad(xf * (center + da * o + up), xf * (center + db * o + up), xf * (center + db * n + up), xf * (center + da * n + up), color, mid)
		quad(xf * (center + da * o - up), xf * (center + db * o - up), xf * (center + db * n - up), xf * (center + da * n - up), color, mid)
	return self


## A beam between two points.
func bar(a: Vector3, b: Vector3, wide: float, color: Color) -> ModelKit:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var length := a.distance_to(b)
	return box(Vector3(0, length * 0.5, 0), Vector3(wide, length, wide), color, Transform3D(Basis(x, y, x.cross(y)), a))


## A crystal: two cones on top of each other.
func gem(at: Vector3, radius: float, height: float, color: Color, xf := Transform3D.IDENTITY) -> ModelKit:
	prism(at, radius * 0.55, radius, height * 0.35, 6, color, xf)
	return prism(at + Vector3.UP * height * 0.35, radius, 0.0, height * 0.65, 6, color.lightened(0.2), xf)


func rock(radius: float, color: Color, rng: RandomNumberGenerator) -> ModelKit:
	var points := {}
	const RINGS := 6
	const SIDES := 9
	for i in RINGS:
		for j in SIDES:
			var p: Array[Vector3] = []
			for k: Array in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
				var key := Vector2i(k[0], k[1] % SIDES if k[0] > 0 and k[0] < RINGS else 0)
				if not points.has(key):
					var lat := PI * key.x / RINGS
					var lon := TAU * key.y / SIDES
					points[key] = Vector3(sin(lat) * cos(lon), cos(lat), sin(lat) * sin(lon)) * radius * rng.randf_range(0.7, 1.2)
				p.append(points[key])
			quad(p[0], p[1], p[2], p[3], color.darkened(rng.randf() * 0.25), Vector3.ZERO)
	return self


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	if _moves:
		arrays[Mesh.ARRAY_TEX_UV2] = _parts
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.surface_set_material(0, person_material() if _moves else material())
	return m
