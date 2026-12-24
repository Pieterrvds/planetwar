extends SceneTree
## Plays complete matches without graphics and checks rules and balance.
## Run: godot --headless --path . -s tests/balance_test.gd

const MATCHES := 12
const STEP := 0.1
const LIMIT := 1500.0

var failures := 0


func _initialize() -> void:
	# "quick" builds when it can, "casual" thinks as long as the bot, "idle" does nothing.
	await _series("quick", Vector2(1.0, 3.0), Vector2(0.5, 2.0))
	await _series("casual", Vector2(5.0, 10.0), Vector2(2.0, 7.0))
	await _series("idle", Vector2(INF, INF), Vector2(INF, INF))
	print("FAILED" if failures else "ALL OK")
	quit(1 if failures else 0)


func _series(style: String, build_pause: Vector2, fire_pause: Vector2) -> void:
	var wins := 0
	var total := 0.0
	var longest := 0.0
	for i in MATCHES:
		var r: Array = await _match(i + 1, style, build_pause, fire_pause)
		wins += 1 if r[0] else 0
		total += r[1]
		longest = maxf(longest, r[1])
	print("%-7s wins %d/%d, average match %.1f min, longest %.1f min"
		% [style, wins, MATCHES, total / MATCHES / 60.0, longest / 60.0])
	if style == "quick":
		_check(wins >= MATCHES * 0.7, "a quick player should usually win")
	if style == "idle":
		_check(wins == 0, "doing nothing should always lose")


func _match(number: int, style: String, build_pause: Vector2, fire_pause: Vector2) -> Array:
	var script: GDScript = load("res://scripts/main.gd")
	script.fixed_seed = number
	script.skip_title = true
	var game: Node3D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	_check(game.player.terrain.slots.size() == PlanetTerrain.SLOT_COUNT, "planet %d has too few spots" % number)
	var stand_in := Bot.new(game.player)
	var build_wait := build_pause.x
	var fire_wait := fire_pause.x
	var time := 0.0
	while game.state == 1 and time < LIMIT:
		game.step(STEP)
		time += STEP
		build_wait -= STEP
		fire_wait -= STEP
		if style != "idle" and build_wait <= 0.0:
			var free: Array[int] = game.player.free_slots()
			if not free.is_empty() and game.player.start_building(stand_in._next_kind(), free.pick_random()):
				build_wait = randf_range(build_pause.x, build_pause.y)
		if style != "idle" and fire_wait <= 0.0 and not game.player.loaded_cannons().is_empty():
			game.player_fire()
			fire_wait = randf_range(fire_pause.x, fire_pause.y)
		_check(game.player.ore >= 0.0 and game.player.energy >= 0.0, "stock went below zero")
	_check(game.state == 2, "match %d (%s) never ended" % [number, style])
	var won: bool = game.enemy.hp <= 0.0
	game.queue_free()
	await process_frame
	return [won, time]


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("  problem: ", message)
