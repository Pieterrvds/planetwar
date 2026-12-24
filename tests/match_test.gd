extends SceneTree
## Checks the rules that are easy to break: saving, repairs, the breach, craters, reactors and restarting.
## Run: godot --headless --path . -s tests/match_test.gd

var _failed := 0


func _initialize() -> void:
	PlanetTerrain.blind = true
	await process_frame
	for test: Callable in [_craters, _handyman, _breach, _reactor, _upgrades, _saving, _idle_player, _screens]:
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
	me.start_building(Balance.Kind.MINE, me.free_slots()[0])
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
	# The two free spots closest to each other.
	var best := [0, 0, INF]
	for i in me.free_slots():
		for j in me.free_slots():
			var apart := me.terrain.slots[i].angle_to(me.terrain.slots[j])
			if i != j and apart < best[2]:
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


func _saving() -> void:
	SaveGame.path = "user://test_match.json"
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
	SaveGame.path = "user://test_match.json"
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
	game.place_at(game.war.player().free_slots()[0])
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
