class_name Effects
extends RefCounted
## Explosions, smoke and flying rocks.


static func trail(color: Color) -> CPUParticles3D:
	var p := _particles(color, 0.11, 26, 0.55)
	p.local_coords = false
	p.initial_velocity_max = 0.2
	return p


static func explosion(parent: Node3D, at: Vector3, up: Vector3, size: float) -> void:
	for look: Array in [[Color("ffd34d"), 14, 3.2], [Color("ff7a2f"), 12, 2.2], [Color("6b5d66"), 10, 1.4]]:
		var p := _particles(look[0], 0.17 * size, look[1], 0.8)
		p.one_shot = true
		p.explosiveness = 0.95
		p.direction = up
		p.spread = 70.0
		p.initial_velocity_min = look[2] * size * 0.4
		p.initial_velocity_max = look[2] * size
		p.damping_min = 1.5
		p.damping_max = 2.5
		parent.add_child(p)
		p.global_position = at
		p.emitting = true
		p.finished.connect(p.queue_free)


static func muzzle(parent: Node3D, at: Vector3, up: Vector3) -> void:
	explosion(parent, at, up, 0.5)


## The planet bursts into tumbling chunks.
static func shatter(parent: Node3D, planet: Planet) -> void:
	var rng := RandomNumberGenerator.new()
	var center := planet.global_position
	var colors := [planet.palette.grass, planet.palette.hill, planet.palette.scorch, planet.palette.water, planet.palette.sand]
	for i in 34:
		var chunk := MeshInstance3D.new()
		chunk.mesh = LowPoly.new().rock(rng.randf_range(0.35, 1.1), colors[i % colors.size()], rng).mesh()
		parent.add_child(chunk)
		var dir := Planet.random_dir()
		chunk.global_position = center + dir * rng.randf_range(0.6, 2.6)
		var move := chunk.create_tween().set_parallel()
		move.tween_property(chunk, "global_position", center + dir * rng.randf_range(4.0, 9.0), 7.0) \
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		move.tween_property(chunk, "rotation", Planet.random_dir() * 7.0, 9.0) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for i in 5:
		explosion(parent, center + Planet.random_dir() * 2.0, Planet.random_dir(), 3.0)


static func _particles(color: Color, size: float, amount: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * size
	cube.material = LowPoly.glow_material(color)
	p.mesh = cube
	p.amount = amount
	p.lifetime = life
	p.gravity = Vector3.ZERO
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.angle_max = 180.0
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	p.scale_amount_curve = shrink
	return p
