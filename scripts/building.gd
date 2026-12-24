class_name Building
extends Node3D
## A house, solar panel or cannon. It starts as a building site.

var kind: Balance.Kind
var slot: int
var dir: Vector3
var progress := 0.0
var hp := Balance.BUILDING_HP
var reload := 0.0
var turret: MeshInstance3D
var _body := Node3D.new()
var _recoil := 0.0


func setup(new_kind: Balance.Kind, new_slot: int, new_dir: Vector3, palette: Dictionary) -> void:
	kind = new_kind
	slot = new_slot
	dir = new_dir
	add_child(_body)
	var base := MeshInstance3D.new()
	base.mesh = Models.building(kind, palette)
	_body.add_child(base)
	if kind == Balance.Kind.CANNON:
		turret = MeshInstance3D.new()
		turret.mesh = Models.cannon_turret(palette)
		_body.add_child(turret)
	_show_progress()


func is_built() -> bool:
	return progress >= 1.0


func is_loaded() -> bool:
	return kind == Balance.Kind.CANNON and is_built() and reload <= 0.0


func work(amount: float) -> void:
	progress = minf(1.0, progress + amount / float(Balance.BUILDINGS[kind].time))
	_show_progress()


func fired() -> void:
	reload = Balance.RELOAD_TIME
	_recoil = 1.0


## Turns the barrel towards a point given in the planet's own space.
func aim_at(local_target: Vector3) -> void:
	if turret == null:
		return
	var t := basis.inverse() * (local_target - position)
	if Vector2(t.x, t.z).length() > 0.05:
		turret.rotation.y = atan2(-t.x, -t.z)


func damage() -> void:
	hp -= 1
	# Damaged buildings lean over.
	_body.rotation = Vector3(0.16, 0.0, 0.2)


func tick(delta: float) -> void:
	reload = maxf(0.0, reload - delta)
	if _recoil > 0.0:
		_recoil = maxf(0.0, _recoil - delta * 3.0)
		_body.scale = Vector3(1.0 + 0.2 * _recoil, 1.0 - 0.3 * _recoil, 1.0 + 0.2 * _recoil)


func _show_progress() -> void:
	if is_built():
		_body.scale = Vector3.ONE
		var pop := create_tween() if is_inside_tree() else null
		if pop:
			_body.scale = Vector3.ONE * 1.3
			pop.tween_property(_body, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_body.scale = Vector3(1.0, 0.12 + 0.8 * progress, 1.0)
