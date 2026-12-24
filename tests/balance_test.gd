extends SceneTree
## Plays complete matches without graphics and checks rules and balance.
## Run: godot --headless --path . -s tests/balance_test.gd -- [length 0-2] [difficulty 0-2] [matches] [first match] [trace]
## Without arguments it plays quick and standard matches on every difficulty.

const STEP := 0.25

var failures := 0
var trace := false
var _raids := {}


func _initialize() -> void:
	PlanetTerrain.blind = true
	await process_frame
	var args := OS.get_cmdline_user_args()
	if args.size() >= 3:
		trace = args.size() > 4
		_series("bot", int(args[0]), int(args[1]), int(args[2]), int(args[3]) if args.size() > 3 else 1)
	else:
		for level in 3:
			_series("bot", 0, level, 4)
		_series("bot", 1, 1, 3)
		_series("idle", 0, 1, 3)
	print("FAILED" if failures else "ALL OK")
	quit(1 if failures else 0)


## "bot" lets a computer play your side with an average pace, "idle" does nothing at all.
func _series(style: String, length: int, level: int, matches: int, first := 1) -> void:
	var wins := 0
	var minutes: Array[int] = []
	var crashes := 0
	var lost: Array[int] = []
	for i in matches:
		var r := _match(first + i, style, length, level)
		wins += 1 if r.won else 0
		crashes += 1 if r.collided else 0
		minutes.append(roundi(r.time / 60.0))
		lost.append(r.ruins)
	print("%-8s %-6s %-4s wins %d/%d, minutes %s, reached the collision %d, buildings lost %s" % [Balance.LENGTHS[length].name,
		Balance.DIFFICULTIES[level].name, style, wins, matches, minutes, crashes, lost])
	print("   raids: ", _raids)
	_raids.clear()
	if style == "idle":
		_check(wins == 0, "doing nothing should always lose")


func _match(number: int, style: String, length: int, level: int) -> Dictionary:
	seed(number * 31 + length * 7 + level)
	var war := War.new()
	root.add_child(war)
	war.start(length, level, number * 1000)
	var result := {}
	war.finished.connect(func(won: bool, collided: bool) -> void: result.merge({"won": won, "collided": collided}))
	war.breach.connect(func(p: Planet) -> void: war.arrive(p))
	var ruins := [0]
	var me := war.player()
	me.building_ruined.connect(func(_b: Building) -> void: ruins[0] += 1)
	_check(me.terrain.slots.size() >= PlanetTerrain.SLOT_COUNT, "planet %d has too few spots" % number)
	var level_info: Dictionary = Balance.DIFFICULTIES[level]
	var stand_in := Bot.new(me, 1.2, 0.0, 0, level_info.raids, 0.5)
	war.raid_news.connect(func(r: Raid, what: String) -> void:
		var key := ("our " if r.home == me else ("on us " if r.foe == me else "others ")) + what
		_raids[key] = _raids.get(key, 0) + 1)
	me.auto_fire = false
	var minute := 0
	while result.is_empty() and war.elapsed < war.peace_time() + war.total_time() + 10.0:
		if style == "bot":
			stand_in.tick(STEP, war)
			for a in war.asteroids.duplicate():
				if randf() < 0.01:
					war.mine_asteroid(a)
		war.step(STEP)
		for p in war.planets:
			_check(p.ore >= -0.01 and p.energy >= -0.01, "stock went below zero")
			_check(p.soldiers_used() <= p.soldiers() + 60, "too many weapons")
		if trace and int(war.elapsed / 240.0) > minute:
			minute = int(war.elapsed / 240.0)
			print("  %3d min, lost %d buildings " % [minute * 4, ruins[0]], "  |  ".join(war.planets.map(func(p: Planet) -> String:
				return "%3d%% ore+%.0f en+%.0f pop%d b%d up%d ruin%d tech%d men%d" % [100 * p.hp / p.max_hp, p.ore_rate(),
					p.energy_rate(), p.population, p.buildings.size(),
					p.buildings.reduce(func(n: int, b: Building) -> int: return n + b.tiers[0] + b.tiers[1] + b.tiers[2], 0),
					p.buildings.filter(func(b: Building) -> bool: return b.ruined).size(),
					p.tech.weapons + p.tech.energy + p.tech.construction, p.handymen.size()])))
	_check(not result.is_empty(), "match %d never ended" % number)
	result["time"] = war.elapsed
	result["ruins"] = ruins[0]
	war.free()
	return result


func _check(ok: bool, text: String) -> void:
	if not ok:
		failures += 1
		if failures < 20:
			printerr("  problem: ", text)
