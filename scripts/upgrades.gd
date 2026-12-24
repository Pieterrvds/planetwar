class_name Upgrades
extends RefCounted
## Three upgrade paths of five tiers for every building.
##
## A building can follow two paths. Only one of them can go past tier 2.
## In `fx`, a plain name adds to a stat and a name starting with "x_" multiplies it.

const TIERS := 5
const SIDE_LIMIT := 2

const BASE := {
	Balance.Kind.HOUSE: {"people": 3.0, "ore_share": 0.0, "repair": 0.0, "mend": 0.0, "build_speed": 0.0, "planet_hp": 0.0, "x_hp": 1.0},
	Balance.Kind.SOLAR: {"energy": 1.0, "reload_cut": 0.0, "shot_saving": 0.0, "damage_share": 0.0, "ore": 0.0,
		"shield_saving": 0.0, "repair": 0.0, "armour": 0.0, "x_hp": 1.0},
	Balance.Kind.CANNON: {"damage": 10.0, "reload": 8.0, "energy": 4.0, "shots": 1.0, "accuracy": 0.35, "crater": 0.11,
		"pierce": 0.0, "raze": 1.0, "drain": 0.0, "flight": 1.0, "beam": 0.0, "x_hp": 1.0},
	Balance.Kind.SHIELD: {"strength": 90.0, "time": 8.0, "cooldown": 35.0, "energy": 18.0, "reflect": 0.0, "auto": 0.0,
		"repair": 0.0, "x_hp": 1.0},
}

const PATHS := {
	Balance.Kind.HOUSE: [
		{"name": "Population", "tiers": [
			{"name": "Extra Floor", "text": "+2 people", "cost": 60, "fx": {"people": 2.0}},
			{"name": "Apartments", "text": "+3 people", "cost": 140, "fx": {"people": 3.0}},
			{"name": "Tower Block", "text": "+7 people", "cost": 420, "fx": {"people": 7.0}},
			{"name": "Arcology", "text": "+16 people", "cost": 1400, "fx": {"people": 16.0}},
			{"name": "Megacity", "text": "+45 people", "cost": 5600, "fx": {"people": 45.0}}]},
		{"name": "Industry", "tiers": [
			{"name": "Better Tools", "text": "All people dig 5% more ore", "cost": 70, "fx": {"ore_share": 0.05}},
			{"name": "Mine Carts", "text": "All people dig 7% more ore", "cost": 160, "fx": {"ore_share": 0.07}},
			{"name": "Deep Mine", "text": "All people dig 15% more ore", "cost": 520, "fx": {"ore_share": 0.15}},
			{"name": "Smelter", "text": "All people dig 30% more ore", "cost": 1700, "fx": {"ore_share": 0.3}},
			{"name": "Core Drill", "text": "All people dig 80% more ore", "cost": 6200, "fx": {"ore_share": 0.8}}]},
		{"name": "Engineers", "tiers": [
			{"name": "Workshop", "text": "Construction goes 25% faster", "cost": 50, "fx": {"build_speed": 0.25}},
			{"name": "Repair Crew", "text": "Damaged buildings slowly heal", "cost": 150, "fx": {"mend": 0.6}},
			{"name": "Crater Fillers", "text": "Your planet heals 0.8 per second", "cost": 480, "fx": {"repair": 0.8}},
			{"name": "Bunkers", "text": "Planet 8% stronger, heals 1.5 more", "cost": 1600, "fx": {"planet_hp": 0.08, "repair": 1.5}},
			{"name": "Terraformer", "text": "Planet 20% stronger, heals 6 more", "cost": 6000, "fx": {"planet_hp": 0.2, "repair": 6.0}}]},
	],
	Balance.Kind.SOLAR: [
		{"name": "Output", "tiers": [
			{"name": "Better Cells", "text": "+0.5 energy per second", "cost": 45, "fx": {"energy": 0.5}},
			{"name": "Sun Tracking", "text": "+0.8 energy per second", "cost": 110, "fx": {"energy": 0.8}},
			{"name": "Solar Farm", "text": "+2.5 energy per second", "cost": 360, "fx": {"energy": 2.5}},
			{"name": "Orbital Mirrors", "text": "+6 energy per second", "cost": 1200, "fx": {"energy": 6.0}},
			{"name": "Dyson Swarm", "text": "+20 energy per second", "cost": 4800, "fx": {"energy": 20.0}}]},
		{"name": "War Grid", "tiers": [
			{"name": "Cooling Lines", "text": "All cannons reload 3% faster", "cost": 60, "fx": {"reload_cut": 0.03}},
			{"name": "Smart Grid", "text": "All shots cost 6% less energy", "cost": 140, "fx": {"shot_saving": 0.06}},
			{"name": "Overcharge", "text": "All cannons do 8% more damage", "cost": 460, "fx": {"damage_share": 0.08}},
			{"name": "Capacitors", "text": "All cannons reload 8% faster", "cost": 1500, "fx": {"reload_cut": 0.08}},
			{"name": "Rift Reactor", "text": "All cannons do 35% more damage", "cost": 6000, "fx": {"damage_share": 0.35}}]},
		{"name": "Support", "tiers": [
			{"name": "Armoured Frame", "text": "This building is twice as tough", "cost": 40, "fx": {"x_hp": 2.0}},
			{"name": "Heat Recovery", "text": "+0.4 ore per second", "cost": 120, "fx": {"ore": 0.4}},
			{"name": "Battery Bank", "text": "Shields cost 12% less energy", "cost": 380, "fx": {"shield_saving": 0.12}},
			{"name": "Repair Drones", "text": "Your planet heals 1.6 per second", "cost": 1300, "fx": {"repair": 1.6}},
			{"name": "Aurora Field", "text": "Planet takes 12% less damage", "cost": 5200, "fx": {"armour": 0.12}}]},
	],
	Balance.Kind.CANNON: [
		{"name": "Heavy Shells", "tiers": [
			{"name": "Dense Shells", "text": "30% more damage", "cost": 70, "fx": {"x_damage": 1.3}},
			{"name": "Long Barrel", "text": "30% more damage, faster shells", "cost": 160, "fx": {"x_damage": 1.3, "x_flight": 0.85}},
			{"name": "Siege Gun", "text": "Twice the damage, big craters", "cost": 500, "fx": {"x_damage": 2.0, "x_reload": 1.1, "crater": 0.05}},
			{"name": "Bunker Breaker", "text": "80% more damage, wrecks buildings", "cost": 1700, "fx": {"x_damage": 1.8, "x_raze": 2.2, "crater": 0.03}},
			{"name": "World Breaker", "text": "Triple damage. Leaves scars", "cost": 6600, "fx": {"x_damage": 3.0, "crater": 0.08}}]},
		{"name": "Rapid Fire", "tiers": [
			{"name": "Quick Loader", "text": "Reloads 18% faster", "cost": 70, "fx": {"x_reload": 0.82}},
			{"name": "Cooled Barrel", "text": "Reloads 20% faster", "cost": 170, "fx": {"x_reload": 0.8}},
			{"name": "Twin Guns", "text": "Fires 2 shells at once", "cost": 520, "fx": {"shots": 1.0}},
			{"name": "Autocannon", "text": "Reloads 40% faster", "cost": 1700, "fx": {"x_reload": 0.6}},
			{"name": "Storm Battery", "text": "Fires 5 shells at once", "cost": 6600, "fx": {"shots": 3.0}}]},
		{"name": "Precision", "tiers": [
			{"name": "Targeting", "text": "Hits your target far more often", "cost": 60, "fx": {"accuracy": 0.2}},
			{"name": "Efficient Coils", "text": "Shots cost 35% less energy", "cost": 140, "fx": {"x_energy": 0.65}},
			{"name": "Laser Cannon", "text": "Very fast beam, half ignores shields", "cost": 560, "fx": {"x_damage": 1.7, "x_flight": 0.35, "pierce": 0.5, "beam": 1.0}},
			{"name": "Ion Cannon", "text": "70% more damage, drains energy", "cost": 1800, "fx": {"x_damage": 1.7, "drain": 6.0}},
			{"name": "Rift Lance", "text": "Triple damage, ignores shields", "cost": 6800, "fx": {"x_damage": 3.0, "pierce": 0.5, "accuracy": 0.25}}]},
	],
	Balance.Kind.SHIELD: [
		{"name": "Strength", "tiers": [
			{"name": "Thick Field", "text": "Absorbs 50% more", "cost": 80, "fx": {"x_strength": 1.5}},
			{"name": "Double Layer", "text": "Absorbs 50% more", "cost": 180, "fx": {"x_strength": 1.5}},
			{"name": "Hard Light", "text": "Absorbs twice as much", "cost": 540, "fx": {"x_strength": 2.0}},
			{"name": "Citadel Dome", "text": "Absorbs 2.5 times as much", "cost": 1700, "fx": {"x_strength": 2.5}},
			{"name": "Reality Wall", "text": "Absorbs 4 times as much", "cost": 6400, "fx": {"x_strength": 4.0}}]},
		{"name": "Endurance", "tiers": [
			{"name": "Spare Coils", "text": "Ready again 15% sooner", "cost": 70, "fx": {"x_cooldown": 0.85}},
			{"name": "Steady Flow", "text": "Stays up 4 seconds longer", "cost": 160, "fx": {"time": 4.0}},
			{"name": "Eco Field", "text": "Costs half the energy", "cost": 480, "fx": {"x_energy": 0.5}},
			{"name": "Rapid Recharge", "text": "Ready again 45% sooner", "cost": 1600, "fx": {"x_cooldown": 0.55}},
			{"name": "Eternal Field", "text": "Up 14 s longer, absorbs double", "cost": 6000, "fx": {"time": 14.0, "x_strength": 2.0}}]},
		{"name": "Tactics", "tiers": [
			{"name": "Radar", "text": "Raises itself under heavy fire", "cost": 90, "fx": {"auto": 1.0}},
			{"name": "Armour Plates", "text": "This building is twice as tough", "cost": 130, "fx": {"x_hp": 2.0}},
			{"name": "Mirror Field", "text": "Sends back 20% of shots", "cost": 560, "fx": {"reflect": 0.2}},
			{"name": "Healing Field", "text": "Your planet heals 2 per second", "cost": 1700, "fx": {"repair": 2.0}},
			{"name": "Dark Mirror", "text": "Sends back 55% more shots", "cost": 6400, "fx": {"reflect": 0.55}}]},
	],
}


static func stats(kind: Balance.Kind, tiers: Array) -> Dictionary:
	var s: Dictionary = BASE[kind].duplicate()
	for path in 3:
		for t in int(tiers[path]):
			var fx: Dictionary = PATHS[kind][path].tiers[t].fx
			for key: String in fx:
				if s.has(key) and not key.begins_with("x_"):
					s[key] += fx[key]
				elif s.has(key):
					s[key] *= fx[key]
				else:
					s[key.trim_prefix("x_")] *= fx[key]
	return s


## Why the next tier on a path cannot be bought, or "" when it can.
static func blocked(tiers: Array, path: int) -> String:
	if tiers[path] >= TIERS:
		return "Complete"
	var others: Array = [0, 1, 2].filter(func(i: int) -> bool: return i != path and tiers[i] > 0)
	if tiers[path] == 0 and others.size() >= 2:
		return "Path closed"
	if tiers[path] >= SIDE_LIMIT:
		for i: int in others:
			if tiers[i] > SIDE_LIMIT:
				return "Path closed"
	return ""


static func next(kind: Balance.Kind, tiers: Array, path: int) -> Dictionary:
	return PATHS[kind][path].tiers[mini(tiers[path], TIERS - 1)]


## Everything spent on the upgrades of one building, before the match length is counted.
static func spent(kind: Balance.Kind, tiers: Array) -> float:
	var total := 0.0
	for path in 3:
		for t in int(tiers[path]):
			total += PATHS[kind][path].tiers[t].cost
	return total
