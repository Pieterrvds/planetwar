class_name Balance
extends RefCounted
## The numbers that decide how the game plays. Upgrades live in upgrades.gd.

enum Kind { HOUSE, SOLAR, CANNON, SHIELD }

## cost = ore for the first one, time = seconds of work for a single builder.
const BUILDINGS := {
	Kind.HOUSE: {"name": "Habitat", "cost": 40, "time": 6.0, "hp": 90.0, "info": "People dig up ore and build"},
	Kind.SOLAR: {"name": "Solar", "cost": 30, "time": 5.0, "hp": 60.0, "info": "Energy for cannons and shields"},
	Kind.CANNON: {"name": "Cannon", "cost": 60, "time": 8.0, "hp": 110.0, "info": "Fires at the planet you target"},
	Kind.SHIELD: {"name": "Shield", "cost": 90, "time": 10.0, "hp": 90.0, "info": "Raise it to absorb incoming fire"},
}
## Every extra building of the same kind costs this much more.
const COST_GROWTH := 0.22

## How long the planets take to collide. Prices and planet strength grow along with it.
const LENGTHS := [
	{"name": "Quick", "minutes": 20.0, "price": 0.45, "hp": 0.22, "text": "20 minutes"},
	{"name": "Standard", "minutes": 60.0, "price": 1.0, "hp": 1.0, "text": "1 hour"},
	{"name": "Epic", "minutes": 180.0, "price": 2.2, "hp": 4.5, "text": "3 hours"},
]

## income = how fast the bots earn, pause = how long they hesitate, focus = how often they pick you.
const DIFFICULTIES := [
	{"name": "Easy", "income": 0.55, "pause": 2.0, "focus": 0.35},
	{"name": "Normal", "income": 0.8, "pause": 1.2, "focus": 0.45},
	{"name": "Hard", "income": 1.1, "pause": 0.7, "focus": 0.6},
]

const PLANET_RADIUS := 3.0
const PLANET_HP := 9000.0

const START_ORE := 130.0
const START_ENERGY := 25.0
const BASE_ENERGY_RATE := 0.4
const ORE_PER_PERSON := 0.22

const BASE_PEOPLE := 3
const VISIBLE_PEOPLE := 20
const BUILDERS_PER_SITE := 2
const WALK_SPEED := 0.4

const FLIGHT_TIME := Vector2(5.0, 1.6)  # far away, close by
## Damage grows as the planets close in.
const RANGE_DAMAGE := Vector2(0.6, 1.6)
const RANGE_ACCURACY := Vector2(0.75, 1.4)

## Part of the price you get back when you dismantle, or pay to rebuild a ruin.
const SELL_SHARE := 0.6
const REBUILD_SHARE := 0.3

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
