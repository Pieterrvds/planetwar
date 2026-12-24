class_name Person
extends MeshInstance3D
## Someone who lives on a planet. Wanders around, or walks to a building and works on it.

const SIZE := 0.68

var dir: Vector3
## The building this person is walking to or working on.
var site: Building
var at_work := false
var role := Models.Role.CIVILIAN

var _planet: Planet
## How much this person walks, works and panics right now. The shader moves the arms and legs.
var _act := Vector4.ZERO
var _size := SIZE
## Gives the mesh, fine or simple. Made the first time it is needed.
var _looks: Callable
var _fine := false

static var _next_make := 0
var _target: Vector3
var _speed := 1.0
var _pause := 0.0
var _panic := 0.0
var _heading := Vector3.ZERO
var _clock := randf() * 10.0
var _ground := 0.0
var _ground_timer := 0.0


func setup(planet: Planet, start: Vector3, looks: Callable, size := 1.0) -> void:
	_planet = planet
	dir = start
	_target = start
	_size = SIZE * size
	_act.x = _clock
	_looks = looks
	if looks.is_valid():
		mesh = looks.call(false)
	shadow(planet.has_people_shadows())
	_ground = planet.terrain.surface_radius(dir)
	_place(0.0)


func shadow(on: bool) -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func panic() -> void:
	_panic = 3.0
	_pause = 0.0


func tick(delta: float) -> void:
	_panic = maxf(0.0, _panic - delta)
	var goal := _target
	if site != null:
		# Stand beside the building, not inside it.
		goal = Planet.beside(site.dir, dir, site.room() + 0.02)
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
	if _fine != _planet.people_fine and _looks.is_valid() and Engine.get_process_frames() >= _next_make:
		# Making a mesh takes a moment, so only one person at a time gets a new one.
		_fine = not _fine
		_next_make = Engine.get_process_frames() + 2
		mesh = _looks.call(_fine)
	_place(absf(sin(_clock * 14.0)) * 0.012 if _panic > 0.0 else 0.0)
	_move(delta, moving)


## Steps follow the speed, so feet do not slide over the ground.
func _move(delta: float, moving: bool) -> void:
	var pace := 0.0
	if moving:
		pace = 21.0 if _panic > 0.0 else (15.0 if site != null else 9.5)
	elif at_work:
		pace = 8.0
	_act.x = fmod(_act.x + pace * delta, TAU * 100.0)
	_act.y = move_toward(_act.y, 1.0 if moving else 0.0, delta * 5.0)
	_act.z = move_toward(_act.z, 1.0 if at_work else 0.0, delta * 4.0)
	_act.w = move_toward(_act.w, 1.0 if _panic > 0.0 else 0.0, delta * 7.0)
	set_instance_shader_parameter("act", _act)


func _next_stroll() -> Vector3:
	return _planet.random_walk_target(dir)


func _place(hop: float) -> void:
	var height := lerpf(position.length(), maxf(_ground, Balance.PLANET_RADIUS) + hop, 0.35) if position != Vector3.ZERO else _ground
	position = dir * height
	var forward := _heading - dir * _heading.dot(dir)
	if forward.length_squared() > 0.1:
		forward = forward.normalized()
		basis = Basis(dir.cross(-forward), dir, -forward).orthonormalized().scaled(Vector3.ONE * _size)
	else:
		basis = Planet.upright(dir).scaled(Vector3.ONE * _size)
