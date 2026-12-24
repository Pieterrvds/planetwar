class_name Planet
extends Node3D
## A whole planet: ground, people, buildings, stockpiles and research. You and the bots use the same rules.

signal struck(world_position: Vector3, size: float)
signal dome_struck(world_position: Vector3)
signal building_ruined(building: Building)
signal building_done(building: Building)
signal research_done(field: String, tier: int)
signal died

## Stats that count for the whole planet, added up over all buildings.
const SHARED := ["people", "ore", "energy", "science", "soldiers", "ore_share", "build_speed", "repair", "tough",
	"damage_share", "accuracy_share", "reload_cut", "shot_saving", "shield_saving", "armour", "discount"]

## No matter how many upgrades you buy, these never go higher.
const CAPS := {"ore_share": 4.0, "reload_cut": 0.6, "shot_saving": 0.7, "shield_saving": 0.7, "armour": 0.6, "discount": 0.45}

var index := 0
var reality := 0
## Scales healing that comes with the planet itself to the length of the match.
var vigour := 1.0
var palette: Dictionary
var world_seed := 0
var terrain: PlanetTerrain

## False while the planet is still in its own reality.
var arrived := true
var max_hp := Balance.PLANET_HP
var hp := Balance.PLANET_HP
var ore := Balance.START_ORE
var energy := Balance.START_ENERGY
var population := 0.0
var income := 1.0
## Ships not counted. Enemies get fewer on the easier levels.
var most_buildings := Balance.MOST_BUILDINGS
var price := 1.0  # match length makes upgrades cost more or less
var storm := 1.0  # solar storm event
var surge := 1.0  # rift surge event

var buildings: Array[Building] = []
var people: Array[Person] = []
var handymen: Array[Handyman] = []
var totals := {}
## Highest tier that research allows, per field.
var tech := {"weapons": 2, "energy": 2, "construction": 2}
var project := ""
var project_left := 0.0
## The Lab has worked out how to build a nuclear missile.
var nuclear := false
var nukes_fired := 0
var raids_sent := 0
## How often enemies landed here. People learn: every time there are more guards.
var raids_seen := 0
## Soldiers who are on a raid, and those who still have to be replaced.
var away := 0
var fallen := 0.0
## An enemy troopship to shoot at instead of the target.
var guard: Raid

## What this planet fires at.
var target: Planet
var aim := Vector3.ZERO  # zero means anywhere
## An enemy ship to follow with the aim.
var prey: Building
var auto_fire := true

var _slot_used: Array[Building] = []
## How big a building may be on each spot, kept until something changes.
var _space := PackedFloat32Array()
## Trees, small plants and stones: {node, dirs, small}. The small ones only show from close by.
var _plants: Array[Dictionary] = []
var _roads_due := false
var _detail := true
var _lazy := 0.0
var _lazy_steps := 0


func setup(new_index: int, new_seed: int, new_reality := -1) -> void:
	index = new_index
	reality = new_reality if new_reality >= 0 else new_index
	world_seed = new_seed
	palette = Reality.ALL[reality]
	terrain = PlanetTerrain.new()
	add_child(terrain)
	terrain.generate(new_seed, palette)
	_slot_used.resize(terrain.slots.size())
	if not PlanetTerrain.blind:
		_plant_trees()
	recount()


## A new planet starts with a habitat and a handyman hut next to each other.
func settle() -> void:
	var home := nearest_slot(Vector3.BACK)
	_add_building(Balance.Kind.HOUSE, home).work(1000.0)
	var spots := free_slots(Balance.Kind.WORKSHOP)
	spots.sort_custom(func(a: int, b: int) -> bool:
		return terrain.slots[a].dot(terrain.slots[home]) > terrain.slots[b].dot(terrain.slots[home]))
	_add_building(Balance.Kind.WORKSHOP, spots[0]).work(1000.0)
	recount()
	population = people_capacity()
	_match_people()


func alive() -> bool:
	return hp > 0.0


## Can be seen and shot at.
func in_play() -> bool:
	return hp > 0.0 and arrived


func tick(delta: float) -> void:
	if hp <= 0.0:
		return
	_tick_people(delta)
	ore += ore_rate() * delta
	energy += energy_rate() * delta
	hp = minf(max_hp, hp + totals.repair * delta)
	if project != "":
		project_left -= totals.science * delta
		if project_left <= 0.0:
			_finish_research()
	if fallen > 0.0:
		var short := ceili(fallen)
		fallen = maxf(0.0, fallen - delta / float(Balance.RAID.recruit))
		if ceili(fallen) != short:
			recount()
	for b in buildings:
		b.tick(delta)
		if not b.is_built() and not b.ruined:
			_build_site(b, delta)
		elif b.is_ship() and not b.ruined:
			b.sail(delta, self)
			if b.health < 1.0:
				b.heal(float(b.stats.mend) * delta)
	if population < people_capacity():
		population = minf(population + delta * 0.8, people_capacity())
	elif population > people_capacity():
		population = maxf(population - delta * 2.0, people_capacity())
	_match_people()


func _tick_people(delta: float) -> void:
	# Nobody looks at the small people of a far away planet, so move them less often.
	_lazy += delta
	_lazy_steps += 1
	if not _detail and _lazy_steps < 5:
		return
	for p in people:
		p.tick(_lazy)
	for h in handymen:
		h.tick(_lazy)
	_lazy = 0.0
	_lazy_steps = 0


## Hides the small things when the planet is seen from far away.
var _people_shadows := true
## Very close by, people get their finest models.
var people_fine := false


func set_detail(on: bool) -> void:
	if on == _detail:
		return
	_detail = on
	terrain.upload_pause = 0.25 if on else 1.0
	# Planets in the distance do without shadows, which halves the work for a phone.
	terrain.cast_shadows(on)
	for b in buildings:
		b.cast_shadows(on)
	for plant in _plants:
		plant.node.visible = on and (not plant.small or _people_shadows)
	terrain.show_life(on)
	for p in people:
		p.visible = on
	for h in handymen:
		h.visible = on


func has_people_shadows() -> bool:
	return _people_shadows


func has_detail() -> bool:
	return _detail


## Shadows of people and trees are only worth it when you are close.
func show_people_shadows(on: bool) -> void:
	if on == _people_shadows:
		return
	_people_shadows = on
	for who: Person in people + handymen:
		who.shadow(on)
	for plant in _plants:
		if plant.small:
			plant.node.visible = on and _detail
		else:
			plant.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Economy ---

## Adds up what all buildings do. Call after anything changes.
func recount() -> void:
	for key: String in SHARED:
		totals[key] = float(palette.gift.get(key, 0.0)) * (vigour if key == "repair" else 1.0)
	for b in buildings:
		if b.is_active():
			for key: String in b.stats:
				if totals.has(key) and not (Balance.is_weapon(b.kind) and key == "energy") \
						and not (b.kind == Balance.Kind.SHIELD and key == "energy"):
					totals[key] += b.stats[key]
	for key: String in CAPS:
		totals[key] = minf(totals[key], CAPS[key])
	var crews := soldiers() / Balance.CREW
	for b in buildings:
		b.toughness = 1.0 + totals.tough
		if Balance.is_weapon(b.kind) and b.is_active():
			b.manned = crews > 0
			crews -= 1
	_match_handymen()


func count(kind: Balance.Kind, only_active := true) -> int:
	var n := 0
	for b in buildings:
		if b.kind == kind and (b.is_active() or not only_active):
			n += 1
	return n


func people_capacity() -> int:
	return Balance.BASE_PEOPLE + int(totals.people)


## Every soldier this planet has places for.
func army() -> int:
	return Balance.FREE_SOLDIERS + int(totals.soldiers)


## The ones who are here and ready.
func soldiers() -> int:
	return maxi(0, army() - away - ceili(fallen))


func set_away(number: int) -> void:
	if away != number:
		away = number
		recount()


func soldiers_used() -> int:
	return buildings.filter(func(b: Building) -> bool: return Balance.is_weapon(b.kind)).size() * Balance.CREW


func ore_rate() -> float:
	return (population * Balance.ORE_PER_PERSON + totals.ore) * (1.0 + totals.ore_share) * income


func energy_rate() -> float:
	return (Balance.BASE_ENERGY_RATE + totals.energy) * storm * income


# --- Building ---

func building_cost(kind: Balance.Kind) -> int:
	return roundi(Balance.BUILDINGS[kind].cost * (1.0 + Balance.COST_GROWTH * count(kind, false)))


## Why a building cannot be placed now, or "".
func build_problem(kind: Balance.Kind) -> String:
	if kind == Balance.Kind.SHIP:
		if terrain.harbours().is_empty():
			return "There is no open sea here"
		if count(kind, false) >= fleet_limit():
			return "Your fleet is full" if tech.weapons >= Upgrades.TIERS else "Research Weapons for a bigger fleet"
	elif buildings.size() - count(Balance.Kind.SHIP, false) >= most_buildings:
		return "No more than %d buildings" % most_buildings
	elif free_slots(kind).is_empty():
		return "Your planet is full" if free_slots(Balance.Kind.WIND).is_empty() else "No room for something this big"
	if kind == Balance.Kind.PAD:
		if count(kind, false) > 0:
			return "One Launch Pad is enough"
		if tech.weapons < Balance.RAID.tier:
			return "Research Weapons tier %d first" % Balance.RAID.tier
		if count(Balance.Kind.BASE) == 0:
			return "Build a Military Base first"
	if Balance.is_weapon(kind) and soldiers_used() + Balance.CREW > army():
		return "Not enough soldiers. Build a Military Base"
	if ore < building_cost(kind):
		return "Not enough ore yet"
	return ""


## Research in weapons lets you command more ships.
func fleet_limit() -> int:
	return int(tech.weapons) + int(palette.fleet)


## Puts a new ship on the water. Fails when that spot is not at sea.
func launch_ship(where: Vector3) -> bool:
	var spot := terrain.water_near(where)
	if hp <= 0.0 or spot == Vector3.ZERO or build_problem(Balance.Kind.SHIP) != "":
		return false
	ore -= building_cost(Balance.Kind.SHIP)
	_add_building(Balance.Kind.SHIP, -1, spot)
	return true


## The spots where a kind of building still fits.
func free_slots(kind: Balance.Kind) -> Array[int]:
	if _space.is_empty():
		_measure_space()
	var need: float = Balance.BUILDINGS[kind].room - 0.0001
	var free: Array[int] = []
	if buildings.size() - count(Balance.Kind.SHIP, false) >= most_buildings:
		return free
	for i in _space.size():
		if _space[i] >= need:
			free.append(i)
	return free


func _measure_space() -> void:
	_space.resize(terrain.slots.size())
	_space.fill(9.0)
	for b in buildings:
		if b.slot >= 0:
			var reach := b.room()
			for i in _space.size():
				_space[i] = minf(_space[i], terrain.slots[i].angle_to(b.dir) - reach)


## Can this building grow to a size without touching its neighbours?
func can_grow(b: Building, room: float) -> bool:
	return room <= b.room() or buildings.all(func(o: Building) -> bool:
		return o == b or o.slot < 0 or o.dir.angle_to(b.dir) - o.room() >= room - 0.004)


func start_building(kind: Balance.Kind, slot: int) -> bool:
	if hp <= 0.0 or kind == Balance.Kind.SHIP or build_problem(kind) != "" or not slot in free_slots(kind):
		return false
	ore -= building_cost(kind)
	_add_building(kind, slot)
	return true


func upgrade_cost(b: Building, path: int) -> int:
	return roundi(Upgrades.cost(b.kind, b.tiers, path) * price * (1.0 - totals.discount))


## Why the next tier on a path cannot be bought now, or "".
func upgrade_problem(b: Building, path: int) -> String:
	if not b.is_active():
		return "Not in use"
	var why := Upgrades.blocked(b.tiers, path)
	if why != "":
		return why
	if b.tiers[path] + 1 > tech[Balance.BUILDINGS[b.kind].field]:
		return "Needs research"
	var fx: Dictionary = Upgrades.next(b.kind, b.tiers, path)[2]
	if fx.keys().all(func(key: String) -> bool: return CAPS.has(key) and totals[key] > CAPS[key] - 0.001):
		return "Maximum reached"
	var bigger := b.tiers.duplicate()
	bigger[path] += 1
	if not can_grow(b, Building.room_with(b.kind, bigger)):
		return "Needs more room around it"
	if ore < upgrade_cost(b, path):
		return "Not enough ore"
	return ""


func buy_upgrade(b: Building, path: int) -> bool:
	if upgrade_problem(b, path) != "":
		return false
	ore -= upgrade_cost(b, path)
	var before := b.room()
	b.upgrade(path)
	if b.room() > before:
		_space.clear()
		_settle_ground(b)
	recount()
	return true


## Everything this building cost, used for dismantling and rebuilding.
func value_of(b: Building) -> float:
	return Balance.BUILDINGS[b.kind].cost + Upgrades.spent(b.kind, b.tiers) * price


func sell_price(b: Building) -> int:
	return roundi(value_of(b) * Balance.SELL_SHARE * (0.3 if b.ruined else 1.0))


func rebuild_price(b: Building) -> int:
	return roundi(value_of(b) * Balance.REBUILD_SHARE)


func sell(b: Building) -> void:
	ore += sell_price(b)
	_remove_building(b)


func rebuild(b: Building) -> bool:
	if not b.ruined or ore < rebuild_price(b):
		return false
	ore -= rebuild_price(b)
	b.start_rebuild()
	return true


func _add_building(kind: Balance.Kind, slot: int, at := Vector3.ZERO) -> Building:
	var b := Building.new()
	var dir := terrain.slots[slot] if slot >= 0 else at
	add_child(b)
	b.basis = upright(dir)
	b.setup(kind, slot, dir, reality)
	b.position = dir * Balance.PLANET_RADIUS
	buildings.append(b)
	if slot >= 0:
		_slot_used[slot] = b
		_space.clear()
		_settle_ground(b)
	return b


## Levels the ground and clears the trees for a building.
func _settle_ground(b: Building) -> void:
	terrain.level(b.dir, b.room())
	_fell_trees(b.dir, b.room() / 1.3 + 0.015)
	b.position = b.dir * terrain.surface_radius(b.dir)
	_plan_roads()


func _build_site(site: Building, delta: float) -> void:
	if site.is_ship():
		# Ships are put together at sea by their own crew.
		_work_on(site, delta * 1.5)
		return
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
		_work_on(site, working * delta)


func _work_on(site: Building, amount: float) -> void:
	site.work(amount * (1.0 + totals.build_speed))
	if site.is_built():
		_release(site)
		recount()
		building_done.emit(site)


func _nearest_idle(dir: Vector3) -> Person:
	var best: Person = null
	for p in people:
		if p.site == null and (best == null or p.dir.dot(dir) > best.dir.dot(dir)):
			best = p
	return best


func _release(site: Building) -> void:
	for p in people:
		if p.site == site:
			p.site = null
			p.at_work = false
	for h in handymen:
		if h.site == site:
			h.site = null
			h.at_work = false


func _remove_building(b: Building) -> void:
	_release(b)
	buildings.erase(b)
	if b.slot >= 0:
		_slot_used[b.slot] = null
		_space.clear()
		_plan_roads()
	b.queue_free()
	recount()


# --- Repairs ---

## The building a handyman should go to. Without `any`, only requests from the player count.
func next_repair(who: Handyman, any: bool) -> Building:
	var best: Building = null
	var best_score := 0.0
	for b in buildings:
		if b.is_ship() or b.ruined or not b.is_built() or b.health >= (1.0 if b.wanted else 0.98) or (not any and not b.wanted):
			continue
		var taken := handymen.any(func(h: Handyman) -> bool: return h != who and h.site == b)
		if taken:
			continue
		var score := 1.0 - b.health + (10.0 if b.wanted else 0.0)
		if score > best_score:
			best_score = score
			best = b
	return best


func request_repair(b: Building) -> bool:
	if b.is_ship() or handymen.is_empty() or b.ruined or b.health >= 1.0:
		return false
	b.wanted = true
	return true


## Could a handyman be sent there now?
func can_request(b: Building) -> bool:
	return b.is_active() and not b.is_ship() and b.health < 1.0 and not b.wanted and not being_repaired(b) and not handymen.is_empty()


## Asks for every damaged building at once. Returns how many were added.
func request_all_repairs() -> int:
	var n := 0
	for b in buildings:
		if can_request(b) and request_repair(b):
			n += 1
	return n


## Everything that needs attention, ruins first.
func damaged() -> Array[Building]:
	var list: Array[Building] = buildings.filter(func(b: Building) -> bool: return b.ruined)
	list.append_array(buildings.filter(func(b: Building) -> bool: return b.is_active() and b.health < 0.995))
	return list


func free_handymen() -> int:
	return handymen.filter(func(h: Handyman) -> bool: return h.site == null).size()


func rebuild_all_price() -> int:
	var sum := 0
	for b in buildings:
		if b.ruined:
			sum += rebuild_price(b)
	return sum


## 1 for the building that is helped next, 0 when it is not waiting.
func place_in_line(b: Building) -> int:
	if not b.wanted or being_repaired(b):
		return 0
	var place := 1
	for other in buildings:
		if other != b and other.wanted and not other.ruined and not being_repaired(other) and other.health < b.health:
			place += 1
	return place


## Seconds until a building is whole again, or 0 when nobody is working on it.
func repair_time(b: Building) -> float:
	if b.is_ship():
		return (1.0 - b.health) * b.max_hp() / float(b.stats.mend)
	for h in handymen:
		if h.site == b:
			return h.time_left()
	return 0.0


func being_repaired(b: Building) -> bool:
	return handymen.any(func(h: Handyman) -> bool: return h.site == b)


func _match_handymen() -> void:
	for h: Handyman in handymen.duplicate():
		if not is_instance_valid(h.hut) or not h.hut in buildings or not h.hut.is_active():
			handymen.erase(h)
			h.queue_free()
	for b in buildings:
		if b.kind != Balance.Kind.WORKSHOP or not b.is_active():
			continue
		var here := handymen.filter(func(h: Handyman) -> bool: return h.hut == b).size()
		while here < int(b.stats.men):
			var h := Handyman.new()
			h.hut = b
			h.visible = _detail
			add_child(h)
			h.setup(self, beside(b.dir, random_dir(), b.room() + 0.02), _handyman_looks())
			handymen.append(h)
			here += 1


# --- Research ---

## Lab seconds needed for the next tier in a field, or 0 when everything is known.
func research_time(field: String) -> float:
	return Balance.RESEARCH.get(tech[field] + 1, 0.0) * price


func start_research(field: String) -> bool:
	if project != "" or totals.science <= 0.0 or research_time(field) <= 0.0:
		return false
	project = field
	project_left = research_time(field)
	return true


func _finish_research() -> void:
	if project == NUCLEAR:
		project = ""
		project_left = 0.0
		nuclear = true
		research_done.emit(NUCLEAR, 0)
		return
	tech[project] += 1
	var field := project
	project = ""
	project_left = 0.0
	research_done.emit(field, tech[field])


# --- The nuclear missile ---

const NUCLEAR := "nuclear"


func nuclear_research_price() -> int:
	return roundi(Balance.NUKE.research_ore * price)


func missile_price() -> int:
	return roundi(Balance.NUKE.ore * price * pow(Balance.NUKE.growth, nukes_fired))


## Why this Lab cannot start on nuclear weapons, or "".
func nuclear_problem(lab: Building) -> String:
	if nuclear:
		return "Done"
	if project == NUCLEAR:
		return "Busy"
	if not lab.is_active() or lab.tiers[Balance.NUKE.path] < Balance.NUKE.tier:
		return "Needs Ballistics tier %d" % Balance.NUKE.tier
	if project != "":
		return "The Lab is busy"
	if ore < nuclear_research_price():
		return "Not enough ore"
	return ""


func start_nuclear(lab: Building) -> bool:
	if nuclear_problem(lab) != "":
		return false
	ore -= nuclear_research_price()
	project = NUCLEAR
	project_left = Balance.NUKE.research * price
	return true


## Why this base cannot start building a missile, or "".
func missile_problem(base: Building) -> String:
	if not base.has_silo():
		return "Needs Weapons Factory tier %d" % Balance.NUKE.tier
	if not nuclear:
		return "A Lab must finish the nuclear program first"
	if base.warhead >= 0.0:
		return "Busy"
	if ore < missile_price():
		return "Not enough ore"
	if energy < Balance.NUKE.energy:
		return "Not enough energy"
	return ""


func order_missile(base: Building) -> bool:
	if missile_problem(base) != "":
		return false
	ore -= missile_price()
	energy -= Balance.NUKE.energy
	base.warhead = 0.0
	return true


func ready_missiles() -> Array[Building]:
	return buildings.filter(func(b: Building) -> bool: return b.has_missile())


# --- Raids ---

## The Launch Pad when it works, or null.
func launch_pad() -> Building:
	for b in buildings:
		if b.kind == Balance.Kind.PAD and b.is_active():
			return b
	return null


func troopship_price() -> int:
	return roundi(Balance.RAID.ore * price)


## Why this Launch Pad cannot start on a troopship, or "".
func troopship_problem(pad: Building) -> String:
	if not pad.is_active() or pad.craft >= 0.0:
		return "Busy"
	if away > 0:
		return "Your troopship is still out there"
	if ore < troopship_price():
		return "Not enough ore"
	if energy < Balance.RAID.energy:
		return "Not enough energy"
	return ""


func order_troopship(pad: Building) -> bool:
	if troopship_problem(pad) != "":
		return false
	ore -= troopship_price()
	energy -= Balance.RAID.energy
	pad.craft = 0.0
	return true


## The most soldiers that can go along now.
func raid_seats() -> int:
	var pad := launch_pad()
	return mini(int(pad.stats.seats), soldiers()) if pad else 0


## Why a troopship cannot land here on its way to `goal`, or "".
func landing_problem(at: Vector3, goal: Vector3) -> String:
	if not terrain.is_land(at):
		return "The ship cannot land on water"
	for b in buildings:
		if b.dir.angle_to(at) < b.room() + 0.055:
			return "Too close to a building"
	for i in 8:
		if not terrain.is_land(at.lerp(goal, i / 8.0).normalized()):
			return "There is water in between"
	return ""


## The best place to land close to `wish`, with a dry way to the building. Zero when there is none.
func landing_near(wish: Vector3, goal: Vector3) -> Vector3:
	var side := wish.cross(Vector3.RIGHT if absf(wish.x) < 0.9 else Vector3.UP).normalized()
	for ring in 16:
		var amount := maxi(1, ring * 5)
		for i in amount:
			var at := wish.rotated(side, 0.055 * ring).rotated(wish, TAU * i / amount).normalized()
			if landing_problem(at, goal) == "":
				return at
	return Vector3.ZERO


## The closest building that works, ships not counted.
func nearest_building(dir: Vector3) -> Building:
	var best: Building = null
	for b in buildings:
		if b.is_active() and not b.is_ship() and (best == null or b.dir.dot(dir) > best.dir.dot(dir)):
			best = b
	return best


## Where the defenders come from when enemies land: every Military Base sends some, and there are always a few close by.
func guards(landed: Vector3) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var bases := buildings.filter(func(b: Building) -> bool: return b.kind == Balance.Kind.BASE and b.is_active())
	bases.sort_custom(func(a: Building, b: Building) -> bool: return a.dir.dot(landed) > b.dir.dot(landed))
	var near := nearest_building(landed)
	if near != null:
		for i in 2 + mini(raids_seen, 6):
			spots.append(beside(near.dir, random_dir(), near.room() + 0.03))
	for b: Building in bases:
		for i in 3 + int(b.tiers[0]):
			spots.append(beside(b.dir, landed + random_dir() * 0.4, b.room() + 0.02 + 0.012 * (i % 3)))
	return spots.slice(0, mini(Balance.RAID.most_guards, soldiers()))


## Barracks and Command train better defenders.
func guard_strength() -> float:
	return 1.0 + minf(1.0, 0.5 * float(totals.damage_share))


func sabotage(b: Building) -> void:
	_hurt(b, INF)


## Raiders carry off ore. Returns how much they got.
func rob(amount: float) -> float:
	var taken := minf(amount, ore + 20.0 * ore_rate())
	ore = maxf(0.0, ore - taken)
	return taken


func trooper_looks(number: int) -> Callable:
	if PlanetTerrain.blind:
		return Callable()
	var suit: Color = palette.accent
	var skin: Color = [palette.skin, Color(palette.skin).darkened(0.3), Color(palette.skin).lightened(0.15)][number % 3]
	return func(_fine: bool) -> ArrayMesh: return Models.person(suit, skin, Models.Role.TROOPER, number % 4, false)


# --- War ---

func shot_energy(b: Building) -> float:
	# Heavier shots need more energy.
	var base: Dictionary = Upgrades.BASE[b.kind]
	var power: float = b.stats.damage * b.stats.shots / (base.damage * base.shots)
	return b.stats.energy * pow(power, Balance.SHOT_ENERGY_GROWTH) * (1.0 - totals.shot_saving)


func loaded_weapons() -> Array[Building]:
	return buildings.filter(func(b: Building) -> bool: return Balance.is_weapon(b.kind) and b.is_loaded())


## Pays for a shot and starts reloading. Returns false when it cannot fire.
func fire(b: Building) -> bool:
	var cost := shot_energy(b)
	if not b.is_loaded() or energy < cost:
		return false
	energy -= cost
	b.fired(b.stats.reload * (1.0 - totals.reload_cut) / surge)
	return true


## True when a chosen aim (not "anywhere") should be shown on this planet.
func aim_marker_visible(where: Vector3) -> bool:
	return in_play() and where != Vector3.ZERO


## Aims at a spot on the target. A ship sails on, so the aim follows it.
func aim_for(where: Vector3, building: Building = null) -> void:
	aim = where
	prey = building if building != null and building.is_ship() else null


func follow_prey() -> void:
	if prey == null:
		return
	if is_instance_valid(prey) and target != null and prey in target.buildings and not prey.ruined:
		aim = prey.dir
	else:
		prey = null
		aim = Vector3.ZERO


func aim_weapons(world_target: Vector3) -> void:
	var local := to_local(world_target)
	for b in buildings:
		b.aim_at(local)


func ready_domes() -> Array[Building]:
	return buildings.filter(func(b: Building) -> bool:
		return b.kind == Balance.Kind.SHIELD and b.is_active() and b.cooldown <= 0.0)


func dome_energy(b: Building) -> float:
	return b.stats.energy * (1.0 - totals.shield_saving)


## Raises every dome that is ready and affordable. Returns how many went up.
func raise_domes() -> int:
	var raised := 0
	for b in ready_domes():
		if energy >= dome_energy(b):
			energy -= dome_energy(b)
			b.raise_dome()
			raised += 1
	return raised


func dome_over(dir: Vector3) -> Building:
	for b in buildings:
		if b.kind == Balance.Kind.SHIELD and b.dome_up() and b.is_active() and b.dir.angle_to(dir) < b.dome_angle():
			return b
	return null


## Where a shot lands: on the chosen spot, near it, or somewhere else entirely.
func landing_spot(aim_dir: Vector3, accuracy: float) -> Vector3:
	if randf() > accuracy:
		return random_dir()
	if aim_dir == Vector3.ZERO:
		if buildings.is_empty():
			return random_dir()
		aim_dir = buildings.pick_random().dir
	return (aim_dir + random_dir() * 0.05).normalized()


## A shot arrives. Returns "blocked", "reflected" or "hit".
func take_hit(dir: Vector3, shot: Dictionary) -> String:
	if hp <= 0.0:
		return "hit"
	var damage: float = shot.damage
	var dome := dome_over(dir)
	if dome != null and shot.pierce < 1.0:
		var through: float = damage * shot.pierce
		var rest := dome.absorb(damage - through)
		dome_struck.emit(to_global(dir * (Balance.PLANET_RADIUS + 0.9)))
		if rest <= 0.0 and not shot.has("nuke") and randf() < dome.stats.reflect:
			return "reflected"
		damage = through + rest
		if shot.has("nuke"):
			# No dome survives a nuclear hit, but it takes away half of it.
			damage = shot.damage * Balance.NUKE.dome
		if damage < shot.damage * 0.12:
			return "blocked"
	hp = maxf(0.0, hp - damage * (1.0 - totals.armour))
	energy = maxf(0.0, energy - shot.drain)
	var nuke := shot.has("nuke")
	var crater := Balance.crater_size(damage, shot.crater)
	if nuke:
		# A dome makes the hole smaller too.
		crater = Balance.NUKE.crater if damage > shot.damage * 0.7 else 0.3
	struck.emit(to_global(dir * maxf(terrain.surface_radius(dir), Balance.PLANET_RADIUS)), crater)
	if terrain.is_land(dir):
		_scar(dir, crater, nuke)
	for b in buildings.duplicate():
		if nuke:
			# Everything near the middle is gone, further away it is only damaged.
			var share: float = 1.0 - b.dir.angle_to(dir) / float(Balance.NUKE.reach)
			if share > 0.0:
				_hurt(b, damage * minf(1.0, share * 1.6))
		elif b.dir.angle_to(dir) < b.room() * 0.85 + crater * 0.7:
			if not b.is_ship() or randf() >= float(b.stats.dodge):
				_hurt(b, damage * shot.raze * Balance.BUILDING_DAMAGE)
	for p in people:
		if p.dir.angle_to(dir) < 0.7:
			p.panic()
	if hp <= 0.0:
		died.emit()
	return "hit"


func _hurt(b: Building, damage: float) -> void:
	if not b.damage(damage):
		return
	_release(b)
	recount()
	building_ruined.emit(b)
	if b.kind == Balance.Kind.REACTOR and not b.stats.has("safe"):
		struck.emit(b.global_position, 0.3)
		for other in buildings.duplicate():
			if other != b and other.dir.angle_to(b.dir) < Balance.MELTDOWN:
				_hurt(other, Balance.MELTDOWN_DAMAGE * (1.0 + b.best_tier()))


func _scar(dir: Vector3, size: float, whole := false) -> void:
	# Leave the ground under buildings flat enough to stand on.
	for b in buildings:
		if not whole and not b.is_ship() and b.dir.angle_to(dir) < size + b.room() * 0.5:
			size = maxf(0.03, size * 0.6)
			break
	terrain.add_crater(dir, size)
	for b in buildings:
		if not b.is_ship() and b.dir.angle_to(dir) < size * 1.6 + 0.05:
			b.position = b.dir * terrain.surface_radius(b.dir)
	_fell_trees(dir, size)


func _fell_trees(dir: Vector3, size: float) -> void:
	var limit := cos(minf(size * 1.3, PI))
	for plant in _plants:
		var dirs: PackedVector3Array = plant.dirs
		for i in dirs.size():
			if dirs[i].dot(dir) > limit:
				plant.node.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))


# --- People ---

func _match_people() -> void:
	var wanted := mini(int(population), Balance.VISIBLE_PEOPLE)
	while people.size() < wanted:
		var homes := buildings.filter(func(b: Building) -> bool:
			return b.kind == Balance.Kind.HOUSE and b.is_active())
		var origin: Vector3 = random_dir() if homes.is_empty() else homes.pick_random().dir
		var p := Person.new()
		p.visible = _detail
		add_child(p)
		var number := people.size() % 16
		# Some of them are children, the others are not all equally tall.
		p.setup(self, beside(origin, random_dir()), _looks(number), 0.7 if number in [3, 13] else 0.94 + 0.03 * (number % 5))
		p.role = _role(number)
		people.append(p)
	while people.size() > wanted:
		var gone: Person = people.pop_back()
		gone.queue_free()


func _role(number: int) -> Models.Role:
	return [Models.Role.CIVILIAN, Models.Role.WORKER, Models.Role.SOLDIER, Models.Role.CIVILIAN, Models.Role.SCIENTIST][number % 5]


## Makes the meshes of one inhabitant.
func _looks(number: int) -> Callable:
	if PlanetTerrain.blind:
		return Callable()
	var suit: Color = palette.suits[number % palette.suits.size()]
	var skin: Color = palette.skin
	# People do not all look the same.
	skin = [skin, skin.darkened(0.32), skin.lightened(0.18), skin.darkened(0.22)][number * 7 % 4]
	return func(fine: bool) -> ArrayMesh: return Models.person(suit, skin, _role(number), number * 3 + 1, fine)


func _handyman_looks() -> Callable:
	var skin: Color = palette.skin
	return Callable() if PlanetTerrain.blind else func(fine: bool) -> ArrayMesh: return Models.handyman(skin, fine)


## A spot at the edge of a building, on the side of `from`.
static func beside(center: Vector3, from: Vector3, away := 0.115) -> Vector3:
	var side := from - center * from.dot(center)
	if side.length_squared() < 0.0001:
		side = center.cross(Vector3.RIGHT if absf(center.x) < 0.9 else Vector3.UP)
	return (center + side.normalized() * away).normalized()


func random_walk_target(from: Vector3) -> Vector3:
	for attempt in 8:
		var to := (from + random_dir() * randf_range(0.08, 0.4)).normalized()
		if _is_dry(from, to) and _is_clear(to):
			return to
	return from


func _is_dry(from: Vector3, to: Vector3) -> bool:
	for i in 4:
		if not terrain.is_land(from.lerp(to, (i + 1) / 4.0).normalized()):
			return false
	return true


func _is_clear(dir: Vector3) -> bool:
	for b in buildings:
		if b.dir.dot(dir) > cos(0.11):
			return false
	return true


# --- Looks ---

func _plant_trees() -> void:
	var many := mini(900, int(620 * float(palette.trees)))
	var size: float = palette.tree_size
	_scatter(PlantModels.tree(reality), int(many * 0.72), Vector2(0.5, 1.1) * size, true, false)
	_scatter(PlantModels.other(reality, 0), int(many * 0.28), Vector2(0.55, 1.1) * size, true, false)
	_scatter(PlantModels.other(reality, 3), 130, Vector2(0.5, 1.9), false, false)
	_scatter(PlantModels.other(reality, 1), int(900 * minf(1.2, palette.trees)), Vector2(0.7, 1.5), false, true)
	_scatter(PlantModels.other(reality, 2), 300, Vector2(0.7, 1.4), false, true)


## Spreads copies of one model over the land. `woods` keeps to the wild parts and away from rivers.
func _scatter(model: ArrayMesh, amount: int, size: Vector2, woods: bool, small: bool) -> void:
	var places: Array[Transform3D] = []
	var dirs := PackedVector3Array()
	for attempt in amount * 7:
		if dirs.size() >= amount:
			break
		var spot := terrain.random_spot()
		var high := spot.length() - Balance.PLANET_RADIUS
		if high < 0.022 or high > (0.2 if woods or small else 0.4):
			continue
		var dir := spot.normalized()
		if woods and (not terrain.is_wild(dir) or terrain.near_river(dir, 0.03)):
			continue
		dirs.append(dir)
		places.append(Transform3D((upright(dir) * Basis(Vector3.UP, randf() * TAU)).scaled(Vector3.ONE * randf_range(size.x, size.y)), spot))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = model
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
		# No two plants have quite the same colour.
		var warm := randf_range(-0.09, 0.09)
		var light := randf_range(0.82, 1.06)
		mm.set_instance_color(i, Color(light * (1.0 + warm), light, light * (1.0 - warm)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	if small:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_plants.append({"node": node, "dirs": dirs, "small": small})


## Every building gets a road to the closest one that was there before it.
func _plan_roads() -> void:
	if _roads_due or PlanetTerrain.blind:
		return
	_roads_due = true
	(func() -> void:
		_roads_due = false
		var ends: Array[Array] = []
		var pads: Array[Array] = []
		var known: Array[Building] = []
		for b in buildings:
			if b.slot < 0:
				continue
			var near: Building = null
			for o in known:
				if near == null or o.dir.dot(b.dir) > near.dir.dot(b.dir):
					near = o
			if near != null and near.dir.angle_to(b.dir) < 0.75:
				ends.append([near.dir, b.dir])
			known.append(b)
			pads.append([b.dir, b.room()])
		terrain.set_roads(ends, pads)).call_deferred()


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


# --- Saving ---

func to_save() -> Dictionary:
	var c := terrain.craters.map(func(a: Array) -> Array: return [a[0].x, a[0].y, a[0].z, a[1]])
	var q := basis.get_rotation_quaternion()
	return {"seed": world_seed, "reality": reality, "prey": target.buildings.find(prey) if target and is_instance_valid(prey) else -1, "arrived": arrived, "hp": hp, "max_hp": max_hp, "ore": ore, "energy": energy, "population": population,
		"income": income, "price": price, "tech": tech, "project": project, "project_left": project_left, "nuclear": nuclear, "nukes_fired": nukes_fired, "raids_sent": raids_sent, "raids_seen": raids_seen, "fallen": fallen,
		"target": target.index if target else -1, "aim": [aim.x, aim.y, aim.z], "auto_fire": auto_fire,
		"craters": c, "turn": [q.x, q.y, q.z, q.w],
		"buildings": buildings.map(func(b: Building) -> Dictionary: return b.to_save())}


## Call after setup(). The target is restored by War.
func from_save(d: Dictionary) -> void:
	arrived = d.arrived
	max_hp = d.max_hp
	hp = d.hp
	ore = d.ore
	energy = d.energy
	income = d.income
	price = d.price
	for field: String in tech:
		tech[field] = int(d.tech[field])
	project = d.project
	project_left = d.project_left
	nuclear = d.get("nuclear", false)
	nukes_fired = int(d.get("nukes_fired", 0))
	raids_sent = int(d.get("raids_sent", 0))
	raids_seen = int(d.get("raids_seen", 0))
	fallen = d.get("fallen", 0.0)
	aim = Vector3(d.aim[0], d.aim[1], d.aim[2])
	auto_fire = d.auto_fire
	basis = Basis(Quaternion(d.turn[0], d.turn[1], d.turn[2], d.turn[3]).normalized())
	var craters: Array[Array] = []
	for c: Array in d.craters:
		craters.append([Vector3(c[0], c[1], c[2]).normalized(), float(c[3])])
		_fell_trees(craters[-1][0], craters[-1][1])
	terrain.set_craters(craters)
	for s: Dictionary in d.buildings:
		var at := Vector3.ZERO
		if s.has("at"):
			at = Vector3(s.at[0], s.at[1], s.at[2]).normalized()
		_add_building(int(s.kind) as Balance.Kind, int(s.slot), at).from_save(s)
	recount()
	population = d.population
	_match_people()
