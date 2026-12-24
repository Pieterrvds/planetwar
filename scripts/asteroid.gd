class_name Asteroid
extends Node3D
## Drifts past your planet. Tap it for ore, or fling it at the enemy.

const FLIGHT := 22.0

var gone := false
var rock: ArrayMesh
var _from: Vector3
var _to: Vector3
var _time := 0.0
var _spin := Planet.random_dir()


func setup(side: float) -> void:
	_from = Vector3(15.0 * side, randf_range(4.2, 6.4), randf_range(-6.0, -3.0))
	_to = Vector3(-15.0 * side, randf_range(4.2, 6.4), randf_range(-6.0, -3.0))
	position = _from
	if PlanetTerrain.blind:
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	rock = ModelKit.new().look(0.4).rock(0.42, Color("6b5f56"), rng).mesh()
	var body := MeshInstance3D.new()
	body.mesh = rock
	add_child(body)


func tick(delta: float) -> void:
	_time += delta / FLIGHT
	position = _from.lerp(_to, _time)
	rotate(_spin, delta * 0.7)
	if _time >= 1.0:
		gone = true
