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
var _time := randf() * 100.0
var _upload_wait := 0.0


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
	add_child(_ground)
	_upload()
	_add_sea_and_sky()


func _process(delta: float) -> void:
	_clouds.rotate_y(delta * 0.006)
	_time += delta
	for i in _moons.size():
		var a := _time * (0.09 - 0.03 * i) + i * 2.4
		_moons[i].position = Vector3(cos(a), 0.35 * sin(a * 1.0 + i), sin(a)) * (4.7 + 0.7 * i)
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
		for key: String in ["air", "vein", "veins", "plates"]:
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
	_ball(Balance.PLANET_RADIUS + 0.004, MeshInstance3D.new(), sea)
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
	for look: Array in palette.moons:
		_add_moon(look[0], look[1])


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


func _add_moon(color: Color, size: float) -> void:
	var moon := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size * 2.0
	ball.radial_segments = 24
	ball.rings = 12
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color.lightened(0.15)
	mat.albedo_texture = preload("res://textures/noise.png")
	mat.roughness = 1.0
	moon.mesh = ball
	moon.material_override = mat
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(moon)
	_moons.append(moon)
