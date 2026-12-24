class_name Raid
extends Node3D
## A troopship with soldiers: the flight, the fight on the ground and the way back.

enum Phase { OUT, GROUND, BACK }
enum Job { SABOTAGE, STEAL }

## Raid tells War what happened: "landed", "job", "leaving", "home", "shot_down" or "lost".
signal news(what: String)
signal rifle(at: Vector3)

const NEAR_SHIP := 0.05

var home: Planet
var foe: Planet
var pad: Building
var job := Job.SABOTAGE
var goal: Building
var landing := Vector3.UP
## Soldiers who are still alive, aboard or on the ground.
var crew := 0
var phase := Phase.OUT
## Share of the flight that is done.
var time := 0.0
var duration := 60.0
var max_hp := 1.0
var hp := 1.0
var flares := 0.0
var punch := 1.0
var armour := 1.0
var carry := 1.0
## 0 to 1: how far the charges are set or the bags are filled.
var charge := 0.0
var done := false
var clock := 0.0
## Ore that every surviving soldier carries.
var per_man := 0.0
var over := false
var troops: Array[Trooper] = []

var _start := Vector3.UP
var _body: Node3D
var _flame: MeshInstance3D
var _trail: CPUParticles3D
var _leftovers := 0.0


func setup(from: Planet, to: Planet, new_pad: Building, new_job: Job, soldiers: int, where: Vector3, building: Building, seconds: float) -> void:
	home = from
	foe = to
	pad = new_pad
	job = new_job
	crew = soldiers
	landing = where
	goal = building
	var s := pad.stats
	duration = seconds * float(s.flight)
	max_hp = Balance.RAID.hull * float(s.hull)
	hp = max_hp
	flares = s.flares
	punch = s.punch
	armour = s.vest
	carry = s.carry
	_start = pad.dir
	_add_looks()


# --- What everybody can ask ---

func flying() -> bool:
	return not over and phase != Phase.GROUND


## Close enough to its target to be hit from there?
func in_range() -> bool:
	return flying() and (time >= 1.0 - Balance.RAID.range.x if phase == Phase.OUT else time <= Balance.RAID.range.y)


## Seconds until the enemy can shoot at it, 0 when it is in range, -1 when it got away.
func seconds_to_range() -> float:
	if in_range():
		return 0.0
	return (1.0 - Balance.RAID.range.x - time) * duration if phase == Phase.OUT else -1.0


func seconds_left() -> float:
	return (1.0 - time) * duration


func defenders() -> int:
	return troops.filter(func(t: Trooper) -> bool: return not t.raider and t.fit()).size()


func on_ground() -> int:
	return troops.filter(func(t: Trooper) -> bool: return t.raider and t.fit()).size()


func loot() -> int:
	return roundi(per_man * crew)


# --- The flight ---

func tick(delta: float) -> void:
	if over:
		return
	if not home.alive():
		_end("lost")
		return
	match phase:
		Phase.GROUND:
			_fight(delta)
		_:
			if phase == Phase.OUT and not foe.in_play():
				_turn_back()
			time += delta / duration
			if time >= 1.0:
				if phase == Phase.OUT:
					_land()
				else:
					_arrive_home()
	if over:
		return
	if phase != Phase.GROUND and not troops.is_empty():
		# The defenders stay a little longer.
		_leftovers -= delta
		for t in troops:
			t.show_as(delta, false, false)
		if _leftovers <= 0.0:
			_clear_troops()
	_fly(delta)


## A shot hits the ship. Heavy shells do more, but no single one brings it down.
func take_hit(damage: float) -> void:
	if not flying():
		return
	hp -= pow(maxf(damage, 1.0) / 11.0, 0.35)
	if hp <= 0.0:
		if phase == Phase.BACK:
			# The stolen ore falls back on the planet it came from.
			foe.ore += loot()
		_lose(crew)
		_end("shot_down")


func _lose(dead: int) -> void:
	dead = mini(dead, crew)
	crew -= dead
	home.fallen += dead
	home.set_away(crew)


## The target is gone, so the ship returns the way it came.
func _turn_back() -> void:
	phase = Phase.BACK
	time = clampf(1.0 - time, 0.0, 0.99)


func _arrive_home() -> void:
	home.ore += loot()
	home.set_away(0)
	if is_instance_valid(pad) and pad in home.buildings and pad.is_active():
		pad.craft = Balance.RAID.refuel
	_end("home")


func _end(how: String) -> void:
	over = true
	home.set_away(0)
	_clear_troops()
	news.emit(how)


# --- On the ground ---

func _land() -> void:
	phase = Phase.GROUND
	time = 0.0
	clock = 0.0
	# The more damage on the way, the fewer soldiers get out.
	_lose(crew - maxi(1, ceili(crew * (0.4 + 0.6 * hp / max_hp))))
	for i in crew:
		_add_trooper(true, Planet.beside(landing, Planet.random_dir(), 0.045 + 0.012 * (i % 3)))
	for spot in foe.guards(landing):
		_add_trooper(false, spot)
	foe.raids_seen += 1
	for p in foe.people:
		if p.dir.angle_to(landing) < 0.5:
			p.panic()
	news.emit("landed")


func _add_trooper(raider: bool, at: Vector3, health := -1.0) -> Trooper:
	var t := Trooper.new()
	t.raider = raider
	t.visible = foe.has_detail()
	foe.add_child(t)
	var own := home if raider else foe
	t.setup(foe, at, own.trooper_looks(troops.size()))
	t.strength = punch if raider else foe.guard_strength()
	t.hp = Trooper.HP * (armour if raider else 1.0) if health < 0.0 else health
	troops.append(t)
	return t


func _fight(delta: float) -> void:
	clock += delta
	if not foe.in_play():
		# Everybody runs for the ship before the planet falls apart.
		_leave()
		return
	if clock > Balance.RAID.patience:
		done = true
	if not done and not _goal_is_good():
		goal = foe.nearest_building(landing)
		charge = 0.0
		done = goal == null
	var workers := 0
	var detail := foe.has_detail()
	for t in troops:
		if t.visible != detail:
			t.visible = detail
		if not t.fit():
			if not t.aboard:
				t.show_as(delta, false, false)
			continue
		var walking := false
		var working := false
		t.look_around(delta, troops, Balance.RAID.sight if t.raider else 4.0)
		var close := is_instance_valid(t.enemy) and t.enemy.dir.angle_to(t.dir) < Balance.RAID.sight * (1.0 if t.raider else 0.85)
		t.fired = false
		if close and not (t.raider and done):
			if t.shoot(delta):
				_fell(t.enemy)
		elif not t.raider:
			walking = is_instance_valid(t.enemy) and not t.walk(delta, t.enemy.dir)
		elif done:
			walking = true
			if t.dir.angle_to(landing) < NEAR_SHIP or t.walk(delta, landing, Trooper.PACE * 1.5):
				t.aboard = true
				t.hide()
		else:
			walking = not t.walk(delta, Planet.beside(goal.dir, t.dir, goal.room() + 0.02))
			if not walking:
				working = true
				workers += 1
		if t.fired:
			rifle.emit(t.global_position if t.visible else foe.global_position)
		t.show_as(delta, walking, working)
	if workers > 0:
		charge += workers * delta / float(Balance.RAID.work)
		if charge >= 1.0 and not done:
			_finish_job()
	if crew <= 0:
		_end("lost")
	elif done and on_ground() == 0:
		_leave()


func _goal_is_good() -> bool:
	return is_instance_valid(goal) and goal in foe.buildings and goal.is_active() and not goal.is_ship()


func _fell(t: Trooper) -> void:
	if t.raider:
		_lose(1)
	else:
		foe.fallen += 1
		foe.recount()


func _finish_job() -> void:
	done = true
	if job == Job.SABOTAGE:
		foe.sabotage(goal)
	else:
		per_man = foe.rob(crew * haul(home, foe, carry)) / maxf(1.0, crew)
	news.emit("job")


## Ore that one soldier can carry. Grows with what both planets earn, so it always matters.
static func haul(from: Planet, to: Planet, bags: float) -> float:
	return (Balance.RAID.haul * from.price + Balance.RAID.haul_seconds * to.ore_rate()) * bags


func _leave() -> void:
	phase = Phase.BACK
	time = 0.0
	_leftovers = 3.0
	news.emit("leaving")


func _clear_troops() -> void:
	for t in troops:
		if is_instance_valid(t):
			t.queue_free()
	troops.clear()


# --- Looks ---

func _add_looks() -> void:
	if PlanetTerrain.blind:
		return
	_body = Node3D.new()
	add_child(_body)
	var hull := MeshInstance3D.new()
	hull.mesh = RaidModels.ship(pad.tiers, home.reality)
	hull.scale = Vector3.ONE * pad.size_now()
	_body.add_child(hull)
	_flame = MeshInstance3D.new()
	_flame.mesh = RaidModels.flame()
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hull.add_child(_flame)
	_trail = Effects.trail(Color(0.92, 0.94, 0.98, 0.6), 0.26)
	_trail.amount = 40
	_trail.lifetime = 2.6
	add_child(_trail)
	_fly(0.0)


## Along a wide curve, nose first. It turns around to land on its engines.
func _fly(delta: float) -> void:
	if PlanetTerrain.blind:
		return
	var u := 1.0
	if phase != Phase.GROUND:
		u = lerpf(time, smoothstep(0.0, 1.0, time), 0.75)
		if phase == Phase.BACK:
			u = 1.0 - u
	var up0 := (home.global_basis * _start).normalized()
	var up1 := (foe.global_basis * landing).normalized()
	var a := home.global_position + up0 * (home.terrain.surface_radius(_start) + 0.02)
	var b := foe.global_position + up1 * maxf(foe.terrain.surface_radius(landing), Balance.PLANET_RADIUS)
	var curve := func(x: float) -> Vector3:
		var p := a.bezier_interpolate(a + up0 * 4.5, b + up1 * 6.0, b, x)
		p = _keep_outside(p, home.global_position, 0.9 * smoothstep(0.0, 0.12, x))
		return _keep_outside(p, foe.global_position, 0.9 * (1.0 - smoothstep(0.88, 1.0, x)))
	position = curve.call(u)
	var ahead: Vector3 = curve.call(minf(1.0, u + 0.01)) - curve.call(maxf(0.0, u - 0.01))
	if phase == Phase.BACK:
		ahead = -ahead
	var nose := ahead.normalized() if ahead.length_squared() > 0.000001 else up1
	# Upright close to the ground.
	nose = _lean(nose, up0, 1.0 - smoothstep(0.02, 0.14, u)) if u < 0.5 else _lean(nose, up1, smoothstep(0.84, 0.95, u))
	var now := _body.global_basis.get_rotation_quaternion()
	var want := Quaternion((now * Vector3.UP).normalized(), _lean((now * Vector3.UP).normalized(), nose, 1.0 if delta == 0.0 else 1.0 - exp(-delta * 5.0))) * now
	_body.global_basis = Basis(want.normalized())
	var burning := phase != Phase.GROUND
	_flame.visible = burning
	_flame.scale = Vector3(1, randf_range(0.8, 1.2), 1)
	_trail.emitting = burning
	_trail.global_position = _body.global_position - (_body.global_basis * Vector3.UP) * 0.05


## Turns one direction towards another, also when they are exactly opposite.
static func _lean(from: Vector3, to: Vector3, share: float) -> Vector3:
	var axis := from.cross(to)
	if axis.length_squared() < 0.0001:
		axis = from.cross(Vector3.RIGHT if absf(from.x) < 0.9 else Vector3.UP)
	return from.rotated(axis.normalized(), from.angle_to(to) * share).normalized()


func _keep_outside(p: Vector3, center: Vector3, margin: float) -> Vector3:
	var away := p - center
	var least := Balance.PLANET_RADIUS + margin
	return center + away.normalized() * least if away.length() < least else p


# --- Saving ---

func to_save() -> Dictionary:
	return {"home": home.index, "foe": foe.index, "job": job, "crew": crew, "phase": phase, "time": time, "duration": duration,
		"hp": hp, "max_hp": max_hp, "flares": flares, "punch": punch, "armour": armour, "carry": carry, "charge": charge, "done": done,
		"clock": clock, "per_man": per_man, "landing": Shot.to_list(landing), "start": Shot.to_list(_start),
		"goal": foe.buildings.find(goal) if is_instance_valid(goal) else -1, "pad": home.buildings.find(pad) if is_instance_valid(pad) else -1,
		"troops": troops.filter(func(t: Trooper) -> bool: return t.hp > 0.0).map(func(t: Trooper) -> Array: return t.to_list())}


func from_save(d: Dictionary, planets: Array[Planet]) -> void:
	home = planets[int(d.home)]
	foe = planets[int(d.foe)]
	job = int(d.job) as Job
	phase = int(d.phase) as Phase
	for key: String in ["time", "duration", "hp", "max_hp", "flares", "punch", "armour", "carry", "charge", "done", "clock", "per_man"]:
		set(key, d[key])
	crew = int(d.crew)
	landing = Shot.to_vector(d.landing).normalized()
	_start = Shot.to_vector(d.start).normalized()
	goal = foe.buildings[int(d.goal)] if int(d.goal) >= 0 else null
	pad = home.buildings[int(d.pad)] if int(d.pad) >= 0 else null
	home.set_away(crew)
	if phase == Phase.GROUND:
		for t: Array in d.troops:
			var one := _add_trooper(int(t[0]) == 1, Vector3(t[1], t[2], t[3]).normalized(), float(t[4]))
			one.aboard = int(t[5]) == 1
	_add_looks()
