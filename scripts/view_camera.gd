class_name ViewCamera
extends Camera3D
## Flies between a planet up close, the map from far away and the breach.

enum View { PLANET, MAP, CINEMA }

const NEAR := 4.6
const FAR := 16.0
const START := 11.8
## How far the camera leans over when you are close, so you see buildings from the side.
const LEAN := 0.88

var view := View.PLANET
var focus: Planet
var zoom := START
var map_turn := Vector2(0.0, 0.9)
var map_zoom := 1.0
var cinema_at := Vector3.ZERO
var shake := 0.0
## Moves the planet up on screen when a sheet covers the lower part.
var lift := 0.0

var _lift := 0.0
var _clock := 0.0
var _speed := 7.0


func snap_to(planets: Array[Planet]) -> void:
	_fit_screen()
	transform = _goal(planets)


func tick(delta: float, planets: Array[Planet]) -> void:
	_clock += delta
	_fit_screen()
	_lift = lerpf(_lift, lift, minf(1.0, delta * 8.0))
	_speed = lerpf(_speed, 2.2 if view == View.CINEMA else 6.5, minf(1.0, delta * 2.0))
	transform = transform.interpolate_with(_goal(planets), 1.0 - exp(-delta * _speed))
	var s := shake * shake
	h_offset = sin(_clock * 47.0) * s * 0.3
	v_offset = cos(_clock * 39.0) * s * 0.3
	shake = maxf(0.0, shake - delta * 1.3)


func _goal(planets: Array[Planet]) -> Transform3D:
	match view:
		View.MAP:
			return _map_goal(planets)
		View.CINEMA:
			var at := cinema_at + Vector3(-1.5, -2.2, 27.0)
			return Transform3D(Basis.looking_at(cinema_at - at), at)
	# A little above the planet, which leaves room for the enemies in the sky.
	var center := focus.global_position if focus else Vector3.ZERO
	var up := zoom * (0.075 - 0.21 * _lift)
	var lean := LEAN * smoothstep(START - 1.5, NEAR, zoom)
	var away := zoom - Balance.PLANET_RADIUS
	var from := Vector3(0, -sin(lean) * away + up * cos(lean), Balance.PLANET_RADIUS + cos(lean) * away)
	return Transform3D(Basis(Vector3.RIGHT, lean), center + from)


## A phone keeps its width, a computer screen its height, so a whole planet always fits.
func _fit_screen() -> void:
	var screen := get_viewport().get_visible_rect().size
	var wide := screen.x * 16.0 > screen.y * 9.0
	keep_aspect = KEEP_HEIGHT if wide else KEEP_WIDTH
	fov = 60.0 if wide else 36.0


## How far the planet turns for every pixel your finger moves. The ground stays almost under your finger, at every zoom.
func turn_per_pixel() -> float:
	if view == View.MAP:
		return 0.003
	var screen := get_viewport().get_visible_rect().size
	var across := screen.y if keep_aspect == KEEP_HEIGHT else screen.x
	var exact := (zoom - Balance.PLANET_RADIUS) * 2.0 * tan(deg_to_rad(fov * 0.5)) / across / Balance.PLANET_RADIUS
	return maxf(0.0009, exact * 1.3)


func _map_goal(planets: Array[Planet]) -> Transform3D:
	var seen: Array[Vector3] = []
	for p in planets:
		if p.in_play():
			seen.append(p.global_position)
	var middle := Vector3.ZERO
	for at in seen:
		middle += at / seen.size()
	var turn := Basis(Vector3.UP, map_turn.x) * Basis(Vector3.RIGHT, -map_turn.y)
	# Step back until every planet fits between the bars at the top and bottom.
	var screen := get_viewport().get_visible_rect().size
	var half := tan(deg_to_rad(fov * 0.5))
	var wide := keep_aspect == KEEP_HEIGHT
	var kx := (half * screen.x / screen.y if wide else half) * 0.9
	var ky := (half if wide else half * screen.y / screen.x) * 0.63
	var back := 14.0
	for at in seen:
		var local := turn.inverse() * (at - middle)
		back = maxf(back, local.z + (absf(local.x) + 3.4) / kx)
		back = maxf(back, local.z + (absf(local.y) + 3.4) / ky)
	return Transform3D(turn, middle + turn * Vector3(0, -back * 0.025, back * map_zoom))
