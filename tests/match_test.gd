extends SceneTree
## Checks the rules that are easy to break: saving, repairs, the breach, craters, reactors and restarting.
## Run: godot --headless --path . -s tests/match_test.gd

var _failed := 0


func _initialize() -> void:
	PlanetTerrain.blind = true
	await process_frame
	# Names after "--" run only those tests, so they can run side by side.
	var only := OS.get_cmdline_user_args()
	for test: Callable in [_craters, _handyman, _breach, _reactor, _upgrades, _ships, _fleet_saving, _old_save, _domes, _room, _nuclear, _raid, _enemies, _saving, _idle_player, _screens, _raid_screen]:
		if not only.is_empty() and not test.get_method() in only:
			continue
		print("- ", test.get_method())
		await test.call()
	print("FAILED: %d" % _failed if _failed else "All good")
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("  WRONG: ", what)


func _new_war(length := 0, difficulty := 1, number := 7) -> War:
	seed(number)
	var war := War.new()
	root.add_child(war)
	war.start(length, difficulty, number)
	return war


func _run(war: War, seconds: float, bot: Bot = null) -> void:
	for i in int(seconds * 10.0):
		if war.over:
			return
		if bot:
			bot.tick(0.1, war)
		war.step(0.1)


func _craters() -> void:
	var small := Balance.crater_size(6.0, 0.15)
	var shell := Balance.crater_size(25.0, 1.0)
	var heavy := Balance.crater_size(400.0, 1.0)
	_check(small < shell and shell < heavy, "a heavier hit should leave a bigger crater")
	_check(heavy > shell * 2.0, "a very heavy hit should be much bigger")


func _handyman() -> void:
	var war := _new_war()
	var me := war.player()
	_check(me.handymen.size() == 1, "you start with one handyman")
	var house: Building = null
	for b in me.buildings:
		if b.kind == Balance.Kind.HOUSE:
			house = b
	house.damage(house.max_hp() * 0.6)
	_check(house.health < 0.5, "the habitat should be damaged")
	_check(me.request_repair(house), "you can ask for a repair")
	_run(war, 60.0)
	_check(house.health > 0.99, "the handyman should have repaired it, health is %.2f" % house.health)
	# A scratch counts too when you ask for it.
	house.damage(house.max_hp() * 0.01)
	me.request_repair(house)
	_run(war, 40.0)
	_check(house.health >= 1.0, "a requested repair of a scratch should happen")
	# A building site that is destroyed stays a ruin.
	me.ore = 1000.0
	me.start_building(Balance.Kind.MINE, me.free_slots(Balance.Kind.MINE)[0])
	var site: Building = me.buildings.back()
	me._hurt(site, 100000.0)
	_run(war, 40.0)
	_check(site.ruined and not site.is_built(), "nobody should finish a destroyed building site")
	house.damage(house.max_hp() * 2.0)
	_check(house.ruined, "too much damage ruins a building")
	me.ore = 1000.0
	_check(me.rebuild(house), "a ruin can be rebuilt")
	_run(war, 60.0)
	_check(house.is_active(), "the rebuilt habitat should work again")
	war.free()


func _breach() -> void:
	var war := _new_war()
	var seen: Array[Planet] = []
	war.breach.connect(func(p: Planet) -> void:
		seen.append(p)
		war.arrive(p))
	_run(war, war.peace_time() - 2.0)
	_check(seen.is_empty(), "nobody should arrive during the quiet start")
	_check(war.shots.is_empty(), "nobody should shoot during the quiet start")
	_run(war, 4.0)
	_check(seen.size() == 1 and war.planets[1].in_play(), "the first enemy arrives after the quiet start")
	_check(not war.planets[2].in_play(), "the second enemy comes later")
	_run(war, 300.0)
	_check(seen.size() == 2, "the second enemy arrives as well")
	war.free()


func _reactor() -> void:
	var war := _new_war()
	var me := war.player()
	me.ore = 100000.0
	# The two spots closest to each other where both fit.
	var best := [0, 0, INF]
	for i in me.free_slots(Balance.Kind.REACTOR):
		for j in me.free_slots(Balance.Kind.MINE):
			var apart := me.terrain.slots[i].angle_to(me.terrain.slots[j])
			if i != j and apart < best[2] and apart > 0.26:
				best = [i, j, apart]
	_check(me.start_building(Balance.Kind.REACTOR, best[0]), "a reactor can be built")
	var reactor: Building = me.buildings.back()
	_check(me.start_building(Balance.Kind.MINE, best[1]), "a mine can be built")
	var mine: Building = me.buildings.back()
	reactor.work(1000.0)
	mine.work(1000.0)
	me.recount()
	me._hurt(reactor, 100000.0)
	_check(mine.health < 1.0 or mine.ruined, "an exploding reactor damages its neighbours")
	war.free()


func _upgrades() -> void:
	for kind: int in Balance.BUILDINGS:
		for path in 3:
			for tier in Upgrades.TIERS:
				var tiers := [0, 0, 0]
				tiers[path] = tier
				var next := Upgrades.next(kind, tiers, path)
				_check(next[0] != "" and next[1] != "", "upgrade %d-%d-%d needs a name and text" % [kind, path, tier])
	_check(Upgrades.blocked([3, 0, 0], 1) == "", "a second path is allowed")
	_check(Upgrades.blocked([3, 1, 0], 2) != "", "a third path is not")
	_check(Upgrades.blocked([3, 2, 0], 1) != "", "only one path goes past tier 2")


## A planet with water, everything unlocked and plenty in stock.
func _rich_war(number := 7) -> War:
	var war := _new_war(0, 1, number)
	war.arrive(war.planets[1])
	var me := war.player()
	me.ore = 1e6
	me.energy = 1e5
	me.tech = {"weapons": 5, "energy": 5, "construction": 5}
	return war


func _put(me: Planet, kind: Balance.Kind, tiers: Array) -> Building:
	_check(me.start_building(kind, me.free_slots(kind)[0]), "building %d can be placed" % kind)
	var b: Building = me.buildings.back()
	b.tiers.assign(tiers)
	b._refresh_stats()
	b.work(1e6)
	me.recount()
	return b


func _ships() -> void:
	for number in [7, 8, 9]:
		_sail(number)


func _sail(number: int) -> void:
	var war := _rich_war(number)
	var me := war.player()
	for i in 5:
		_put(me, Balance.Kind.BASE, [2, 0, 0])
	var sea := me.terrain.harbours()
	_check(sea.size() > 3, "there is water to sail on")
	var limit := me.fleet_limit()
	_check(limit >= 1 and limit < 8, "the fleet is limited, now %d" % limit)
	var launched := 0
	for spot in sea:
		if me.launch_ship(spot):
			launched += 1
	_check(launched == me.fleet_limit() and launched == me.count(Balance.Kind.SHIP, false), "you get exactly as many ships as allowed")
	var ships := me.buildings.filter(func(b: Building) -> bool: return b.is_ship())
	for s: Building in ships:
		s.work(1e6)
	me.recount()
	var from: Array = ships.map(func(b: Building) -> Vector3: return b.dir)
	for i in 1800:
		war.step(0.1)
		for s: Building in ships:
			if is_instance_valid(s) and not s.ruined and not me.terrain.is_sea(s.dir):
				_check(false, "a ship is on land")
				war.free()
				return
	_check(range(ships.size()).any(func(i: int) -> bool: return is_instance_valid(ships[i]) and ships[i].dir.angle_to(from[i]) > 0.02), "ships sail around")
	war.free()


func _fleet_saving() -> void:
	var war := _rich_war()
	var me := war.player()
	_put(me, Balance.Kind.BASE, [0, 3, 0]).warhead = 0.5
	me.nuclear = true
	me.nukes_fired = 2
	_check(me.launch_ship(me.terrain.harbours()[0]), "a ship can be launched")
	me.buildings.back().work(1e6)
	# Follow an enemy ship, wherever there is water for one.
	var foe := war.planets[1]
	foe._add_building(Balance.Kind.SHIP, -1, foe.buildings[0].dir)
	var ship: Building = foe.buildings.back()
	ship.work(1e6)
	me.target = foe
	me.aim_for(ship.dir, ship)
	_check(me.prey == ship, "you can follow a ship")
	var data: Dictionary = JSON.parse_string(JSON.stringify(war.to_save()))
	var copy := War.new()
	root.add_child(copy)
	copy.from_save(data)
	var other := copy.player()
	_check(other.nuclear and other.nukes_fired == 2, "the nuclear program is kept")
	_check(other.buildings.any(func(b: Building) -> bool: return absf(b.warhead - 0.5) < 0.001), "a half finished missile is kept")
	_check(other.buildings.back().is_ship() and other.buildings.back().dir.angle_to(me.buildings.back().dir) < 0.01, "the ship is still in the same place")
	_check(other.prey != null and other.prey == copy.planets[1].buildings.back(), "the ship you aim at is kept")
	_check(copy.planets[1].reality == war.planets[1].reality, "the enemy keeps its world")
	war.free()
	copy.free()


## A match saved by version 2 has none of the new things in it.
func _old_save() -> void:
	var war := _new_war(0, 1, 5)
	war.free()
	war = War.new()
	root.add_child(war)
	war.start(0, 1, 5, [1, 2] as Array[int])
	war.arrive(war.planets[1])
	_run(war, 60.0, Bot.new(war.player(), 0.5, 0.0))
	var data: Dictionary = JSON.parse_string(JSON.stringify(war.to_save()))
	data.erase("peace")
	for p: Dictionary in data.planets:
		for key in ["reality", "prey", "nuclear", "nukes_fired"]:
			p.erase(key)
		p.buildings = p.buildings.filter(func(b: Dictionary) -> bool: return int(b.kind) != Balance.Kind.SHIP)
		for b: Dictionary in p.buildings:
			b.erase("warhead")
	for s: Dictionary in data.shots:
		s.info.erase("look")
	var copy := War.new()
	root.add_child(copy)
	copy.from_save(data)
	_check(copy.planets[1].palette.name == "Ember" and copy.planets[2].palette.name == "Frost", "an old match keeps Ember and Frost")
	_check(copy.peace_time() == Balance.LENGTHS[0].old_peace * 60.0, "an old match keeps its own quiet start")
	_run(copy, 60.0)
	_check(copy.elapsed > war.elapsed + 50.0 or copy.over, "an old match goes on")
	war.free()
	copy.free()


func _domes() -> void:
	var war := _rich_war()
	var me := war.player()
	var last := 0.0
	for tier in 6:
		var dome := _put(me, Balance.Kind.SHIELD, [0, 0, tier])
		var size: float = Building.dome_size(dome.stats)
		_check(size >= last, "a radius upgrade never makes the dome smaller")
		_check(size < 1.3, "a dome never covers half the planet, size %.2f" % size)
		last = size
	_check(last > Balance.DOME * 1.4, "the last upgrade makes the dome much bigger")
	# All repairs at once, with a queue and a time for each.
	for b in me.buildings:
		if b.is_built():
			b.health = 0.4
	var hurt := me.damaged().size()
	_check(hurt >= 6, "the list shows everything that is damaged")
	_check(me.request_all_repairs() == hurt, "all of them can be ordered at once")
	war.step(0.1)
	var waiting := me.damaged().filter(func(b: Building) -> bool: return me.place_in_line(b) > 0)
	_check(waiting.size() == hurt - me.handymen.size(), "the others wait in line")
	for h in me.handymen:
		_check(h.site != null and me.repair_time(h.site) > 0.0, "a busy handyman knows how long it takes")
	war.free()


## Big buildings need more ground than small ones.
func _room() -> void:
	var war := _rich_war()
	var me := war.player()
	_check(me.terrain.slots.size() > PlanetTerrain.SLOT_COUNT * 2, "there are plenty of spots, now %d" % me.terrain.slots.size())
	var small := me.free_slots(Balance.Kind.WIND).size()
	_check(me.free_slots(Balance.Kind.REACTOR).size() < small, "a reactor fits in fewer places than a wind turbine")
	var reactor := _put(me, Balance.Kind.REACTOR, [0, 0, 0])
	_check(small - me.free_slots(Balance.Kind.WIND).size() >= 2, "a reactor takes the place of several small buildings")
	# Fill the planet with turbines and check that nothing touches.
	while not me.free_slots(Balance.Kind.WIND).is_empty():
		me.ore = 1e6
		me.start_building(Balance.Kind.WIND, me.free_slots(Balance.Kind.WIND)[0])
	for a in me.buildings:
		for b in me.buildings:
			if a != b:
				_check(a.dir.angle_to(b.dir) >= a.room() + b.room() - 0.005, "buildings do not touch")
	_check(me.build_problem(Balance.Kind.WIND) == "No more than %d buildings" % Balance.MOST_BUILDINGS, "a full planet says so")
	_check(me.count(Balance.Kind.WIND, false) > 40, "a planet holds a lot, now %d" % me.buildings.size())
	me.sell(reactor)
	_check(not me.free_slots(Balance.Kind.REACTOR).is_empty(), "selling gives the ground back")
	# A great cannon needs more ground than a small one.
	for b in me.buildings.duplicate():
		if b.kind == Balance.Kind.WIND:
			me.sell(b)
	var cannon := _put(me, Balance.Kind.CANNON, [2, 0, 0])
	var before := cannon.room()
	me.ore = 1e6
	_check(me.buy_upgrade(cannon, 0) and cannon.room() > before, "a great cannon grows")
	me._add_building(Balance.Kind.WIND, cannon.slot, cannon.dir.rotated(cannon.dir.cross(Vector3.UP).normalized(), cannon.room() + 0.07))
	_check(me.upgrade_problem(cannon, 0) == "Needs more room around it", "it cannot grow into its neighbour")
	war.free()


func _nuclear() -> void:
	var war := _rich_war()
	var me := war.player()
	var foe := war.planets[1]
	var lab := _put(me, Balance.Kind.LAB, [0, 2, 0])
	var base := _put(me, Balance.Kind.BASE, [0, 2, 0])
	_check(not me.start_nuclear(lab), "the Lab must be upgraded first")
	lab.tiers[1] = 3
	_check(not me.order_missile(base), "the base needs its silo")
	base.tiers[1] = 3
	_check(not me.order_missile(base), "the Lab has to know how first")
	_check(me.start_nuclear(lab), "the nuclear program starts")
	_check(not me.start_research("weapons"), "the Lab does one thing at a time")
	for i in 6000:
		if not me.nuclear:
			war.step(0.1)
	_check(me.nuclear, "the program finishes")
	_check(me.order_missile(base) and not me.order_missile(base), "one missile at a time")
	me.target = foe
	_check(not war.launch_nuke(me), "a missile that is not ready cannot be fired")
	for i in 1200:
		if not base.has_missile():
			war.step(0.1)
	_check(base.has_missile(), "the missile gets ready")
	me.target = foe
	me.aim_for(foe.buildings[0].dir)
	war.shots.clear()
	for w in me.buildings:
		w.reload = 1e6
	var hp := foe.hp
	_check(war.launch_nuke(me) and base.warhead < 0.0, "the missile leaves the silo")
	var nuke := war.nuke_on_its_way(foe)
	_check(nuke != null and nuke.seconds_left() > Balance.FLIGHT_TIME.x * 1.5, "it flies very slowly")
	var copy: Dictionary = JSON.parse_string(JSON.stringify(war.to_save()))
	_check(copy.shots.any(func(s: Dictionary) -> bool: return s.info.has("nuke")), "a flying missile is saved")
	while war.nuke_on_its_way(foe) != null:
		war.step(0.1)
	_check(foe.hp < hp * 0.96, "it does heavy damage")
	_check(foe.terrain.craters.any(func(c: Array) -> bool: return c[1] >= 0.3), "it leaves a huge crater")
	# A dome takes half of it, and pointing it at a dome is never better than at open ground.
	var hit := {"nuke": true, "damage": 1000.0, "crater": 1.0, "pierce": Balance.NUKE.pierce, "raze": 1.0, "drain": 0.0, "beam": false}
	var dome := _put(me, Balance.Kind.SHIELD, [0, 0, 0])
	me.hp = 5000.0
	me.energy = 1e5
	me.raise_domes()
	_check(dome.dome_up(), "the dome is up")
	me.take_hit(dome.dir, hit)
	_check(me.hp > 4400.0 and me.hp < 5000.0, "a dome halves a nuclear hit, %.0f left" % me.hp)
	war.free()


## A war with a troopship ready, an enemy that only watches and a place to land.
func _raid_ready(tiers: Array, number := 7) -> War:
	var war := _rich_war(number)
	var me := war.player()
	_put(me, Balance.Kind.BASE, [3, 0, 0])
	var pad := _put(me, Balance.Kind.PAD, tiers)
	_check(me.order_troopship(pad), "the troopship is ordered")
	_run(war, 160.0)
	_check(pad.has_craft(), "the troopship gets ready")
	war.bots.clear()
	war.shots.clear()
	return war


func _go(war: War, job: Raid.Job, crew: int) -> Raid:
	var foe := war.planets[1]
	var goal: Building = foe.nearest_building(Vector3.UP)
	return war.send_raid(war.player(), foe, job, crew, foe.landing_near(goal.dir, goal.dir), goal)


func _until(war: War, done: Callable, seconds := 300.0) -> void:
	for i in int(seconds * 10.0):
		if done.call():
			return
		war.step(0.1)
	_check(false, "this takes too long")


func _raid() -> void:
	# What you need first.
	var war := _rich_war()
	var me := war.player()
	me.tech.weapons = 2
	_check(me.build_problem(Balance.Kind.PAD).contains("Weapons"), "a Launch Pad needs research")
	me.tech.weapons = 5
	_check(me.build_problem(Balance.Kind.PAD).contains("Military Base"), "and a Military Base")
	_check(war.raid_problem(me, war.planets[1], 4) != "", "no pad, no raid")
	war.free()

	# Sabotage without resistance: the building breaks and everybody who lives comes home.
	war = _raid_ready([0, 0, 0])
	me = war.player()
	var foe := war.planets[1]
	_check(me.build_problem(Balance.Kind.PAD) != "", "one pad is enough")
	var before := me.soldiers()
	_check(_go(war, Raid.Job.SABOTAGE, 1) == null, "one soldier is too few")
	_check(_go(war, Raid.Job.SABOTAGE, 9) == null, "there are only eight seats")
	var r := _go(war, Raid.Job.SABOTAGE, 8)
	_check(r != null and me.soldiers() == before - 8, "the soldiers on board are away")
	_check(not me.order_troopship(me.launch_pad()), "one ship at a time")
	_check(not r.in_range(), "it cannot be hit right after it left")
	var copy: Dictionary = JSON.parse_string(JSON.stringify(war.to_save()))
	_check(copy.raids.size() == 1, "a flying troopship is saved")
	foe.buildings.map(func(b: Building) -> void: if b.kind == Balance.Kind.BASE: b.ruined = true)
	foe.recount()
	_until(war, func() -> bool: return r.phase == Raid.Phase.GROUND)
	_check(r.crew == 8 and r.on_ground() == 8, "an unharmed ship brings everybody")
	war.step(0.1)
	copy = JSON.parse_string(JSON.stringify(war.to_save()))
	var again := War.new()
	root.add_child(again)
	again.from_save(copy)
	_check(again.raids.size() == 1 and again.raids[0].on_ground() == r.on_ground() and again.raids[0].defenders() == r.defenders(), "the fight on the ground is saved")
	_check(again.player().soldiers() == me.soldiers(), "and so are the soldiers who are away")
	_check(foe.buildings.find(r.goal) == again.planets[1].buildings.find(again.raids[0].goal), "with the same target")
	var ended := [""]
	again.raid_news.connect(func(_r: Raid, what: String) -> void: ended[0] = what)
	_until(again, func() -> bool: return again.raids.is_empty())
	_check(ended[0] in ["home", "lost"], "a loaded raid goes on, it ended %s" % ended[0])
	again.free()
	var goal := r.goal
	_until(war, func() -> bool: return r.phase == Raid.Phase.BACK)
	_check(goal.ruined, "the target is broken")
	var left := r.crew
	_check(left > 0, "somebody survives")
	_until(war, func() -> bool: return war.raids.is_empty())
	_check(me.away == 0 and me.launch_pad().craft >= Balance.RAID.refuel, "the ship is back and gets ready sooner")
	war.free()

	# Stealing: the ore only counts when the ship is home.
	war = _raid_ready([3, 0, 0], 8)
	me = war.player()
	foe = war.planets[1]
	foe.ore = 5000.0
	r = _go(war, Raid.Job.STEAL, 12)
	_until(war, func() -> bool: return r.phase == Raid.Phase.BACK)
	var loot := r.loot()
	_check(loot > 50 and foe.ore < 5000.0, "they carry %d ore" % loot)
	me.ore = 0.0
	var rate := me.ore_rate()
	var seconds := 0.0
	while not war.raids.is_empty():
		_check(me.ore < loot or loot < rate * seconds + 20.0, "nothing before it lands")
		war.step(0.1)
		seconds += 0.1
	_check(me.ore >= loot, "the ore is delivered")
	war.free()

	# A planet full of weapons that aims at the ship shoots it down, and lost soldiers come back slowly.
	war = _raid_ready([0, 0, 0])
	me = war.player()
	foe = war.planets[1]
	foe.tech.weapons = 5
	foe.ore = 1e6
	foe.energy = 1e6
	for i in 3:
		_put(foe, Balance.Kind.BASE, [3, 0, 0])
	for i in 8:
		_put(foe, Balance.Kind.LASER, [0, 3, 0])
	before = me.soldiers()
	r = _go(war, Raid.Job.SABOTAGE, 8)
	foe.guard = r
	foe.auto_fire = true
	var news := []
	war.raid_news.connect(func(_r: Raid, what: String) -> void: news.append(what))
	_until(war, func() -> bool:
		war._auto_fire(foe)
		return war.raids.is_empty())
	_check("shot_down" in news and not "landed" in news, "it is shot down: %s" % [news])
	_check(me.soldiers() == before - 8, "the soldiers are gone")
	_run(war, 8 * Balance.RAID.recruit + 5.0)
	_check(me.soldiers() == before, "and are replaced after a while")
	war.free()


func _enemies() -> void:
	var seen := {}
	for i in 40:
		var war := _new_war(0, 1, i + 1)
		var a := war.planets[1].reality
		var b := war.planets[2].reality
		_check(a != b and a != 0 and b != 0, "two different enemies")
		seen[a] = true
		seen[b] = true
		war.free()
	_check(seen.size() == 12, "all twelve worlds turn up, saw %d" % seen.size())


func _saving() -> void:
	SaveGame.path = "user://test%s.json" % OS.get_process_id()
	SaveGame.clear()
	var war := _new_war(0, 1, 11)
	war.breach.connect(func(p: Planet) -> void: war.arrive(p))
	_run(war, 420.0, Bot.new(war.player(), 0.6, 0.0))
	while war.shots.is_empty():
		war.step(0.1)
	SaveGame.write(war, {"hello": true})
	var data := SaveGame.read()
	_check(not data.is_empty(), "the match can be read back")
	_check(data.get("told", {}).has("hello"), "Lotte remembers what she said")
	var copy := War.new()
	root.add_child(copy)
	copy.from_save(data)
	copy.breach.connect(func(p: Planet) -> void: copy.arrive(p))
	for i in 3:
		var a := war.planets[i]
		var b := copy.planets[i]
		_check(is_equal_approx(a.hp, b.hp), "planet %d keeps its health" % i)
		_check(absf(a.ore - b.ore) < 0.01 and absf(a.energy - b.energy) < 0.01, "planet %d keeps its stock" % i)
		_check(a.arrived == b.arrived, "planet %d is still where it was" % i)
		_check(a.tech == b.tech and a.project == b.project, "planet %d keeps its research" % i)
		_check(a.buildings.size() == b.buildings.size(), "planet %d keeps its buildings" % i)
		for j in mini(a.buildings.size(), b.buildings.size()):
			var x := a.buildings[j]
			var y := b.buildings[j]
			_check(x.kind == y.kind and x.tiers == y.tiers and x.ruined == y.ruined and absf(x.health - y.health) < 0.001,
				"building %d of planet %d is the same" % [j, i])
	_check(war.shots.size() == copy.shots.size() and not war.shots.is_empty(), "shots in the air are kept")
	_check(war.event == copy.event, "the event goes on")
	_check(is_equal_approx(war.elapsed, copy.elapsed), "the clock continues")
	_run(copy, 120.0, Bot.new(copy.player(), 0.6, 0.0))
	_check(copy.elapsed > war.elapsed + 100.0 or copy.over, "the loaded match goes on")
	SaveGame.clear()
	_check(not SaveGame.exists(), "a finished match is removed")
	war.free()
	copy.free()


func _idle_player() -> void:
	var war := _new_war(0, 1, 3)
	war.breach.connect(func(p: Planet) -> void: war.arrive(p))
	_run(war, 30.0 * 60.0)
	_check(war.over and not war.player().alive() or war.strongest() != war.player(), "doing nothing should not win")
	war.free()


## Starts the real scene, plays, saves, goes back to the title and continues.
func _screens() -> void:
	SaveGame.path = "user://test%s.json" % OS.get_process_id()
	SaveGame.clear()
	var main: GDScript = load("res://scripts/main.gd")
	main.fixed_seed = 5
	main.task = {"length": 0, "difficulty": 0}
	change_scene_to_file("res://scenes/main.tscn")
	await _frames(4)
	var game := current_scene
	_check(game.state == game.State.PLAYING, "the match starts")
	game.choose_building(Balance.Kind.MINE)
	_check(game.placing == Balance.Kind.MINE, "you can choose a building")
	game.place_at(game.war.player().free_slots(Balance.Kind.MINE)[0])
	_check(game.war.player().count(Balance.Kind.MINE, false) == 1, "you can place a building")
	game.pause()
	_check(game.state == game.State.PAUSED and SaveGame.exists(), "pausing saves the match")
	var clock: float = game.war.elapsed
	await _frames(5)
	_check(is_equal_approx(game.war.elapsed, clock), "time stands still while paused")
	game.hud.menus.quit_pressed.emit()
	await _frames(4)
	_check(current_scene.state == current_scene.State.TITLE, "you get back to the title")
	current_scene.hud.menus.continue_pressed.emit()
	await _frames(4)
	game = current_scene
	_check(game.state == game.State.PLAYING, "the match continues")
	_check(game.war.player().count(Balance.Kind.MINE, false) == 1, "your mine is still there")
	# A hundred things at once still give a handful of sounds, and an alarm is always heard.
	for round in 5:
		for what: String in Sound.BATTLE:
			Sound.play(what)
		for what: String in Sound.WHISPERS:
			Sound.play(what)
	var playing: Callable = func() -> Array: return Sound.me._voices.filter(func(v: AudioStreamPlayer) -> bool: return v.playing)
	_check(playing.call().size() <= Sound.MOST, "not too many sounds at once, now %d" % playing.call().size())
	var before_alarm: int = playing.call().size()
	Sound.play("siren")
	_check(playing.call().size() == before_alarm + 1, "an alarm is always heard")
	# Every speed, also slow motion.
	for speed: float in [0.25, 0.5, 1.0, 3.0]:
		game.hud.speed_chosen.emit(speed)
		await _frames(3)
		var before: float = game.war.elapsed
		var real := Time.get_ticks_usec()
		await create_timer(0.6, true, false, true).timeout
		var passed: float = (game.war.elapsed - before) / ((Time.get_ticks_usec() - real) / 1e6)
		_check(absf(passed / speed - 1.0) < 0.3, "at %.2fx the match runs at %.2fx" % [speed, passed])
	game.hud.speed_chosen.emit(1.0)
	game.show_handymen()
	await _frames(2)
	_check(game.hud.handyman_sheet.visible, "the handyman overview opens")
	game.hud.list_pressed.emit()
	await _frames(2)
	_check(game.hud.list_sheet.visible and not game.hud.handyman_sheet.visible, "the list of buildings opens")
	var last: Building = game.war.player().buildings.back()
	game.hud.list_sheet.chosen.emit(last)
	await _frames(2)
	_check(game.hud.building_sheet.visible and game.hud.building_sheet.building == last, "tapping a building in the list opens it")
	game.close_sheets()
	game.war.end_peace()
	await _frames(3)
	_check(game.state == game.State.BREACH, "ending the quiet start opens the breach")
	game.breach.time = Breach.END
	await _frames(3)
	_check(game.state == game.State.PLAYING and game.war.planets[1].in_play(), "the war starts after the breach")
	game.visit(game.war.planets[1])
	game.aim_at(game.war.planets[1], Vector3.BACK)
	_check(game.war.player().target == game.war.planets[1], "you can aim at the enemy")
	game.show_map()
	await _frames(2)
	game.war.arrive(game.war.planets[2])
	game.war.elapsed += game.war.time_left()
	await _frames(3)
	_check(game.state == game.State.OVER, "the match ends")
	_check(not SaveGame.exists(), "no save is left after the end")
	SaveGame.clear()


func _frames(count: int) -> void:
	for i in count:
		await process_frame


## A whole raid with taps: build the ship, choose, launch, watch, and defend against one.
func _raid_screen() -> void:
	SaveGame.path = "user://test%s.json" % OS.get_process_id()
	SaveGame.clear()
	var main: GDScript = load("res://scripts/main.gd")
	main.fixed_seed = 7
	main.task = {"length": 0, "difficulty": 1}
	change_scene_to_file("res://scenes/main.tscn")
	await _frames(4)
	var game := current_scene
	var war: War = game.war
	var me := war.player()
	war.breach.disconnect(game._on_breach)
	war.arrive(war.planets[1])
	war.elapsed = war.peace_time() + 60.0
	war.bots.clear()
	me.auto_fire = false
	for p: Planet in [me, war.planets[1]]:
		p.ore = 1e6
		p.energy = 1e5
		p.tech = {"weapons": 5, "energy": 5, "construction": 5}
		_put(p, Balance.Kind.BASE, [3, 0, 0])
		_put(p, Balance.Kind.PAD, [0, 0, 0])
	game.plan_raid()
	_check(not game.hud.raid_sheet.visible, "without a ship there is nothing to plan")
	var sheet: BuildingSheet = game.hud.building_sheet
	game.select(me.launch_pad())
	await _frames(2)
	sheet._nuke_button.pressed.emit()
	_check(me.launch_pad().craft >= 0.0, "the button orders the troopship")
	_run(war, 90.0)
	await _frames(2)
	sheet._nuke_button.pressed.emit()
	await _frames(3)
	var plan: RaidSheet = game.hud.raid_sheet
	_check(plan.visible and game.camera.focus == war.planets[1], "the plan opens above the enemy planet")
	_check(plan.goal != null, "with a first target")
	for i in 60:
		await process_frame
	var seen: Array = plan.foe.buildings.filter(func(b: Building) -> bool:
		return b.is_active() and not b.is_ship() and game.hud.overlay.faces_us(plan.foe, b.global_position, 0.4))
	_check(not seen.is_empty(), "there is a building in sight")
	if not seen.is_empty():
		var wish: Building = seen.back()
		game._tap(game.camera.unproject_position(wish.global_position + (plan.foe.global_basis * wish.dir).normalized() * 0.12))
		_check(plan.goal == wish, "tapping a building makes it the target")
	_check(plan.foe.landing_problem(plan.landing, plan.goal.dir) == "", "the ship can land there")
	plan._slider.value = 5
	await _frames(2)
	plan._go.pressed.emit()
	var raid := war.raid_from(me)
	_check(raid != null and raid.crew == 5, "the raid leaves with five soldiers")
	if raid == null:
		return
	await _frames(3)
	_check(game.hud._ours.visible and not plan.visible, "you see how long it takes")
	_until(war, func() -> bool: return raid.phase == Raid.Phase.GROUND)
	await _frames(3)
	_check(game.camera.focus == war.planets[1], "you watch your own landing")
	_until(war, func() -> bool: return war.raids.is_empty())
	await _frames(3)
	# Now the other way around.
	var foe := war.planets[1]
	_check(foe.order_troopship(foe.launch_pad()), "the enemy orders one too")
	_run(war, 90.0)
	var goal := me.nearest_building(Vector3.UP)
	var attack := war.send_raid(foe, me, Raid.Job.STEAL, 4, me.landing_near(goal.dir, goal.dir), goal)
	await _frames(3)
	_check(attack != null and game.hud._alarm.visible, "you are warned")
	game.hud._alarm.pressed.emit()
	_check(me.guard == attack, "one tap aims all weapons at it")
	await _frames(2)
	game.hud._alarm.pressed.emit()
	_check(me.guard == null, "another tap stops that")
	_until(war, func() -> bool: return war.raids.is_empty())
	await _frames(3)
	_check(not game.hud._alarm.visible, "the warning goes away")
	SaveGame.clear()
