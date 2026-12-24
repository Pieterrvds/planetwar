class_name PlanetTerrain
extends Node3D
## The surface of a planet: mountains, sea, clouds, building spots and craters.

const DETAIL := 5
const SEA := -0.12
const SLOT_COUNT := 40
## The first ones are flat from the start. With the extra spots in between, if there is enough land.
const MOST_SLOTS := 190
const SLOT_GAP := 0.145
const SLOT_FLAT := 0.092
const CELLS := 6.0
const CRATER_LIMIT := 60

## True in tests without a screen: skips everything that is only for looks.
static var blind := false

## The ball of points is the same for every planet, so it is made once.
static var _cells := {}
static var _around: Array[PackedInt32Array] = []
static var _dirs := PackedVector3Array()
static var _faces := PackedInt32Array()

var palette: Dictionary
var _sea := SEA
var slots: Array[Vector3] = []
## Ground that was levelled for a big building: [direction, radius].
var _levelled: Array[Array] = []
## Each crater is [direction, size].
var craters: Array = []

var _land := FastNoiseLite.new()
var _ridge := FastNoiseLite.new()
var _wild := FastNoiseLite.new()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _wounds: Array[Array] = []
## The ground without any craters.
var _plain_radii := PackedFloat32Array()
var _plain_colors := PackedColorArray()
## Seconds between updates of the ground.
var upload_pause := 0.25
var _verts := PackedVector3Array()
var _ground := MeshInstance3D.new()
var _clouds := MeshInstance3D.new()
var _dirty := false
var _harbours: Array[Vector3] = []
var _harbours_known := false
var _moons: Array[MeshInstance3D] = []
var _flocks: Array[MultiMeshInstance3D] = []
var _time := randf() * 100.0
var _upload_wait := 0.0
## Rivers run from the mountains to the sea, roads connect the buildings. Both are lists of directions.
var _rivers: Array[PackedVector3Array] = []
var _roads: Array[PackedVector3Array] = []
var _river_mesh := MeshInstance3D.new()
var _road_mesh := MeshInstance3D.new()
## Where buildings stand: [direction, radius]. Rivers and roads stop there.
var _pads: Array[Array] = []


func generate(world_seed: int, look: Dictionary) -> void:
	palette = look
	_sea = SEA + float(palette.water)
	_land.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_land.frequency = 0.62 * palette.size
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
	_add_slots()
	if blind:
		return
	if _dirs.is_empty():
		_build_sphere()
	_colors.resize(_dirs.size())
	_plain_radii.resize(_dirs.size())
	_plain_colors.resize(_dirs.size())
	_verts.resize(_dirs.size())
	_normals.resize(_dirs.size())
	for i in _dirs.size():
		_plain_radii[i] = _base_radius(_dirs[i])
		_plain_colors[i] = _base_color(_dirs[i])
		_shape_point(i, [])
	_smooth_normals()
	_find_rivers()
	add_child(_ground)
	_upload()
	_add_sea_and_sky()


func _process(delta: float) -> void:
	_clouds.rotate_y(delta * 0.006)
	_time += delta
	for i in _moons.size():
		var a := _time * (0.09 - 0.03 * i) + i * 2.4
		_moons[i].position = Vector3(cos(a), 0.35 * sin(a * 1.0 + i), sin(a)) * (4.7 + 0.7 * i)
	for i in _flocks.size():
		# Straight ahead, with a slow turn now and then.
		_flocks[i].rotate_object_local(Vector3.RIGHT, -delta * 0.05)
		_flocks[i].rotate_object_local(Vector3.UP, delta * 0.12 * sin(_time * 0.21 + i * 2.0))
	_upload_wait -= delta
	if _dirty and _upload_wait <= 0.0:
		_upload()


func cast_shadows(on: bool) -> void:
	if _ground:
		_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func set_cloud_fade(amount: float) -> void:
	if _clouds.material_override:
		_clouds.material_override.set_shader_parameter("fade", amount)


func surface_radius(dir: Vector3) -> float:
	var r := _base_radius(dir)
	for c: Array in craters:
		r = _dent(r, dir, c)
	return r


func is_land(dir: Vector3) -> bool:
	return _land.get_noise_3dv(dir) > _sea + 0.02


## Deep enough for a ship.
func is_sea(dir: Vector3) -> bool:
	return _land.get_noise_3dv(dir) < _sea - 0.012


## Open water with room to turn around.
func is_open_sea(dir: Vector3) -> bool:
	if not is_sea(dir):
		return false
	var side := dir.cross(Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.UP).normalized()
	var wet := 0
	for i in 8:
		if is_sea(dir.rotated(side.rotated(dir, TAU * i / 8.0), 0.17)):
			wet += 1
	return wet >= 6


## Spots where a ship can be launched, spread over the oceans.
func harbours() -> Array[Vector3]:
	if not _harbours_known:
		_harbours_known = true
		for dir in _spread(150):
			if is_open_sea(dir):
				_harbours.append(dir)
	return _harbours


## The launch spot closest to a point, or zero when that point is not at sea.
func water_near(dir: Vector3) -> Vector3:
	if is_open_sea(dir):
		return dir
	var best := Vector3.ZERO
	for h in harbours():
		if h.dot(dir) > cos(0.22) and (best == Vector3.ZERO or h.dot(dir) > best.dot(dir)):
			best = h
	return best


func is_wild(dir: Vector3) -> bool:
	return _wild.get_noise_3dv(dir) > 0.02


func add_crater(dir: Vector3, size: float) -> void:
	craters.append([dir, size])
	if blind:
		if craters.size() > CRATER_LIMIT:
			craters.pop_front()
		return
	_wounds.append([dir, size])
	# Old wounds heal, so a long war does not slow the game down.
	if craters.size() > CRATER_LIMIT:
		_wounds.append(craters.pop_front())
	_dirty = true


func set_craters(all: Array[Array]) -> void:
	craters = all
	if blind:
		return
	_wounds = all.duplicate()
	_dirty = true


## Reshapes the ground around all new craters at once.
func _reshape_wounds() -> void:
	# For every point near a new wound: the craters that can reach it.
	var touched := {}
	for w: Array in _wounds:
		var dir: Vector3 = w[0]
		var reach: float = w[1] * 1.6 + 0.03
		var limit := cos(reach)
		var near := craters.filter(func(c: Array) -> bool: return dir.angle_to(c[0]) < reach + c[1] * 1.6)
		var low := Vector3i(((dir - Vector3.ONE * reach) * CELLS).floor())
		var high := Vector3i(((dir + Vector3.ONE * reach) * CELLS).floor())
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				for z in range(low.z, high.z + 1):
					for i: int in _cells.get(Vector3i(x, y, z), []):
						if _dirs[i].dot(dir) > limit:
							_shape_point(i, near)
							touched[i] = true
	_wounds.clear()
	for i: int in touched:
		var sum := Vector3.ZERO
		for f: int in _around[i]:
			var a := _verts[_faces[f]]
			sum += (_verts[_faces[f + 2]] - a).cross(_verts[_faces[f + 1]] - a)
		_normals[i] = sum.normalized()


func _base_radius(dir: Vector3) -> float:
	var n := _land.get_noise_3dv(dir) - _sea
	var r := Balance.PLANET_RADIUS
	if n > 0.0:
		var ridge := (_ridge.get_noise_3dv(dir) + 1.0) * 0.5
		r += minf(n, 0.1) * 0.55 + smoothstep(0.12, 0.42, n) * (0.06 + 0.3 * ridge * ridge) * float(palette.peaks)
	else:
		r += maxf(n, -0.2) * 0.8
	for i in mini(SLOT_COUNT, slots.size()):
		var d := dir.dot(slots[i])
		if d > 0.98:
			var w := 1.0 - smoothstep(SLOT_FLAT, SLOT_FLAT * 1.75, acos(minf(d, 1.0)))
			r = lerpf(r, Balance.PLANET_RADIUS + 0.075, w)
	for a: Array in _levelled:
		var away := dir.angle_to(a[0])
		if away < a[1] * 1.7:
			r = lerpf(r, Balance.PLANET_RADIUS + 0.075, 1.0 - smoothstep(a[1], a[1] * 1.7, away))
	return r


func _dent(r: float, dir: Vector3, crater: Array) -> float:
	var dot := dir.dot(crater[0])
	if dot < 0.8:
		return r
	var size: float = crater[1]
	var d := acos(minf(dot, 1.0)) / size
	if size >= 0.4 and r > Balance.PLANET_RADIUS:
		# The bowl of a nuclear hit is wide and stays dry.
		if d < 1.0:
			return maxf(r - size * 0.6 * (1.0 - pow(d, 4.0)), Balance.PLANET_RADIUS + 0.02)
		return r + (0.2 * sin((d - 1.0) / 0.5 * PI) if d < 1.5 else 0.0)
	if d < 1.0:
		return r - size * 0.85 * (1.0 - d * d)
	if d < 1.5:
		return r + size * 0.16 * sin((d - 1.0) / 0.5 * PI)
	return r


func _shape_point(i: int, near: Array) -> void:
	var dir := _dirs[i]
	var radius := _plain_radii[i]
	var color := _plain_colors[i]
	for c: Array in near:
		radius = _dent(radius, dir, c)
		var d: float = dir.angle_to(c[0]) / c[1]
		if d < 1.6:
			color = color.lerp(palette.scorch, 0.9 * (1.0 - smoothstep(0.75, 1.6, d)))
			if c[1] >= 0.3:
				# A nuclear hit: glowing glass in the middle, a pale rim and streaks around it.
				color = color.lerp(palette.rock.lightened(0.25), 0.75 * exp(-pow((d - 1.12) / 0.13, 2.0)))
				color = color.lerp(Color(1.0, 0.42, 0.1), 0.85 * (1.0 - smoothstep(0.12, 0.5, d)))
				color = color.lerp(Color(1.0, 0.8, 0.35), 0.8 * (1.0 - smoothstep(0.0, 0.2, d)))
	_verts[i] = dir * radius
	_colors[i] = color


func _base_color(dir: Vector3) -> Color:
	var n := _land.get_noise_3dv(dir) - _sea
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
	return color


## Points spread evenly over the whole planet.
static func _spread(count: int) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in count:
		var y := 1.0 - 2.0 * (i + 0.5) / count
		var ring := sqrt(1.0 - y * y)
		var angle := i * PI * (3.0 - sqrt(5.0))
		points.append(Vector3(cos(angle) * ring, y, sin(angle) * ring))
	return points


func _pick_slots() -> void:
	slots.clear()
	for dir in _spread(104):
		var n := _land.get_noise_3dv(dir) - _sea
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


## Fills the gaps with more spots, the widest first. The first ones never move, so old matches still fit.
func _add_slots() -> void:
	var spare := PackedVector3Array()
	var gaps := PackedFloat32Array()
	for dir in _spread(900):
		var n := _land.get_noise_3dv(dir) - _sea
		if n > 0.025:
			var gap := INF
			for s in slots:
				gap = minf(gap, s.angle_to(dir))
			spare.append(dir)
			gaps.append(gap)
	while slots.size() < MOST_SLOTS and not spare.is_empty():
		var best := 0
		for i in gaps.size():
			if gaps[i] > gaps[best]:
				best = i
		if gaps[best] < SLOT_GAP:
			return
		var spot := spare[best]
		slots.append(spot)
		for i in gaps.size():
			gaps[i] = minf(gaps[i], spare[i].angle_to(spot))


## Makes the ground flat for a building, and fills small craters under it.
func level(dir: Vector3, radius: float) -> void:
	var filled := craters.filter(func(c: Array) -> bool: return c[1] < 0.2 and c[0].angle_to(dir) < radius + c[1] * 0.5)
	for c: Array in filled:
		craters.erase(c)
		if not blind:
			_wounds.append(c)
	var flat := radius <= SLOT_FLAT and slots.find(dir) < SLOT_COUNT
	if not flat:
		_levelled.append([dir, radius])
	if blind or (filled.is_empty() and flat):
		return
	for i in _dirs.size():
		if _dirs[i].dot(dir) > cos(radius * 1.8):
			_plain_radii[i] = _base_radius(_dirs[i])
	_wounds.append([dir, radius * 1.2])
	_dirty = true


func _smooth_normals() -> void:
	_normals.fill(Vector3.ZERO)
	for f in range(0, _faces.size(), 3):
		var a := _faces[f]
		var b := _faces[f + 1]
		var c := _faces[f + 2]
		var n := (_verts[c] - _verts[a]).cross(_verts[b] - _verts[a])
		_normals[a] += n
		_normals[b] += n
		_normals[c] += n
	for i in _normals.size():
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
	# Remember which points are near each other and which faces they share.
	_around.resize(_dirs.size())
	for i in _dirs.size():
		_around[i] = PackedInt32Array()
		var cell := Vector3i((_dirs[i] * CELLS).floor())
		if not _cells.has(cell):
			_cells[cell] = []
		_cells[cell].append(i)
	for f in range(0, _faces.size(), 3):
		for corner in 3:
			_around[_faces[f + corner]].append(f)


static func _middle(a: int, b: int, cache: Dictionary) -> int:
	var key := Vector2i(mini(a, b), maxi(a, b))
	if not cache.has(key):
		cache[key] = _dirs.size()
		_dirs.append((_dirs[a] + _dirs[b]).normalized())
	return cache[key]


func _upload() -> void:
	_dirty = false
	_upload_wait = upload_pause
	_reshape_wounds()
	_draw_paths()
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
		for key: String in ["air", "rock", "vein", "veins", "plates", "dunes", "ice", "glitter", "lava", "strata"]:
			mat.set_shader_parameter(key, palette[key])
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
	sea.set_shader_parameter("shore", palette.shore)
	_add_sea(sea)
	for node: MeshInstance3D in [_river_mesh, _road_mesh]:
		var mat := _shader(preload("res://shaders/path.gdshader"))
		var river := node == _river_mesh
		mat.set_shader_parameter("tint", palette.sea if river else palette.road)
		mat.set_shader_parameter("water", 1.0 if river else 0.0)
		mat.set_shader_parameter("glow", palette.lava if river else 0.0)
		mat.render_priority = -2 if river else -1
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	var clouds := _shader(preload("res://shaders/clouds.gdshader"))
	clouds.set_shader_parameter("tint", palette.cloud)
	clouds.set_shader_parameter("amount", palette.clouds)
	clouds.set_shader_parameter("lightning", palette.lightning)
	_ball(Balance.PLANET_RADIUS * 1.2, _clouds, clouds)
	var air := ShaderMaterial.new()
	air.shader = preload("res://shaders/air.gdshader")
	air.set_shader_parameter("tint", palette.air)
	_ball(Balance.PLANET_RADIUS * 1.13, MeshInstance3D.new(), air)
	_add_rings()
	_add_birds()
	for look: Array in palette.moons:
		_add_moon(look[0], look[1])


## The sea follows the coast: every point knows how deep it is there. Inland it is left out.
func _add_sea(mat: ShaderMaterial) -> void:
	var depths := PackedFloat32Array()
	depths.resize(_dirs.size())
	for i in _dirs.size():
		depths[i] = (_sea - _land.get_noise_3dv(_dirs[i])) / 0.2
	var places := PackedInt32Array()
	places.resize(_dirs.size())
	places.fill(-1)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var faces := PackedInt32Array()
	for f in range(0, _faces.size(), 3):
		if maxf(depths[_faces[f]], maxf(depths[_faces[f + 1]], depths[_faces[f + 2]])) < -0.12:
			continue
		for corner in 3:
			var i := _faces[f + corner]
			if places[i] < 0:
				places[i] = verts.size()
				verts.append(_dirs[i] * (Balance.PLANET_RADIUS + 0.004))
				normals.append(_dirs[i])
				colors.append(Color(clampf(depths[i], 0.0, 1.0), 0, 0))
			faces.append(places[i])
	# Craters inland can still fill up with water, so a simple ball stays below.
	_ball(Balance.PLANET_RADIUS - 0.002, MeshInstance3D.new(), mat)
	if verts.is_empty():
		return
	var node := MeshInstance3D.new()
	node.mesh = _surface(verts, normals, colors, PackedVector2Array(), faces)
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


static func _surface(verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, uvs: PackedVector2Array, faces: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	if not uvs.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = faces
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


# --- Rivers and roads ---

## A random point on the ground, exactly as it is drawn.
func random_spot() -> Vector3:
	var f := randi_range(0, _faces.size() / 3 - 1) * 3
	var a := randf()
	var b := randf()
	if a + b > 1.0:
		a = 1.0 - a
		b = 1.0 - b
	var from := _verts[_faces[f]]
	return from + (_verts[_faces[f + 1]] - from) * a + (_verts[_faces[f + 2]] - from) * b


## Height of the ground as it is drawn. Smoother than surface_radius(), which knows every bump.
func drawn_radius(dir: Vector3) -> float:
	var best := -1
	var closest := -1.0
	var cell := Vector3i((dir * CELLS).floor())
	for x in range(cell.x - 1, cell.x + 2):
		for y in range(cell.y - 1, cell.y + 2):
			for z in range(cell.z - 1, cell.z + 2):
				for i: int in _cells.get(Vector3i(x, y, z), []):
					var d := _dirs[i].dot(dir)
					if d > closest:
						closest = d
						best = i
	if best < 0:
		return surface_radius(dir)
	for f: int in _around[best]:
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3.ZERO, dir, _verts[_faces[f]], _verts[_faces[f + 1]], _verts[_faces[f + 2]])
		if hit != null:
			return (hit as Vector3).length()
	return _verts[best].length()


## Every river starts high up and always looks for the lowest way down.
func _find_rivers() -> void:
	var sources: Array[Vector3] = []
	for dir in _spread(260):
		var n := _land.get_noise_3dv(dir) - _sea
		if n > 0.17 and absf(dir.y) < 0.9:
			sources.append(dir)
	sources.sort_custom(func(a: Vector3, b: Vector3) -> bool: return _land.get_noise_3dv(a) > _land.get_noise_3dv(b))
	for start in sources:
		if _rivers.size() >= int(palette.rivers):
			return
		if near_river(start, 0.34):
			continue
		var course := _run_down(start)
		if course.size() >= 9:
			_rivers.append(course)


func _run_down(start: Vector3) -> PackedVector3Array:
	var course := PackedVector3Array([start])
	var at := start
	var way := Vector3.ZERO
	for step in 60:
		var side := at.cross(Vector3.RIGHT if absf(at.x) < 0.9 else Vector3.UP).normalized()
		var best := Vector3.ZERO
		var lowest := INF
		for i in 12:
			var to := side.rotated(at, TAU * i / 12.0)
			if way != Vector3.ZERO and to.dot(way) < 0.25:
				continue
			# Look ahead, and swing a little from side to side.
			var n := _land.get_noise_3dv((at + to * 0.11).normalized()) + 0.6 * _land.get_noise_3dv((at + to * 0.05).normalized())
			n += 0.035 * _wild.get_noise_3dv((at + to * 0.06) * 3.0)
			if n < lowest:
				lowest = n
				best = to
		way = best if way == Vector3.ZERO else (way * 0.55 + best).normalized()
		at = (at + way * 0.032).normalized()
		course.append(at)
		if _land.get_noise_3dv(at) - _sea < -0.012:
			return course
		if near_river(at, 0.03):
			return course
	return PackedVector3Array()


func near_river(dir: Vector3, reach: float) -> bool:
	var limit := cos(reach)
	for river in _rivers:
		for p in river:
			if p.dot(dir) > limit:
				return true
	return false


## `ends` has pairs of directions to connect, `pads` the ground under the buildings.
func set_roads(ends: Array[Array], pads: Array[Array]) -> void:
	if blind:
		return
	_pads = pads
	_roads.clear()
	for pair in ends:
		var from: Vector3 = pair[0]
		var to: Vector3 = pair[1]
		var steps := maxi(3, int(from.angle_to(to) / 0.035))
		var side := from.cross(to).normalized()
		var road := PackedVector3Array()
		var dry := true
		# A gentle curve looks better than a straight line.
		var bend := 0.16 * from.angle_to(to) * signf(_wild.get_noise_3dv(from + to))
		for i in steps + 1:
			var t := float(i) / steps
			var p := (from.slerp(to, t) + side * bend * sin(t * PI)).normalized()
			road.append(p)
			dry = dry and is_land(p)
		if dry:
			_roads.append(road)
	_dirty = true


func _draw_paths() -> void:
	if palette.rivers > 0:
		_river_mesh.mesh = _ribbons(_rivers, 0.009, 0.021)
	_road_mesh.mesh = _ribbons(_roads, 0.0105, 0.0105)


func _ribbons(lines: Array[PackedVector3Array], narrow: float, wide: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var faces := PackedInt32Array()
	for line in lines:
		var last := line.size() - 1
		var along := 0.0
		for i in last + 1:
			var p := line[i]
			var side := (line[mini(i + 1, last)] - line[maxi(i - 1, 0)]).cross(p).normalized()
			var half := lerpf(narrow, wide, float(i) / last)
			var clear := 0.0 if _broken(p) else 1.0
			if narrow != wide and i == 0:
				clear = 0.0
			for s: int in [-1, 0, 1]:
				var q := (p + side * half * s).normalized()
				verts.append(q * maxf(drawn_radius(q), Balance.PLANET_RADIUS + 0.004))
				normals.append(p)
				colors.append(Color(1, 1, 1, clear))
				uvs.append(Vector2(s, along))
			if i < last:
				var v := verts.size() - 3
				faces.append_array([v, v + 3, v + 1, v + 1, v + 3, v + 4, v + 1, v + 4, v + 2, v + 2, v + 4, v + 5])
				along += p.angle_to(line[i + 1]) * 4.0
	return null if verts.is_empty() else _surface(verts, normals, colors, uvs, faces)


## Under a building or blown away by a crater.
func _broken(dir: Vector3) -> bool:
	for pad in _pads:
		if dir.angle_to(pad[0]) < pad[1] * 0.8:
			return true
	for c: Array in craters:
		if dir.dot(c[0]) > cos(c[1] * 1.15):
			return true
	return false


func _add_rings() -> void:
	var colors: Array = palette.rings
	if colors.is_empty():
		return
	var mat := _shader(preload("res://shaders/rings.gdshader"))
	mat.set_shader_parameter("one", colors[0])
	mat.set_shader_parameter("two", colors[1])
	mat.set_shader_parameter("three", colors[-1])
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * 9.8
	var node := MeshInstance3D.new()
	node.mesh = sheet
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.rotation = Vector3(0.38, 0.0, 0.2)
	add_child(node)


## A few flocks that circle around the planet.
func _add_birds() -> void:
	if palette.birds.a <= 0.0:
		return
	var k := ModelKit.new()
	for side: int in [-1, 1]:
		k.tri(Vector3(0, 0, -0.012), Vector3(0, 0, 0.014), Vector3(0.042 * side, 0, 0.012), Color.WHITE, Vector3.DOWN)
	k.tri(Vector3(0, 0.002, -0.026), Vector3(0.005, 0, 0.02), Vector3(-0.005, 0, 0.02), Color.WHITE, Vector3.DOWN)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/bird.gdshader")
	mat.set_shader_parameter("tint", palette.birds)
	var bird := k.mesh()
	bird.surface_set_material(0, mat)
	for flock in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = bird
		mm.instance_count = 7
		for i in 7:
			# They fly in a V.
			var row := (i + 1) / 2
			var side := 1.0 if i % 2 == 0 else -1.0
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * randf_range(0.85, 1.15)),
				Vector3(row * 0.06 * side + randf_range(-0.01, 0.01), Balance.PLANET_RADIUS + 0.42 + 0.05 * flock + randf_range(-0.015, 0.015), row * 0.055)))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.basis = Basis(Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), randf() * TAU)
		add_child(node)
		_flocks.append(node)


func show_life(on: bool) -> void:
	for flock in _flocks:
		flock.visible = on


func _add_moon(color: Color, size: float) -> void:
	var moon := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size * 2.0
	ball.radial_segments = 24
	ball.rings = 12
	var mat := _shader(preload("res://shaders/moon.gdshader"))
	mat.set_shader_parameter("tint", color)
	moon.mesh = ball
	moon.material_override = mat
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(moon)
	_moons.append(moon)
