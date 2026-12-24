extends Node3D
## Runs the match: touch controls, camera, shots and winning or losing.

enum State { TITLE, PLAYING, OVER }

const TURN_SPEED := 0.0065
const TAP_DISTANCE := 18.0
const PICK_DISTANCE := 75.0
const ZOOM_NEAR := 6.5
const ZOOM_FAR := 15.0
const ZOOM_START := 11.6
## Where your first house is on screen at the start: towards the top, seen from the side.
const HOME_VIEW := Vector3(-0.18, 0.62, 0.76)

## Set this before loading to always get the same planets (used by the tests).
static var fixed_seed := -1
static var skip_title := false

var state := State.TITLE
var bot: Bot
var shots: Array[Shot] = []
var placing := -1

var _zoom := ZOOM_START
var _shake := 0.0
var _spin := Vector2.ZERO
var _fingers := {}
var _moved := 0.0
var _markers: Array[MeshInstance3D] = []
var _marker_material := LowPoly.glow_material(Color(1.0, 0.92, 0.3, 0.9))
var _clock := 0.0

@onready var player: Planet = $Player
@onready var enemy: Planet = $Enemy
@onready var camera: Camera3D = $Camera
@onready var hud: Hud = $Hud


func _enter_tree() -> void:
	if fixed_seed >= 0:
		seed(fixed_seed)
	$Player.world_seed = randi() % 100000
	$Enemy.world_seed = randi() % 100000


func _ready() -> void:
	bot = Bot.new(enemy)
	enemy.income = Balance.BOT_INCOME
	player.struck.connect(_on_struck.bind(player))
	enemy.struck.connect(_on_struck.bind(enemy))
	player.died.connect(_finish.bind(false))
	enemy.died.connect(_finish.bind(true))
	player.building_done.connect(_on_player_building_done)
	player.building_lost.connect(_on_player_building_lost)
	hud.build_pressed.connect(choose_building)
	hud.fire_pressed.connect(player_fire)
	hud.start_pressed.connect(start)
	hud.again_pressed.connect(restart)
	player.basis = Basis(Quaternion(player.buildings[0].dir, HOME_VIEW.normalized()))
	_add_markers()
	_update_camera(0.0)
	if skip_title:
		start()
	else:
		hud.show_title()


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_clock += delta
	if state == State.PLAYING:
		step(delta)
	else:
		_move_shots(delta)
		player.rotate_y(delta * 0.12 if state == State.TITLE else 0.0)
	_turn_with_inertia(delta)
	_update_markers()
	_update_camera(delta)
	hud.refresh(player, enemy, placing)


## One slice of game time. The balance test calls this directly.
func step(delta: float) -> void:
	player.tick(delta)
	enemy.tick(delta)
	enemy.rotate_object_local(Vector3.UP, delta * 0.07)
	player.aim_cannons(enemy.global_position)
	enemy.aim_cannons(player.global_position)
	if bot.tick(delta):
		if _launch(enemy, player) > 0:
			hud.say("Incoming!", Color("ff8fa8"))
	_move_shots(delta)


# --- Match flow ---

func start() -> void:
	state = State.PLAYING
	hud.show_game()
	hud.say("Build a cannon and strike first!")


func restart() -> void:
	skip_title = true
	get_tree().reload_current_scene()


func _finish(won: bool) -> void:
	if state == State.OVER:
		return
	state = State.OVER
	placing = -1
	var loser := enemy if won else player
	Effects.shatter(self, loser)
	loser.hide()
	_shake = 1.0
	hud.show_end(won)


# --- Player actions ---

func choose_building(kind: int) -> void:
	if state != State.PLAYING:
		return
	if placing == kind:
		placing = -1
		return
	if not player.can_afford(kind):
		hud.say("Not enough ore for that yet", Color("ff8fa8"))
		return
	if player.free_slots().is_empty():
		hud.say("Your planet is full", Color("ff8fa8"))
		return
	placing = kind


func place_at(slot: int) -> void:
	if player.start_building(placing, slot):
		hud.say("Your people are on their way")
	placing = -1


func player_fire() -> void:
	if state != State.PLAYING:
		return
	if player.count(Balance.Kind.CANNON) == 0:
		hud.say("You need a cannon first", Color("ff8fa8"))
	elif player.loaded_cannons().is_empty():
		hud.say("Reloading...", Color("ff8fa8"))
	elif _launch(player, enemy) == 0:
		hud.say("Not enough energy. Build solar panels!", Color("ff8fa8"))


func _launch(from: Planet, to: Planet) -> int:
	var cannons := from.fire()
	for c in cannons:
		var shot := Shot.new()
		add_child(shot)
		shot.setup(from, c, to, from.palette.shot)
		shot.landed.connect(_on_shot_landed)
		shots.append(shot)
		Effects.muzzle(self, c.to_global(Vector3(0, 0.75, 0)), from.global_basis * c.dir)
	return cannons.size()


func _move_shots(delta: float) -> void:
	for s: Shot in shots.duplicate():
		s.tick(delta)


func _on_shot_landed(shot: Shot) -> void:
	shots.erase(shot)
	shot.target.take_hit(shot.target_dir)
	shot.queue_free()


func _on_struck(at: Vector3, planet: Planet) -> void:
	Effects.explosion(self, at, (at - planet.global_position).normalized(), 1.0 if planet == player else 1.8)
	if planet == player:
		_shake = maxf(_shake, 0.5)


func _on_player_building_done(kind: Balance.Kind) -> void:
	hud.say("%s ready!" % Balance.BUILDINGS[kind].name, Color("b8f28a"))


func _on_player_building_lost(kind: Balance.Kind) -> void:
	hud.say("%s destroyed!" % Balance.BUILDINGS[kind].name, Color("ff8fa8"))


# --- Touch ---

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _fingers.is_empty():
				_moved = 0.0
				_spin = Vector2.ZERO
			else:
				_moved = INF
			_fingers[event.index] = event.position
		elif _fingers.has(event.index):
			_fingers.erase(event.index)
			if _fingers.is_empty() and _moved < TAP_DISTANCE and not event.canceled:
				_tap(event.position)
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		if _fingers.size() == 1:
			_moved += event.relative.length()
			if _moved > TAP_DISTANCE:
				_turn(event.relative * TURN_SPEED * _zoom / ZOOM_START)
				_spin = _spin.lerp(event.velocity * TURN_SPEED, 0.5)
			_fingers[event.index] = event.position
		elif _fingers.size() == 2:
			var before := _finger_gap()
			_fingers[event.index] = event.position
			if before > 1.0:
				_set_zoom(_zoom * before / maxf(1.0, _finger_gap()))
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(_zoom * 0.93)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(_zoom * 1.07)
	elif event is InputEventMagnifyGesture:
		_set_zoom(_zoom / event.factor)


func _finger_gap() -> float:
	var p := _fingers.values()
	return p[0].distance_to(p[1])


func _set_zoom(value: float) -> void:
	_zoom = clampf(value, ZOOM_NEAR, ZOOM_FAR)


func _turn(amount: Vector2) -> void:
	player.global_basis = (Basis(Vector3.UP, amount.x) * Basis(Vector3.RIGHT, amount.y)
		* player.global_basis).orthonormalized()


func _turn_with_inertia(delta: float) -> void:
	if _fingers.is_empty() and _spin.length() > 0.02:
		_turn(_spin.limit_length(6.0) * delta)
	_spin *= exp(-delta * 4.0)


func _tap(at: Vector2) -> void:
	if state != State.PLAYING or placing < 0:
		return
	var slot := slot_at(at)
	if slot >= 0:
		place_at(slot)


## The free, visible building spot closest to a point on screen, or -1.
func slot_at(at: Vector2) -> int:
	var best := -1
	var closest := PICK_DISTANCE
	for i in player.free_slots():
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
	var at := _markers[slot].global_position
	return (at - player.global_position).normalized().dot((camera.global_position - at).normalized()) > 0.12


# --- Looks ---

func _add_markers() -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.3
	ring.outer_radius = 0.42
	ring.rings = 20
	ring.ring_segments = 6
	_marker_material.cull_mode = BaseMaterial3D.CULL_BACK
	for dir in player.terrain.slots:
		var m := MeshInstance3D.new()
		m.mesh = ring
		m.material_override = _marker_material
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.basis = Planet.upright(dir)
		m.visible = false
		player.add_child(m)
		_markers.append(m)


func _update_markers() -> void:
	var free := player.free_slots() if placing >= 0 else ([] as Array[int])
	var pulse := 1.0 + 0.12 * sin(_clock * 6.0)
	for i in _markers.size():
		var m := _markers[i]
		m.visible = i in free
		if m.visible:
			var dir := player.terrain.slots[i]
			m.position = dir * (player.terrain.surface_radius(dir) + 0.12)
			m.scale = Vector3.ONE * pulse


func _update_camera(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 1.6)
	# Being a little higher than the planet leaves room for the enemy above it.
	var at := Vector3(0, _zoom * 0.085, _zoom)
	var wobble := Vector3(sin(_clock * 47.0), cos(_clock * 39.0), 0) * _shake * _shake * 0.35
	camera.position = at + wobble
