class_name PlanetTerrain
extends Node3D
## The surface of a planet: mountains, sea, clouds, building spots and craters.

const DETAIL := 5
const SEA := -0.12
const SLOT_COUNT := 40
const SLOT_FLAT := 0.092
const CRATER_LIMIT := 60

## True in tests without a screen: skips everything that is only for looks.
static var blind := false

## The ball of points is the same for every planet, so it is made once.
static var _dirs := PackedVector3Array()
static var _faces := PackedInt32Array()

var palette: Dictionary
var slots: Array[Vector3] = []
## Each crater is [direction, size].
var craters: Array = []

var _land := FastNoiseLite.new()
var _ridge := FastNoiseLite.new()
var _wild := FastNoiseLite.new()
var _radii := PackedFloat32Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _verts := PackedVector3Array()
var _ground := MeshInstance3D.new()
var _clouds := MeshInstance3D.new()
var _dirty := false
var _upload_wait := 0.0


func generate(world_seed: int, look: Dictionary) -> void:
	palette = look
	_land.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_land.frequency = 0.62
	_land.fractal_octaves = 5
	_land.fractal_gain = 0.48
	_ridge.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridge.frequency = 1.15
	_ridge.fractal_octaves = 4
	_wild.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_wild.frequency = 1.5
	_wild.fractal_octaves = 3
	# Some seeds give a planet that is nearly all water. Skip those.
	for attempt in 80:
		_land.seed = world_seed + attempt * 1000
		_ridge.seed = _land.seed + 1
		_wild.seed = _land.seed + 2
		_pick_slots()
		if slots.size() >= SLOT_COUNT:
			break
	if blind:
		return
	if _dirs.is_empty():
		_build_sphere()
	_radii.resize(_dirs.size())
	_colors.resize(_dirs.size())
	_verts.resize(_dirs.size())
	_normals.resize(_dirs.size())
	for i in _dirs.size():
		_shape_point(i)
	_smooth_normals(PackedByteArray())
	add_child(_ground)
	_upload()
	_add_sea_and_sky()


func _process(delta: float) -> void:
	_clouds.rotate_y(delta * 0.006)
	_upload_wait -= delta
	if _dirty and _upload_wait <= 0.0:
		_upload()


func set_cloud_fade(amount: float) -> void:
	if _clouds.material_override:
		_clouds.material_override.set_shader_parameter("fade", amount)


func surface_radius(dir: Vector3) -> float:
	var r := _base_radius(dir)
	for c: Array in craters:
		r = _dent(r, dir, c)
	return r


func is_land(dir: Vector3) -> bool:
	return _land.get_noise_3dv(dir) > SEA + 0.02


func is_wild(dir: Vector3) -> bool:
	return _wild.get_noise_3dv(dir) > 0.02


func add_crater(dir: Vector3, size: float) -> void:
	craters.append([dir, size])
	_reshape(dir, size)
	# Old wounds heal, so a long war does not slow the game down.
	if craters.size() > CRATER_LIMIT:
		var old: Array = craters.pop_front()
		_reshape(old[0], old[1])


func _reshape(dir: Vector3, size: float) -> void:
	if blind:
		return
	var touched := PackedByteArray()
	touched.resize(_dirs.size())
	var limit := cos(size * 1.6 + 0.03)
	for i in _dirs.size():
		if _dirs[i].dot(dir) > limit:
			_shape_point(i)
			touched[i] = 1
	_smooth_normals(touched)
	_dirty = true


func _base_radius(dir: Vector3) -> float:
	var n := _land.get_noise_3dv(dir) - SEA
	var r := Balance.PLANET_RADIUS
	if n > 0.0:
		var ridge := (_ridge.get_noise_3dv(dir) + 1.0) * 0.5
		r += minf(n, 0.1) * 0.55 + smoothstep(0.12, 0.42, n) * (0.06 + 0.3 * ridge * ridge)
	else:
		r += maxf(n, -0.2) * 0.8
	for s in slots:
		var d := dir.dot(s)
		if d > 0.98:
			var w := 1.0 - smoothstep(SLOT_FLAT, SLOT_FLAT * 1.75, acos(minf(d, 1.0)))
			r = lerpf(r, Balance.PLANET_RADIUS + 0.075, w)
	return r


func _dent(r: float, dir: Vector3, crater: Array) -> float:
	var dot := dir.dot(crater[0])
	if dot < 0.8:
		return r
	var size: float = crater[1]
	var d := acos(minf(dot, 1.0)) / size
	if d < 1.0:
		return r - size * 0.85 * (1.0 - d * d)
	if d < 1.5:
		return r + size * 0.16 * sin((d - 1.0) / 0.5 * PI)
	return r


func _shape_point(i: int) -> void:
	var dir := _dirs[i]
	_radii[i] = surface_radius(dir)
	_verts[i] = dir * _radii[i]
	_colors[i] = _color_at(dir)


func _color_at(dir: Vector3) -> Color:
	var n := _land.get_noise_3dv(dir) - SEA
	var wild := _wild.get_noise_3dv(dir)
	var ridge := (_ridge.get_noise_3dv(dir) + 1.0) * 0.5
	var color: Color = palette.shore
	color = color.lerp(palette.low, smoothstep(0.015, 0.06, n))
	color = color.lerp(palette.wild, smoothstep(-0.05, 0.3, wild) * smoothstep(0.03, 0.09, n))
	var high := smoothstep(0.12, 0.42, n) * (0.35 + ridge)
	color = color.lerp(palette.rock, smoothstep(0.42, 0.78, high))
	color = color.lerp(palette.snow, smoothstep(0.98, 1.14, high))
	var pole := absf(dir.y) + wild * 0.12
	color = color.lerp(palette.snow, smoothstep(0.93, 0.98, pole * (0.94 + 0.06 * palette.caps)) * minf(1.0, palette.caps))
	for c: Array in craters:
		var dot := dir.dot(c[0])
		if dot > 0.8:
			var d: float = acos(minf(dot, 1.0)) / c[1]
			color = color.lerp(palette.scorch, 0.9 * (1.0 - smoothstep(0.75, 1.6, d)))
	return color


func _pick_slots() -> void:
	slots.clear()
	const POINTS := 104
	for i in POINTS:
		var y := 1.0 - 2.0 * (i + 0.5) / POINTS
		var ring := sqrt(1.0 - y * y)
		var angle := i * PI * (3.0 - sqrt(5.0))
		var dir := Vector3(cos(angle) * ring, y, sin(angle) * ring)
		var n := _land.get_noise_3dv(dir) - SEA
		if n > 0.035 and n < 0.42:
			slots.append(dir)
	# Drop spots evenly so the rest stay spread over the whole planet.
	while slots.size() > SLOT_COUNT:
		var worst := 0
		var worst_dot := -1.0
		for i in slots.size():
			for j in slots.size():
				if i != j and slots[i].dot(slots[j]) > worst_dot:
					worst_dot = slots[i].dot(slots[j])
					worst = i
		slots.remove_at(worst)


## Recomputes normals, for all points or only for the touched ones.
func _smooth_normals(touched: PackedByteArray) -> void:
	var all := touched.is_empty()
	for i in _dirs.size():
		if all or touched[i]:
			_normals[i] = Vector3.ZERO
	for f in range(0, _faces.size(), 3):
		var a := _faces[f]
		var b := _faces[f + 1]
		var c := _faces[f + 2]
		if all or touched[a] or touched[b] or touched[c]:
			var n := (_verts[c] - _verts[a]).cross(_verts[b] - _verts[a])
			if all or touched[a]:
				_normals[a] += n
			if all or touched[b]:
				_normals[b] += n
			if all or touched[c]:
				_normals[c] += n
	for i in _dirs.size():
		if all or touched[i]:
			_normals[i] = _normals[i].normalized()


static func _build_sphere() -> void:
	var t := (1.0 + sqrt(5.0)) / 2.0
	for v: Vector3 in [
			Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
			Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
			Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		_dirs.append(v.normalized())
	# Clockwise seen from outside, as Godot wants it.
	_faces = PackedInt32Array([
		0, 5, 11, 0, 1, 5, 0, 7, 1, 0, 10, 7, 0, 11, 10, 1, 9, 5, 5, 4, 11, 11, 2, 10, 10, 6, 7, 7, 8, 1,
		3, 4, 9, 3, 2, 4, 3, 6, 2, 3, 8, 6, 3, 9, 8, 4, 5, 9, 2, 11, 4, 6, 10, 2, 8, 7, 6, 9, 1, 8])
	for step in DETAIL:
		var next := PackedInt32Array()
		var middles := {}
		for f in range(0, _faces.size(), 3):
			var a := _faces[f]
			var b := _faces[f + 1]
			var c := _faces[f + 2]
			var ab := _middle(a, b, middles)
			var bc := _middle(b, c, middles)
			var ca := _middle(c, a, middles)
			next.append_array([a, ab, ca, b, bc, ab, c, ca, bc, ab, bc, ca])
		_faces = next


static func _middle(a: int, b: int, cache: Dictionary) -> int:
	var key := Vector2i(mini(a, b), maxi(a, b))
	if not cache.has(key):
		cache[key] = _dirs.size()
		_dirs.append((_dirs[a] + _dirs[b]).normalized())
	return cache[key]


func _upload() -> void:
	_dirty = false
	_upload_wait = 0.2
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _faces
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _ground.material_override == null:
		var mat := _shader(preload("res://shaders/ground.gdshader"))
		mat.set_shader_parameter("air", palette.air)
		_ground.material_override = mat
	_ground.mesh = m


func _shader(code: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = code
	mat.set_shader_parameter("noise", preload("res://textures/noise.png"))
	return mat


func _ball(radius: float, node: MeshInstance3D, mat: ShaderMaterial) -> void:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 64
	ball.rings = 32
	node.mesh = ball
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _add_sea_and_sky() -> void:
	var sea := _shader(preload("res://shaders/sea.gdshader"))
	sea.set_shader_parameter("tint", palette.sea)
	sea.set_shader_parameter("lava", palette.lava)
	_ball(Balance.PLANET_RADIUS + 0.004, MeshInstance3D.new(), sea)
	var clouds := _shader(preload("res://shaders/clouds.gdshader"))
	clouds.set_shader_parameter("tint", palette.cloud)
	clouds.set_shader_parameter("amount", palette.clouds)
	_ball(Balance.PLANET_RADIUS * 1.2, _clouds, clouds)
	var air := ShaderMaterial.new()
	air.shader = preload("res://shaders/air.gdshader")
	air.set_shader_parameter("tint", palette.air)
	_ball(Balance.PLANET_RADIUS * 1.13, MeshInstance3D.new(), air)
