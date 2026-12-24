class_name Shot
extends Node3D
## A shell, beam or flung asteroid on its way to another planet.

var source: Planet
var target: Planet
var target_dir: Vector3
## damage, crater, pierce, raze, drain, flight, beam
var info: Dictionary
var reflected := false
## A guided missile follows this ship.
var chase: Building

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
	var body := MeshInstance3D.new()
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if info.has("rock"):
		body.mesh = info.rock
		add_child(body)
	var size: float = 0.035 + Balance.crater_size(info.damage, info.crater) * 0.55
	var color: Color = source.palette.laser if info.beam else source.palette.shot
	if not info.has("rock"):
		var ball := SphereMesh.new()
		ball.radial_segments = 8
		ball.rings = 4
		ball.radius = size * (0.7 if info.beam else 1.0)
		ball.height = ball.radius * (14.0 if info.beam else 2.0)
		body.mesh = ball
		body.rotation.x = PI / 2
		body.material_override = ModelKit.light_material(color.lightened(0.45), 1.6)
		add_child(body)
	# A tapering tail behind it.
	var tail := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.radial_segments = 6
	cone.rings = 0
	cone.top_radius = size * 0.8
	cone.bottom_radius = 0.0
	cone.height = 2.6 if info.beam else 1.5
	tail.mesh = cone
	tail.rotation.x = -PI / 2
	tail.position.z = cone.height * 0.5
	tail.material_override = ModelKit.light_material(Color(color, 0.45), 1.2)
	tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tail)


## Moves the shot. Returns true when it lands.
func tick(delta: float) -> bool:
	_time += delta / _duration
	if _time >= 1.0:
		return true
	if is_instance_valid(chase) and not chase.ruined:
		target_dir = target_dir.slerp(chase.dir, minf(1.0, delta * 1.6)).normalized()
	if PlanetTerrain.blind:
		return false
	# Follow the target spot, so a turning planet is still hit in the right place.
	var end := target.to_global(target_dir * Balance.PLANET_RADIUS)
	var end_up := (target.global_basis * target_dir).normalized()
	var p := _start.bezier_interpolate(_start + _start_up * _bend, end + end_up * _bend * 1.3, end, _time)
	# Never fly through the planet we came from, or through the one we are heading to.
	p = _keep_outside(p, source.global_position, 0.8 * smoothstep(0.0, 0.12, _time))
	p = _keep_outside(p, target.global_position, 0.8 * (1.0 - smoothstep(0.85, 1.0, _time)))
	var move := p - position
	position = p
	if move.length_squared() > 0.000001:
		var up := Vector3.UP if absf(move.normalized().y) < 0.98 else Vector3.RIGHT
		basis = Basis.looking_at(move, up)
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
