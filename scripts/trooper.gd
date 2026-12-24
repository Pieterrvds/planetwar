class_name Trooper
extends Person
## A soldier on the ground during a raid: one who came with the ship, or one who defends the planet.
## Raid decides what everybody does, this only walks, shoots and falls.

const HP := 10.0
const DAMAGE := 3.0
const RELOAD := Vector2(0.8, 1.4)
const AIM := 0.6
const PACE := 0.11

var raider := false
var hp := HP
var strength := 1.0
var aboard := false
var enemy: Trooper
## Set for a moment after every shot, for the sound and the light.
var fired := false

var _reload := randf_range(0.2, 1.2)
var _look_wait := 0.0
var _fall := 0.0
var _light := 0.0
var _tracer: MeshInstance3D


func fit() -> bool:
	return hp > 0.0 and not aboard


## Finds the closest opponent in sight, a few times per second.
func look_around(delta: float, all: Array[Trooper], sight: float) -> void:
	_look_wait -= delta
	if _look_wait > 0.0 and is_instance_valid(enemy) and enemy.fit():
		return
	_look_wait = randf_range(0.25, 0.4)
	enemy = null
	var best := cos(sight)
	for t in all:
		if t.raider != raider and t.fit() and t.dir.dot(dir) > best:
			best = t.dir.dot(dir)
			enemy = t


## Returns true when this shot takes the opponent out.
func shoot(delta: float) -> bool:
	fired = false
	_heading = (enemy.dir - dir * enemy.dir.dot(dir)).normalized()
	_reload -= delta
	if _reload > 0.0:
		return false
	_reload = randf_range(RELOAD.x, RELOAD.y)
	fired = true
	_light = 0.09
	if randf() > AIM:
		return false
	enemy.hp -= DAMAGE * strength
	return enemy.hp <= 0.0


## Walks towards a spot. Returns true on arrival.
func walk(delta: float, goal: Vector3, pace := PACE) -> bool:
	var angle := dir.angle_to(goal)
	if angle < 0.012:
		return true
	_heading = (goal - dir * goal.dot(dir)).normalized()
	dir = dir.slerp(goal, minf(1.0, pace * delta / angle)).normalized()
	return false


## Only for the eye. `working` = setting the charges or filling the bags.
func show_as(delta: float, walking: bool, working: bool) -> void:
	if PlanetTerrain.blind or not visible:
		return
	_ground_timer -= delta
	if _ground_timer <= 0.0:
		_ground_timer = 0.2
		_ground = _planet.terrain.surface_radius(dir)
	if hp <= 0.0:
		_fall += delta
		_place(0.0)
		# Falls over and is gone a moment later.
		rotate_object_local(Vector3.RIGHT, minf(1.0, _fall * 3.0) * PI * 0.5)
		scale = Vector3.ONE * _size * clampf((2.4 - _fall) * 2.0, 0.01, 1.0)
		if _tracer:
			_tracer.hide()
		return
	_place(0.0)
	at_work = working
	site = null
	_act.x = fmod(_act.x + (15.0 if walking else (8.0 if working else 0.0)) * delta, TAU * 100.0)
	_act.y = move_toward(_act.y, 1.0 if walking else 0.0, delta * 5.0)
	_act.z = move_toward(_act.z, 1.0 if working else 0.0, delta * 4.0)
	set_instance_shader_parameter("act", _act)
	_show_tracer(delta)


func _show_tracer(delta: float) -> void:
	_light -= delta
	if _light <= 0.0 or not is_instance_valid(enemy):
		if _tracer:
			_tracer.hide()
		return
	if _tracer == null:
		_tracer = MeshInstance3D.new()
		var line := BoxMesh.new()
		line.size = Vector3(0.009, 0.009, 1.0)
		_tracer.mesh = line
		_tracer.material_override = ModelKit.light_material(Color("ffe08a") if raider else Color("9adfff"), 2.0)
		_tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_tracer.top_level = true
		add_child(_tracer)
	var up := (_planet.global_basis * dir).normalized()
	var from := global_position + up * 0.075
	var to := enemy.global_position + up * 0.075
	var long := from.distance_to(to)
	if long < 0.02:
		return
	# A short streak somewhere along the way.
	_tracer.show()
	_tracer.global_transform = Transform3D(Basis.looking_at(to - from, up).scaled_local(Vector3(1, 1, long * 0.45)),
		from.lerp(to, lerpf(0.78, 0.25, clampf(_light / 0.09, 0.0, 1.0))))


func to_list() -> Array:
	return [1 if raider else 0, dir.x, dir.y, dir.z, hp, 1 if aboard else 0]
