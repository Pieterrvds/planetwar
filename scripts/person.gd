class_name Person
extends MeshInstance3D
## Someone who lives on a planet. Wanders around, or walks to a building and works on it.

const SIZE := 0.68

var dir: Vector3
## The building this person is walking to or working on.
var site: Building
var at_work := false

var _planet: Planet
var _poses: Array[ArrayMesh] = []
var _target: Vector3
var _speed := 1.0
var _pause := 0.0
var _panic := 0.0
var _heading := Vector3.ZERO
var _clock := randf() * 10.0
var _ground := 0.0
var _ground_timer := 0.0


func setup(planet: Planet, start: Vector3, poses: Array[ArrayMesh]) -> void:
	_planet = planet
	dir = start
	_target = start
	_poses = poses
	if not _poses.is_empty():
		mesh = _poses[1]
	_ground = planet.terrain.surface_radius(dir)
	_place(0.0)


func panic() -> void:
	_panic = 3.0
	_pause = 0.0


func tick(delta: float) -> void:
	_panic = maxf(0.0, _panic - delta)
	var goal := _target
	if site != null:
		# Stand beside the building, not inside it.
		goal = Planet.beside(site.dir, dir)
	var angle := dir.angle_to(goal)
	var moving := angle > 0.02
	at_work = site != null and not moving
	if moving:
		var speed := Balance.WALK_SPEED * _speed * (2.0 if site != null or _panic > 0.0 else 1.0)
		_heading = (goal - dir * goal.dot(dir)).normalized()
		dir = dir.slerp(goal, minf(1.0, speed * delta / Balance.PLANET_RADIUS / angle)).normalized()
	elif site != null:
		_heading = (site.dir - dir * site.dir.dot(dir)).normalized()
	else:
		_pause -= delta
		if _pause <= 0.0:
			_pause = randf_range(1.0, 5.0)
			_target = _next_stroll()
	if PlanetTerrain.blind or not visible:
		return
	_clock += delta
	_ground_timer -= delta
	if _ground_timer <= 0.0:
		_ground_timer = 0.2
		_ground = _planet.terrain.surface_radius(dir)
	var hop := 0.0
	if moving:
		hop = absf(sin(_clock * (15.0 if _panic > 0.0 else 8.0))) * 0.01
	elif at_work:
		hop = absf(sin(_clock * 9.0)) * 0.015
	_place(hop)
	if not _poses.is_empty():
		var step := 1
		if moving:
			step = [0, 1, 2, 1][int(_clock * (14.0 if _panic > 0.0 else 8.0)) % 4]
		elif at_work:
			step = 0 if int(_clock * 5.0) % 2 == 0 else 1
		if mesh != _poses[step]:
			mesh = _poses[step]


func _next_stroll() -> Vector3:
	return _planet.random_walk_target(dir)


func _place(hop: float) -> void:
	var height := lerpf(position.length(), maxf(_ground, Balance.PLANET_RADIUS) + hop, 0.35) if position != Vector3.ZERO else _ground
	position = dir * height
	var forward := _heading - dir * _heading.dot(dir)
	if forward.length_squared() > 0.1:
		forward = forward.normalized()
		basis = Basis(dir.cross(-forward), dir, -forward).orthonormalized().scaled(Vector3.ONE * SIZE)
	else:
		basis = Planet.upright(dir).scaled(Vector3.ONE * SIZE)
