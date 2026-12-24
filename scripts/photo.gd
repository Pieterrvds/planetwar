class_name Photo
extends SubViewport
## A tiny studio that takes a picture of the real 3D model of a building, for buttons and cards.

var _model := MeshInstance3D.new()
var _part := MeshInstance3D.new()
var _spinner := MeshInstance3D.new()
var _camera := Camera3D.new()
var _shown := ""


func _init(pixels := Vector2i(224, 176)) -> void:
	size = pixels
	own_world_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_model)
	_model.add_child(_part)
	_model.add_child(_spinner)
	_model.rotation.y = deg_to_rad(28)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 40, 0)
	sun.light_energy = 1.7
	add_child(sun)
	_camera.fov = 26
	add_child(_camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.83, 1.0)
	env.ambient_light_energy = 0.7
	_camera.environment = env


## Takes a new picture, but only when something changed.
func shoot(kind: Balance.Kind, tiers: Array, reality := 0) -> void:
	var key := "%d %s %d" % [kind, tiers, reality]
	if key == _shown:
		return
	_shown = key
	_model.mesh = BuildingModels.base(kind, tiers, reality)
	var box := _model.mesh.get_aabb()
	_part.mesh = null
	if Balance.is_weapon(kind):
		_part.mesh = WeaponModels.turret(kind, tiers, reality)
		_part.position = WeaponModels.gun_spot(tiers) if kind == Balance.Kind.SHIP else Vector3.ZERO
		_part.rotation.y = 0.0 if kind == Balance.Kind.SHIP else deg_to_rad(-70)
		box = box.merge(_part.transform * _part.mesh.get_aabb())
	_model.rotation.y = deg_to_rad(-52 if kind == Balance.Kind.SHIP else 28)
	_spinner.mesh = BuildingModels.spinner(kind, tiers, reality)
	if _spinner.mesh:
		_spinner.position = BuildingModels.spinner_spot(kind, tiers)
		_spinner.rotation = Vector3(0, 0, 0.4 if kind == Balance.Kind.WIND else 0.0)
		box = box.merge(_spinner.transform * _spinner.mesh.get_aabb())
	# Step back until all of it fits.
	var middle := Vector3(0, box.get_center().y - 0.03, 0)
	var reach := maxf(box.size.y * 1.05, Vector2(box.size.x, box.size.z).length() * 0.72)
	var away := maxf(1.9, reach * 0.5 / tan(deg_to_rad(_camera.fov * 0.5)) * 1.18)
	_camera.position = middle + Vector3(0, 0.5, 0.86).normalized() * away
	_camera.basis = Basis.looking_at(middle - _camera.position)
	render_target_update_mode = SubViewport.UPDATE_ONCE
