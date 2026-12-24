extends Node3D
## Connects the match to the screen: touch, camera, sound, menus and saving.

enum State { TITLE, PLAYING, BREACH, PAUSED, OVER }

## After you let go the planet rolls on for a moment, but never faster than this (radians per second).
const MOST_SPIN := 1.8
const SPIN_BRAKE := 6.5
const TAP_DISTANCE := 18.0
const PICK_DISTANCE := 62.0
const SAVE_EVERY := 10.0

## What to do after the scene is loaded: {} for the title screen,
## {"continue": true}, or {"length": 1, "difficulty": 1}.
static var task := {}
## Set this to always get the same planets (used by the tests).
static var fixed_seed := -1

var state := State.TITLE
var war: War
var placing := -1
## 1 is normal, below 1 is slow motion.
var speed := 1.0
var _talk_wait := 3.0
var _tap_wait := 0.0
var _guard_wait := 0.0
var _scare_wait := 0.0
var breach: Breach

var _spin := Vector2.ZERO
var _fingers := {}
var _moved := 0.0
var _touch_start := Vector2.ZERO
var _grabbed: Asteroid
var _markers: Array[MeshInstance3D] = []
var _harbour_marks: Array[MeshInstance3D] = []
var _whistle_wait := 0.0
var _domes_up := 0
var _clock := 0.0
var _save_wait := SAVE_EVERY

@onready var camera: ViewCamera = $Camera
@onready var hud: Hud = $Hud
@onready var space: ShaderMaterial = $Space.environment.sky.sky_material


func _ready() -> void:
	add_child(Sound.new())
	war = War.new()
	add_child(war)
	_connect_hud()
	if task.is_empty():
		_show_title()
	else:
		_begin()
	task = {}


func _connect_hud() -> void:
	hud.planet_pressed.connect(func(i: int) -> void: visit(war.planets[i]))
	hud.main_pressed.connect(_on_main_button)
	hud.shield_pressed.connect(raise_shields)
	hud.fire_pressed.connect(fire_all)
	hud.auto_pressed.connect(_on_auto)
	hud.map_pressed.connect(show_map)
	hud.speed_chosen.connect(func(value: float) -> void:
		Sound.play("click")
		speed = value
		if value < 1.0:
			hud.say("Slow motion", Ui.BLUE))
	hud.handymen_pressed.connect(show_handymen)
	hud.launch_pressed.connect(launch_nuke)
	hud.guard_pressed.connect(_on_guard)
	hud.watch_pressed.connect(func() -> void: watch(war.raid_from(war.player())))
	hud.raid_sheet.closed.connect(close_sheets)
	hud.raid_sheet.launch_pressed.connect(launch_raid)
	hud.overlay.plan = hud.raid_sheet
	hud.list_pressed.connect(func() -> void:
		Sound.play("click")
		placing = -1
		close_sheets()
		hud.list_sheet.open())
	hud.list_sheet.closed.connect(close_sheets)
	hud.list_sheet.chosen.connect(func(b: Building) -> void:
		look_at_building(b)
		select(b))
	var crew := hud.handyman_sheet
	crew.closed.connect(close_sheets)
	crew.repair_pressed.connect(_send_handyman)
	crew.rebuild_pressed.connect(_on_rebuild)
	crew.repair_all_pressed.connect(func() -> void:
		var n := war.player().request_all_repairs()
		Sound.play("tap_workshop")
		hud.say("%d %s on the handyman's list" % [n, "building" if n == 1 else "buildings"], Ui.GREEN))
	crew.rebuild_all_pressed.connect(func() -> void:
		for b in war.player().damaged():
			if b.ruined:
				war.player().rebuild(b)
		Sound.play("place"))
	crew.show_pressed.connect(func(b: Building) -> void:
		look_at_building(b)
		select(b))
	hud.pause_pressed.connect(pause)
	hud.skip_pressed.connect(func() -> void: war.end_peace())
	hud.anywhere_pressed.connect(func() -> void: aim_at(camera.focus, Vector3.ZERO))
	hud.build_sheet.chosen.connect(choose_building)
	hud.build_sheet.closed.connect(close_sheets)
	var sheet := hud.building_sheet
	sheet.closed.connect(close_sheets)
	sheet.upgrade_pressed.connect(_on_upgrade)
	sheet.repair_pressed.connect(func() -> void: _send_handyman(sheet.building))
	sheet.rebuild_pressed.connect(func() -> void: _on_rebuild(sheet.building))
	sheet.sell_pressed.connect(_on_sell)
	sheet.research_pressed.connect(_on_research)
	sheet.nuclear_pressed.connect(func() -> void:
		if war.player().start_nuclear(sheet.building):
			Sound.play("electric")
			hud.say("The nuclear program has started", Color("ffd21f"), 4.0))
	sheet.missile_pressed.connect(func() -> void:
		if war.player().order_missile(sheet.building):
			Sound.play("tap_cannon")
			hud.say("The missile is being built in its silo", Color("ffd21f"), 4.0))
	sheet.launch_pressed.connect(launch_nuke)
	sheet.troopship_pressed.connect(func() -> void:
		if war.player().order_troopship(sheet.building):
			Sound.play("tap_pad")
			hud.say("The troopship is being built", Ui.GOLD, 4.0))
	sheet.raid_pressed.connect(plan_raid)
	hud.menus.start_pressed.connect(func(length: int, level: int) -> void: _reload({"length": length, "difficulty": level}))
	hud.menus.continue_pressed.connect(func() -> void: _reload({"continue": true}))
	hud.menus.resume_pressed.connect(resume)
	hud.menus.quit_pressed.connect(func() -> void: _reload({}))
	hud.menus.title_pressed.connect(func() -> void: _reload({}))


# --- Starting and stopping ---

func _show_title() -> void:
	var p := Planet.new()
	war.add_child(p)
	war.planets.append(p)
	p.setup(0, fixed_seed if fixed_seed >= 0 else randi() % 100000)
	p.settle()
	camera.focus = p
	camera.snap_to(war.planets)
	hud.show_game(false)
	hud.menus.title()


func _reload(next: Dictionary) -> void:
	Sound.play("click")
	task = next
	get_tree().reload_current_scene()


func _begin() -> void:
	var saved := SaveGame.read() if task.has("continue") else {}
	if saved.is_empty():
		var enemies := Reality.draw_enemies(SaveGame.setting("last_enemies", []))
		SaveGame.store_setting("last_enemies", enemies)
		war.start(task.get("length", 1), task.get("difficulty", 1), fixed_seed if fixed_seed >= 0 else randi() % 100000, enemies)
	else:
		war.from_save(saved)
		hud.lotte.told = saved.get("told", {})
	war.message.connect(_on_message)
	war.breach.connect(_on_breach)
	war.finished.connect(_on_finished)
	war.planet_lost.connect(_on_planet_lost)
	war.shot_fired.connect(_on_shot_fired)
	war.shot_landed.connect(_on_shot_landed)
	war.nuke_launched.connect(_on_nuke_launched)
	war.raid_news.connect(_on_raid_news)
	war.raid_hit.connect(_on_raid_hit)
	war.event_started.connect(func(kind: String) -> void: Sound.play("quake" if kind == "surge" else "alarm", -4.0))
	for p in war.planets:
		p.struck.connect(_on_struck.bind(p))
		p.dome_struck.connect(_on_dome_struck.bind(p))
	var me := war.player()
	me.building_done.connect(_on_building_done)
	me.building_ruined.connect(_on_building_ruined)
	me.research_done.connect(_on_research_done)
	camera.focus = me
	camera.snap_to(war.planets)
	hud.overlay.war = war
	hud.overlay.camera = camera
	hud.meet(war.planets)
	hud.menus.close()
	hud.show_game(true)
	_add_markers()
	state = State.PLAYING
	save()


func save() -> void:
	if state in [State.PLAYING, State.PAUSED] and not war.over:
		SaveGame.write(war, hud.lotte.told)


func pause() -> void:
	if state != State.PLAYING:
		return
	Sound.play("click")
	save()
	_release_fingers()
	state = State.PAUSED
	hud.menus.pause()


func resume() -> void:
	hud.menus.close()
	state = State.PLAYING


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if is_node_ready():
				save()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			pause()


# --- Every frame ---

func _process(delta: float) -> void:
	# Slow motion slows down everything in the world, but not the buttons and the camera.
	delta = minf(delta / Engine.time_scale, 0.1)
	Engine.time_scale = minf(speed, 1.0) if state == State.PLAYING else 1.0
	_clock += delta
	match state:
		State.PLAYING:
			for i in maxi(1, int(speed)):
				if state == State.PLAYING:
					war.step(delta * minf(speed, 1.0))
			_listen(delta)
			_chatter(delta * minf(speed, 1.0))
			_scare_wait -= delta
			hud.lotte.watch(delta, war)
			_save_wait -= delta
			if _save_wait <= 0.0:
				_save_wait = SAVE_EVERY
				save()
		State.PAUSED:
			Sound.tension(0.0, delta)
		State.TITLE:
			war.planets[0].rotate_y(delta * 0.05)
		State.BREACH:
			camera.shake = maxf(camera.shake, breach.shake)
	_turn_with_inertia(delta)
	_aim_weapons()
	_update_markers()
	_update_detail()
	camera.lift = 1.0 if hud.sheet_open() else (-0.8 if state == State.TITLE else 0.0)
	camera.tick(delta, war.planets)
	if state != State.TITLE:
		space.set_shader_parameter("tension", war.closeness() if war.peace_left() <= 0.0 else 0.0)
		if state != State.OVER:
			hud.refresh(delta, war, camera, speed, placing >= 0)


## Sounds that follow from what is going on, not from a single event.
func _listen(delta: float) -> void:
	Sound.tension(0.0 if war.peace_left() > 0.0 else 0.25 + 0.75 * war.closeness(), delta)
	_whistle_wait -= delta
	var here := camera.focus if camera.view == ViewCamera.View.PLANET else null
	for s in war.shots:
		if s.target == here and not s.heard and not s.info.beam and s.seconds_left() < 1.75:
			s.heard = true
			if _whistle_wait <= 0.0:
				_whistle_wait = 0.45
				Sound.play("incoming", -7.0, randf_range(0.85, 1.15))
		if s.is_nuke() and s.target == here and not s.filmed and s.seconds_left() < 2.5:
			# Turn the planet so you see the hit from the side.
			s.filmed = true
			_turn_to(s.target_dir, here, Vector3(0.12, 0.68, 0.72))
	var up := war.player().buildings.filter(func(b: Building) -> bool: return b.dome_up() and b.is_active()).size()
	if up < _domes_up:
		Sound.play("dome_down", -4.0)
	_domes_up = up


## The little people make themselves heard, softly, when you look at them.
func _chatter(delta: float) -> void:
	_talk_wait -= delta
	_tap_wait -= delta
	if camera.view != ViewCamera.View.PLANET or camera.focus == null or not camera.focus.in_play():
		return
	var p := camera.focus
	# The closer you are, the better you hear them.
	var volume := lerpf(-9.0, -20.0, smoothstep(ViewCamera.NEAR, ViewCamera.START, camera.zoom))
	var near := func(who: Person) -> bool: return who.visible and hud.overlay.faces_us(p, who.global_position, 0.25)
	if _tap_wait <= 0.0:
		var busy := p.handymen.filter(func(h: Handyman) -> bool: return h.at_work and near.call(h))
		if not busy.is_empty():
			_tap_wait = randf_range(1.0, 2.2)
			Sound.play("hammer", volume - 3.0, randf_range(0.9, 1.15))
			if _talk_wait <= 0.0:
				_talk_wait = randf_range(5.0, 10.0)
				var i := randi() % 4
				Sound.play("mumble_%d" % (i + 1), volume, randf_range(0.92, 1.12))
				hud.overlay.say(busy.pick_random(), [["Hmm, hmm...", "Where is my...", "This one goes here"].pick_random(),
					["Mm-hm!", "Who built this?", "Almost..."].pick_random(), "La la laaa", ["Aha!", "Good as new!", "Tadaa!"].pick_random()][i])
	# Soldiers get ready when something is on its way.
	if _guard_wait > 0.0:
		_guard_wait -= delta
	elif war.shots.any(func(s: Shot) -> bool: return s.target == p and not s.info.beam and s.seconds_left() < 3.0):
		var guards := p.people.filter(func(who: Person) -> bool: return who.role == Models.Role.SOLDIER and near.call(who))
		if not guards.is_empty():
			_guard_wait = randf_range(9.0, 16.0)
			Sound.play("rifle", volume + 4.0)
			get_tree().create_timer(0.45).timeout.connect(func() -> void: Sound.play("ready", volume + 1.0, randf_range(0.85, 1.1)))
			hud.overlay.say(guards.pick_random(), ["Ready!", "Incoming!", "Positions!", "Eyes up!"].pick_random())


## Whoever stands close to a hit gets a fright.
func _scare(p: Planet, dir: Vector3, size: float) -> void:
	if _scare_wait > 0.0 or camera.view != ViewCamera.View.PLANET or camera.focus != p:
		return
	var close: Array = p.people.filter(func(who: Person) -> bool:
		return who.visible and who.dir.angle_to(dir) < 0.28 + size and hud.overlay.faces_us(p, who.global_position, 0.1))
	close.append_array(p.handymen.filter(func(who: Person) -> bool: return who.dir.angle_to(dir) < 0.28 + size))
	if close.is_empty():
		return
	_scare_wait = randf_range(1.6, 3.5)
	Sound.play("aah_%d" % randi_range(1, 3), lerpf(-3.0, -11.0, smoothstep(ViewCamera.NEAR, ViewCamera.START, camera.zoom)), randf_range(0.85, 1.25))
	hud.overlay.say(close.pick_random(), ["Aaah!", "Aah!", "Yikes!", "Whoa!", "Not my hat!", "Run!", "Mommy!"].pick_random())


func _aim_weapons() -> void:
	for p in war.planets:
		if p.in_play() and p.target != null:
			p.aim_weapons(p.guard.global_position if war.can_hit_ship(p) else p.target.global_position)


func _update_detail() -> void:
	for p in war.planets:
		if state == State.BREACH and p == breach.planet:
			continue
		var distance := camera.global_position.distance_to(p.global_position)
		p.set_detail(distance < 24.0)
		p.show_people_shadows(distance < 9.0)
		p.people_fine = distance < 6.6
		p.terrain.set_cloud_fade(clampf((distance - 7.0) / 9.0, 0.12, 1.0))


# --- The breach ---

func _on_breach(p: Planet) -> void:
	_release_fingers()
	state = State.BREACH
	placing = -1
	close_sheets()
	hud.lotte.hush()
	hud.show_game(false)
	breach = Breach.new()
	war.add_child(breach)
	breach.setup(p)
	breach.finished.connect(_on_breach_done.bind(p))
	camera.view = ViewCamera.View.PLANET
	camera.focus = war.player()
	Sound.play("breach", 5.0)
	Sound.buzz(500)
	for when: float in [1.2, 2.1, 3.5, 4.3, 5.0, 5.5]:
		get_tree().create_timer(when).timeout.connect(Sound.buzz.bind(90 + int(when * 45)))
	get_tree().create_timer(6.0).timeout.connect(Sound.buzz.bind(1200))
	get_tree().create_timer(1.4).timeout.connect(func() -> void:
		if state == State.BREACH:
			camera.cinema_at = p.position + Vector3(0, 0, -2)
			camera.view = ViewCamera.View.CINEMA)


func _on_breach_done(p: Planet) -> void:
	if war.over:
		return
	war.arrive(p)
	camera.view = ViewCamera.View.PLANET
	hud.show_game(true)
	state = State.PLAYING
	hud.say("%s has broken through. The war begins!" % p.palette.name if p.index == 1
		else "%s has broken through as well!" % p.palette.name, Ui.RED, 5.0)
	save()


# --- Player actions ---

func close_sheets() -> void:
	hud.close_sheets()


func _on_main_button() -> void:
	Sound.play("click")
	if camera.view == ViewCamera.View.PLANET and camera.focus == war.player():
		placing = -1
		hud.build_sheet.open()
	else:
		visit(war.player())


func _on_auto() -> void:
	Sound.play("click")
	war.player().auto_fire = not war.player().auto_fire


func visit(p: Planet) -> void:
	if state != State.PLAYING or not p.in_play():
		return
	Sound.play("click")
	placing = -1
	var planning := hud.raid_sheet.visible and p != war.player()
	close_sheets()
	camera.view = ViewCamera.View.PLANET
	camera.focus = p
	camera.zoom = ViewCamera.START
	if planning:
		_plan_for(p)
	if p != war.player():
		hud.lotte.told["target"] = true


func show_map() -> void:
	if state != State.PLAYING:
		return
	if camera.view == ViewCamera.View.MAP:
		visit(war.player())
		return
	Sound.play("click")
	placing = -1
	close_sheets()
	camera.view = ViewCamera.View.MAP
	camera.map_zoom = 1.0


func aim_at(p: Planet, dir: Vector3, building: Building = null) -> void:
	war.player().target = p
	war.player().aim_for(dir, building)
	Sound.play("place")
	Sound.buzz(25)


func choose_building(kind: int) -> void:
	var problem := war.player().build_problem(kind)
	close_sheets()
	if problem != "":
		_refuse(problem)
		return
	placing = kind
	if kind == Balance.Kind.SHIP:
		_face_the_sea()
	hud.say("Tap a ring at sea to launch your Warship" if kind == Balance.Kind.SHIP
		else "Tap a ring to place your %s" % Balance.BUILDINGS[kind].name, Ui.GOLD, 5.0)


func place_at(slot: int) -> void:
	if war.player().start_building(placing, slot):
		Sound.play("place")
		Sound.buzz(30)
		hud.say("Your people are on their way")
	else:
		_refuse(war.player().build_problem(placing))
	placing = -1


func launch_at(dir: Vector3) -> void:
	if war.player().launch_ship(dir):
		Sound.play("ship_horn")
		Sound.play("splash", -4.0)
		Sound.buzz(30)
		hud.say("Your Warship is being built at sea")
		placing = -1
	else:
		var problem := war.player().build_problem(Balance.Kind.SHIP)
		_refuse("Tap open water, a bit away from the coast" if problem == "" else problem)


## Names of the sounds in the order of Balance.Kind.
const TAPS := ["tap_house", "tap_lab", "tap_base", "tap_mine", "tap_solar", "tap_cannon", "tap_laser", "tap_shield",
	"tap_workshop", "tap_wind", "tap_reactor", "ship_horn", "tap_pad"]


func select(b: Building) -> void:
	Sound.play(TAPS[b.kind], -8.0 if b.is_ship() else 0.0)
	hud.close_sheets()
	hud.building_sheet.open(b)
	hud.overlay.selected = b


func show_handymen() -> void:
	if hud.handyman_sheet.visible:
		close_sheets()
		return
	Sound.play("tap_workshop")
	placing = -1
	close_sheets()
	hud.handyman_sheet.show()


## Turns your planet until a building is in front.
func look_at_building(b: Building) -> void:
	camera.view = ViewCamera.View.PLANET
	camera.focus = war.player()
	_turn_to(b.dir)


func _turn_to(dir: Vector3, p: Planet = war.player(), front := Vector3(0.0, 0.3, 0.95)) -> void:
	_spin = Vector2.ZERO
	var from := p.global_basis.get_rotation_quaternion()
	var to := Quaternion((p.global_basis * dir).normalized(), front.normalized()) * from
	create_tween().tween_method(func(share: float) -> void: p.global_basis = Basis(from.slerp(to, share)), 0.0, 1.0, 0.5) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## If there is no water in sight, turn the planet to the nearest place to launch a ship.
func _face_the_sea() -> void:
	var p := war.player()
	var best := Vector3.ZERO
	var most := -INF
	for h in p.terrain.harbours():
		var facing := (p.global_basis * h).normalized().z
		if facing > most:
			most = facing
			best = h
	if best != Vector3.ZERO and most < 0.8:
		_turn_to(best)


func raise_shields() -> void:
	var p := war.player()
	if p.count(Balance.Kind.SHIELD) == 0:
		_refuse("Build a Shield Dome first")
	elif p.ready_domes().is_empty():
		_refuse("Shields are recharging")
	elif p.raise_domes() == 0:
		_refuse("Not enough energy")
	else:
		Sound.play("shield_up")
		Sound.buzz(60)


func fire_all() -> void:
	var p := war.player()
	if p.soldiers_used() == 0:
		_refuse("Build a Cannon or a Laser first")
	elif p.target == null:
		_refuse("There is nobody to fire at yet")
	elif p.loaded_weapons().is_empty():
		var weapons := p.buildings.filter(func(b: Building) -> bool: return Balance.is_weapon(b.kind) and b.is_active())
		_refuse("Reloading" if weapons.any(func(b: Building) -> bool: return b.manned)
			else "No soldiers to operate your weapons")
	else:
		var fired := 0
		for w in p.loaded_weapons():
			fired += 1 if war.launch(p, w) else 0
		if fired == 0:
			_refuse("Not enough energy")
		else:
			Sound.buzz(40)


func launch_nuke() -> void:
	if war.player().target == null:
		_refuse("There is nobody to fire at yet")
	elif war.launch_nuke(war.player()):
		close_sheets()


# --- Raids ---

func plan_raid() -> void:
	var me := war.player()
	var foe := me.target
	var problem := war.raid_problem(me, foe, Balance.RAID.fewest)
	if problem != "":
		_refuse(problem)
		return
	visit(foe)
	_plan_for(foe)


## Opens the plan with a target that you can see.
func _plan_for(foe: Planet) -> void:
	var sheet := hud.raid_sheet
	sheet.open(foe, war.player().raid_seats())
	if sheet.goal != null:
		return
	var front := (foe.global_basis.inverse() * Vector3(0, 0.25, 0.97)).normalized()
	var all := foe.buildings.filter(func(b: Building) -> bool: return b.is_active() and not b.is_ship())
	all.sort_custom(func(a: Building, b: Building) -> bool: return a.dir.dot(front) > b.dir.dot(front))
	for b: Building in all.slice(0, 8):
		if sheet.choose(b, _near_side(foe)) == "":
			if (foe.global_basis * b.dir).normalized().z < 0.6:
				_turn_to(b.dir, foe)
			return


## The part of a planet that is closest to the camera, a bit below the middle.
func _near_side(p: Planet) -> Vector3:
	return (p.global_basis.inverse() * Vector3(0, -0.5, 0.87)).normalized()


func _tap_plan(at: Vector2) -> void:
	var sheet := hud.raid_sheet
	var b := building_at(sheet.foe, at)
	var problem := ""
	if b != null:
		problem = sheet.choose(b, _near_side(sheet.foe))
	else:
		var ground := ground_at(sheet.foe, at)
		if ground == Vector3.ZERO:
			return
		if sheet.goal == null:
			problem = "Tap a building first"
		else:
			problem = sheet.foe.landing_problem(ground, sheet.goal.dir)
			if problem == "":
				sheet.landing = ground
	if problem != "":
		_refuse(problem)
	else:
		Sound.play("place")
		Sound.buzz(25)


func launch_raid() -> void:
	var sheet := hud.raid_sheet
	var me := war.player()
	var problem := war.raid_problem(me, sheet.foe, sheet.crew())
	if problem == "" and not is_instance_valid(sheet.goal):
		problem = "Choose a target"
	if problem == "":
		problem = sheet.foe.landing_problem(sheet.landing, sheet.goal.dir)
	if problem != "":
		_refuse(problem)
		return
	var pad := me.launch_pad()
	var goal := sheet.goal
	close_sheets()
	# See it leave.
	visit(me)
	_turn_to(pad.dir)
	war.send_raid(me, sheet.foe, sheet.job, sheet.crew(), sheet.landing, goal)


## Shows where a troopship or its soldiers are.
func watch(r: Raid) -> void:
	if r == null or state != State.PLAYING:
		return
	if r.phase == Raid.Phase.GROUND:
		if camera.view != ViewCamera.View.PLANET or camera.focus != r.foe:
			visit(r.foe)
		camera.zoom = minf(camera.zoom, 7.2)
		_turn_to(r.landing.slerp(r.goal.dir, 0.4) if is_instance_valid(r.goal) else r.landing, r.foe, Vector3(0, 0.2, 0.98))
	elif camera.view != ViewCamera.View.MAP:
		show_map()


func _on_guard() -> void:
	var r := war.raid_on(war.player())
	if r == null:
		return
	if r.phase == Raid.Phase.GROUND:
		watch(r)
		return
	var me := war.player()
	me.guard = null if me.guard == r else r
	Sound.play("tap_cannon" if me.guard else "click")
	Sound.buzz(25)


func _raid_at(at: Vector2) -> Raid:
	for r in war.raids:
		if r.foe == war.player() and r.flying() and not camera.is_position_behind(r.global_position) \
				and camera.unproject_position(r.global_position).distance_to(at) < 52.0:
			return r
	return null


func _on_raid_hit(r: Raid) -> void:
	Effects.explosion(self, r.global_position, Planet.random_dir(), 0.35)
	Sound.play("explosion", _volume_for(r.foe) - 5.0)


func _on_raid_news(r: Raid, what: String) -> void:
	var ours := r.home == war.player()
	var theirs := r.foe == war.player()
	var foe_name: String = r.foe.palette.name
	var home_name: String = r.home.palette.name
	match what:
		"left":
			r.rifle.connect(_on_rifle.bind(r))
			Sound.play("troopship", _volume_for(r.home) + 1.0)
			if camera.view == ViewCamera.View.PLANET and camera.focus == r.home:
				Effects.launch(self, r.global_position, (r.global_position - r.home.global_position).normalized(), 2.0)
				camera.shake = maxf(camera.shake, 0.45)
			if ours:
				Sound.buzz(250)
				hud.say("%d soldiers are on their way to %s" % [r.crew, foe_name], Ui.BLUE, 5.0)
			elif theirs:
				Sound.play("alarm")
				Sound.buzz(500)
				hud.say("%s sends a troopship with %d soldiers!" % [home_name, r.crew], Ui.RED, 6.0)
				if not hud.lotte.once("raid", "A troopship from %s! Tap the red bar and all our weapons aim at it once it is in range. Domes do not stop soldiers." % home_name):
					hud.lotte.say("%s sends another troopship. Shoot it down, or get ready to fight on the ground!" % home_name)
			else:
				hud.say("%s sends a troopship to %s" % [home_name, foe_name], Ui.GOLD, 4.0)
		"landed":
			if ours or theirs:
				var up := (r.foe.global_basis * r.landing).normalized()
				Effects.launch(self, r.foe.to_global(r.landing * (Balance.PLANET_RADIUS + 0.1)), up, 1.8)
				Sound.play("troopship_land", _volume_for(r.foe) + 1.0)
				Sound.buzz(200)
				hud.say("%d soldiers have landed on %s" % [r.crew, foe_name] if ours else "%d raiders have landed!" % r.crew, Ui.BLUE if ours else Ui.RED, 5.0)
				# Watch your own landing, unless you are busy.
				if ours and placing < 0 and not hud.sheet_open():
					watch(r)
		"job":
			var tale := "%s sabotaged" % r.goal.title() if r.job == Raid.Job.SABOTAGE else "%s ore stolen" % Ui.number(r.loot())
			if ours:
				Sound.play("upgrade_big")
				hud.say("%s! Now get back to the ship" % tale, Ui.GREEN, 5.0)
			elif theirs:
				Sound.play("ore" if r.job == Raid.Job.STEAL else "error")
				hud.say("%s! They run back to their ship" % tale, Ui.RED, 5.0)
		"leaving":
			Sound.play("troopship", _volume_for(r.foe) - 1.0)
			if theirs and r.loot() > 0:
				hud.say("Shoot the troopship down and we get our ore back!", Ui.GOLD, 5.0)
		"home":
			if ours:
				Sound.play("troopship_land", _volume_for(r.home))
				Sound.play("win", -8.0)
				Sound.buzz(150)
				hud.say("%d soldiers are home%s" % [r.crew, " with %s ore!" % Ui.number(r.loot()) if r.loot() > 0 else ""], Ui.GREEN, 5.0)
		"shot_down":
			Effects.explosion(self, r.global_position, Planet.random_dir(), 1.5)
			Sound.play("big_boom", _volume_for(r.foe) + 1.0)
			if ours or theirs:
				Sound.buzz(400)
				hud.say("Our troopship was shot down" if ours else "The troopship is shot down!", Ui.RED if ours else Ui.GREEN, 5.0)
		"lost":
			if ours:
				hud.say("None of our soldiers made it back", Ui.RED, 5.0)
			elif theirs:
				Sound.play("built")
				hud.say("The raiders are defeated!", Ui.GREEN, 5.0)


func _on_rifle(at: Vector3, r: Raid) -> void:
	Sound.play("gunfire", _volume_for(r.foe) - 9.0, randf_range(0.85, 1.2))
	if randf() < 0.3 and camera.view == ViewCamera.View.PLANET and camera.focus == r.foe:
		Effects.explosion(self, at + (at - r.foe.global_position).normalized() * 0.09, (at - r.foe.global_position).normalized(), 0.05)


func _refuse(why: String) -> void:
	hud.say(why, Ui.RED)
	Sound.play("error")


func _on_upgrade(path: int) -> void:
	var p := war.player()
	var b := hud.building_sheet.building
	var problem := p.upgrade_problem(b, path)
	var title: String = Upgrades.next(b.kind, b.tiers, path)[0]
	if p.buy_upgrade(b, path):
		var tier: int = b.tiers[path]
		Effects.upgraded(b, path, tier)
		Sound.play("upgrade_big" if tier >= 3 else "upgrade", 0.0, 1.0 + 0.04 * path)
		Sound.buzz(45 + 40 * tier)
		if tier >= 3:
			camera.shake = maxf(camera.shake, 0.12 * tier)
		hud.say("%s!" % title, Upgrades.COLORS[path])
	else:
		_refuse({"Needs research": "Research %s tier %d in a Lab first" % [
				String(Balance.FIELDS[Balance.BUILDINGS[b.kind].field]).to_lower(), b.tiers[path] + 1],
			"Path closed": "A building can follow two paths, and only one past tier 2"}.get(problem, problem))


func _send_handyman(b: Building) -> void:
	if war.player().request_repair(b):
		Sound.play("tap_workshop")
		hud.say("A handyman is on his way" if war.player().free_handymen() > 0 else "On the list. All handymen are busy", Ui.GREEN)


func _on_rebuild(b: Building) -> void:
	if war.player().rebuild(b):
		Sound.play("place")


func _on_sell() -> void:
	war.player().sell(hud.building_sheet.building)
	Sound.play("ore")
	close_sheets()


func _on_research(field: String) -> void:
	if war.player().start_research(field):
		Sound.play("click")


# --- News from the match ---

func _on_message(text: String, tone: String) -> void:
	hud.say(text, {"alarm": Ui.RED, "event": Ui.GOLD, "good": Ui.GREEN}.get(tone, Ui.TEXT), 5.0)
	if tone == "alarm":
		Sound.play("alarm")
		Sound.buzz(200)


## Sounds from planets you are not looking at are softer.
func _volume_for(p: Planet) -> float:
	if camera.view == ViewCamera.View.PLANET and camera.focus == p:
		return 0.0
	return -9.0 if p == war.player() else -16.0


func _on_shot_fired(from: Planet, weapon: Building) -> void:
	var volume := _volume_for(from) - 4.0
	var path := weapon.main_path()
	var tier := weapon.best_tier()
	if weapon.kind == Balance.Kind.LASER:
		Sound.play("laser" if tier < 3 or path == 1 else ("laser_heavy" if path == 0 else "laser_rift"), volume)
		return
	if tier == 0:
		Sound.play("cannon", volume - 3.0)
		Sound.play("rocket", volume)
	else:
		# Every path has its own roar, and it gets deeper with the tiers.
		Sound.play(["rocket_heavy", "rocket_fast", "rocket_guided"][path], volume - [5.0, 1.0, 1.0][path], 1.12 - 0.05 * tier)
	if camera.view == ViewCamera.View.PLANET and camera.focus == from:
		var up := (from.global_basis * weapon.dir).normalized()
		Effects.launch(self, weapon.global_position + up * 0.32, up, 0.7 + 0.16 * tier)
		if path == 0 and tier >= 3:
			camera.shake = maxf(camera.shake, 0.09 * tier)


func _on_nuke_launched(shot: Shot) -> void:
	var mine := shot.source == war.player()
	Sound.play("nuke_launch", _volume_for(shot.source) + 2.0)
	if camera.view == ViewCamera.View.PLANET and camera.focus == shot.source:
		Effects.launch(self, shot.position, (shot.position - shot.source.position).normalized(), 2.6)
		camera.shake = maxf(camera.shake, 0.7)
	if mine:
		Sound.buzz(400)
		hud.say("Nuclear missile launched at %s" % shot.target.palette.name, Color("ffd21f"), 5.0)
	elif shot.target == war.player():
		Sound.play("siren", 2.0)
		Sound.buzz(900)
		hud.say("NUCLEAR MISSILE COMING! %d seconds" % ceili(shot.seconds_left()), Ui.RED, 7.0)
		hud.lotte.say("%s has fired a nuclear missile at us! Watch the countdown and raise the SHIELD just before it lands." % shot.source.palette.name)
	else:
		hud.say("%s has launched a nuclear missile at %s" % [shot.source.palette.name, shot.target.palette.name], Ui.GOLD, 5.0)


func _on_shot_landed(shot: Shot, result: String) -> void:
	if shot.is_nuke():
		_on_nuke_landed(shot)
	if shot.info.drain > 0.0 and result == "hit":
		Sound.play("electric", _volume_for(shot.target) - 5.0)


func _on_nuke_landed(shot: Shot) -> void:
	var p := shot.target
	var up := (p.global_basis * shot.target_dir).normalized()
	Effects.mushroom(p, p.global_position + up * (Balance.PLANET_RADIUS + 0.05), up)
	Sound.play("nuke_hit", _volume_for(p) * 0.5 + 5.0)
	Sound.buzz(1500 if p == war.player() else 500)
	var here := camera.view == ViewCamera.View.PLANET and camera.focus == p
	hud.flash(0.95 if here else 0.3)
	camera.shake = maxf(camera.shake, 1.3 if here else 0.4)


func _on_struck(at: Vector3, size: float, p: Planet) -> void:
	_scare(p, p.to_local(at).normalized(), size)
	var up := (at - p.global_position).normalized()
	var at_sea := p.terrain.is_sea(p.to_local(at).normalized())
	if at_sea:
		Effects.splash(self, at, up, 0.7 + size * 4.0)
		Sound.play("splash", _volume_for(p) - 5.0 + size * 25.0)
	if not at_sea or size > 0.1:
		Effects.explosion(self, at, up, 0.35 + size * 5.0)
	if size >= 0.2:
		Sound.play("big_boom", _volume_for(p) - 6.0)
	elif not at_sea:
		Sound.play("explosion", _volume_for(p) - 8.0 + minf(size, 0.2) * 45.0)
	if camera.view == ViewCamera.View.PLANET and camera.focus == p:
		camera.shake = maxf(camera.shake, minf(0.9, size * 3.2))
	if p == war.player() and size > 0.1:
		Sound.buzz(int(size * 400.0))


func _on_dome_struck(at: Vector3, p: Planet) -> void:
	Sound.play("shield_hit", _volume_for(p) - 3.0)
	Effects.explosion(self, at, (at - p.global_position).normalized(), 0.3)


func _on_building_done(b: Building) -> void:
	Sound.play("built", -3.0)
	if b.is_ship():
		Sound.play("ship_horn", -4.0)
	hud.say("%s ready" % b.title(), Ui.GREEN)


func _on_building_ruined(b: Building) -> void:
	Sound.play("explosion", 2.0)
	Sound.buzz(180)
	hud.say("%s destroyed" % b.title(), Ui.RED)


func _on_research_done(field: String, tier: int) -> void:
	Sound.play("built")
	if field == Planet.NUCLEAR:
		Sound.play("upgrade_big")
		hud.say("The Lab knows how to build a nuclear missile!", Color("ffd21f"), 5.0)
		return
	hud.say("%s tier %d unlocked" % [Balance.FIELDS[field], tier], Ui.BLUE, 4.0)


func _on_planet_lost(p: Planet) -> void:
	Effects.shatter(war, p)
	p.hide()
	Sound.play("shatter", 4.0)
	Sound.buzz(900)
	camera.shake = 1.1
	if camera.view == ViewCamera.View.PLANET and camera.focus == p and p != war.player():
		camera.view = ViewCamera.View.MAP


func _on_finished(won: bool, collided: bool) -> void:
	state = State.OVER
	placing = -1
	close_sheets()
	SaveGame.clear()
	hud.show_game(false)
	camera.view = ViewCamera.View.MAP
	if collided:
		await _crash()
	await get_tree().create_timer(3.0).timeout
	Sound.play("win" if won else "lose")
	hud.menus.end(won, collided, roundi(war.elapsed / 60.0))


## The planets grind into each other. Only the strongest is left.
func _crash() -> void:
	Sound.play("quake", 4.0)
	Sound.buzz(1500)
	var best := war.strongest()
	var pull := create_tween().set_parallel()
	for p in war.planets:
		if p.alive() and p != best:
			pull.tween_property(p, "position", best.position + (p.position - best.position) * 0.72, 3.0) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for i in 6:
		get_tree().create_timer(i * 0.5).timeout.connect(func() -> void: camera.shake = 0.8)
	await get_tree().create_timer(3.0).timeout
	for p in war.planets:
		if p.alive() and p != best:
			_on_planet_lost(p)


# --- Touch ---

func _unhandled_input(event: InputEvent) -> void:
	if state != State.PLAYING:
		return
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		_on_drag(event)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_by(0.92)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_by(1.08)
	elif event is InputEventMagnifyGesture:
		_zoom_by(1.0 / event.factor)


func _release_fingers() -> void:
	_fingers.clear()
	_grabbed = null
	_spin = Vector2.ZERO


func _on_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if _fingers.is_empty():
			_moved = 0.0
			_spin = Vector2.ZERO
			_touch_start = event.position
			_grabbed = _asteroid_at(event.position)
		else:
			_moved = INF
			_grabbed = null
		_fingers[event.index] = event.position
	elif _fingers.has(event.index):
		_fingers.erase(event.index)
		if not _fingers.is_empty() or event.canceled:
			return
		if is_instance_valid(_grabbed) and _grabbed in war.asteroids:
			_use_asteroid(event.position)
		elif _moved < TAP_DISTANCE:
			_tap(event.position)
		_grabbed = null


func _on_drag(event: InputEventScreenDrag) -> void:
	if _fingers.size() == 2:
		var before := _finger_gap()
		_fingers[event.index] = event.position
		if before > 1.0:
			_zoom_by(before / maxf(1.0, _finger_gap()))
		return
	_fingers[event.index] = event.position
	_moved += event.relative.length()
	if _fingers.size() == 1 and _moved > TAP_DISTANCE and _grabbed == null:
		var amount: Vector2 = event.relative * camera.turn_per_pixel()
		_turn(amount)
		_spin = _spin.lerp(event.velocity * camera.turn_per_pixel(), 0.4)


func _finger_gap() -> float:
	var p := _fingers.values()
	return p[0].distance_to(p[1])


func _zoom_by(factor: float) -> void:
	if camera.view == ViewCamera.View.MAP:
		camera.map_zoom = clampf(camera.map_zoom * factor, 0.45, 1.5)
	else:
		camera.zoom = clampf(camera.zoom * factor, ViewCamera.NEAR, ViewCamera.FAR)


func _turn(amount: Vector2) -> void:
	if camera.view == ViewCamera.View.MAP:
		camera.map_turn.x = clampf(camera.map_turn.x - amount.x, -1.3, 1.3)
		camera.map_turn.y = clampf(camera.map_turn.y + amount.y, 0.15, 1.45)
	elif camera.focus:
		camera.focus.global_basis = (Basis(Vector3.UP, amount.x) * Basis(Vector3.RIGHT, amount.y)
			* camera.focus.global_basis).orthonormalized()


func _turn_with_inertia(delta: float) -> void:
	if state == State.PLAYING and _fingers.is_empty() and _spin.length() > 0.02:
		_turn(_spin.limit_length(MOST_SPIN) * delta)
	_spin *= exp(-delta * SPIN_BRAKE)


func _tap(at: Vector2) -> void:
	if camera.view == ViewCamera.View.MAP:
		var p := planet_at(at)
		if p:
			visit(p)
		return
	var me := war.player()
	if hud.raid_sheet.visible and camera.focus == hud.raid_sheet.foe:
		_tap_plan(at)
		return
	if _raid_at(at) != null:
		_on_guard()
		return
	if camera.focus == me and placing == Balance.Kind.SHIP:
		var water := ground_at(me, at)
		if water != Vector3.ZERO:
			launch_at(water)
			return
	elif camera.focus == me and placing >= 0:
		var slot := slot_at(at)
		if slot >= 0:
			place_at(slot)
			return
	var here := building_at(camera.focus, at)
	if here != null:
		if camera.focus == me:
			placing = -1
			select(here)
		else:
			aim_at(camera.focus, here.dir, here)
		return
	var ground := ground_at(camera.focus, at)
	if ground != Vector3.ZERO:
		if camera.focus != me:
			aim_at(camera.focus, ground)
		elif hud.sheet_open():
			close_sheets()
		return
	var other := planet_at(at)
	if other != null and other != camera.focus:
		visit(other)
	elif hud.sheet_open():
		close_sheets()


func _asteroid_at(at: Vector2) -> Asteroid:
	var best: Asteroid = null
	var closest := 75.0
	for a in war.asteroids:
		if camera.is_position_behind(a.global_position):
			continue
		var d := camera.unproject_position(a.global_position).distance_to(at)
		if d < closest:
			closest = d
			best = a
	return best


func _use_asteroid(at: Vector2) -> void:
	var screen := camera.unproject_position(_grabbed.global_position)
	if at.distance_to(_touch_start) > 60.0 and war.player().target != null:
		war.fling_asteroid(_grabbed)
		Sound.play("fling")
		Sound.buzz(80)
		hud.overlay.pop(screen, "INCOMING!", Ui.RED)
	else:
		var worth := war.mine_asteroid(_grabbed)
		Sound.play("ore")
		Sound.buzz(40)
		hud.overlay.pop(screen, "+%s ore" % Ui.number(worth), Ui.GOLD)


func planet_at(at: Vector2) -> Planet:
	var best: Planet = null
	var nearest := INF
	for p in war.planets:
		if not p.in_play() or camera.is_position_behind(p.global_position):
			continue
		var c := camera.unproject_position(p.global_position)
		var r := camera.unproject_position(p.global_position + camera.global_basis.x * 3.2).distance_to(c)
		var far := camera.global_position.distance_to(p.global_position)
		if c.distance_to(at) < maxf(r, 48.0) and far < nearest:
			nearest = far
			best = p
	return best


## The building on the visible side closest to a point on screen.
func building_at(p: Planet, at: Vector2) -> Building:
	var best: Building = null
	var closest := clampf(420.0 / camera.zoom, 34.0, PICK_DISTANCE)
	for b in p.buildings:
		var spot := b.global_position + (p.global_basis * b.dir).normalized() * 0.12
		if not hud.overlay.faces_us(p, spot):
			continue
		var d := camera.unproject_position(spot).distance_to(at)
		if d < closest:
			closest = d
			best = b
	return best


## Direction of the ground under a point on screen, in the planet's own space, or zero.
func ground_at(p: Planet, at: Vector2) -> Vector3:
	var from := camera.project_ray_origin(at)
	var ray := camera.project_ray_normal(at)
	var hit := Geometry3D.segment_intersects_sphere(from, from + ray * 200.0, p.global_position, Balance.PLANET_RADIUS + 0.1)
	return Vector3.ZERO if hit.is_empty() else p.to_local(hit[0]).normalized()


func slot_at(at: Vector2) -> int:
	var best := -1
	var closest := PICK_DISTANCE
	for i in war.player().free_slots(placing as Balance.Kind):
		if not slot_visible(i):
			continue
		var d := slot_screen_position(i).distance_to(at)
		if d < closest:
			closest = d
			best = i
	return best


func slot_screen_position(slot: int) -> Vector2:
	return camera.unproject_position(_markers[slot].global_position)


func slot_visible(slot: int) -> bool:
	return hud.overlay.faces_us(war.player(), _markers[slot].global_position, 0.12)


# --- Building spots ---

func _add_markers() -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.2
	ring.outer_radius = 0.25
	ring.rings = 24
	ring.ring_segments = 5
	var look := ModelKit.light_material(Ui.BLUE, 1.3)
	var water := ModelKit.light_material(Color("7affea"), 1.4)
	var slots := war.player().terrain.slots.size()
	var spots: Array[Vector3] = []
	spots.append_array(war.player().terrain.slots)
	spots.append_array(war.player().terrain.harbours())
	for i in spots.size():
		var dir := spots[i]
		var m := MeshInstance3D.new()
		m.mesh = ring
		m.material_override = look if i < slots else water
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.basis = Planet.upright(dir)
		m.position = dir * (Balance.PLANET_RADIUS + 0.14)
		m.visible = false
		war.player().add_child(m)
		(_markers if i < slots else _harbour_marks).append(m)


func _update_markers() -> void:
	if _markers.is_empty():
		return
	var free := war.player().free_slots(placing as Balance.Kind) if placing >= 0 and placing != Balance.Kind.SHIP else ([] as Array[int])
	var pulse := 1.0 + 0.1 * sin(_clock * 6.0)
	for m in _harbour_marks:
		m.visible = placing == Balance.Kind.SHIP
		if m.visible:
			var dir := m.position.normalized()
			m.position = dir * (Balance.PLANET_RADIUS + 0.05)
			m.basis = Planet.upright(dir).scaled(Vector3.ONE * pulse)
	# A bigger ring for a bigger building.
	var wide := clampf(float(Balance.BUILDINGS[maxi(placing, 0)].room) / 0.1, 0.65, 0.95)
	for i in _markers.size():
		var m := _markers[i]
		m.visible = i in free
		if m.visible:
			var dir := war.player().terrain.slots[i]
			m.position = dir * (war.player().terrain.surface_radius(dir) + 0.05)
			m.basis = Planet.upright(dir).scaled(Vector3.ONE * pulse * wide)
