class_name Effects
extends RefCounted
## Explosions, smoke and flying rocks.

const MAX_AT_ONCE := 10

static var _busy := 0


static func smoke() -> CPUParticles3D:
	var p := _particles(Color(0.13, 0.125, 0.12, 0.7), 0.22, 9, 2.6)
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.4
	p.position = Vector3(0, 0.15, 0)
	return p


static func explosion(parent: Node3D, at: Vector3, up: Vector3, size: float) -> void:
	if PlanetTerrain.blind or _busy >= MAX_AT_ONCE:
		return
	# A flash, fire, sparks and smoke that lingers.
	for look: Array in [[Color(1.0, 0.82, 0.5), 3, 0.2, 0.62, 0.28, true], [Color(1.0, 0.42, 0.1), 11, 1.5, 0.36, 0.75, true],
			[Color(1.0, 0.75, 0.35), 14, 4.2, 0.045, 0.8, true], [Color(0.17, 0.155, 0.145, 0.75), 8, 0.9, 0.46, 1.7, false]]:
		var p := _particles(look[0], look[3] * size, look[1], look[4], look[5])
		p.one_shot = true
		p.explosiveness = 0.96
		p.direction = up
		p.spread = 65.0
		p.initial_velocity_min = look[2] * size * 0.3
		p.initial_velocity_max = look[2] * size
		p.damping_min = 1.5 * size
		p.damping_max = 2.5 * size
		parent.add_child(p)
		p.global_position = at
		p.emitting = true
		p.finished.connect(p.queue_free)
	_busy += 1
	parent.get_tree().create_timer(0.7).timeout.connect(func() -> void: _busy -= 1)


## The planet bursts into tumbling chunks.
static func shatter(parent: Node3D, planet: Planet) -> void:
	if PlanetTerrain.blind:
		return
	var rng := RandomNumberGenerator.new()
	var center := planet.global_position
	var p := planet.palette
	var colors: Array[Color] = [p.rock, p.scorch, p.low, p.rock, p.scorch, p.wild]
	var glowing := ModelKit.light_material(Color(1.0, 0.35, 0.08), 1.6)
	for i in 46:
		var chunk := MeshInstance3D.new()
		var size := rng.randf_range(0.2, 1.0)
		chunk.mesh = ModelKit.new().rock(size, colors[i % colors.size()], rng).mesh()
		if i % 4 == 0:
			chunk.material_override = glowing
		parent.add_child(chunk)
		var dir := Planet.random_dir()
		chunk.global_position = center + dir * rng.randf_range(0.4, 2.7)
		var move := chunk.create_tween().set_parallel()
		move.tween_property(chunk, "global_position", center + dir * rng.randf_range(4.0, 11.0), 11.0) \
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		move.tween_property(chunk, "rotation", Planet.random_dir() * 8.0, 14.0) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		move.tween_property(chunk, "scale", Vector3.ONE * 0.01, 5.0).set_delay(15.0)
		move.chain().tween_callback(chunk.queue_free)
	_busy = 0
	for i in 6:
		explosion(parent, center + Planet.random_dir() * 2.2, Planet.random_dir(), 3.4)


static var _looks := {}

static func _soft(fire: bool) -> StandardMaterial3D:
	if not _looks.has(fire):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if fire else BaseMaterial3D.BLEND_MODE_MIX
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = preload("res://textures/puff.png")
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_looks[fire] = m
	return _looks[fire]


static func _particles(color: Color, size: float, amount: int, life: float, fire := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * size * 2.0
	puff.material = _soft(fire)
	p.mesh = puff
	p.amount = amount
	p.lifetime = life
	p.gravity = Vector3.ZERO
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.angle_max = 360.0
	p.scale_amount_min = 0.55
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(0.3, 0.8))
	grow.add_point(Vector2(1, 1))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, color)
	fade.set_color(1, Color(color.darkened(0.7) if fire else color, 0.0))
	fade.add_point(0.35, Color(color, color.a * 0.85))
	p.color_ramp = fade
	return p
