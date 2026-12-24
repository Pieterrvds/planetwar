class_name Person
extends MeshInstance3D
## Someone who lives on a planet. Wanders around, or walks to a site and builds.

const SIZE := 1.3

var dir: Vector3
var site: Building
var at_work := false

var _planet: Planet
var _target: Vector3
var _pause := 0.0
var _panic := 0.0
var _heading := Vector3.ZERO
var _clock := randf() * 10.0
var _ground := 0.0
var _ground_goal := 0.0
var _ground_timer := 0.0


func setup(planet: Planet, start: Vector3, look: ArrayMesh) -> void:
	_planet = planet
	dir = start
	_target = start
	mesh = look
	scale = Vector3.ONE * SIZE
	_ground = planet.terrain.surface_radius(dir)
	_ground_goal = _ground
	_place(Vector3.ZERO)


func panic() -> void:
	_panic = 2.5
	_pause = 0.0


func tick(delta: float) -> void:
	_clock += delta
	_panic = maxf(0.0, _panic - delta)
	var goal := _target
	if site != null:
		# Stand beside the building, not inside it.
		goal = _planet.beside(site.dir, dir)
	var angle := dir.angle_to(goal)
	var moving := angle > 0.03
	at_work = site != null and not moving
	var heading := Vector3.ZERO
	if moving:
		var speed := Balance.WALK_SPEED * (2.0 if site != null or _panic > 0.0 else 1.0)
		heading = (goal - dir * goal.dot(dir)).normalized()
		dir = dir.slerp(goal, minf(1.0, speed * delta / Balance.PLANET_RADIUS / angle)).normalized()
	elif site != null:
		heading = (site.dir - dir * site.dir.dot(dir)).normalized()
	else:
		_pause -= delta
		if _pause <= 0.0:
			_pause = randf_range(0.5, 3.0)
			_target = _planet.random_walk_target(dir)
	_ground_timer -= delta
	if _ground_timer <= 0.0:
		_ground_timer = 0.15
		_ground_goal = _planet.terrain.surface_radius(dir)
	_ground = lerpf(_ground, _ground_goal, minf(1.0, delta * 10.0))
	_place(heading)
	var hop := 0.0
	if moving:
		hop = absf(sin(_clock * (16.0 if _panic > 0.0 else 9.0))) * 0.05
	elif at_work:
		hop = absf(sin(_clock * 12.0)) * 0.09
	position = dir * (_ground + hop)


func _place(heading: Vector3) -> void:
	position = dir * _ground
	if heading.length_squared() > 0.5:
		_heading = heading
	# While standing still, keep looking the way we walked.
	heading = _heading - dir * _heading.dot(dir)
	if heading.length_squared() > 0.1:
		heading = heading.normalized()
		basis = Basis(dir.cross(-heading), dir, -heading).orthonormalized().scaled(Vector3.ONE * SIZE)
	else:
		basis = Planet.upright(dir).scaled(Vector3.ONE * SIZE)
