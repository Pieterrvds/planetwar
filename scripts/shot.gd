class_name Shot
extends Node3D
## A cannonball flying in an arc from one planet to the other.

signal landed(shot: Shot)

var target: Planet
var target_dir: Vector3

var _source: Planet
var _start: Vector3
var _start_up: Vector3
var _time := 0.0


func setup(from: Planet, cannon: Building, to: Planet, color: Color) -> void:
	_source = from
	target = to
	target_dir = to.pick_target()
	_start_up = (from.global_basis * cannon.dir).normalized()
	_start = cannon.to_global(Vector3(0, 0.7, 0))
	var ball := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = 0.24
	shape.height = 0.48
	shape.radial_segments = 10
	shape.rings = 5
	ball.mesh = shape
	ball.material_override = LowPoly.glow_material(color.lightened(0.35))
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)
	position = _start
	var trail := Effects.trail(color)
	add_child(trail)
	trail.emitting = true


func tick(delta: float) -> void:
	_time += delta / Balance.SHOT_FLIGHT_TIME
	if _time >= 1.0:
		landed.emit(self)
		return
	# Follow the target spot, so a turning planet is still hit in the right place.
	var end := target.to_global(target_dir * Balance.PLANET_RADIUS)
	var end_up := (target.global_basis * target_dir).normalized()
	var t := _time * _time * (3.0 - 2.0 * _time)
	var p := _start.bezier_interpolate(_start + _start_up * 5.0, end + end_up * 7.0, end, t)
	# Never fly through the planet we came from, or through the one we are heading to.
	p = _keep_outside(p, _source.global_position, 0.7 * smoothstep(0.0, 0.12, _time))
	p = _keep_outside(p, target.global_position, 0.7 * (1.0 - smoothstep(0.85, 1.0, _time)))
	position = p


func _keep_outside(p: Vector3, center: Vector3, margin: float) -> Vector3:
	var away := p - center
	var least := Balance.PLANET_RADIUS + margin
	return center + away.normalized() * least if away.length() < least else p
