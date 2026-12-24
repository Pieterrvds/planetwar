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


## The smoke behind a rocket.
static func trail(color: Color, wide: float, fire := false) -> CPUParticles3D:
	var p := _particles(color, wide, 22, 1.5, fire)
	p.local_coords = false
	p.direction = Vector3.BACK
	p.spread = 12.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.35
	return p


static func _burst(parent: Node3D, at: Vector3, up: Vector3, p: CPUParticles3D, fastest: float, spread: float, slowdown: float) -> void:
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = up
	p.spread = spread
	p.initial_velocity_min = fastest * 0.35
	p.initial_velocity_max = fastest
	p.damping_min = slowdown * 0.6
	p.damping_max = slowdown
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


static func _room() -> bool:
	return not PlanetTerrain.blind and _busy < MAX_AT_ONCE


static func _take(parent: Node3D, seconds: float) -> void:
	_busy += 1
	parent.get_tree().create_timer(seconds).timeout.connect(func() -> void: _busy -= 1)


## Flash and a cloud of smoke when a rocket leaves.
static func launch(parent: Node3D, at: Vector3, up: Vector3, size: float) -> void:
	if not _room():
		return
	_burst(parent, at, up, _particles(Color(1.0, 0.8, 0.42), 0.3 * size, 4, 0.3, true), 0.8 * size, 30.0, 1.0)
	_burst(parent, at, up, _particles(Color(0.86, 0.85, 0.84, 0.6), 0.24 * size, 10, 1.5), 1.2 * size, 88.0, 2.4 * size)
	_take(parent, 0.35)


## A column of water where a shot hits the sea.
static func splash(parent: Node3D, at: Vector3, up: Vector3, size: float) -> void:
	if not _room():
		return
	_burst(parent, at, up, _particles(Color(0.93, 0.98, 1.0, 0.95), 0.13 * size, 16, 0.9), 2.6 * size, 14.0, 2.6 * size)
	_burst(parent, at, up, _particles(Color(0.72, 0.92, 1.0, 0.75), 0.2 * size, 12, 1.2), 1.0 * size, 85.0, 1.6 * size)
	ring(parent, at + up * 0.03, up, Color(0.85, 0.97, 1.0), 0.25 * size, 0.9)
	_take(parent, 0.4)


## The mushroom cloud of a nuclear missile. Turns along with the planet.
static func mushroom(planet: Node3D, at: Vector3, up: Vector3) -> void:
	if PlanetTerrain.blind:
		return
	for i in 3:
		ring(planet, at + up * (0.05 + 0.1 * i), up, [Color("fff6d8"), Color("ffb45a"), Color("ff7a3a")][i], 1.6 + 0.7 * i, 1.1 + 0.6 * i)
	# Fireball, stem and cap. The smoke stays white and grey-brown, so it reads against the dark sky.
	_burst(planet, at + up * 0.3, up, _particles(Color(1.0, 0.95, 0.75), 1.5, 4, 1.0, true), 0.5, 80.0, 1.0)
	_burst(planet, at, up, _particles(Color(1.0, 0.55, 0.16), 0.55, 26, 2.0, true), 2.2, 60.0, 1.8)
	for i in 9:
		var column := _particles(Color(0.86, 0.72, 0.6, 0.95).darkened(0.03 * (i % 3)), 0.34, 5, 5.0 + 0.1 * i)
		_burst(planet, at + up * 0.14 * i, up, column, 0.32, 40.0, 0.12)
	_burst(planet, at + up * 0.5, up, _particles(Color(1.0, 0.5, 0.15), 0.4, 14, 3.0, true), 0.9, 35.0, 0.5)
	# The cap spreads out sideways and keeps a glow underneath.
	var cap := _particles(Color(0.97, 0.88, 0.78, 1.0), 0.62, 32, 6.0)
	_burst(planet, at + up * 1.45, up, cap, 0.95, 105.0, 0.7)
	_burst(planet, at + up * 1.3, up, _particles(Color(1.0, 0.45, 0.12), 0.5, 14, 3.6, true), 0.8, 90.0, 0.6)
	var skirt := _particles(Color(0.75, 0.64, 0.53, 0.8), 0.4, 26, 4.0)
	_burst(planet, at + up * 0.08, up, skirt, 2.3, 89.0, 1.7)
	var embers := smoke()
	embers.position = Vector3.ZERO
	planet.add_child(embers)
	embers.global_position = at
	embers.direction = planet.global_basis.inverse() * up
	embers.scale = Vector3.ONE * 2.5
	embers.emitting = true
	planet.get_tree().create_timer(30.0).timeout.connect(embers.queue_free)


## A ring of light that grows and fades.
static func ring(parent: Node3D, at: Vector3, up: Vector3, color: Color, size: float, seconds: float) -> void:
	var m := MeshInstance3D.new()
	var shape := TorusMesh.new()
	shape.inner_radius = 0.88
	shape.outer_radius = 1.0
	shape.rings = 32
	shape.ring_segments = 4
	m.mesh = shape
	var look: StandardMaterial3D = ModelKit.light_material(color, 1.2).duplicate()
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = look
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	m.global_basis = Planet.upright(up).scaled(Vector3.ONE * size * 0.3)
	m.global_position = at
	var grow := m.create_tween().set_parallel()
	grow.tween_property(m, "scale", Vector3(1, 0.3, 1) * size, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	grow.tween_property(look, "albedo_color:a", 0.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	grow.chain().tween_callback(m.queue_free)


## An upgrade was bought: light in the colour of its path, more of it for the big ones.
static func upgraded(b: Building, path: int, tier: int) -> void:
	if PlanetTerrain.blind:
		return
	var parent: Node3D = b.get_parent()
	var up := (parent.global_basis * b.dir).normalized()
	var color: Color = Upgrades.COLORS[path]
	var size := 0.5 + 0.09 * tier
	for i in 1 + tier / 2:
		ring(parent, b.global_position + up * (0.04 + 0.12 * i), up, color, size + 0.16 * i, 0.7 + 0.18 * i)
	_burst(parent, b.global_position + up * 0.12, up, _particles(color.lightened(0.3), 0.035 + 0.006 * tier, 12 + 6 * tier, 0.9, true),
		1.5 + 0.35 * tier, 38.0, 1.6)
	if tier < 3:
		return
	# A beam of light into the sky.
	var beam := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = 0.16
	shape.bottom_radius = 0.24
	shape.height = 3.0
	shape.radial_segments = 14
	shape.cap_top = false
	shape.cap_bottom = false
	beam.mesh = shape
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.albedo_color = Color(color, 0.75)
	beam.material_override = look
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(beam)
	beam.global_basis = Planet.upright(up).scaled(Vector3(0.2, 1, 0.2))
	beam.global_position = b.global_position + up * 1.45
	var show := beam.create_tween()
	show.tween_property(beam, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	show.tween_property(look, "albedo_color:a", 0.0, 0.9)
	show.tween_callback(beam.queue_free)


## The planet bursts into tumbling chunks.
static func shatter(parent: Node3D, planet: Planet) -> void:
	if PlanetTerrain.blind:
		return
	var rng := RandomNumberGenerator.new()
	var center := planet.global_position
	var p := planet.palette
	var colors: Array[Color] = [p.rock, p.scorch, p.low, p.rock, p.scorch, p.wild]
	for i in 46:
		var chunk := MeshInstance3D.new()
		var size := rng.randf_range(0.2, 1.0)
		var hot := i % 4 == 0
		var color: Color = Color("ff6a1c") if hot else colors[i % colors.size()]
		chunk.mesh = ModelKit.new().look(0.0, 0.55 if hot else 0.0).rock(size, color, rng).mesh()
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
