class_name Building
extends Node3D
## One building on a planet: its upgrades, its health and, for weapons and domes, its state.

const SIZE := 0.6
## Radius of the round base in the models.
const PAD := 0.5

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

## How far the nuclear missile in the silo is: -1 for none, 1 when it is ready.
var warhead := -1.0
## The same for the troopship on a Launch Pad.
var craft := -1.0

var reload := 0.0
var field := 0.0  # strength left in a raised dome
var field_time := 0.0
var cooldown := 0.0

## Where a ship is going. Always along the water.
var heading := Vector3.ZERO

var _course := 0.0
var _steer_wait := 0.0
var _reality: int
var _body := Node3D.new()
var _base := MeshInstance3D.new()
var _turret: MeshInstance3D
var _dome: MeshInstance3D
var _rotor: MeshInstance3D
var _gun := Vector3.ZERO
var _dome_hit := 0.0
var _dome_tier := -1
var _missile: MeshInstance3D
var _recoil := 0.0
var _smoke: CPUParticles3D


func setup(new_kind: Balance.Kind, new_slot: int, new_dir: Vector3, reality: int) -> void:
	kind = new_kind
	slot = new_slot
	dir = new_dir
	_reality = reality
	add_child(_body)
	_body.add_child(_base)
	if Balance.is_weapon(kind):
		_turret = MeshInstance3D.new()
		_body.add_child(_turret)
	_refresh_stats()
	_show_progress()


# --- State ---

func is_built() -> bool:
	return progress >= 1.0


func is_active() -> bool:
	return progress >= 1.0 and not ruined


func is_loaded() -> bool:
	return reload <= 0.0 and manned and is_active()


## Room for a nuclear missile?
func has_silo() -> bool:
	return kind == Balance.Kind.BASE and is_active() and tiers[Balance.NUKE.path] >= Balance.NUKE.tier


func has_missile() -> bool:
	return warhead >= 1.0 and is_active()


func has_craft() -> bool:
	return craft >= 1.0 and is_active()


func dome_up() -> bool:
	return field > 0.0 and field_time > 0.0


func dome_angle() -> float:
	return dome_size(stats)


## Radius of a dome as an angle on the planet.
static func dome_size(from: Dictionary) -> float:
	return minf(Balance.DOME_LIMIT, Balance.DOME * float(from.range))


func max_hp() -> float:
	return float(Balance.BUILDINGS[kind].hp) * float(stats.hp) * toughness * (1.0 + 0.35 * best_tier())


func size_now() -> float:
	return _size()


## Upgraded buildings are bigger.
func _size() -> float:
	if is_ship():
		return SIZE * (1.0 + 0.055 * best_tier())
	return room() / PAD * Balance.PLANET_RADIUS * (1.0 + 0.02 * best_tier())


## How far this building reaches from its middle, as an angle on the planet.
func room() -> float:
	return room_with(kind, tiers)


static func room_with(what: Balance.Kind, with: Array) -> float:
	return float(Balance.BUILDINGS[what].room) + float(Balance.GROWTH.get(what, 0.0)) * maxi(0, int(with[0]) - 2)


## The path that went furthest decides what the building looks like.
func main_path() -> int:
	return tiers.find(best_tier())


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
		warhead = -1.0
		craft = -1.0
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
	field = float(stats.strength) * float(Reality.ALL[_reality].domes)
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
	if warhead >= 0.0 and warhead < 1.0 and is_active():
		warhead = minf(1.0, warhead + delta / float(Balance.NUKE.time))
	if craft >= 0.0 and craft < 1.0 and is_active():
		craft = minf(1.0, craft + delta * float(stats.build) / float(Balance.RAID.time))


# --- Sailing ---

func is_ship() -> bool:
	return kind == Balance.Kind.SHIP


## Keeps to the water, away from other ships and from buildings on the coast.
func sail(delta: float, planet: Planet) -> void:
	if heading == Vector3.ZERO:
		heading = dir.cross(Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.UP).rotated(dir, randf() * TAU)
	_steer_wait -= delta
	if _steer_wait <= 0.0:
		_steer_wait = randf_range(0.3, 0.7)
		_course = _pick_course(planet)
	var turn := clampf(_course, -Balance.SHIP_TURN * delta, Balance.SHIP_TURN * delta)
	_course -= turn
	heading = (heading - dir * heading.dot(dir)).normalized().rotated(dir, turn)
	var next := (dir + heading * Balance.SHIP_SPEED * float(stats.speed) * delta).normalized()
	if planet.terrain.is_sea(next) and planet.terrain.is_sea((next + heading * 0.05).normalized()):
		dir = next
	_float_on(planet)


func _pick_course(planet: Planet) -> float:
	var wander := randf_range(-0.25, 0.25)
	for turn: float in [wander, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3]:
		var way := heading.rotated(dir, turn)
		var free := true
		for ahead: float in [0.07, 0.14, 0.22]:
			var spot := (dir + way * ahead).normalized()
			if not planet.terrain.is_sea(spot) or planet.buildings.any(func(b: Building) -> bool:
					return b != self and b.dir.angle_to(spot) < (0.13 if b.is_ship() else b.room() + 0.05)):
				free = false
				break
		if free:
			return turn
	return PI


func _float_on(planet: Planet) -> void:
	position = dir * Balance.PLANET_RADIUS
	if not PlanetTerrain.blind and planet.visible:
		basis = Basis(dir.cross(-heading), dir, -heading).orthonormalized().scaled(Vector3.ONE * _size())


# --- Looks ---

func _process(delta: float) -> void:
	if _recoil > 0.0:
		_recoil = maxf(0.0, _recoil - delta * 4.0)
		_turret.position = _gun + _turret.basis.z * 0.06 * _recoil
	if kind == Balance.Kind.SHIELD:
		_show_dome(delta)
	if kind == Balance.Kind.BASE:
		_show_missile()
	if kind == Balance.Kind.PAD:
		_show_craft()
	if _rotor and _rotor.visible and is_active():
		if kind == Balance.Kind.WIND:
			_rotor.rotate_z(delta * 2.4)
		elif not is_ship():
			_rotor.rotate_y(delta * 0.8)


## Turns the barrel towards a point given in the planet's own space.
func aim_at(local_target: Vector3) -> void:
	if _turret == null or ruined:
		return
	var t := basis.inverse() * (local_target - position)
	if Vector2(t.x, t.z).length() > 0.05:
		_turret.rotation.y = lerp_angle(_turret.rotation.y, atan2(-t.x, -t.z), 0.1)


func _refresh_stats() -> void:
	stats = Upgrades.stats(kind, tiers)
	basis = basis.orthonormalized().scaled(Vector3.ONE * _size())
	_refresh_look()


func _refresh_look() -> void:
	if PlanetTerrain.blind:
		return
	_base.mesh = BuildingModels.base(kind, tiers, _reality)
	_base.material_override = ModelKit.ruin_material() if ruined else null
	if _turret:
		_turret.mesh = WeaponModels.turret(kind, tiers, _reality)
		_gun = WeaponModels.gun_spot(tiers) if is_ship() else Vector3.ZERO
		_turret.position = _gun
		_turret.material_override = _base.material_override
	var spinner := WeaponModels.wake(tiers) if is_ship() else BuildingModels.spinner(kind, tiers, _reality)
	if spinner and _rotor == null:
		_rotor = MeshInstance3D.new()
		_body.add_child(_rotor)
	if _rotor:
		_rotor.mesh = spinner
		_rotor.position = Vector3.ZERO if is_ship() else BuildingModels.spinner_spot(kind, tiers)
		_rotor.material_override = _base.material_override
		_rotor.visible = kind == Balance.Kind.WIND or not ruined
	cast_shadows(get_parent() is not Planet or get_parent().has_detail())
	if is_ship():
		# A lost ship lies half under water with its bow up.
		_body.rotation = Vector3(0.42, 0.0, 0.3) if ruined else Vector3.ZERO
		_body.position.y = -0.1 if ruined else 0.0
	else:
		_body.rotation = Vector3(0.12, 0.0, 0.1) if ruined else Vector3.ZERO
		_body.scale = Vector3(1.0, 0.6, 1.0) if ruined else Vector3.ONE
	if ruined and _smoke == null:
		_smoke = Effects.smoke()
		add_child(_smoke)
		_smoke.emitting = true
	elif not ruined and _smoke != null:
		_smoke.queue_free()
		_smoke = null


func cast_shadows(on: bool) -> void:
	for part: MeshInstance3D in [_base, _turret, _rotor, _missile]:
		if part:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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


## The missile rises out of its silo while it is being built.
func _show_missile() -> void:
	if not has_silo():
		if _missile:
			_missile.hide()
		return
	if _missile == null:
		_missile = MeshInstance3D.new()
		_missile.mesh = WeaponModels.silo()
		_body.add_child(_missile)
		var rocket := MeshInstance3D.new()
		rocket.mesh = WeaponModels.nuke(false)
		_missile.add_child(rocket)
	_missile.show()
	var rocket: MeshInstance3D = _missile.get_child(0)
	rocket.visible = warhead >= 0.0
	rocket.position = Vector3(0, lerpf(-0.42, 0.4, clampf(warhead, 0.0, 1.0)), 0)
	_missile.position = WeaponModels.SILO_SPOT


## The troopship grows from its engines up to its nose.
func _show_craft() -> void:
	var look := "%s" % [tiers]
	if craft >= 0.0 and _missile == null:
		_missile = MeshInstance3D.new()
		_body.add_child(_missile)
	if _missile == null:
		return
	_missile.visible = craft >= 0.0 and not ruined
	if _missile.visible:
		if _missile.get_meta("look", "") != look:
			_missile.set_meta("look", look)
			_missile.mesh = RaidModels.ship(tiers, _reality)
		_missile.position = RaidModels.SPOT
		_missile.scale = Vector3.ONE * lerpf(0.55, 1.0, craft) * Vector3(1, lerpf(0.4, 1.0, craft), 1)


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
		_dome.mesh = ball
		_dome.material_override = mat
		_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dome.scale = Vector3.ONE * 0.01
		add_child(_dome)
	var full := 2.0 * sin(dome_angle() * 0.5) * Balance.PLANET_RADIUS / _size()
	var size := lerpf(_dome.scale.x, full if up else 0.0, minf(1.0, delta * 7.0))
	_dome.visible = size > 0.05
	_dome.scale = Vector3.ONE * maxf(size, 0.01)
	_dome_hit = maxf(0.0, _dome_hit - delta * 3.0)
	var look: ShaderMaterial = _dome.material_override
	look.set_shader_parameter("hit", _dome_hit)
	var tier := best_tier()
	if tier != _dome_tier:
		# Upgraded domes get the colour and the pattern of their path.
		_dome_tier = tier
		var accent: Color = Reality.ALL[_reality].accent
		look.set_shader_parameter("tint", accent.lerp(Upgrades.COLORS[main_path()], clampf(tier * 0.25, 0.0, 0.85)))
		look.set_shader_parameter("pattern", main_path() + 1 if tier > 0 else 0)
		look.set_shader_parameter("power", 1.0 + 0.16 * tier)


# --- Saving ---

func to_save() -> Dictionary:
	return {"at": [dir.x, dir.y, dir.z], "heading": [heading.x, heading.y, heading.z], "kind": kind, "slot": slot, "tiers": tiers, "progress": progress, "health": health, "ruined": ruined,
		"wanted": wanted, "reload": reload, "field": field, "field_time": field_time, "cooldown": cooldown, "warhead": warhead, "craft": craft}


func from_save(d: Dictionary) -> void:
	tiers = d.tiers.map(func(t: float) -> int: return int(t))
	progress = d.progress
	if d.has("heading"):
		heading = Vector3(d.heading[0], d.heading[1], d.heading[2])
	health = d.health
	ruined = d.ruined
	wanted = d.wanted
	reload = d.reload
	field = d.field
	field_time = d.field_time
	cooldown = d.cooldown
	warhead = d.get("warhead", -1.0)
	craft = d.get("craft", -1.0)
	_refresh_stats()
	if not ruined:
		_show_progress()
