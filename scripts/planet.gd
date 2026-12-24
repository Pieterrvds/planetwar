class_name Planet
extends Node3D
## A whole planet: ground, people, buildings and stockpiles. Used by player and bot alike.

signal struck(world_position: Vector3)
signal building_lost(kind: Balance.Kind)
signal building_done(kind: Balance.Kind)
signal died

@export var world_seed := 7
@export_enum("Earth", "Ember") var reality := 0

var palette: Dictionary
var terrain: PlanetTerrain
var hp := Balance.PLANET_HP
var ore := Balance.START_ORE
var energy := Balance.START_ENERGY
var income := 1.0
var buildings: Array[Building] = []
var people: Array[Person] = []

var _looks: Array[ArrayMesh] = []
var _slot_used: Array[Building] = []
var _trees: Array[Node3D] = []
var _spawn_timer := 0.0


func _ready() -> void:
	setup(world_seed)


func setup(new_seed: int) -> void:
	palette = [Reality.EARTH, Reality.EMBER][reality]
	terrain = PlanetTerrain.new()
	add_child(terrain)
	terrain.generate(new_seed, palette)
	_slot_used.resize(terrain.slots.size())
	for shirt: Color in palette.shirts:
		_looks.append(Models.person(palette, shirt))
	_add_air()
	_plant_trees()
	# Everyone starts with one finished house.
	var home := nearest_slot(Vector3.BACK)
	var house := _add_building(Balance.Kind.HOUSE, home)
	house.work(1000.0)
	while people.size() < people_capacity():
		_add_person(beside(house.dir, random_dir()))


func tick(delta: float) -> void:
	if hp <= 0.0:
		return
	var idle := 0
	for p in people:
		p.tick(delta)
		if p.site == null:
			idle += 1
	ore += ore_rate(idle) * delta
	energy += energy_rate() * delta
	for b in buildings:
		b.tick(delta)
		if not b.is_built():
			_build_site(b, delta)
	_grow(delta)


# --- Economy ---

func count(kind: Balance.Kind, only_built := true) -> int:
	var n := 0
	for b in buildings:
		if b.kind == kind and (b.is_built() or not only_built):
			n += 1
	return n


func people_capacity() -> int:
	return Balance.BASE_PEOPLE + Balance.PEOPLE_PER_HOUSE * count(Balance.Kind.HOUSE)


func ore_rate(diggers := -1) -> float:
	if diggers < 0:
		diggers = people.filter(func(p: Person) -> bool: return p.site == null).size()
	return diggers * Balance.ORE_PER_PERSON * income


func energy_rate() -> float:
	return (Balance.BASE_ENERGY_RATE + count(Balance.Kind.SOLAR) * Balance.SOLAR_ENERGY_RATE) * income


# --- Building ---

func can_afford(kind: Balance.Kind) -> bool:
	return ore >= Balance.BUILDINGS[kind].cost


func free_slots() -> Array[int]:
	var free: Array[int] = []
	for i in _slot_used.size():
		if _slot_used[i] == null:
			free.append(i)
	return free


func start_building(kind: Balance.Kind, slot: int) -> bool:
	if hp <= 0.0 or not can_afford(kind) or _slot_used[slot] != null:
		return false
	ore -= Balance.BUILDINGS[kind].cost
	_add_building(kind, slot)
	return true


func _add_building(kind: Balance.Kind, slot: int) -> Building:
	var b := Building.new()
	var dir := terrain.slots[slot]
	add_child(b)
	b.setup(kind, slot, dir, palette)
	b.basis = upright(dir)
	b.position = dir * terrain.surface_radius(dir)
	buildings.append(b)
	_slot_used[slot] = b
	return b


func _build_site(site: Building, delta: float) -> void:
	var assigned := 0
	var working := 0
	for p in people:
		if p.site == site:
			assigned += 1
			if p.at_work:
				working += 1
	while assigned < Balance.BUILDERS_PER_SITE:
		var helper := _nearest_idle(site.dir)
		if helper == null:
			break
		helper.site = site
		assigned += 1
	if working > 0:
		site.work(working * delta)
		if site.is_built():
			_release_builders(site)
			building_done.emit(site.kind)


func _nearest_idle(dir: Vector3) -> Person:
	var best: Person = null
	for p in people:
		if p.site == null and (best == null or p.dir.dot(dir) > best.dir.dot(dir)):
			best = p
	return best


func _release_builders(site: Building) -> void:
	for p in people:
		if p.site == site:
			p.site = null
			p.at_work = false


# --- War ---

func loaded_cannons() -> Array[Building]:
	return buildings.filter(func(b: Building) -> bool: return b.is_loaded())


## Uses energy and returns the cannons that go off.
func fire() -> Array[Building]:
	var shots: Array[Building] = []
	for c in loaded_cannons():
		if energy < Balance.SHOT_ENERGY:
			break
		energy -= Balance.SHOT_ENERGY
		c.fired()
		shots.append(c)
	return shots


func aim_cannons(world_target: Vector3) -> void:
	var local := to_local(world_target)
	for b in buildings:
		b.aim_at(local)


## Picks where an incoming shot will land, as a local direction.
func pick_target() -> Vector3:
	if not buildings.is_empty() and randf() < Balance.AIM_AT_BUILDING:
		return buildings.pick_random().dir
	return random_dir()


func take_hit(dir: Vector3) -> void:
	if hp <= 0.0:
		return
	hp = maxf(0.0, hp - Balance.SHOT_DAMAGE)
	struck.emit(to_global(dir * terrain.surface_radius(dir)))
	terrain.add_crater(dir)
	for t in _trees.duplicate():
		var away: float = t.position.normalized().angle_to(dir)
		if away < PlanetTerrain.CRATER_SIZE:
			_trees.erase(t)
			t.queue_free()
	for b: Building in buildings.duplicate():
		if b.dir.angle_to(dir) < PlanetTerrain.CRATER_SIZE:
			b.damage()
			b.position = b.dir * terrain.surface_radius(b.dir)
			if b.hp <= 0:
				_remove_building(b)
	for p in people:
		if p.dir.angle_to(dir) < 0.9:
			p.panic()
	if hp <= 0.0:
		died.emit()


func _remove_building(b: Building) -> void:
	_release_builders(b)
	buildings.erase(b)
	_slot_used[b.slot] = null
	building_lost.emit(b.kind)
	b.queue_free()


# --- People ---

func _grow(delta: float) -> void:
	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return
	_spawn_timer = 1.2
	if people.size() < people_capacity():
		var homes := buildings.filter(func(b: Building) -> bool:
			return b.kind == Balance.Kind.HOUSE and b.is_built())
		var origin: Vector3 = random_dir() if homes.is_empty() else homes.pick_random().dir
		_add_person(beside(origin, random_dir()))
	elif people.size() > people_capacity():
		var gone: Person = people.pop_back()
		gone.queue_free()


func _add_person(dir: Vector3) -> void:
	var p := Person.new()
	add_child(p)
	p.setup(self, dir, _looks.pick_random())
	people.append(p)


## A spot at the edge of a building, on the side of `from`.
func beside(center: Vector3, from: Vector3) -> Vector3:
	var side := from - center * from.dot(center)
	if side.length_squared() < 0.0001:
		side = center.cross(Vector3.RIGHT if absf(center.x) < 0.9 else Vector3.UP)
	return (center + side.normalized() * 0.2).normalized()


func random_walk_target(from: Vector3) -> Vector3:
	for attempt in 10:
		var to := (from + random_dir() * randf_range(0.15, 0.6)).normalized()
		if _is_dry(from, to) and _is_clear(to):
			return to
	return from


func _is_dry(from: Vector3, to: Vector3) -> bool:
	for i in 5:
		if not terrain.is_land(from.lerp(to, (i + 1) / 5.0).normalized()):
			return false
	return true


func _is_clear(dir: Vector3) -> bool:
	for b in buildings:
		if b.dir.dot(dir) > cos(0.18):
			return false
	return true


# --- Looks ---

func _add_air() -> void:
	var air := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = Balance.PLANET_RADIUS * 1.17
	ball.height = ball.radius * 2.0
	ball.radial_segments = 48
	ball.rings = 24
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/air.gdshader")
	mat.set_shader_parameter("tint", palette.air)
	air.mesh = ball
	air.material_override = mat
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(air)


func _plant_trees() -> void:
	var look := Models.tree(palette)
	for attempt in 220:
		if _trees.size() >= 34:
			break
		var dir := random_dir()
		if not terrain.is_land(dir):
			continue
		var clear := true
		for s in terrain.slots:
			if s.dot(dir) > cos(0.24):
				clear = false
				break
		if not clear:
			continue
		var t := MeshInstance3D.new()
		t.mesh = look
		add_child(t)
		t.basis = upright(dir).scaled(Vector3.ONE * randf_range(0.8, 1.35))
		t.position = dir * terrain.surface_radius(dir)
		_trees.append(t)


func nearest_slot(dir: Vector3) -> int:
	var best := 0
	for i in terrain.slots.size():
		if terrain.slots[i].dot(dir) > terrain.slots[best].dot(dir):
			best = i
	return best


static func random_dir() -> Vector3:
	var z := randf_range(-1.0, 1.0)
	var a := randf() * TAU
	var r := sqrt(1.0 - z * z)
	return Vector3(r * cos(a), r * sin(a), z)


## Orientation for something standing on the ground at `dir`.
static func upright(dir: Vector3) -> Basis:
	var ref := Vector3.UP if absf(dir.y) < 0.95 else Vector3.BACK
	var x := ref.cross(dir).normalized()
	return Basis(x, dir, x.cross(dir))
