class_name PlanetTerrain
extends MeshInstance3D
## The round ground of a planet: hills, lakes, building spots and craters.

const DETAIL := 4
const SEA := -0.28
const SLOT_COUNT := 16
const SLOT_FLAT := 0.2
const CRATER_SIZE := 0.24
const CRATER_DEPTH := 0.32

var palette: Dictionary
var slots: Array[Vector3] = []

var _noise := FastNoiseLite.new()
var _dirs := PackedVector3Array()
var _faces := PackedInt32Array()
var _radii := PackedFloat32Array()
var _craters: Array[Vector3] = []

var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()


func generate(world_seed: int, reality: Dictionary) -> void:
	palette = reality
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.05
	_noise.fractal_octaves = 2
	_craters.clear()
	# Some seeds give a planet that is nearly all water. Skip those.
	for attempt in 50:
		_noise.seed = world_seed + attempt * 1000
		_pick_slots()
		if slots.size() >= SLOT_COUNT:
			break
	if _dirs.is_empty():
		_build_sphere()
	_radii.resize(_dirs.size())
	for i in _dirs.size():
		_radii[i] = _base_radius(_dirs[i])
	_verts.resize(_faces.size())
	_normals.resize(_faces.size())
	_colors.resize(_faces.size())
	for f in range(0, _faces.size(), 3):
		_update_face(f)
	_upload()


func surface_radius(dir: Vector3) -> float:
	var r := _base_radius(dir)
	for c in _craters:
		r = _dent(r, dir, c)
	return r


func is_land(dir: Vector3) -> bool:
	return _noise.get_noise_3dv(dir) > SEA + 0.03


func add_crater(dir: Vector3) -> void:
	_craters.append(dir)
	var touched := PackedByteArray()
	touched.resize(_dirs.size())
	var limit := cos(CRATER_SIZE * 1.5)
	for i in _dirs.size():
		if _dirs[i].dot(dir) > limit:
			_radii[i] = _dent(_radii[i], _dirs[i], dir)
			touched[i] = 1
	for f in range(0, _faces.size(), 3):
		if touched[_faces[f]] or touched[_faces[f + 1]] or touched[_faces[f + 2]]:
			_update_face(f)
	_upload()


func _base_radius(dir: Vector3) -> float:
	var n := _noise.get_noise_3dv(dir)
	var r := Balance.PLANET_RADIUS
	if n > SEA:
		r += 0.1 + maxf(0.0, n) * 0.75
	for s in slots:
		var d := dir.dot(s)
		if d > 0.93:
			var w := 1.0 - smoothstep(SLOT_FLAT, SLOT_FLAT * 1.7, acos(minf(d, 1.0)))
			r = lerpf(r, Balance.PLANET_RADIUS + 0.14, w)
	return r


func _dent(r: float, dir: Vector3, crater: Vector3) -> float:
	var d := acos(clampf(dir.dot(crater), -1.0, 1.0)) / CRATER_SIZE
	if d < 1.0:
		return maxf(r - CRATER_DEPTH * (1.0 - d * d), Balance.PLANET_RADIUS * 0.8)
	if d < 1.4:
		return r + 0.06 * sin((d - 1.0) / 0.4 * PI)
	return r


func _pick_slots() -> void:
	slots.clear()
	const POINTS := 44
	for i in POINTS:
		var y := 1.0 - 2.0 * (i + 0.5) / POINTS
		var ring := sqrt(1.0 - y * y)
		var angle := i * PI * (3.0 - sqrt(5.0))
		var dir := Vector3(cos(angle) * ring, y, sin(angle) * ring)
		var n := _noise.get_noise_3dv(dir)
		if n > SEA + 0.12 and n < 0.42:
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


func _build_sphere() -> void:
	var t := (1.0 + sqrt(5.0)) / 2.0
	for v: Vector3 in [
			Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
			Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
			Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		_dirs.append(v.normalized())
	_faces = PackedInt32Array([
		0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1])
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


func _middle(a: int, b: int, cache: Dictionary) -> int:
	var key := Vector2i(mini(a, b), maxi(a, b))
	if not cache.has(key):
		cache[key] = _dirs.size()
		_dirs.append((_dirs[a] + _dirs[b]).normalized())
	return cache[key]


func _update_face(f: int) -> void:
	var a := _dirs[_faces[f]] * _radii[_faces[f]]
	# The list is counter-clockwise, Godot wants clockwise.
	var b := _dirs[_faces[f + 2]] * _radii[_faces[f + 2]]
	var c := _dirs[_faces[f + 1]] * _radii[_faces[f + 1]]
	var n := (c - a).cross(b - a).normalized()
	var color := _face_color(((a + b + c) / 3.0).normalized())
	_verts[f] = a
	_verts[f + 1] = b
	_verts[f + 2] = c
	for i in 3:
		_normals[f + i] = n
		_colors[f + i] = color


func _face_color(dir: Vector3) -> Color:
	var n := _noise.get_noise_3dv(dir)
	for s in slots:
		if s.dot(dir) > cos(SLOT_FLAT * 1.2):
			n = clampf(n, SEA + 0.1, 0.2)  # Building spots are always grass.
	var color: Color
	if n < SEA:
		color = palette.water
	elif n < SEA + 0.07:
		color = palette.sand
	elif n < 0.24:
		color = palette.grass
	elif n < 0.46:
		color = palette.hill
	else:
		color = palette.peak
	# A little variation per face gives the hand-made look.
	color = color.lightened(0.07 * absf(sin(dir.x * 91.0 + dir.y * 57.0 + dir.z * 73.0)))
	for c in _craters:
		var d := acos(clampf(dir.dot(c), -1.0, 1.0)) / CRATER_SIZE
		if d < 1.15:
			color = color.lerp(palette.scorch, 0.85 if d < 0.85 else 0.45)
	return color


func _upload() -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.surface_set_material(0, LowPoly.material())
	mesh = m
