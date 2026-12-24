extends Node3D
## Connects the match to the screen: touch, camera, sound, menus and saving.

enum State { TITLE, PLAYING, BREACH, PAUSED, OVER }

const TURN_SPEED := 0.0062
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
var speed := 1
var breach: Breach

var _spin := Vector2.ZERO
var _fingers := {}
var _moved := 0.0
var _touch_start := Vector2.ZERO
var _grabbed: Asteroid
var _markers: Array[MeshInstance3D] = []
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
	hud.speed_pressed.connect(func() -> void:
		Sound.play("click")
		speed = speed % 3 + 1)
	hud.pause_pressed.connect(pause)
	hud.skip_pressed.connect(func() -> void: war.end_peace())
	hud.anywhere_pressed.connect(func() -> void: aim_at(camera.focus, Vector3.ZERO))
	hud.build_sheet.chosen.connect(choose_building)
	hud.build_sheet.closed.connect(close_sheets)
	var sheet := hud.building_sheet
	sheet.closed.connect(close_sheets)
	sheet.upgrade_pressed.connect(_on_upgrade)
	sheet.repair_pressed.connect(_on_repair)
	sheet.rebuild_pressed.connect(_on_rebuild)
	sheet.sell_pressed.connect(_on_sell)
	sheet.research_pressed.connect(_on_research)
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
	delta = minf(delta, 0.1)
	_clock += delta
	match state:
		State.PLAYING:
			for i in speed:
				if state == State.PLAYING:
					war.step(delta)
			hud.lotte.watch(delta, war)
			_save_wait -= delta
			if _save_wait <= 0.0:
				_save_wait = SAVE_EVERY
				save()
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


func _aim_weapons() -> void:
	for p in war.planets:
		if p.in_play() and p.target != null:
			p.aim_weapons(p.target.global_position)


func _update_detail() -> void:
	for p in war.planets:
		if state == State.BREACH and p == breach.planet:
			continue
		var distance := camera.global_position.distance_to(p.global_position)
		p.set_detail(distance < 24.0)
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
	close_sheets()
	camera.view = ViewCamera.View.PLANET
	camera.focus = p
	camera.zoom = ViewCamera.START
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
	hud.say("Tap the water to launch your Warship" if kind == Balance.Kind.SHIP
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
		Sound.play("splash")
		Sound.buzz(30)
		hud.say("Your Warship is being built at sea")
		placing = -1
	else:
		var problem := war.player().build_problem(Balance.Kind.SHIP)
		_refuse("Tap open water, a bit away from the coast" if problem == "" else problem)


func select(b: Building) -> void:
	Sound.play("click")
	hud.building_sheet.open(b)
	hud.overlay.selected = b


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


func _refuse(why: String) -> void:
	hud.say(why, Ui.RED)
	Sound.play("error")


func _on_upgrade(path: int) -> void:
	var p := war.player()
	var b := hud.building_sheet.building
	var problem := p.upgrade_problem(b, path)
	if p.buy_upgrade(b, path):
		Sound.play("upgrade")
		Sound.buzz(45)
	else:
		_refuse({"Needs research": "Research %s tier %d in a Lab first" % [
				String(Balance.FIELDS[Balance.BUILDINGS[b.kind].field]).to_lower(), b.tiers[path] + 1],
			"Path closed": "A building can follow two paths, and only one past tier 2"}.get(problem, problem))


func _on_repair() -> void:
	if war.player().request_repair(hud.building_sheet.building):
		Sound.play("click")
		hud.say("The handyman is on his way", Ui.GREEN)


func _on_rebuild() -> void:
	if war.player().rebuild(hud.building_sheet.building):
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
	Sound.play("laser" if weapon.kind == Balance.Kind.LASER else "cannon", _volume_for(from) - 4.0)


func _on_struck(at: Vector3, size: float, p: Planet) -> void:
	Effects.explosion(self, at, (at - p.global_position).normalized(), 0.35 + size * 5.0)
	Sound.play("explosion", _volume_for(p) - 8.0 + size * 45.0)
	if camera.view == ViewCamera.View.PLANET and camera.focus == p:
		camera.shake = maxf(camera.shake, minf(0.9, size * 3.2))
	if p == war.player() and size > 0.1:
		Sound.buzz(int(size * 400.0))


func _on_dome_struck(at: Vector3, p: Planet) -> void:
	Sound.play("shield_hit", _volume_for(p) - 3.0)
	Effects.explosion(self, at, (at - p.global_position).normalized(), 0.3)


func _on_building_done(b: Building) -> void:
	Sound.play("built", -3.0)
	hud.say("%s ready" % b.title(), Ui.GREEN)


func _on_building_ruined(b: Building) -> void:
	Sound.play("explosion", 2.0)
	Sound.buzz(180)
	hud.say("%s destroyed" % b.title(), Ui.RED)


func _on_research_done(field: String, tier: int) -> void:
	Sound.play("built")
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
		var amount: Vector2 = event.relative * TURN_SPEED * camera.zoom / ViewCamera.START
		_turn(amount)
		_spin = _spin.lerp(event.velocity * TURN_SPEED * camera.zoom / ViewCamera.START, 0.5)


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
		camera.map_turn.x = clampf(camera.map_turn.x - amount.x * 0.6, -1.3, 1.3)
		camera.map_turn.y = clampf(camera.map_turn.y + amount.y * 0.6, 0.15, 1.45)
	elif camera.focus:
		camera.focus.global_basis = (Basis(Vector3.UP, amount.x) * Basis(Vector3.RIGHT, amount.y)
			* camera.focus.global_basis).orthonormalized()


func _turn_with_inertia(delta: float) -> void:
	if state == State.PLAYING and _fingers.is_empty() and _spin.length() > 0.02:
		_turn(_spin.limit_length(6.0) * delta)
	_spin *= exp(-delta * 4.0)


func _tap(at: Vector2) -> void:
	if camera.view == ViewCamera.View.MAP:
		var p := planet_at(at)
		if p:
			visit(p)
		return
	var me := war.player()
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
	for i in war.player().free_slots():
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
	for dir in war.player().terrain.slots:
		var m := MeshInstance3D.new()
		m.mesh = ring
		m.material_override = look
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.basis = Planet.upright(dir)
		m.position = dir * (Balance.PLANET_RADIUS + 0.14)
		m.visible = false
		war.player().add_child(m)
		_markers.append(m)


func _update_markers() -> void:
	if _markers.is_empty():
		return
	var free := war.player().free_slots() if placing >= 0 and placing != Balance.Kind.SHIP else ([] as Array[int])
	var pulse := 1.0 + 0.1 * sin(_clock * 6.0)
	for i in _markers.size():
		var m := _markers[i]
		m.visible = i in free
		if m.visible:
			var dir := war.player().terrain.slots[i]
			m.position = dir * (war.player().terrain.surface_radius(dir) + 0.05)
			m.basis = Planet.upright(dir).scaled(Vector3.ONE * pulse)
