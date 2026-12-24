class_name Shot
extends Node3D
## A shell, beam or flung asteroid on its way to another planet.

var source: Planet
var target: Planet
var target_dir: Vector3
## damage, crater, pierce, raze, drain, flight, beam, look (kind, path and tier of the weapon)
var info: Dictionary
var reflected := false
## A guided missile follows this ship.
var chase: Building
## Shot at a troopship instead of a planet. A missed one flies on.
var ship: Raid
var at_ship := false
var missed := false
var _wide := Vector3.ZERO
## The whistle just before it lands was played.
var heard := false
## The view has turned towards the place where it lands.
var filmed := false

## Smoke is heavy work for a phone, so only this many rockets leave a trail at once.
const MAX_TRAILS := 14
static var _trails := 0

var _body := MeshInstance3D.new()
var _trail: CPUParticles3D
var _spin := 0.0

var _start: Vector3
var _start_up: Vector3
var _time := 0.0
var _duration := 3.0
var _bend := 5.0


func setup(from: Planet, to: Planet, landing: Vector3, start: Vector3, up: Vector3, details: Dictionary, duration: float) -> void:
	source = from
	target = to
	target_dir = landing
	info = details
	_start = start
	_start_up = up
	_duration = duration * info.flight
	_bend = 1.5 if info.beam else 5.0
	position = start
	if not PlanetTerrain.blind:
		_add_looks()


func _add_looks() -> void:
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_body)
	if info.has("rock"):
		_body.mesh = info.rock
		_add_trail(Color(1.0, 0.55, 0.2), 0.3, true)
		return
	if is_nuke():
		var stand := Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)
		var tube := MeshInstance3D.new()
		tube.mesh = WeaponModels.nuke(true)
		tube.transform = stand.scaled(Vector3.ONE * 1.25)
		_body.add_child(tube)
		_spin = 0.7
		_add_trail(Color(0.95, 0.93, 0.9, 0.7), 0.24)
		_trail.amount = 60
		_trail.lifetime = 4.0
		_trail.position.z = 0.75
		return
	var look: Array = info.get("look", [Balance.Kind.LASER if info.beam else Balance.Kind.CANNON, 0, 0])
	var kind := int(look[0])
	var path := int(look[1])
	var tier := int(look[2])
	_body.mesh = WeaponModels.shot(kind, path, tier, source.reality)
	if info.beam:
		return
	_spin = [1.2, 9.0, 2.5][path] if tier > 0 else 3.0
	# Heavy rockets leave a thick dark trail, fast ones a thin bright one, guided ones a blue one.
	var smoke: Color = [Color(0.42, 0.4, 0.4, 0.62), Color(1.0, 0.93, 0.8, 0.5), Color(0.62, 0.84, 1.0, 0.55)][path]
	if tier == 0:
		smoke = Color(0.88, 0.88, 0.9, 0.5)
	_add_trail(smoke, [0.13 + 0.035 * tier, 0.085, 0.1][path])


func _add_trail(color: Color, wide: float, fire := false) -> void:
	if _trails >= MAX_TRAILS and not is_nuke():
		return
	_trails += 1
	_trail = Effects.trail(color, wide, fire)
	_trail.tree_exited.connect(func() -> void: _trails -= 1)
	_trail.position.z = 0.35
	add_child(_trail)
	_trail.emitting = true


## Leaves the last smoke hanging in the air when the rocket itself is gone.
func let_go() -> void:
	if _trail == null or not is_inside_tree():
		return
	_trail.emitting = false
	_trail.reparent(get_parent())
	get_tree().create_timer(_trail.lifetime).timeout.connect(_trail.queue_free)
	_trail = null


func aim_at_ship(raid: Raid, miss: bool) -> void:
	ship = raid
	at_ship = true
	missed = miss
	_bend = 2.0
	if miss:
		_wide = Planet.random_dir() * randf_range(0.8, 1.6)


func is_nuke() -> bool:
	return info.has("nuke")


## Seconds until it lands.
func seconds_left() -> float:
	return (1.0 - _time) * _duration


## Moves the shot. Returns true when it lands.
func tick(delta: float) -> bool:
	_time += delta / _duration
	if _time >= 1.0 or (at_ship and (not is_instance_valid(ship) or not ship.flying())):
		return true
	if is_instance_valid(chase) and not chase.ruined:
		target_dir = target_dir.slerp(chase.dir, minf(1.0, delta * 1.6)).normalized()
	if PlanetTerrain.blind:
		return false
	# Follow the target spot, so a turning planet is still hit in the right place.
	var end := target.to_global(target_dir * Balance.PLANET_RADIUS)
	var end_up := (target.global_basis * target_dir).normalized()
	if at_ship:
		end = ship.global_position + _wide
		end_up = Vector3.ZERO
	# Rockets climb slowly at first and gain speed on the way.
	var along := _time if info.beam else lerpf(pow(_time, 1.7), _time, 0.35)
	var p := _start.bezier_interpolate(_start + _start_up * _bend, end + end_up * _bend * 1.3, end, along)
	# Never fly through the planet we came from, or through the one we are heading to.
	p = _keep_outside(p, source.global_position, 0.8 * smoothstep(0.0, 0.12, along))
	if not at_ship:
		p = _keep_outside(p, target.global_position, 0.8 * (1.0 - smoothstep(0.85, 1.0, along)))
	var move := p - position
	position = p
	if move.length_squared() > 0.000001:
		var up := Vector3.UP if absf(move.normalized().y) < 0.98 else Vector3.RIGHT
		basis = Basis.looking_at(move, up)
	_body.rotate_object_local(Vector3.BACK, _spin * delta)
	_body.scale = Vector3.ONE * (0.45 + 0.55 * smoothstep(0.0, 0.1, along))
	return false


func _keep_outside(p: Vector3, center: Vector3, margin: float) -> Vector3:
	var away := p - center
	var least := Balance.PLANET_RADIUS + margin
	return center + away.normalized() * least if away.length() < least else p


# --- Saving ---

func to_save() -> Dictionary:
	var plain := info.duplicate()
	plain.erase("rock")
	return {"source": source.index, "target": target.index, "landing": to_list(target_dir), "start": to_list(_start),
		"up": to_list(_start_up), "info": plain, "time": _time, "duration": _duration, "reflected": reflected,
		"chase": target.buildings.find(chase) if is_instance_valid(chase) else -1}


func from_save(d: Dictionary) -> void:
	_time = d.time
	_duration = d.duration
	reflected = d.reflected
	var i := int(d.get("chase", -1))
	if i >= 0 and i < target.buildings.size():
		chase = target.buildings[i]


static func to_list(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


static func to_vector(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
