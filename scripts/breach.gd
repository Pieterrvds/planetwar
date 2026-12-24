class_name Breach
extends Node3D
## The tear in reality through which an enemy planet bursts into our space.

signal finished

const BURST := 6.0
const END := 10.5

var planet: Planet
var time := 0.0
var shake := 0.0

var _tear := MeshInstance3D.new()
var _ring := MeshInstance3D.new()
var _light := OmniLight3D.new()
var _look: ShaderMaterial
var _goal: Vector3
var _burst := false


func setup(new_planet: Planet) -> void:
	planet = new_planet
	_goal = planet.position
	position = _goal
	var quad := QuadMesh.new()
	quad.size = Vector2(17, 24)
	_look = ShaderMaterial.new()
	_look.shader = preload("res://shaders/rift.gdshader")
	_look.set_shader_parameter("noise", preload("res://textures/noise.png"))
	_look.set_shader_parameter("tint", planet.palette.accent)
	_tear.mesh = quad
	_tear.material_override = _look
	_tear.position.z = -3.6
	_tear.rotation.z = -0.22
	add_child(_tear)
	var wave := QuadMesh.new()
	wave.size = Vector2(2, 2)
	_ring.mesh = wave
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 256
	soft.height = 256
	var band := Gradient.new()
	band.offsets = [0.0, 0.6, 0.93, 0.99]
	band.colors = [Color.BLACK, Color(0.02, 0.03, 0.06), Color(0.6, 0.75, 1.0), Color.BLACK]
	soft.gradient = band
	var glow := ModelKit.light_material(Color.WHITE, 1.0).duplicate() as StandardMaterial3D
	glow.albedo_texture = soft
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring.material_override = glow
	_ring.rotation = Vector3(-0.5, 0.25, 0)
	_ring.hide()
	add_child(_ring)
	_light.light_color = Color(0.6, 0.75, 1.0)
	_light.omni_range = 60.0
	_light.light_energy = 0.0
	_light.position.z = 3.0
	add_child(_light)
	planet.set_detail(true)


func _process(delta: float) -> void:
	time += delta
	var grow := smoothstep(0.3, 3.6, time) * (1.0 - smoothstep(8.6, END, time))
	var open := 0.06 * smoothstep(1.2, 3.3, time) + 0.94 * pow(smoothstep(3.4, 5.9, time), 1.4)
	open *= 1.0 - smoothstep(7.0, 9.8, time)
	_look.set_shader_parameter("grow", grow)
	_look.set_shader_parameter("open", open)
	_look.set_shader_parameter("flash", maxf(0.0, 1.0 - absf(time - BURST) * 1.6))
	_light.light_energy = open * 3.0 + maxf(0.0, 1.0 - absf(time - BURST)) * 8.0
	shake = 0.12 * smoothstep(0.0, 3.0, time) + 0.35 * smoothstep(3.4, 5.9, time)
	if time > BURST:
		shake = maxf(0.0, 1.0 - (time - BURST) * 0.55)
	_move_planet()
	if time >= BURST and not _burst:
		_burst = true
		_ring.show()
		for i in 7:
			var dir := Planet.random_dir()
			Effects.explosion(get_parent(), _goal + Vector3(dir.x, dir.y, 0.4).normalized() * 3.4, dir, 2.6)
	if _burst:
		var age := (time - BURST) / 2.2
		_ring.scale = Vector3.ONE * (3.0 + 15.0 * (1.0 - pow(1.0 - minf(age, 1.0), 3.0)))
		_ring.material_override.albedo_color.a = maxf(0.0, 0.8 * (1.0 - age))
	if time >= END:
		planet.position = _goal
		planet.basis = planet.basis.orthonormalized()
		finished.emit()
		queue_free()


func _move_planet() -> void:
	# First a speck, deep in the tunnel. Then it comes at us, faster and faster.
	if time < 3.7:
		planet.hide()
		return
	planet.show()
	var size := 0.03 + 0.37 * pow(smoothstep(3.7, BURST, time), 3.0)
	var out := Vector3.ZERO
	if time >= BURST:
		var age := minf(1.0, (time - BURST) / 1.5)
		var rush := 1.0 - pow(1.0 - age, 3.0)
		size = lerpf(0.4, 1.0, rush)
		out = Vector3(0, -0.5, 3.2) * sin(age * PI) * (1.0 - age)
	planet.position = _goal + out
	planet.basis = (planet.basis.orthonormalized() * Basis(Vector3.UP, 0.012)).scaled(Vector3.ONE * size)
