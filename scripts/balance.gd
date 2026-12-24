class_name Balance
extends RefCounted
## Every number that decides how the game plays. Tweak these to change the feel.

enum Kind { HOUSE, SOLAR, CANNON }

## cost = ore needed, time = seconds of work for a single builder.
const BUILDINGS := {
	Kind.HOUSE: {"name": "House", "cost": 40, "time": 6.0, "info": "+3 people, who dig up ore"},
	Kind.SOLAR: {"name": "Solar", "cost": 30, "time": 5.0, "info": "+1 energy every second"},
	Kind.CANNON: {"name": "Cannon", "cost": 60, "time": 9.0, "info": "shoots at the enemy planet"},
}

const PLANET_RADIUS := 3.0
const PLANET_HP := 100.0
const BUILDING_HP := 2

const START_ORE := 100.0
const START_ENERGY := 20.0
const BASE_ENERGY_RATE := 0.4
const SOLAR_ENERGY_RATE := 1.0
const ORE_PER_PERSON := 0.35

const BASE_PEOPLE := 3
const PEOPLE_PER_HOUSE := 3
const BUILDERS_PER_SITE := 2
const WALK_SPEED := 0.55

const SHOT_ENERGY := 8.0
const SHOT_DAMAGE := 2.5
const SHOT_FLIGHT_TIME := 3.2
const RELOAD_TIME := 8.0
## Chance that a shot is aimed at a building instead of open ground.
const AIM_AT_BUILDING := 0.35

## The bot. Lower income and longer pauses make it easier to beat.
const BOT_INCOME := 0.8
const BOT_BUILD_PAUSE := Vector2(3.0, 7.0)
const BOT_FIRE_PAUSE := Vector2(1.0, 5.0)
