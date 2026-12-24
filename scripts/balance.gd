class_name Balance
extends RefCounted
## The numbers that decide how the game plays. Upgrades live in upgrades.gd.

enum Kind { HOUSE, LAB, BASE, MINE, SOLAR, CANNON, LASER, SHIELD, WORKSHOP, WIND, REACTOR, SHIP, PAD }

## cost = ore for the first one, time = seconds of work for a single builder,
## field = which research unlocks its higher tiers.
## room = how far a building reaches from its middle, as an angle. A Reactor covers as much as three Habitats.
const BUILDINGS := {
	Kind.HOUSE: {"name": "Habitat", "room": 0.085, "cost": 40, "time": 8.0, "hp": 90.0, "field": "construction",
		"info": "Home for people. They dig up ore and construct buildings."},
	Kind.LAB: {"name": "Lab", "room": 0.105, "cost": 110, "time": 14.0, "hp": 80.0, "field": "construction",
		"info": "Scientists research the technology you need for tier 3 and higher, and one day a nuclear missile."},
	Kind.BASE: {"name": "Military Base", "room": 0.135, "cost": 90, "time": 12.0, "hp": 140.0, "field": "weapons",
		"info": "Trains soldiers. Every cannon and laser needs 2 of them."},
	Kind.MINE: {"name": "Mine", "room": 0.105, "cost": 60, "time": 9.0, "hp": 110.0, "field": "energy",
		"info": "Digs up ore day and night."},
	Kind.SOLAR: {"name": "Solar Array", "room": 0.085, "cost": 35, "time": 6.0, "hp": 60.0, "field": "energy",
		"info": "Energy for weapons and shields."},
	Kind.CANNON: {"name": "Cannon", "room": 0.08, "cost": 70, "time": 10.0, "hp": 120.0, "field": "weapons",
		"info": "Heavy shells. Strong against buildings."},
	Kind.LASER: {"name": "Laser", "room": 0.08, "cost": 120, "time": 12.0, "hp": 90.0, "field": "weapons",
		"info": "Fast and precise. Burns partly through shields."},
	Kind.SHIELD: {"name": "Shield Dome", "room": 0.085, "cost": 100, "time": 12.0, "hp": 100.0, "field": "energy",
		"info": "Protects itself and every building close to it."},
	Kind.WORKSHOP: {"name": "Handyman Hut", "room": 0.08, "cost": 50, "time": 7.0, "hp": 90.0, "field": "construction",
		"info": "A handyman walks around and repairs damaged buildings."},
	Kind.WIND: {"name": "Wind Turbine", "room": 0.07, "cost": 25, "time": 5.0, "hp": 70.0, "field": "energy",
		"info": "Cheap energy. Helps with weather and work."},
	Kind.REACTOR: {"name": "Reactor", "room": 0.15, "cost": 240, "time": 20.0, "hp": 150.0, "field": "energy",
		"info": "A lot of energy, but it explodes when it is destroyed."},
	Kind.SHIP: {"name": "Warship", "room": 0.1, "cost": 130, "time": 16.0, "hp": 130.0, "field": "weapons",
		"info": "Sails the oceans and fires. Always on the move, so it is hard to hit. Needs 2 soldiers."},
	Kind.PAD: {"name": "Launch Pad", "room": 0.13, "cost": 170, "time": 18.0, "hp": 150.0, "field": "weapons",
		"info": "Builds a troopship. Your soldiers land on an enemy planet to sabotage a building or steal ore."},
}
## The first upgrade path makes some buildings bigger from tier 3 on, by this much per tier.
const GROWTH := {Kind.CANNON: 0.016, Kind.LASER: 0.011, Kind.HOUSE: 0.012, Kind.SOLAR: 0.012}

## Ships not counted. More would be too much for a phone.
const MOST_BUILDINGS := 54

## Every extra building of the same kind costs this much more.
const COST_GROWTH := 0.16

## How long the planets take to collide. Prices and planet strength grow along with it.
## peace = minutes to build in silence before the first planet breaks through.
## old_peace = the same for matches that were saved before this was made longer.
const LENGTHS := [
	{"name": "Quick", "minutes": 20.0, "peace": 3.5, "old_peace": 2.0, "price": 0.4, "hp": 0.22, "bots": 0.6, "text": "20 minutes"},
	{"name": "Standard", "minutes": 60.0, "peace": 7.0, "old_peace": 4.0, "price": 1.0, "hp": 1.0, "bots": 0.82, "text": "1 hour"},
	{"name": "Epic", "minutes": 180.0, "peace": 10.0, "old_peace": 6.0, "price": 2.2, "hp": 7.0, "bots": 0.82, "text": "3 hours"},
]

## income = how fast the bots earn, pause = how long they hesitate, focus = how often they pick you,
## nukes and raids = how many nuclear missiles and troopships each of them may send,
## watch = how often they aim at a troopship that comes for them.
const DIFFICULTIES := [
	{"name": "Easy", "income": 0.4, "pause": 3.0, "focus": 0.2, "buildings": 28, "nukes": 0, "raids": 1, "watch": 0.2},
	{"name": "Normal", "income": 0.8, "pause": 1.2, "focus": 0.45, "buildings": 36, "nukes": 2, "raids": 4, "watch": 0.5},
	{"name": "Hard", "income": 1.0, "pause": 0.7, "focus": 0.6, "buildings": 48, "nukes": 5, "raids": 12, "watch": 0.9},
]

## The second enemy breaks through after this share of the war.
const SECOND_BREACH := 0.12

const PLANET_RADIUS := 3.0
const PLANET_HP := 42000.0

const START_ORE := 160.0
const START_ENERGY := 25.0
const BASE_ENERGY_RATE := 0.4
const ORE_PER_PERSON := 0.18

const BASE_PEOPLE := 3
const VISIBLE_PEOPLE := 26
const BUILDERS_PER_SITE := 2
const WALK_SPEED := 0.4

const FREE_SOLDIERS := 4
## 0 = upgraded weapons use no extra energy, 1 = energy grows as fast as the damage.
const SHOT_ENERGY_GROWTH := 0.55
const CREW := 2

## Research time in lab seconds for tiers 3, 4 and 5.
const FIELDS := {"weapons": "Weapons", "energy": "Energy", "construction": "Construction"}
const RESEARCH := {3: 100.0, 4: 420.0, 5: 1300.0}

## Seconds a rocket is on its way: far away, close by. Lasers take a fraction of it.
const FLIGHT_TIME := Vector2(13.0, 5.5)
## Damage and precision grow as the planets close in.
const RANGE_DAMAGE := Vector2(0.6, 1.6)
## Buildings suffer more than the planet itself.
const BUILDING_DAMAGE := 1.8
const RANGE_ACCURACY := Vector2(0.8, 1.4)
## Size of a Shield Dome, as an angle on the planet.
const DOME := 0.55
## However many upgrades, one dome never covers more than about a fifth of the planet.
const DOME_LIMIT := 0.95
## How far a Warship sails per second, as an angle on the planet, and how quickly it turns.
const SHIP_SPEED := 0.03
const SHIP_TURN := 0.9
## A destroyed reactor damages everything within this angle.
const MELTDOWN := 0.45
const MELTDOWN_DAMAGE := 90.0

## Part of the price you get back when you dismantle, or pay to rebuild a ruin.
const SELL_SHARE := 0.6
const REBUILD_SHARE := 0.3

## The nuclear missile. A Lab with Ballistics tier 3 works out how, a Military Base with
## Weapons Factory tier 3 has the silo. Prices follow the length of the match.
## share = part of a fresh planet's strength it takes away, reach = how far buildings are hit.
const NUKE := {"tier": 3, "path": 1, "research": 150.0, "research_ore": 450.0, "ore": 650.0, "growth": 1.3, "energy": 140.0,
	"time": 80.0, "flight": 2.4, "share": 0.09, "pierce": 0.35, "crater": 0.42, "reach": 0.42, "dome": 0.5}

## The troopship. tier = Weapons research it needs. Prices follow the length of the match.
## refuel = how far a ship that comes home is ready for the next flight, flight = seconds when far away and close by,
## range = the share of the flight in which the target can shoot at it, on the way there and on the way back, hull = light hits it can take,
## haul = ore per soldier, plus so many seconds of what the enemy earns, work = seconds for one soldier to finish the job,
## sight = how far soldiers shoot, patience = after so many seconds on the ground they give up,
## recruit = seconds before a lost soldier is replaced.
const RAID := {"tier": 3, "ore": 260.0, "energy": 50.0, "time": 75.0, "refuel": 0.35, "flight": Vector2(70.0, 45.0), "range": Vector2(0.42, 0.22),
	"hull": 40.0, "fewest": 2, "haul": 26.0, "haul_seconds": 6.0, "work": 110.0, "sight": 0.24, "patience": 110.0, "recruit": 9.0,
	"most_guards": 14, "shot_time": 4.5}

const ASTEROID_PAUSE := Vector2(22.0, 45.0)
const ASTEROID_ORE := 25.0
const ASTEROID_INCOME_SECONDS := 9.0
const ASTEROID_DAMAGE := 60.0
const EVENT_PAUSE := Vector2(95.0, 170.0)
const EVENT_TIME := 25.0

## Names of the stages, with the share of the time at which they begin.
const PHASES := [[0.0, "Distant"], [0.3, "Approaching"], [0.6, "Overlapping"], [0.85, "Final hours"]]


static func phase(closeness: float) -> int:
	var now := 0
	for i in PHASES.size():
		if closeness >= PHASES[i][0]:
			now = i
	return now


static func is_weapon(kind: Kind) -> bool:
	return kind == Kind.CANNON or kind == Kind.LASER or kind == Kind.SHIP


## How big a hole a hit makes, as an angle on the planet. Small bombs leave small pits.
static func crater_size(damage: float, shape: float) -> float:
	return clampf(0.022 * pow(damage, 0.42) * shape, 0.03, 0.34)
