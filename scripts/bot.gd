class_name Bot
extends RefCounted
## A computer opponent. Plays by the same rules as you.

## The bot keeps its buildings roughly in this proportion.
const MIX := {
	Balance.Kind.HOUSE: 6.0, Balance.Kind.MINE: 5.0, Balance.Kind.SOLAR: 4.5, Balance.Kind.CANNON: 6.0,
	Balance.Kind.LASER: 4.0, Balance.Kind.BASE: 2.6, Balance.Kind.LAB: 2.2, Balance.Kind.SHIELD: 3.0,
	Balance.Kind.WORKSHOP: 1.4, Balance.Kind.WIND: 2.5, Balance.Kind.REACTOR: 1.3, Balance.Kind.SHIP: 1.8,
	Balance.Kind.PAD: 5.0,
}

var planet: Planet
var pause := 1.0
var focus := 0.5
## Nuclear missiles it may still fire is this minus what it fired.
var nukes := 0

## Troopships it may send, and how often it shoots at one that comes closer.
var raids := 0
var watch := 0.5

var _raid_wait := 15.0
var _seen: Raid
var _build_wait := 6.0
var _target_wait := 0.0
var _fire_wait := 0.0
var _dome_wait := 0.0
var _nuke_wait := 20.0
var _saving: Dictionary = {}


func _init(own: Planet, new_pause := 1.0, new_focus := 0.5, new_nukes := 0, new_raids := 0, new_watch := 0.5) -> void:
	planet = own
	pause = new_pause
	focus = new_focus
	nukes = new_nukes
	raids = new_raids
	watch = new_watch


func tick(delta: float, war: War) -> void:
	if not planet.alive():
		return
	_build_wait -= delta
	if _build_wait <= 0.0 and _spend():
		_build_wait = randf_range(3.0, 8.0) * pause
	if planet.project == "":
		var open := planet.tech.keys().filter(func(f: String) -> bool: return planet.research_time(f) > 0.0)
		if not open.is_empty():
			open.shuffle()
			open.sort_custom(func(a: String, b: String) -> bool: return planet.tech[a] < planet.tech[b])
			planet.start_research(open[0])
	if not planet.arrived:
		return
	_target_wait -= delta
	if _target_wait <= 0.0 or planet.target == null or not planet.target.in_play():
		_target_wait = randf_range(40.0, 90.0)
		_pick_target(war)
	_fire_wait -= delta
	# Hold fire for a moment when only energy is missing for the troopship.
	var holding: bool = _saving.has("pad") and planet.ore >= planet.troopship_price() and planet.energy < Balance.RAID.energy
	if _fire_wait <= 0.0 and not holding:
		_fire_wait = randf_range(0.2, 1.4) * pause
		for w in planet.loaded_weapons():
			if war.launch(planet, w):
				break
	if not planet.ready_missiles().is_empty():
		_nuke_wait -= delta
		if _nuke_wait <= 0.0 and war.launch_nuke(planet):
			_nuke_wait = randf_range(20.0, 60.0) * pause
	_think_about_raids(delta, war)
	_dome_wait -= delta
	if _dome_wait <= 0.0:
		_dome_wait = randf_range(1.0, 3.0) * pause
		var nuke := war.nuke_on_its_way(planet)
		if war.incoming(planet) >= 3 if nuke == null else nuke.seconds_left() < 6.0:
			planet.raise_domes()


func _think_about_raids(delta: float, war: War) -> void:
	var coming := war.raid_on(planet)
	if coming != (_seen if is_instance_valid(_seen) else null):
		_seen = coming
		planet.guard = coming if coming != null and randf() < watch else null
	var pad := planet.launch_pad()
	if pad == null or not pad.has_craft() or raids <= planet.raids_sent:
		return
	_raid_wait -= delta
	if _raid_wait > 0.0:
		return
	_raid_wait = randf_range(6.0, 25.0) * pause
	var foe := planet.target
	var crew := mini(planet.raid_seats(), maxi(4, int(planet.soldiers() * 0.85)))
	if foe == null or not foe.in_play() or crew < 4:
		return
	var steal := randf() < 0.35
	var goals := foe.buildings.filter(func(b: Building) -> bool: return b.is_active() and not b.is_ship())
	if goals.is_empty():
		return
	goals.sort_custom(func(a: Building, b: Building) -> bool: return foe.value_of(a) > foe.value_of(b))
	var goal: Building = goals.pick_random() if steal else goals[randi() % mini(4, goals.size())]
	var landing := foe.landing_near((goal.dir + Planet.random_dir() * 0.25).normalized(), goal.dir)
	if landing != Vector3.ZERO:
		war.send_raid(planet, foe, Raid.Job.STEAL if steal else Raid.Job.SABOTAGE, crew, landing, goal)


func _pick_target(war: War) -> void:
	var others := war.planets.filter(func(p: Planet) -> bool: return p != planet and p.in_play())
	if others.is_empty():
		return
	planet.target = others.pick_random()
	if randf() < focus and war.planets[0] in others:
		planet.target = war.planets[0]
	planet.aim_for(Vector3.ZERO)
	if randf() < 0.5 and not planet.target.buildings.is_empty():
		var b: Building = planet.target.buildings.pick_random()
		planet.aim_for(b.dir, b)


## Buys one thing. Returns false when it has to save up first.
func _spend() -> bool:
	for b in planet.buildings:
		if b.ruined and planet.rebuild(b):
			return true
	if _saving.is_empty():
		_saving = _next_wish()
	if _saving.is_empty():
		return false
	var done := false
	if _saving.has("nuke"):
		var b: Building = _saving.nuke if is_instance_valid(_saving.nuke) else null
		done = b != null and (planet.start_nuclear(b) if b.kind == Balance.Kind.LAB else planet.order_missile(b))
		if not done and (b == null or not _nuke_problem(b).begins_with("Not enough")):
			_saving = {}
	elif _saving.has("pad"):
		var pad: Building = _saving.pad if is_instance_valid(_saving.pad) else null
		done = pad != null and planet.order_troopship(pad)
		if not done and (pad == null or not planet.troopship_problem(pad).begins_with("Not enough")):
			_saving = {}
	elif _saving.has("kind"):
		var kind: Balance.Kind = _saving.kind
		var free := planet.free_slots(kind)
		if kind == Balance.Kind.SHIP:
			var sea := planet.terrain.harbours()
			done = not sea.is_empty() and planet.launch_ship(sea.pick_random())
		else:
			done = not free.is_empty() and planet.start_building(kind, _slot_for(kind, free))
		if not done and planet.build_problem(kind) != "Not enough ore yet":
			_saving = {}
	else:
		var b: Building = _saving.building if is_instance_valid(_saving.building) else null
		done = b != null and planet.buy_upgrade(b, _saving.path)
		if not done and (b == null or planet.upgrade_problem(b, _saving.path) != "Not enough ore"):
			_saving = {}
	if done:
		_saving = {}
	return done


func _nuke_problem(b: Building) -> String:
	return planet.nuclear_problem(b) if b.kind == Balance.Kind.LAB else planet.missile_problem(b)


func _next_wish() -> Dictionary:
	if planet.nukes_fired < nukes and randf() < 0.3:
		for b in planet.buildings:
			if b.kind in [Balance.Kind.LAB, Balance.Kind.BASE] and _nuke_problem(b) in ["", "Not enough ore", "Not enough energy"]:
				return {"nuke": b}
	if planet.raids_sent < raids and randf() < 0.3:
		var pad := planet.launch_pad()
		if pad != null and planet.troopship_problem(pad) in ["", "Not enough ore", "Not enough energy"]:
			return {"pad": pad}
	var kind := next_kind()
	var can_build := kind == Balance.Kind.SHIP or not planet.free_slots(kind).is_empty()
	var wishes: Array[Dictionary] = []
	for b in planet.buildings:
		for path in 3:
			var why := planet.upgrade_problem(b, path)
			if why == "" or why == "Not enough ore":
				wishes.append({"building": b, "path": path, "cost": planet.upgrade_cost(b, path)})
	wishes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.cost < b.cost)
	if can_build and (planet.buildings.size() < 9 or wishes.is_empty() or randf() < 0.5):
		return {"kind": kind}
	if wishes.is_empty():
		return {}
	return wishes[randi() % mini(6, wishes.size())]


func _slot_for(kind: Balance.Kind, free: Array[int]) -> int:
	if kind != Balance.Kind.SHIELD:
		return free.pick_random()
	# Put a dome where it covers the most.
	var best := free[0]
	var most := -1
	for s in free:
		var n := planet.buildings.filter(func(b: Building) -> bool:
			return b.dir.angle_to(planet.terrain.slots[s]) < Balance.DOME).size()
		if n > most:
			most = n
			best = s
	return best


func next_kind() -> Balance.Kind:
	var best := Balance.Kind.MINE
	var lowest := INF
	for kind: Balance.Kind in [Balance.Kind.MINE, Balance.Kind.SOLAR, Balance.Kind.CANNON, Balance.Kind.HOUSE,
			Balance.Kind.LAB, Balance.Kind.LASER, Balance.Kind.SHIELD, Balance.Kind.BASE, Balance.Kind.WORKSHOP,
			Balance.Kind.WIND, Balance.Kind.REACTOR, Balance.Kind.SHIP, Balance.Kind.PAD]:
		if kind == Balance.Kind.PAD and (raids <= planet.raids_sent or not planet.build_problem(kind) in ["", "Not enough ore yet"]):
			continue
		if kind == Balance.Kind.SHIP and (planet.terrain.harbours().is_empty()
				or planet.count(kind, false) >= planet.fleet_limit()):
			continue
		if kind != Balance.Kind.SHIP and planet.free_slots(kind).is_empty():
			continue
		var share: float = (planet.count(kind, false) + 0.5) / (MIX[kind] * planet.palette.likes.get(kind, 1.0))
		if share < lowest:
			lowest = share
			best = kind
	if Balance.is_weapon(best) and planet.soldiers_used() + Balance.CREW > planet.army():
		return Balance.Kind.BASE
	return best
