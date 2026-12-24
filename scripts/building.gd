class_name Building
extends Node3D
## One building on a planet: its upgrades, its health and, for weapons and domes, its state.

const SIZE := 0.6

var kind: Balance.Kind
var slot: int
var dir: Vector3
var tiers: Array = [0, 0, 0]
var stats: Dictionary
var progress := 0.0
var health := 1.0  # share of max_hp
var toughness := 1.0  # planet-wide bonus
var ruined := false
var manned := true
## The player asked the handyman to come here first.
var wanted := false

var reload := 0.0
var field := 0.0  # strength left in a raised dome
var field_time := 0.0
var cooldown := 0.0

var _reality: int
var _body := Node3D.new()
var _base := MeshInstance3D.new()
var _turret: MeshInstance3D
var _dome: MeshInstance3D
var _rotor: MeshInstance3D
var _dome_hit := 0.0
var _recoil := 0.0
var _smoke: CPUParticles3D


func setup(new_kind: Balance.Kind, new_slot: int, new_dir: Vector3, reality: int) -> void:
	kind = new_kind
	slot = new_slot
	dir = new_dir
	_reality = reality
	scale = Vector3.ONE * SIZE
	add_child(_body)
	_body.add_child(_base)
	if Balance.is_weapon(kind):
		_turret = MeshInstance3D.new()
		_body.add_child(_turret)
	elif kind == Balance.Kind.WIND:
		_rotor = MeshInstance3D.new()
		_body.add_child(_rotor)
	_refresh_stats()
	_show_progress()


# --- State ---

func is_built() -> bool:
	return progress >= 1.0


func is_active() -> bool:
	return progress >= 1.0 and not ruined


func is_loaded() -> bool:
	return reload <= 0.0 and manned and is_active()


func dome_up() -> bool:
	return field > 0.0 and field_time > 0.0


func dome_angle() -> float:
	return Balance.DOME * float(stats.range)


func max_hp() -> float:
	return float(Balance.BUILDINGS[kind].hp) * float(stats.hp) * toughness * (1.0 + 0.35 * best_tier())


func best_tier() -> int:
	return maxi(tiers[0], maxi(tiers[1], tiers[2]))


func title() -> String:
	return Balance.BUILDINGS[kind].name


func upgrade(path: int) -> void:
	tiers[path] += 1
	_refresh_stats()
	_pop()


func work(amount: float) -> void:
	progress = minf(1.0, progress + amount / float(Balance.BUILDINGS[kind].time))
	_show_progress()


## Returns true when this blow turns the building into a ruin.
func damage(amount: float) -> bool:
	if ruined:
		return false
	health = maxf(0.0, health - amount / max_hp())
	if health <= 0.0:
		ruined = true
		wanted = false
		field = 0.0
		_refresh_look()
		return true
	return false


func heal(amount: float) -> void:
	health = minf(1.0, health + amount / max_hp())
	if health >= 1.0:
		wanted = false


## A paid-for ruin becomes a building site again. It keeps its upgrades.
func start_rebuild() -> void:
	ruined = false
	health = 1.0
	progress = 0.3
	_refresh_look()
	_show_progress()


func fired(reload_time: float) -> void:
	reload = reload_time
	_recoil = 1.0


func raise_dome() -> void:
	field = stats.strength
	field_time = stats.time
	cooldown = stats.time + stats.cooldown


## The dome soaks up damage. Returns what it could not stop.
func absorb(amount: float) -> float:
	_dome_hit = 1.0
	var soaked := minf(field, amount)
	field -= soaked
	return amount - soaked


func tick(delta: float) -> void:
	reload = maxf(0.0, reload - delta)
	cooldown = maxf(0.0, cooldown - delta)
	field_time = maxf(0.0, field_time - delta)


# --- Looks ---

func _process(delta: float) -> void:
	if _recoil > 0.0:
		_recoil = maxf(0.0, _recoil - delta * 4.0)
		_turret.position = _turret.basis.z * 0.06 * _recoil
	if kind == Balance.Kind.SHIELD:
		_show_dome(delta)
	if _rotor and is_active():
		_rotor.rotate_z(delta * 2.4)


## Turns the barrel towards a point given in the planet's own space.
func aim_at(local_target: Vector3) -> void:
	if _turret == null or ruined:
		return
	var t := basis.inverse() * (local_target - position)
	if Vector2(t.x, t.z).length() > 0.05:
		_turret.rotation.y = lerp_angle(_turret.rotation.y, atan2(-t.x, -t.z), 0.1)


func _refresh_stats() -> void:
	stats = Upgrades.stats(kind, tiers)
	_refresh_look()


func _refresh_look() -> void:
	if PlanetTerrain.blind:
		return
	_base.mesh = Models.building(kind, tiers, _reality)
	_base.material_override = ModelKit.ruin_material() if ruined else null
	if _turret:
		_turret.mesh = Models.turret(kind, tiers, _reality)
		_turret.material_override = _base.material_override
	if _rotor:
		_rotor.mesh = Models.rotor(tiers, _reality)
		_rotor.position = Vector3(0, Models.wind_height(tiers) + 0.03, 0.08)
		_rotor.material_override = _base.material_override
	_body.rotation = Vector3(0.12, 0.0, 0.1) if ruined else Vector3.ZERO
	_body.scale = Vector3(1.0, 0.6, 1.0) if ruined else Vector3.ONE
	if ruined and _smoke == null:
		_smoke = Effects.smoke()
		add_child(_smoke)
		_smoke.emitting = true
	elif not ruined and _smoke != null:
		_smoke.queue_free()
		_smoke = null


func _show_progress() -> void:
	if PlanetTerrain.blind:
		return
	if is_built():
		_pop()
	else:
		_body.scale = Vector3(1.0, 0.08 + 0.85 * progress, 1.0)


func _pop() -> void:
	if PlanetTerrain.blind or not is_inside_tree() or not is_built():
		return
	_body.scale = Vector3.ONE * 1.15
	create_tween().tween_property(_body, "scale", Vector3.ONE, 0.4) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show_dome(delta: float) -> void:
	var up := dome_up()
	if _dome == null:
		if not up:
			return
		_dome = MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radial_segments = 40
		ball.rings = 20
		ball.radius = 1.0
		ball.height = 2.0
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/dome.gdshader")
		mat.set_shader_parameter("tint", Reality.ALL[_reality].accent)
		_dome.mesh = ball
		_dome.material_override = mat
		_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dome.scale = Vector3.ONE * 0.01
		add_child(_dome)
	var full := 2.0 * sin(dome_angle() * 0.5) * Balance.PLANET_RADIUS / SIZE
	var size := lerpf(_dome.scale.x, full if up else 0.0, minf(1.0, delta * 7.0))
	_dome.visible = size > 0.05
	_dome.scale = Vector3.ONE * maxf(size, 0.01)
	_dome_hit = maxf(0.0, _dome_hit - delta * 3.0)
	_dome.material_override.set_shader_parameter("hit", _dome_hit)


# --- Saving ---

func to_save() -> Dictionary:
	return {"kind": kind, "slot": slot, "tiers": tiers, "progress": progress, "health": health, "ruined": ruined,
		"wanted": wanted, "reload": reload, "field": field, "field_time": field_time, "cooldown": cooldown}


func from_save(d: Dictionary) -> void:
	tiers = d.tiers.map(func(t: float) -> int: return int(t))
	progress = d.progress
	health = d.health
	ruined = d.ruined
	wanted = d.wanted
	reload = d.reload
	field = d.field
	field_time = d.field_time
	cooldown = d.cooldown
	_refresh_stats()
	if not ruined:
		_show_progress()
