class_name Upgrades
extends RefCounted
## Three upgrade paths of five tiers for every building.
##
## A building can follow two paths, and only one of them can go past tier 2.
## Effects: a plain name adds to a stat, a name starting with "x_" multiplies it.
## Stats named in Planet.SHARED count for the whole planet.

const TIERS := 5
## Each path has its own colour, on the buildings and in the menus.
const COLORS := [Color("ff5340"), Color("ffb62e"), Color("45b4ff")]
const SIDE_LIMIT := 2
const TIER_COST := [70.0, 160.0, 520.0, 1700.0, 6400.0]

const PRICE := {
	Balance.Kind.HOUSE: 0.85, Balance.Kind.LAB: 1.0, Balance.Kind.BASE: 0.9, Balance.Kind.MINE: 0.85,
	Balance.Kind.SOLAR: 0.7, Balance.Kind.CANNON: 1.0, Balance.Kind.LASER: 1.15, Balance.Kind.SHIELD: 1.0,
	Balance.Kind.WORKSHOP: 0.6, Balance.Kind.WIND: 0.6, Balance.Kind.REACTOR: 1.8,
	Balance.Kind.SHIP: 1.1, Balance.Kind.PAD: 0.9,
}

const BASE := {
	Balance.Kind.HOUSE: {"people": 3.0},
	Balance.Kind.LAB: {"science": 1.0},
	Balance.Kind.BASE: {"soldiers": 4.0},
	Balance.Kind.MINE: {"ore": 0.9},
	Balance.Kind.SOLAR: {"energy": 1.0},
	Balance.Kind.CANNON: {"damage": 11.0, "reload": 8.0, "energy": 4.0, "shots": 1.0, "accuracy": 0.3, "crater": 1.0,
		"pierce": 0.0, "raze": 1.6, "drain": 0.0, "flight": 1.0},
	Balance.Kind.LASER: {"damage": 7.0, "reload": 4.0, "energy": 4.5, "shots": 1.0, "accuracy": 0.6, "crater": 0.6,
		"pierce": 0.25, "raze": 0.8, "drain": 0.0, "flight": 0.13},
	Balance.Kind.SHIELD: {"strength": 110.0, "time": 9.0, "cooldown": 32.0, "energy": 16.0, "reflect": 0.0,
		"auto": 0.0, "range": 1.0},
	Balance.Kind.SHIP: {"damage": 13.0, "reload": 9.0, "energy": 4.5, "shots": 1.0, "accuracy": 0.4, "crater": 1.0,
		"pierce": 0.0, "raze": 1.5, "drain": 0.0, "flight": 0.9, "speed": 1.0, "mend": 1.2, "dodge": 0.0},
	Balance.Kind.PAD: {"seats": 8.0, "punch": 1.2, "vest": 1.5, "hull": 1.0, "flares": 0.0, "flight": 1.0, "carry": 1.0, "build": 1.0},
	Balance.Kind.WIND: {"energy": 0.8},
	Balance.Kind.REACTOR: {"energy": 5.0},
	Balance.Kind.WORKSHOP: {"fix": 5.0, "rest": 14.0, "men": 1.0, "walk": 1.0},
}

## [path name, [tier name, text, effects] x 5]
const PATHS := {
	Balance.Kind.HOUSE: [
		["Population",
			["Extra Floor", "+2 people", {"people": 2.0}],
			["Apartments", "+3 people", {"people": 3.0}],
			["Tower Block", "+7 people", {"people": 7.0}],
			["Arcology", "+16 people", {"people": 16.0}],
			["Megacity", "+45 people", {"people": 45.0}]],
		["Prosperity",
			["Better Tools", "All ore income +4%", {"ore_share": 0.04}],
			["Schools", "All ore income +6%", {"ore_share": 0.06}],
			["Market Hall", "All ore income +12%", {"ore_share": 0.12}],
			["Trade Center", "All ore income +25%", {"ore_share": 0.25}],
			["Golden Age", "All ore income +70%", {"ore_share": 0.7}]],
		["Builders",
			["Toolbox", "Construction 25% faster", {"build_speed": 0.25}],
			["Cranes", "Construction 35% faster", {"build_speed": 0.35}],
			["Crater Fillers", "Planet heals 0.8 per second", {"repair": 0.8}],
			["Foundations", "All buildings 20% tougher", {"tough": 0.2, "repair": 0.8}],
			["Terraformer", "Planet heals 7 per second more", {"repair": 7.0, "tough": 0.2}]],
	],
	Balance.Kind.LAB: [
		["Research",
			["Microscopes", "Research 30% faster", {"science": 0.3}],
			["Data Center", "Research 40% faster", {"science": 0.4}],
			["Clean Rooms", "Research 80% faster", {"science": 0.8}],
			["Quantum Core", "Research 150% faster", {"science": 1.5}],
			["Oracle AI", "Research 400% faster", {"science": 4.0}]],
		["Ballistics",
			["Test Range", "All weapons +3% damage", {"damage_share": 0.03}],
			["Simulations", "All weapons hit 4% more often", {"accuracy_share": 0.04}],
			["New Alloys", "All weapons +10% damage. Can work on nuclear weapons", {"damage_share": 0.1}],
			["Plasma Theory", "All weapons +20% damage", {"damage_share": 0.2}],
			["Antimatter", "All weapons +60% damage", {"damage_share": 0.6}]],
		["Efficiency",
			["Blueprints", "All upgrades 3% cheaper", {"discount": 0.03}],
			["Prototypes", "All upgrades 4% cheaper", {"discount": 0.04}],
			["Assembly Lines", "All upgrades 7% cheaper", {"discount": 0.07}],
			["Nanofactory", "All upgrades 10% cheaper", {"discount": 0.1}],
			["Matter Printer", "All upgrades 18% cheaper", {"discount": 0.18}]],
	],
	Balance.Kind.BASE: [
		["Barracks",
			["Bunk Beds", "+2 soldiers", {"soldiers": 2.0}],
			["Drill Yard", "+2 soldiers", {"soldiers": 2.0}],
			["Academy", "+4 soldiers", {"soldiers": 4.0}],
			["Garrison", "+6 soldiers", {"soldiers": 6.0}],
			["Fortress", "+12 soldiers", {"soldiers": 12.0}]],
		["Weapons Factory",
			["Loading Crews", "All weapons reload 3% faster", {"reload_cut": 0.03}],
			["Ammo Line", "All weapons reload 4% faster", {"reload_cut": 0.04}],
			["Mass Production", "All weapons reload 8% faster. Gets a nuclear silo", {"reload_cut": 0.08}],
			["Arsenal", "All weapons reload 12% faster", {"reload_cut": 0.12}],
			["War Economy", "All weapons reload 22% faster", {"reload_cut": 0.22}]],
		["Command",
			["Spotters", "All weapons hit 4% more often", {"accuracy_share": 0.04}],
			["Radio Net", "All weapons hit 5% more often", {"accuracy_share": 0.05}],
			["War Room", "All weapons +10% damage", {"damage_share": 0.1}],
			["Generals", "All weapons +20% damage", {"damage_share": 0.2}],
			["Supreme Command", "All weapons +55% damage", {"damage_share": 0.55}]],
	],
	Balance.Kind.MINE: [
		["Output",
			["Drills", "+0.5 ore per second", {"ore": 0.5}],
			["Conveyors", "+0.9 ore per second", {"ore": 0.9}],
			["Excavator", "+2.5 ore per second", {"ore": 2.5}],
			["Mega Pit", "+7 ore per second", {"ore": 7.0}],
			["Planet Cracker", "+22 ore per second", {"ore": 22.0}]],
		["Refinery",
			["Washing Plant", "All ore income +3%", {"ore_share": 0.03}],
			["Furnace", "All ore income +5%", {"ore_share": 0.05}],
			["Smelter", "All ore income +12%", {"ore_share": 0.12}],
			["Steelworks", "All ore income +25%", {"ore_share": 0.25}],
			["Alchemy", "All ore income +70%", {"ore_share": 0.7}]],
		["Rare Metals",
			["Titanium", "All buildings 6% tougher", {"tough": 0.06}],
			["Tungsten", "All buildings 8% tougher", {"tough": 0.08}],
			["Armour Steel", "Planet takes 5% less damage", {"armour": 0.05}],
			["Iridium", "Planet takes 8% less damage", {"armour": 0.08}],
			["Neutronium", "Planet takes 16% less damage", {"armour": 0.16, "tough": 0.3}]],
	],
	Balance.Kind.SOLAR: [
		["Output",
			["Better Cells", "+0.5 energy per second", {"energy": 0.5}],
			["Sun Tracking", "+0.8 energy per second", {"energy": 0.8}],
			["Solar Farm", "+2.5 energy per second", {"energy": 2.5}],
			["Orbital Mirrors", "+7 energy per second", {"energy": 7.0}],
			["Dyson Swarm", "+22 energy per second", {"energy": 22.0}]],
		["War Grid",
			["Cooling Lines", "All weapons reload 2% faster", {"reload_cut": 0.02}],
			["Smart Grid", "All shots cost 6% less energy", {"shot_saving": 0.06}],
			["Overcharge", "All weapons +7% damage", {"damage_share": 0.07}],
			["Capacitors", "All weapons reload 7% faster", {"reload_cut": 0.07}],
			["Rift Reactor", "All weapons +40% damage", {"damage_share": 0.4}]],
		["Support",
			["Armoured Frame", "This building twice as tough", {"x_hp": 2.0}],
			["Heat Recovery", "+0.4 ore per second", {"ore": 0.4}],
			["Battery Bank", "Shields cost 12% less energy", {"shield_saving": 0.12}],
			["Repair Drones", "Planet heals 1.8 per second", {"repair": 1.8}],
			["Aurora Field", "Planet takes 12% less damage", {"armour": 0.12}]],
	],
	Balance.Kind.WIND: [
		["Output",
			["Longer Blades", "+0.4 energy per second", {"energy": 0.4}],
			["Tall Mast", "+0.7 energy per second", {"energy": 0.7}],
			["Wind Farm", "+2.2 energy per second", {"energy": 2.2}],
			["Sky Kites", "+6 energy per second", {"energy": 6.0}],
			["Jet Stream", "+19 energy per second", {"energy": 19.0}]],
		["Weather",
			["Weather Station", "All weapons hit 3% more often", {"accuracy_share": 0.03}],
			["Fog Banks", "Planet takes 2% less damage", {"armour": 0.02}],
			["Healing Rain", "Planet heals 0.8 per second", {"repair": 0.8}],
			["Lightning Rods", "Shields cost 15% less energy", {"shield_saving": 0.15, "repair": 0.8}],
			["Hurricane Wall", "Planet takes 14% less damage", {"armour": 0.14}]],
		["Work Power",
			["Water Pump", "Construction 15% faster", {"build_speed": 0.15}],
			["Sawmill", "+0.4 ore per second", {"ore": 0.4}],
			["Electric Tools", "All ore income +9%", {"ore_share": 0.09}],
			["Freight Rail", "All ore income +18%", {"ore_share": 0.18}],
			["Automation", "All ore income +55%", {"ore_share": 0.55}]],
	],
	Balance.Kind.REACTOR: [
		["Output",
			["Rich Fuel", "+2 energy per second", {"energy": 2.0}],
			["Heat Exchanger", "+4 energy per second", {"energy": 4.0}],
			["Fast Breeder", "+11 energy per second", {"energy": 11.0}],
			["Fusion", "+30 energy per second", {"energy": 30.0}],
			["Zero Point", "+90 energy per second", {"energy": 90.0}]],
		["Safety",
			["Thick Walls", "This building 60% tougher", {"x_hp": 1.6}],
			["Cooling Tower", "This building 60% tougher", {"x_hp": 1.6}],
			["Containment", "No longer explodes", {"safe": 1.0}],
			["Force Shell", "All buildings 25% tougher", {"tough": 0.25}],
			["Stasis Core", "Planet takes 15% less damage", {"armour": 0.15}]],
		["War Power",
			["Direct Lines", "All shots cost 6% less energy", {"shot_saving": 0.06}],
			["Hot Shells", "All weapons +5% damage", {"damage_share": 0.05}],
			["Overdrive", "All weapons reload 9% faster", {"reload_cut": 0.09}],
			["Enriched Shells", "All weapons +24% damage", {"damage_share": 0.24}],
			["Doomsday Core", "All weapons +75% damage", {"damage_share": 0.75}]],
	],
	Balance.Kind.CANNON: [
		["Heavy Shells",
			["Dense Shells", "30% more damage", {"x_damage": 1.3}],
			["Long Barrel", "30% more damage, faster shells", {"x_damage": 1.3, "x_flight": 0.85}],
			["Siege Gun", "Double damage, big craters", {"x_damage": 2.0, "x_reload": 1.1, "crater": 0.15}],
			["Bunker Breaker", "80% more damage, wrecks buildings", {"x_damage": 1.8, "x_raze": 1.8, "crater": 0.1}],
			["World Breaker", "Triple damage, leaves scars", {"x_damage": 3.0, "crater": 0.15}]],
		["Rapid Fire",
			["Quick Loader", "Reloads 18% faster", {"x_reload": 0.82}],
			["Cooled Barrel", "Reloads 20% faster", {"x_reload": 0.8}],
			["Twin Guns", "Fires 2 shells at once", {"shots": 1.0}],
			["Autocannon", "Reloads 40% faster", {"x_reload": 0.6}],
			["Storm Battery", "Fires 5 shells at once", {"shots": 3.0}]],
		["Precision",
			["Targeting", "Hits your target far more often", {"accuracy": 0.2}],
			["Light Casings", "Shots cost 35% less energy", {"x_energy": 0.65}],
			["Guided Missile", "50% more damage, follows ships", {"x_damage": 1.5, "accuracy": 0.15, "home": 1.0}],
			["Shock Missile", "80% more damage, drains energy", {"x_damage": 1.8, "drain": 5.0}],
			["Smart Swarm", "Fires 3 guided missiles", {"shots": 2.0, "accuracy": 0.2, "x_damage": 1.3}]],
	],
	Balance.Kind.LASER: [
		["Power",
			["Better Lens", "25% more damage", {"x_damage": 1.25}],
			["Ruby Core", "35% more damage", {"x_damage": 1.35}],
			["Heat Ray", "Double damage", {"x_damage": 2.0}],
			["Plasma Beam", "80% more damage, burns buildings", {"x_damage": 1.8, "x_raze": 2.0}],
			["Sun Spear", "Triple damage", {"x_damage": 3.2}]],
		["Multi Beam",
			["Fast Cooling", "Reloads 15% faster", {"x_reload": 0.85}],
			["Heat Sinks", "Reloads 18% faster", {"x_reload": 0.82}],
			["Split Beam", "Fires 2 beams", {"shots": 1.0}],
			["Prism Array", "Fires 3 beams", {"shots": 1.0, "x_damage": 1.15}],
			["Light Storm", "Fires 7 beams", {"shots": 4.0}]],
		["Phase",
			["Focus", "15% more shield piercing", {"pierce": 0.15}],
			["Low Power Mode", "Shots cost 35% less energy", {"x_energy": 0.65}],
			["Ion Beam", "60% more damage, drains energy", {"x_damage": 1.6, "drain": 3.0}],
			["Phase Shift", "Pierces 40% more, 40% more damage", {"pierce": 0.4, "x_damage": 1.4}],
			["Rift Lance", "Ignores shields, triple damage", {"pierce": 1.0, "x_damage": 3.0}]],
	],
	Balance.Kind.SHIP: [
		["Firepower",
			["Bigger Guns", "30% more damage", {"x_damage": 1.3}],
			["Long Barrels", "20% more damage, better aim", {"x_damage": 1.2, "accuracy": 0.15}],
			["Battleship", "Double damage, big craters", {"x_damage": 2.0, "crater": 0.15}],
			["Railgun", "80% more damage, pierces shields", {"x_damage": 1.8, "pierce": 0.3}],
			["Leviathan", "Triple damage", {"x_damage": 3.0, "crater": 0.15}]],
		["Missiles",
			["Quick Loader", "Reloads 18% faster", {"x_reload": 0.82}],
			["Fire Control", "Reloads 20% faster", {"x_reload": 0.8}],
			["Missile Cruiser", "Fires 2 missiles that follow ships", {"shots": 1.0, "home": 1.0}],
			["Rocket Deck", "Reloads 40% faster", {"x_reload": 0.6}],
			["Flagship", "Fires 5 missiles at once", {"shots": 3.0}]],
		["Stealth",
			["Big Engines", "Sails 40% faster", {"x_speed": 1.4}],
			["Steel Hull", "60% tougher", {"x_hp": 1.6}],
			["Stealth Plating", "Hits miss it 30% of the time", {"dodge": 0.3, "x_damage": 1.3}],
			["Submarine", "Hits miss it 60% of the time", {"dodge": 0.3, "x_damage": 1.7}],
			["Ghost Ship", "Hits miss it 80%, triple damage", {"dodge": 0.2, "x_damage": 3.0, "x_mend": 3.0}]],
	],
	Balance.Kind.PAD: [
		["Assault Troops",
			["Extra Seats", "Room for 2 more soldiers", {"seats": 2.0}],
			["Body Armour", "Raiders are 30% tougher", {"x_vest": 1.3}],
			["Commandos", "2 more seats, 40% stronger", {"seats": 2.0, "x_punch": 1.4}],
			["Power Suits", "Raiders 60% tougher and stronger", {"x_vest": 1.6, "x_punch": 1.6}],
			["Iron Legion", "4 more seats, twice as tough", {"seats": 4.0, "x_vest": 2.0, "x_punch": 1.5}]],
		["Ship Hull",
			["Steel Plates", "The ship is 30% tougher", {"x_hull": 1.3}],
			["Bulkheads", "The ship is 30% tougher", {"x_hull": 1.3}],
			["Decoy Flares", "One in four shots misses it", {"flares": 0.25, "x_hull": 1.2}],
			["Dreadnought", "The ship is 80% tougher", {"x_hull": 1.8}],
			["Phantom Ship", "Half of all shots miss, twice as tough", {"flares": 0.25, "x_hull": 2.0}]],
		["Logistics",
			["Big Bags", "Steals 35% more ore", {"x_carry": 1.35}],
			["Better Engines", "Flies 20% faster", {"x_flight": 0.8}],
			["Assembly Hall", "Ships are ready twice as fast", {"x_build": 2.0}],
			["Cargo Hold", "Steals 80% more ore", {"x_carry": 1.8}],
			["Warp Drive", "Flies twice as fast, steals double", {"x_flight": 0.5, "x_carry": 2.0}]],
	],
	Balance.Kind.SHIELD: [
		["Strength",
			["Thick Field", "Absorbs 50% more", {"x_strength": 1.5}],
			["Double Layer", "Absorbs 50% more", {"x_strength": 1.5}],
			["Hard Light", "Absorbs twice as much", {"x_strength": 2.0}],
			["Citadel", "Absorbs 2.5 times as much", {"x_strength": 2.5}],
			["Reality Wall", "Absorbs 4 times as much", {"x_strength": 4.0}]],
		["Endurance",
			["Spare Coils", "Ready again 15% sooner", {"x_cooldown": 0.85}],
			["Steady Flow", "Stays up 4 seconds longer", {"time": 4.0}],
			["Eco Field", "Costs half the energy", {"x_energy": 0.5}],
			["Rapid Recharge", "Ready 45% sooner, absorbs 50% more", {"x_cooldown": 0.55, "x_strength": 1.5}],
			["Eternal Field", "Up 14 s longer, absorbs triple", {"time": 14.0, "x_strength": 3.0}]],
		["Radius",
			["Wide Dome", "Radius 15% bigger", {"x_range": 1.15}],
			["Radar", "Radius 10% bigger, raises itself", {"x_range": 1.1, "auto": 1.0}],
			["Great Dome", "Radius 25% bigger, absorbs 50% more", {"x_range": 1.25, "x_strength": 1.5}],
			["Mirror Dome", "Absorbs double, sends back 25% of shots", {"reflect": 0.25, "x_strength": 2.0}],
			["Sky Fortress", "Radius 10% bigger, sends back 70%", {"x_range": 1.1, "reflect": 0.45, "x_strength": 2.0}]],
	],
	Balance.Kind.WORKSHOP: [
		["Skill",
			["Good Tools", "Repairs 40% faster", {"x_fix": 1.4}],
			["Welding Torch", "Repairs 50% faster", {"x_fix": 1.5}],
			["Power Tools", "Repairs twice as fast", {"x_fix": 2.0}],
			["Repair Robot", "Repairs 2.5 times as fast", {"x_fix": 2.5}],
			["Nanobots", "Repairs 4 times as fast", {"x_fix": 4.0}]],
		["Crew",
			["Coffee", "Rests 30% shorter", {"x_rest": 0.7}],
			["Running Shoes", "Walks 40% faster", {"x_walk": 1.4}],
			["Apprentice", "A second handyman", {"men": 1.0}],
			["Pickup Truck", "Moves twice as fast", {"x_walk": 2.0, "x_rest": 0.6}],
			["Repair Company", "Three more handymen", {"men": 3.0}]],
		["Maintenance",
			["Spare Parts", "All buildings 5% tougher", {"tough": 0.05}],
			["Night Shift", "Planet heals 0.4 per second", {"repair": 0.4}],
			["Prefab Walls", "All buildings 15% tougher", {"tough": 0.15}],
			["Planet Care", "Planet heals 2.5 per second", {"repair": 2.5}],
			["Everlasting", "All buildings 60% tougher", {"tough": 0.6, "repair": 2.5}]],
	],
}


static func stats(kind: Balance.Kind, tiers: Array) -> Dictionary:
	var s: Dictionary = BASE[kind].duplicate()
	s["hp"] = 1.0
	for path in 3:
		for t in int(tiers[path]):
			var fx: Dictionary = PATHS[kind][path][t + 1][2]
			for key: String in fx:
				if key.begins_with("x_"):
					s[key.trim_prefix("x_")] *= fx[key]
				else:
					s[key] = s.get(key, 0.0) + fx[key]
	return s


## Why the next tier on a path cannot be bought by the path rules, or "" when it can.
static func blocked(tiers: Array, path: int) -> String:
	if tiers[path] >= TIERS:
		return "Complete"
	var used := 0
	var deep := false
	for i in 3:
		if i != path and tiers[i] > 0:
			used += 1
			deep = deep or tiers[i] > SIDE_LIMIT
	if (tiers[path] == 0 and used >= 2) or (tiers[path] >= SIDE_LIMIT and deep):
		return "Path closed"
	return ""


static func path_name(kind: Balance.Kind, path: int) -> String:
	return PATHS[kind][path][0]


## [name, text, effects] of the tier you would buy next.
static func next(kind: Balance.Kind, tiers: Array, path: int) -> Array:
	return PATHS[kind][path][mini(tiers[path], TIERS - 1) + 1]


static func cost(kind: Balance.Kind, tiers: Array, path: int) -> float:
	return TIER_COST[mini(tiers[path], TIERS - 1)] * PRICE[kind]


## Everything spent on the upgrades of one building, before the match length is counted.
static func spent(kind: Balance.Kind, tiers: Array) -> float:
	var total := 0.0
	for path in 3:
		for t in int(tiers[path]):
			total += TIER_COST[t] * PRICE[kind]
	return total
