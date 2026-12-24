class_name War
extends Node3D
## The match itself: a quiet start, the breach, planets drifting together, shots, asteroids, events and the end.
## Knows nothing about touch, camera or buttons.

signal message(text: String, tone: String)
signal shot_fired(from: Planet, weapon: Building)
signal shot_landed(shot: Shot, result: String)
signal nuke_launched(shot: Shot)
signal raid_news(raid: Raid, what: String)
signal raid_hit(raid: Raid)
signal planet_lost(planet: Planet)
signal event_started(kind: String)
## A planet is about to break through. The match waits until arrive() is called.
signal breach(planet: Planet)
signal finished(won: bool, collided: bool)

## Where the planets start and where they touch. Yours stays in the middle.
const START: Array[Vector3] = [Vector3.ZERO, Vector3(-6.5, 13.0, -32.0), Vector3(9.0, 19.0, -48.0)]
const TOUCH: Array[Vector3] = [Vector3.ZERO, Vector3(-3.5, 4.3, -3.4), Vector3(3.5, 4.5, -3.6)]

const EVENTS := {
	"storm": "Solar storm! Double energy",
	"shower": "Meteor shower! Tap the rocks for ore",
	"surge": "Rift surge! All weapons reload twice as fast",
}

var planets: Array[Planet] = []
var bots: Array[Bot] = []
var shots: Array[Shot] = []
var asteroids: Array[Asteroid] = []
var raids: Array[Raid] = []
var elapsed := 0.0
var length := 1
var difficulty := 1
var over := false
## Seconds to build before the first planet breaks through.
var peace := 0.0
var event := ""

var _asteroid_wait := 15.0
var _event_wait := 100.0
var _event_left := 0.0
var _shower_left := 0
var _phase := 0


func start(new_length: int, new_difficulty: int, seed_base: int, enemies: Array[int] = []) -> void:
	length = new_length
	difficulty = new_difficulty
	peace = Balance.LENGTHS[length].peace * 60.0
	var worlds: Array[int] = [0]
	worlds.append_array(enemies if enemies.size() == 2 else Reality.draw_enemies())
	for i in worlds.size():
		var p := _add_planet(i, seed_base + i * 77, worlds[i])
		p.max_hp = Balance.PLANET_HP * Balance.LENGTHS[length].hp
		p.hp = p.max_hp
		p.price = Balance.LENGTHS[length].price
		if i > 0:
			p.income = Balance.DIFFICULTIES[difficulty].income * Balance.LENGTHS[length].bots
		p.arrived = i == 0
		p.visible = p.arrived
		p.settle()
	# Show your first house from the side, near the top of the planet.
	planets[0].basis = Basis(Quaternion(planets[0].buildings[0].dir, Vector3(-0.18, 0.62, 0.76).normalized()))
	_after_setup()


func _add_planet(i: int, new_seed: int, reality: int) -> Planet:
	var p := Planet.new()
	add_child(p)
	var span: Dictionary = Balance.LENGTHS[length]
	p.vigour = span.hp * 60.0 / span.minutes
	p.setup(i, new_seed, reality)
	planets.append(p)
	p.died.connect(_on_planet_died.bind(p))
	return p


func _after_setup() -> void:
	var level: Dictionary = Balance.DIFFICULTIES[difficulty]
	for i in range(1, planets.size()):
		planets[i].most_buildings = level.buildings
		bots.append(Bot.new(planets[i], level.pause, level.focus, level.nukes, level.raids, level.watch))
		planets[i].visible = planets[i].in_play()
	_phase = Balance.phase(closeness())
	_move_planets()


func player() -> Planet:
	return planets[0]


func total_time() -> float:
	return Balance.LENGTHS[length].minutes * 60.0


func peace_time() -> float:
	return peace


## Seconds until the first planet breaks through, 0 once the war has begun.
func peace_left() -> float:
	return maxf(0.0, peace_time() - elapsed)


func time_left() -> float:
	return maxf(0.0, peace_time() + total_time() - elapsed)


## 0 when the war begins, 1 when the planets touch.
func closeness() -> float:
	return clampf((elapsed - peace_time()) / total_time(), 0.0, 1.0)


## For players who are ready before the time is up.
func end_peace() -> void:
	elapsed = maxf(elapsed, peace_time())


func _check_breach() -> void:
	for i in range(1, planets.size()):
		var due := peace_time() + total_time() * Balance.SECOND_BREACH * (i - 1)
		if not planets[i].arrived and elapsed >= due:
			breach.emit(planets[i])
			return


## Puts a planet in play after its breach.
func arrive(p: Planet) -> void:
	p.arrived = true
	p.show()


func step(delta: float) -> void:
	if over:
		return
	elapsed += delta
	_check_breach()
	_move_planets()
	for p in planets:
		p.tick(delta)
	for i in range(1, planets.size()):
		if planets[i].in_play():
			planets[i].rotate_object_local(Vector3.UP, delta * 0.02)
	_check_target(player())
	if player().auto_fire:
		_auto_fire(player())
	for b in bots:
		b.tick(delta, self)
	_auto_domes()
	_move_shots(delta)
	if over:
		return
	_tick_raids(delta)
	_tick_asteroids(delta)
	_tick_events(delta)
	var phase := Balance.phase(closeness())
	if phase != _phase:
		_phase = phase
		message.emit("The realities are %s" % String(Balance.PHASES[phase][1]).to_lower()
			if phase < 3 else "The end is near! Only the strongest planet will survive", "alarm")
	if time_left() <= 0.0 and not over:
		_collide()


func _move_planets() -> void:
	var t := pow(closeness(), 1.15)
	for i in planets.size():
		planets[i].position = START[i].lerp(TOUCH[i], t)


# --- Shooting ---

func _check_target(p: Planet) -> void:
	if p.target == null or not p.target.in_play():
		p.aim_for(Vector3.ZERO)
		p.target = null
		for other in planets:
			if other != p and other.in_play():
				p.target = other
				break
	p.follow_prey()


func _auto_fire(p: Planet) -> void:
	# Keep enough energy in hand to raise the domes.
	var reserve := 0.0
	for d in p.buildings:
		if d.kind == Balance.Kind.SHIELD and d.is_active():
			reserve += p.dome_energy(d)
	for w in p.loaded_weapons():
		if p.energy >= reserve + p.shot_energy(w):
			launch(p, w)


## Fires one weapon at the planet's target. Returns false when it could not.
func launch(from: Planet, weapon: Building) -> bool:
	_check_target(from)
	if from.target == null or not from.fire(weapon):
		return false
	var s := weapon.stats
	var beam := weapon.kind == Balance.Kind.LASER
	var t := closeness()
	var world := from.palette
	var fury := 1.0 + float(world.rage) * (1.0 - from.hp / from.max_hp)
	var details := {
		"look": [weapon.kind, weapon.main_path(), weapon.best_tier()],
		"damage": fury * float(world.beams if beam else world.shells) * s.damage * (1.0 + from.totals.damage_share) * lerpf(Balance.RANGE_DAMAGE.x, Balance.RANGE_DAMAGE.y, t),
		"crater": s.crater, "pierce": s.pierce, "raze": s.raze * world.burn, "drain": s.drain + world.poison, "flight": s.flight, "beam": beam,
	}
	var accuracy: float = (s.accuracy + from.totals.accuracy_share) * lerpf(Balance.RANGE_ACCURACY.x, Balance.RANGE_ACCURACY.y, t)
	var up := (from.global_basis * weapon.dir).normalized()
	if can_hit_ship(from):
		# Lasers and guided missiles seldom miss a ship, shells often do.
		var chance := (0.8 if beam else (0.75 if s.get("home", 0.0) > 0.0 else 0.45)) + 0.3 * float(from.totals.accuracy_share)
		for i in int(s.shots):
			var shot := _add_shot(from, from.guard.home, Vector3.UP, weapon.to_global(Vector3(0, 0.6, 0)), up, details,
				Balance.RAID.shot_time * (1.0 + 0.07 * i))
			shot.aim_at_ship(from.guard, randf() > chance * (1.0 - from.guard.flares))
		shot_fired.emit(from, weapon)
		return true
	for i in int(s.shots):
		var start := weapon.to_global(Vector3(randf_range(-0.06, 0.06), 0.6, randf_range(-0.06, 0.06)))
		var landing := from.target.landing_spot(from.aim, accuracy)
		var shot := _add_shot(from, from.target, landing, start, up, details,
			lerpf(Balance.FLIGHT_TIME.x, Balance.FLIGHT_TIME.y, t) * (1.0 + (0.09 if beam else 0.05) * i))
		if s.get("home", 0.0) > 0.0 and from.prey != null and landing.angle_to(from.prey.dir) < 0.2:
			shot.chase = from.prey
	shot_fired.emit(from, weapon)
	return true


## Fires a nuclear missile that is ready in one of the silos. It is slow, so everyone sees it coming.
func launch_nuke(from: Planet) -> bool:
	_check_target(from)
	var ready := from.ready_missiles()
	if from.target == null or ready.is_empty() or over:
		return false
	var silo := ready[0]
	silo.warhead = -1.0
	from.nukes_fired += 1
	var details := {"nuke": true, "damage": Balance.PLANET_HP * Balance.LENGTHS[length].hp * Balance.NUKE.share, "crater": 1.0,
		"pierce": Balance.NUKE.pierce, "raze": 1.0, "drain": 0.0, "flight": Balance.NUKE.flight, "beam": false}
	var shot := _add_shot(from, from.target, from.target.landing_spot(from.aim, 1.0), silo.to_global(WeaponModels.SILO_SPOT + Vector3(0, 0.5, 0)),
		(from.global_basis * silo.dir).normalized(), details, lerpf(Balance.FLIGHT_TIME.x, Balance.FLIGHT_TIME.y, closeness()))
	if from.prey != null:
		shot.chase = from.prey
	nuke_launched.emit(shot)
	return true


# --- Raids ---

func raid_from(p: Planet) -> Raid:
	for r in raids:
		if r.home == p and not r.over:
			return r
	return null


## The enemy troopship that matters most to this planet, or null.
func raid_on(p: Planet) -> Raid:
	var best: Raid = null
	for r in raids:
		if r.foe == p and not r.over and (best == null or (r.phase != Raid.Phase.BACK and r.seconds_left() < best.seconds_left())):
			best = r
	return best


func can_hit_ship(p: Planet) -> bool:
	return is_instance_valid(p.guard) and p.guard.foe == p and p.guard.in_range()


## Why this raid cannot leave, or "".
func raid_problem(from: Planet, to: Planet, crew: int) -> String:
	var pad := from.launch_pad()
	if pad == null:
		return "Build a Launch Pad first"
	if raid_from(from) != null:
		return "Your troopship is still out there"
	if not pad.has_craft():
		return "The troopship is not ready"
	if to == null or to == from or not to.in_play():
		return "There is nobody to raid"
	if from.soldiers() < Balance.RAID.fewest:
		return "Not enough soldiers"
	if crew < Balance.RAID.fewest or crew > from.raid_seats():
		return "Choose between %d and %d soldiers" % [Balance.RAID.fewest, from.raid_seats()]
	return ""


## Sends the troopship. Returns null when it cannot leave.
func send_raid(from: Planet, to: Planet, job: Raid.Job, crew: int, landing: Vector3, goal: Building) -> Raid:
	if over or goal == null or raid_problem(from, to, crew) != "" or to.landing_problem(landing, goal.dir) != "":
		return null
	var pad := from.launch_pad()
	var r := Raid.new()
	add_child(r)
	r.setup(from, to, pad, job, crew, landing, goal, lerpf(Balance.RAID.flight.x, Balance.RAID.flight.y, closeness()))
	pad.craft = -1.0
	from.raids_sent += 1
	from.set_away(crew)
	_follow(r)
	raid_news.emit(r, "left")
	return r


func _follow(r: Raid) -> void:
	raids.append(r)
	r.news.connect(func(what: String) -> void: raid_news.emit(r, what))


func _tick_raids(delta: float) -> void:
	for r: Raid in raids.duplicate():
		r.tick(delta)
		if over:
			return
		if r.over:
			raids.erase(r)
			for p in planets:
				if p.guard == r:
					p.guard = null
			r.queue_free()


## The nuclear missile that lands on a planet first, or null.
func nuke_on_its_way(to: Planet) -> Shot:
	var first: Shot = null
	for s in shots:
		if s.is_nuke() and s.target == to and (first == null or s.seconds_left() < first.seconds_left()):
			first = s
	return first


func _add_shot(from: Planet, to: Planet, landing: Vector3, start: Vector3, up: Vector3, details: Dictionary, time: float) -> Shot:
	var shot := Shot.new()
	add_child(shot)
	shot.setup(from, to, landing, start, up, details, time)
	shots.append(shot)
	return shot


func incoming(p: Planet) -> int:
	var n := 0
	for s in shots:
		if s.target == p and not s.at_ship:
			n += 1
	return n


func _auto_domes() -> void:
	for p in planets:
		var nuke := nuke_on_its_way(p)
		if p.alive() and (incoming(p) >= 2 if nuke == null else nuke.seconds_left() < 5.0):
			for d in p.ready_domes():
				if d.stats.auto > 0.0 and p.energy >= p.dome_energy(d):
					p.energy -= p.dome_energy(d)
					d.raise_dome()


func _move_shots(delta: float) -> void:
	for s: Shot in shots.duplicate():
		if not s.target.alive() and not s.at_ship:
			shots.erase(s)
			s.let_go()
			s.queue_free()
		elif s.tick(delta):
			shots.erase(s)
			s.let_go()
			_land(s)
			s.queue_free()
			if over:
				return


func _land(s: Shot) -> void:
	if s.at_ship:
		if not s.missed and is_instance_valid(s.ship) and s.ship.flying():
			raid_hit.emit(s.ship)
			s.ship.take_hit(s.info.damage)
		return
	var result := s.target.take_hit(s.target_dir, s.info)
	shot_landed.emit(s, result)
	if result == "reflected" and not s.reflected and s.source.alive() and not over:
		var up := (s.target.global_basis * s.target_dir).normalized()
		var back := _add_shot(s.target, s.source, s.source.landing_spot(Vector3.ZERO, 0.4),
			s.target.to_global(s.target_dir * (Balance.PLANET_RADIUS + 0.9)), up, s.info,
			lerpf(Balance.FLIGHT_TIME.x, Balance.FLIGHT_TIME.y, closeness()))
		back.reflected = true


# --- Asteroids and events ---

func _tick_asteroids(delta: float) -> void:
	_asteroid_wait -= delta
	if _asteroid_wait <= 0.0:
		_asteroid_wait = randf_range(Balance.ASTEROID_PAUSE.x, Balance.ASTEROID_PAUSE.y)
		if _shower_left > 0:
			_shower_left -= 1
			_asteroid_wait = randf_range(1.5, 3.5)
		var a := Asteroid.new()
		add_child(a)
		a.setup(1.0 if randf() < 0.5 else -1.0)
		asteroids.append(a)
	for a: Asteroid in asteroids.duplicate():
		a.tick(delta)
		if a.gone:
			asteroids.erase(a)
			a.queue_free()


## Returns the ore it was worth.
func mine_asteroid(a: Asteroid) -> int:
	var worth := roundi(Balance.ASTEROID_ORE * player().price + player().ore_rate() * Balance.ASTEROID_INCOME_SECONDS)
	player().ore += worth
	Effects.explosion(self, a.global_position, Vector3.UP, 0.7)
	asteroids.erase(a)
	a.queue_free()
	return worth


func fling_asteroid(a: Asteroid) -> void:
	_check_target(player())
	if player().target == null:
		return
	var details := {"damage": Balance.ASTEROID_DAMAGE * (1.0 + 8.0 * closeness()) * sqrt(Balance.LENGTHS[length].hp),
		"crater": 1.5, "pierce": 0.0, "raze": 2.0, "drain": 0.0, "flight": 0.4, "beam": false, "rock": a.rock}
	_add_shot(player(), player().target, player().target.landing_spot(player().aim, 0.75), a.global_position,
		Vector3.UP, details, lerpf(Balance.FLIGHT_TIME.x, Balance.FLIGHT_TIME.y, closeness()))
	asteroids.erase(a)
	a.queue_free()


func _tick_events(delta: float) -> void:
	if event != "":
		_event_left -= delta
		if _event_left <= 0.0:
			_set_event("")
		return
	if peace_left() > 0.0:
		return
	_event_wait -= delta
	if _event_wait <= 0.0:
		_event_wait = randf_range(Balance.EVENT_PAUSE.x, Balance.EVENT_PAUSE.y)
		var next: String = EVENTS.keys().pick_random()
		_set_event(next)
		message.emit(EVENTS[next], "event")
		event_started.emit(next)


func _set_event(kind: String) -> void:
	event = kind
	_event_left = Balance.EVENT_TIME
	if kind == "shower":
		_shower_left = 7
		_asteroid_wait = 0.0
	for p in planets:
		p.storm = 2.0 if kind == "storm" else 1.0
		p.surge = 2.0 if kind == "surge" else 1.0


# --- The end ---

func _on_planet_died(p: Planet) -> void:
	planet_lost.emit(p)
	if over:
		return
	if p == player():
		over = true
		finished.emit(false, false)
	elif planets.filter(func(other: Planet) -> bool: return other.alive()).size() == 1:
		over = true
		finished.emit(true, false)
	else:
		message.emit("%s has been destroyed" % p.palette.name, "good")


## Time is up: the planets crash together and only the strongest survives.
func _collide() -> void:
	over = true
	finished.emit(strongest() == player(), true)


func strongest() -> Planet:
	var best := player()
	for p in planets:
		if p.hp > best.hp:
			best = p
	return best


# --- Saving ---

func to_save() -> Dictionary:
	return {"version": 2, "elapsed": elapsed, "peace": peace, "length": length, "difficulty": difficulty,
		"asteroid_wait": _asteroid_wait, "event_wait": _event_wait,
		"event": event, "event_left": _event_left, "shower_left": _shower_left,
		"shots": shots.filter(func(s: Shot) -> bool: return not s.at_ship).map(func(s: Shot) -> Dictionary: return s.to_save()),
		"raids": raids.filter(func(r: Raid) -> bool: return not r.over).map(func(r: Raid) -> Dictionary: return r.to_save()),
		"guards": planets.map(func(p: Planet) -> int: return raids.find(p.guard) if is_instance_valid(p.guard) else -1),
		"planets": planets.map(func(p: Planet) -> Dictionary: return p.to_save())}


func from_save(d: Dictionary) -> void:
	elapsed = d.elapsed
	length = int(d.length)
	difficulty = int(d.difficulty)
	peace = d.get("peace", Balance.LENGTHS[length].old_peace * 60.0)
	_asteroid_wait = d.asteroid_wait
	_event_wait = d.event_wait
	for i in d.planets.size():
		_add_planet(i, int(d.planets[i].seed), int(d.planets[i].get("reality", i))).from_save(d.planets[i])
	for i in planets.size():
		var t := int(d.planets[i].target)
		planets[i].target = planets[t] if t >= 0 else null
		var prey := int(d.planets[i].get("prey", -1))
		if t >= 0 and prey >= 0:
			planets[i].prey = planets[t].buildings[prey]
	if d.event != "":
		_set_event(d.event)
		_event_left = d.event_left
		_shower_left = int(d.shower_left)
	_after_setup()
	for s: Dictionary in d.shots:
		var shot := _add_shot(planets[int(s.source)], planets[int(s.target)], Shot.to_vector(s.landing),
			Shot.to_vector(s.start), Shot.to_vector(s.up), s.info, 1.0)
		shot.from_save(s)
	for r: Dictionary in d.get("raids", []):
		var raid := Raid.new()
		add_child(raid)
		raid.from_save(r, planets)
		_follow(raid)
	var watching: Array = d.get("guards", [])
	for i in watching.size():
		if int(watching[i]) >= 0 and int(watching[i]) < raids.size():
			planets[i].guard = raids[int(watching[i])]
